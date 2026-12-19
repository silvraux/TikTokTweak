# FireTok Profile Video Banner backend

Stores one looping banner video (plus a poster frame) per TikTok username so other
FireTok users can render it in that profile's header. **No TikTok feed post is created.**
This is the **fallback** path only: the preferred mode sends the banner through TikTok's
own profile-background servers (everyone sees it if TikTok accepts). This backend is only
used when TikTok-native is off/unavailable/rejected, and only people running the tweak
see banners served from here.

## Run locally

```sh
cd server
BANNER_TOKENS='{"your_tiktok_username":"pick-a-long-secret"}' python3 server.py
# -> FireTok banner server on http://0.0.0.0:8787
```

Then on the device, set the server URL in FireTok settings → *Profile Video Banner*
(or the `pt_banner_base_url` defaults key), and paste the same token for your username.
Use HTTPS in production (any reverse proxy / `BANNER_BASE_URL` on your VM works — the
tweak takes any http(s) base URL; cleartext http is fine for LAN testing).

## API

| Method | Path | Auth | Notes |
|---|---|---|---|
| GET | `/healthz` | – | `{"ok":true}` |
| GET | `/v1/banners/<username>` | – | Metadata JSON, or 404 |
| GET | `/v1/banners/<username>/file` | – | Raw MP4/MOV bytes |
| GET | `/v1/banners/<username>/poster.jpg` | – | Poster frame (JPEG) |
| PUT | `/v1/banners/<username>` | `X-FireTok-Token` | Raw video body; `Content-Type: video/mp4\|video/quicktime` |
| PUT | `/v1/banners/<username>/poster.jpg` | `X-FireTok-Token` | JPEG body |
| DELETE | `/v1/banners/<username>` | `X-FireTok-Token` | Removes banner + poster |

Limits: ≤25 MiB (configurable via `BANNER_MAX_BYTES`), MP4/MOV verified by `ftyp`
magic bytes, one banner + poster per username, atomic writes. Stdlib only — no pip
installs, runs anywhere Python 3.10+ does.

## Security note

`BANNER_TOKENS` maps `username -> token`. Whoever holds a username's token can set that
username's banner. Issue one token per person you want to allow, keep them secret, and
rotate by editing the env var and restarting. Reads are public by design (other users
must be able to fetch your banner) — banners are treated as public if uploaded.

## Test

```sh
python3 -m unittest tests.test_banner_server -v
```
