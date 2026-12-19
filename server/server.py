#!/usr/bin/env python3
"""FireTok Profile Video Banner backend (stdlib only, no dependencies).

Stores one small looping video (+ poster frame) per TikTok username so other
FireTok users can render it in that profile's header. Nothing here talks to
TikTok and nothing creates a TikTok feed post.

Run:
    BANNER_TOKENS='{"your_username":"a-long-secret"}' python3 server.py

Env:
    BANNER_TOKENS     JSON object {username: token} allowed to upload/delete.
                      Required for writes; without it writes return 503.
    BANNER_DATA_DIR   Storage dir (default ./data next to this file).
    BANNER_HOST/PORT  Bind address (default 0.0.0.0:8787).
    BANNER_MAX_BYTES  Upload cap (default 25 MiB).

Endpoints:
    GET    /healthz
    GET    /v1/banners/<username>          -> metadata JSON (404 if none)
    GET    /v1/banners/<username>/file     -> raw video bytes
    GET    /v1/banners/<username>/poster.jpg
    PUT    /v1/banners/<username>          -> upload video (X-FireTok-Token required)
    PUT    /v1/banners/<username>/poster.jpg
    DELETE /v1/banners/<username>          -> remove (token required)
"""
import hmac
import json
import os
import re
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import unquote, urlparse

ROOT = Path(__file__).resolve().parent
DATA_DIR = Path(os.environ.get("BANNER_DATA_DIR", ROOT / "data"))
MAX_BYTES = int(os.environ.get("BANNER_MAX_BYTES", 25 * 1024 * 1024))
HOST = os.environ.get("BANNER_HOST", "0.0.0.0")
PORT = int(os.environ.get("BANNER_PORT", "8787"))
_LOCK = threading.Lock()

USERNAME_RE = re.compile(r"^@?[A-Za-z0-9_.]{1,64}$")
VIDEO_EXTS = {".mp4": "video/mp4", ".mov": "video/quicktime", ".m4v": "video/x-m4v"}


def _tokens() -> dict:
    raw = os.environ.get("BANNER_TOKENS", "").strip()
    if not raw:
        return {}
    try:
        value = json.loads(raw)
        return value if isinstance(value, dict) else {}
    except ValueError:
        return {}


def _username(raw: str):
    name = unquote(raw).lstrip("@").lower()
    return name if USERNAME_RE.match(name) else None


def _user_dir(username: str) -> Path:
    return DATA_DIR / username


def _banner_file(username: str):
    for path in sorted(_user_dir(username).glob("banner.*")):
        if path.suffix.lower() in VIDEO_EXTS:
            return path
    return None


def _magic_ok(path: Path, head: bytes) -> bool:
    ext = path.suffix.lower()
    if ext in VIDEO_EXTS:
        # MP4/MOV/M4V: 'ftyp' box at offset 4.
        return len(head) >= 8 and head[4:8] == b"ftyp"
    return False


