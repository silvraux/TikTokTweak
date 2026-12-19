"""Live HTTP tests for server/server.py (stdlib backend)."""
import os
import sys
import threading
import unittest
import urllib.error
import urllib.request
from http.server import ThreadingHTTPServer
from pathlib import Path
import tempfile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "server"))


def _request(method, url, body=None, headers=None):
    req = urllib.request.Request(url, data=body, method=method, headers=headers or {})
    try:
        with urllib.request.urlopen(req, timeout=5) as resp:
            return resp.status, resp.read()
    except urllib.error.HTTPError as e:
        return e.code, e.read()


class BannerServerTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        os.environ["BANNER_TOKENS"] = '{"alice":"secret-alice"}'
        os.environ["BANNER_DATA_DIR"] = cls.tmp.name
        import server as srv
        cls.srv = srv
        cls.httpd = ThreadingHTTPServer(("127.0.0.1", 0), srv.Handler)
        cls.base = f"http://127.0.0.1:{cls.httpd.server_address[1]}"
        cls.thread = threading.Thread(target=cls.httpd.serve_forever, daemon=True)
        cls.thread.start()

    @classmethod
    def tearDownClass(cls):
        cls.httpd.shutdown()
        cls.tmp.cleanup()

    def setUp(self):
        self.video = b"\x00\x00\x00\x18ftypisom" + b"fake-video-bytes"
        self.poster = b"\xff\xd8\xff\xe0" + b"fake-jpeg"

    def test_healthz_and_404(self):
        code, _ = _request("GET", f"{self.base}/healthz")
        self.assertEqual(code, 200)
        code, _ = _request("GET", f"{self.base}/v1/banners/nobody")
        self.assertEqual(code, 404)

    def test_put_requires_token(self):
        code, _ = _request("PUT", f"{self.base}/v1/banners/alice", self.video,
                           {"Content-Type": "video/mp4"})
        self.assertEqual(code, 401)
        code, _ = _request("PUT", f"{self.base}/v1/banners/alice", self.video,
                           {"Content-Type": "video/mp4", "X-FireTok-Token": "wrong"})
        self.assertEqual(code, 401)

    def test_put_get_file_poster_delete(self):
        h = {"Content-Type": "video/mp4", "X-FireTok-Token": "secret-alice"}
        code, _ = _request("PUT", f"{self.base}/v1/banners/@Alice", self.video, h)
        self.assertEqual(code, 200)
        code, body = _request("GET", f"{self.base}/v1/banners/alice/file")
        self.assertEqual((code, body), (200, self.video))

        h2 = {"Content-Type": "image/jpeg", "X-FireTok-Token": "secret-alice"}
        code, _ = _request("PUT", f"{self.base}/v1/banners/alice/poster.jpg", self.poster, h2)
        self.assertEqual(code, 200)
        code, body = _request("GET", f"{self.base}/v1/banners/alice/poster.jpg")
        self.assertEqual((code, body), (200, self.poster))

        code, _ = _request("DELETE", f"{self.base}/v1/banners/alice", None,
                           {"X-FireTok-Token": "secret-alice"})
        self.assertEqual(code, 200)
        code, _ = _request("GET", f"{self.base}/v1/banners/alice/file")
        self.assertEqual(code, 404)

    def test_range_request_for_streaming(self):
        h = {"Content-Type": "video/mp4", "X-FireTok-Token": "secret-alice"}
        code, _ = _request("PUT", f"{self.base}/v1/banners/alice", self.video, h)
        self.assertEqual(code, 200)
        code, body = _request("GET", f"{self.base}/v1/banners/alice/file", None,
                               {"Range": "bytes=4-11"})
        self.assertEqual(code, 206)
        self.assertEqual(body, self.video[4:12])

    def test_bad_magic_rejected(self):
        h = {"Content-Type": "video/mp4", "X-FireTok-Token": "secret-alice"}
        code, _ = _request("PUT", f"{self.base}/v1/banners/alice", b"not a video at all", h)
        self.assertEqual(code, 415)


if __name__ == "__main__":
    unittest.main()
