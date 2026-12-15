# Development and validation

## Repository layout

- `Tweak.xm` contains the tweak entry point, guarded runtime hooks, and FireTok settings UI.
- `PTLayoutDiagnostics.h`, `PTLiquidGlassTabBar.h`, and `PTCommentWallpaper.h` hold focused diagnostics, tab-bar, and comment-wallpaper implementations.
- `features/` contains module indexes and feature-specific implementation notes; avoid empty placeholder folders.
- `tests/` contains fast host-side checks for repository contracts. These checks do not emulate TikTok or replace runtime device testing.
- `docs/` contains feature reviews, device test checklists, and local diagnostics guidance.
- `.github/workflows/build.yml` runs the contract checks and builds/packages the tweak with Theos on macOS.

## Before submitting changes

Run `python3 -m unittest discover -s tests -v` and `git diff --check`. For Objective-C/Theos changes, also run `make clean package FINALPACKAGE=1` in an environment with Theos and the matching iOS SDK installed. A successful compile is not proof of compatibility with TikTok's private runtime hierarchy; follow the relevant device checklist in `docs/` on the exact supported app build.

Do not commit generated packages, local diagnostic captures, account credentials, or personal media. Keep changes scoped to the verified app/build guard unless compatibility has been separately investigated and tested.