class Handler(BaseHTTPRequestHandler):
    server_version = "FireTokBanner/1"

    # --- helpers ---------------------------------------------------------
    def _send(self, code, body=b"", content_type="application/json"):
        if isinstance(body, (dict, list)):
            body = json.dumps(body).encode()
        self.send_response(code)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("Access-Control-Allow-Origin", "*")
        self.end_headers()
        if body:
            self.wfile.write(body)

    def _parts(self):
        return [p for p in urlparse(self.path).path.split("/") if p]

    def _authorized(self, username: str) -> bool:
        tokens = _tokens()
        if not tokens:
            return False
        expected = tokens.get(username)
        provided = self.headers.get("X-FireTok-Token", "")
        return bool(expected) and hmac.compare_digest(provided, expected)

    def do_OPTIONS(self):
        self.send_response(204)
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET, PUT, DELETE, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type, X-FireTok-Token")
        self.send_header("Content-Length", "0")
        self.end_headers()

    def _read_body(self):
        length = int(self.headers.get("Content-Length") or 0)
        if length <= 0:
            return b""
        if length > MAX_BYTES:
            return None
        return self.rfile.read(length)

    def log_message(self, fmt, *args):  # quiet
        pass

    # --- routes ----------------------------------------------------------
    def do_GET(self):
        parts = self._parts()
        if parts == ["healthz"]:
            return self._send(200, {"ok": True})
        if len(parts) >= 3 and parts[:2] == ["v1", "banners"]:
            username = _username(parts[2])
            if not username:
                return self._send(400, {"error": "bad username"})
            banner = _banner_file(username)
            if banner is None:
                return self._send(404, {"error": "no banner"})
            if len(parts) == 3:
                stat = banner.stat()
                meta = {
                    "username": username,
                    "file": "file",
                    "poster": "poster.jpg" if ( _user_dir(username) / "poster.jpg").is_file() else None,
                    "contentType": VIDEO_EXTS[banner.suffix.lower()],
                    "size": stat.st_size,
                    "updatedAt": int(stat.st_mtime),
                }
                return self._send(200, meta)
            if parts[3] == "file":
                return self._send_file(banner)
            if parts[3] == "poster.jpg":
                poster = _user_dir(username) / "poster.jpg"
                if not poster.is_file():
                    return self._send(404, {"error": "no poster"})
                return self._send_file(poster, "image/jpeg")
        return self._send(404, {"error": "not found"})

    def _send_file(self, path: Path, content_type=None):
        data = path.read_bytes()
        ctype = content_type or VIDEO_EXTS.get(path.suffix.lower(), "application/octet-stream")
        total = len(data)
        start, end, code = 0, total - 1, 200
        range_header = self.headers.get("Range", "")
        match = re.match(r"bytes=(\d*)-(\d*)$", range_header.strip()) if range_header else None
        if match and total:
            # AVPlayer streams with Range; honour single-range requests.
            if match.group(1):
                start = min(int(match.group(1)), total - 1)
            if match.group(2):
                end = min(int(match.group(2)), total - 1)
            if match.group(1) == "" and match.group(2):  # suffix range: last N bytes
                count = int(match.group(2))
                start, end = max(0, total - count), total - 1
            if start > end:
                self.send_response(416)
                self.send_header("Content-Range", f"bytes */{total}")
                self.send_header("Content-Length", "0")
                self.end_headers()
                return
            code = 206
        chunk = data[start:end + 1]
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(chunk)))
        self.send_header("Accept-Ranges", "bytes")
        self.send_header("Access-Control-Allow-Origin", "*")
        if code == 206:
            self.send_header("Content-Range", f"bytes {start}-{end}/{total}")
        self.end_headers()
        self.wfile.write(chunk)

    def do_PUT(self):
        parts = self._parts()
        if len(parts) < 3 or parts[:2] != ["v1", "banners"]:
            return self._send(404, {"error": "not found"})
        username = _username(parts[2])
        if not username:
            return self._send(400, {"error": "bad username"})
        if not _tokens():
            return self._send(503, {"error": "uploads not configured (set BANNER_TOKENS)"})
        if not self._authorized(username):
            return self._send(401, {"error": "invalid or missing X-FireTok-Token"})
        body = self._read_body()
        if body is None:
            return self._send(413, {"error": "file too large"})
        if not body:
            return self._send(400, {"error": "empty body"})

        is_poster = len(parts) > 3 and parts[3] == "poster.jpg"
        user_dir = _user_dir(username)
        with _LOCK:
            user_dir.mkdir(parents=True, exist_ok=True)
            if is_poster:
                if not (body[:3] == b"\xff\xd8\xff"):
                    return self._send(400, {"error": "poster must be JPEG"})
                target = user_dir / "poster.jpg"
            else:
                ctype = (self.headers.get("Content-Type") or "").split(";")[0].strip().lower()
                ext = next((e for e, mt in VIDEO_EXTS.items() if mt == ctype), ".mp4")
                if ext == ".mp4" and ctype not in VIDEO_EXTS.values() and ctype not in ("", "application/octet-stream"):
                    return self._send(415, {"error": "unsupported content type"})
                target = user_dir / f"banner{ext}"
                # Magic-byte check before writing anything.
                if not _magic_ok(target, body[:16]):
                    return self._send(415, {"error": "not an MP4/MOV (missing ftyp box)"})
                for old in user_dir.glob("banner.*"):
                    if old != target:
                        old.unlink(missing_ok=True)
            tmp = target.with_suffix(target.suffix + ".tmp")
            tmp.write_bytes(body)
            tmp.replace(target)
        return self._send(200, {"ok": True, "username": username})

    def do_DELETE(self):
        parts = self._parts()
        if len(parts) != 3 or parts[:2] != ["v1", "banners"]:
            return self._send(404, {"error": "not found"})
        username = _username(parts[2])
        if not username:
            return self._send(400, {"error": "bad username"})
        if not _tokens():
            return self._send(503, {"error": "uploads not configured (set BANNER_TOKENS)"})
        if not self._authorized(username):
            return self._send(401, {"error": "invalid or missing X-FireTok-Token"})
        with _LOCK:
            user_dir = _user_dir(username)
            for path in list(user_dir.glob("*")):
                path.unlink(missing_ok=True)
            try:
                user_dir.rmdir()
            except OSError:
                pass
        return self._send(200, {"ok": True})


def main():
    DATA_DIR.mkdir(parents=True, exist_ok=True)
    print(f"FireTok banner server on http://{HOST}:{PORT} data={DATA_DIR} tokens={'set' if _tokens() else 'NONE (read-only)'}")
    ThreadingHTTPServer((HOST, PORT), Handler).serve_forever()


if __name__ == "__main__":
    main()
