# Profile and Inbox Wallpaper Rendering Implementation Plan

**Status:** Code implementation complete; host-side tests and the exact-commit GitHub Actions Theos build pass. Exact-device acceptance remains pending. The user explicitly authorized the code change without the earlier exact-build evidence gate; this authorization does not verify runtime behavior.

**Goal:** Render local Profile and Inbox wallpapers as stable, noninteractive backplates across each screen controller's complete view bounds, while removing synchronous full-image decoding and repeated broad work from layout callbacks.

**Architecture:** Keep one controller-associated `UIImageView` per target controller and use its `view` as the host. Decode/downsample with ImageIO on a serial background queue, cache by path/file identity and display pixel dimensions, and publish on main only when the request generation, path, controller, host, and visibility still match. Bind visibility and restoration to controller and application lifecycle.

**Tech Stack:** Objective-C++, UIKit, ImageIO, Foundation, Theos, Python `unittest` contract tests.

**Spec:** [docs/superpowers/specs/2026-12-16-profile-inbox-wallpaper-rendering-design.md](../specs/2026-12-16-profile-inbox-wallpaper-rendering-design.md)

## Implemented

- `Tweak.xm`: `PTInboxWallpaperHostView` and `PTProfileWallpaperHostView` now return their loaded controller's own `view`; both wallpaper image views use the complete `host.bounds`, aspect-fill, clipping, and touch/accessibility pass-through.
- `Tweak.xm`: synchronous `imageWithContentsOfFile:` wallpaper decoding was replaced by ImageIO thumbnail creation on a serial dispatch queue. The bounded `NSCache` key includes path, file-system/file identity, size, modification time, and requested pixel dimensions.
- `Tweak.xm`: main-thread completion checks the current request generation, target path/file identity, associated host, enabled state, and attached window before publishing. Until an initial image is ready, the tweak does not clear native surfaces; invalid or failed images restore the saved native appearance.
- `Tweak.xm`: prepared-host markers prevent repeated recursive surface work from every layout callback. Newly appearing table/collection cells are prepared once; settings refreshes use weak registries of previously seen target controllers rather than walking active window controller trees. Refreshes invalidate request deduplication so same-path file identity is rechecked, while unchanged thumbnails remain cache hits. Disappearance and app-resign hooks hide the wallpaper, invalidate outstanding work, and restore saved appearance.
- `Tweak.xm`: `PTProfileWallpaperHostView` remains the controller root for full-area wallpaper, while the FireTok circle and Profile header layout use a separate `PTProfileHeaderHostView` preserving TikTok's `headerTopContainerView` selector and `TTKProfileHeaderTopContainerView` fallback.
- `Makefile`: added the ImageIO framework.
- `tests/test_project_contracts.py`: ten wallpaper contracts cover full controller-root bounds, ImageIO/cache use, repeated-scan avoidance, stale-result rejection, invalid-file fallback, lifecycle restoration, native interaction/accessibility behavior, documentation status, the two review regressions, and ARC compilation of the controller registry helper.
- `README.md`: updated feature behavior and separated source/build checks from device validation.

## Important limitation

The wallpaper host choice is now the screen controller's own root view by user authorization, but no hierarchy capture from the exact TikTok build is available to confirm how that root maps to visible pixels, status/tab bars, or safe areas. The existing transparency routine still recursively processes eligible descendants once when a host is prepared and once when it is restored; this is no longer repeated on each layout pass, but the exact set of opaque surfaces has not been visually validated. The implementation is a conservative code-side fix, not proof that the reported glitch's root cause or runtime result is verified.

## Verification record

- **RED:** the two reviewer-driven regression tests failed before their fixes: Profile header consumers had no dedicated host, and wallpaper refresh did not invalidate same-path request deduplication. The first pushed revision also exposed an ARC compile error in `PTRegisterWallpaperController`; the new compile-focused test reproduced the same diagnostic before the explicit-branch fix.
- **GREEN:** all three focused regressions pass after their fixes.
- **Host suite:** `python3 -m unittest discover -s tests -v` — 34 tests passed.
- **Whitespace:** `git diff --check` — passed.
- **Local Theos build:** unavailable in this sandbox (`THEOS` is unset and no Theos installation was detected); no local package build is claimed.
- **GitHub Actions:** run `49960529770` for commit `dce4bafade1a24364daebba7708effa36afe601d` passed contract tests and Theos setup but failed compiling at `Tweak.xm:701` on the unqualified pointer-to-pointer ARC ownership. After replacing that indirection with explicit branches and adding an ARC compile regression test, run `49960901621` for follow-up commit `631623c117ce294d8e105c1274183805ee416726` passed repository contract tests, Theos setup, dylib compilation, and artifact upload.
- **Device runtime:** unverified. Still required on TikTok `com.zhiliaoapp.musically` 47.6.0 build `476038`: full visible coverage and safe-area/tab-bar behavior, aspect-fill after rotation, interaction and cell reuse, first display and replacement/removal, tab switching, app foreground/background, opacity, and native-surface restoration. Compare controlled before/after frame-hitch and main-thread evidence before claiming the glitch is fixed at runtime.

## Files and extension points

- `Tweak.xm`: `PTInboxWallpaperHostView`, `PTProfileWallpaperHostView`, `PTProfileHeaderHostView`, `PTApplyInboxWallpaper`, `PTApplyProfileWallpaper`, `PTRequestWallpaperImage`, ImageIO/cache helpers, `PTSetScrollSurfaces`, cell layout hooks, controller disappearance hooks, and `PTRefreshInboxWallpaperViews`.
- `Makefile`: `TikTokTweak_FRAMEWORKS`.
- `tests/test_project_contracts.py`: wallpaper source contracts.
- `README.md`: behavior and verification limitations.
