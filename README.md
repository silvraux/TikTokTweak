# TikTokTweak — Parallel IPA settings prototype

This Theos tweak targets TikTok iOS **47.6** as supplied by the user. It keeps `%ctor` and uses a guarded `method_setImplementation` wrapper for `UIViewController`’s `viewDidAppear:` lifecycle callback; it contains no Logos `%hook` blocks.

## Current behavior

The map/OpenStreetMap feature has been removed from the source and build links. The previous floating gear, FYP map button, local banner/GIF, badge, inbox-count, story-ring, and inbox-image overlays have also been removed. The menu entry is attached to the detected **Settings and privacy** screen only; it is a custom button on that screen, not a native TikTok settings cell. Detection and placement still need on-device confirmation with TikTok 47.6.

The menu includes local utilities such as image selection and preview, theme preferences, settings import/export, brightness control, diagnostics, and username suggestions. Several former mock features are now status messages rather than pretend server-side controls. The inbox image is stored locally and previewed in the tweak; it is not injected into TikTok’s inbox.

## Profile background status

The supplied TikTok 47.6.0 (build 476038) IPA was inspected statically. Its `TIKTOKProfileEditMainViewController` uses TikTok’s `profileBackgroundCoordinator`, constructs a native edit request, calls `startEditFlowFrom:request:completion:`, and handles the result with `p_applyProfileBackgroundEditResult:`. The binary also contains TikTok’s profile-background service and save-result telemetry. A server-visible edit, if eligible, must go through this first-party editor/service path; this tweak does not invent an upload endpoint or spoof TikTok’s allow-list/configuration checks.

The native selection route uses the internal `aweme://` scheme, which the app’s `Info.plist` does not register for external URL dispatch. The framework contains `GBLRouterImpl` route-opening methods, but static inspection has not established a safe, initialized app-owned router instance or the exact UID/context contract for this route. The menu therefore reports the native flow as found but does not dispatch it yet. This avoids treating `UIApplication.openURL` or a newly allocated router as a verified integration.

The inspected native editor components cover image/video editing; GIF acceptance is not established. No native save was performed, and on-device behavior or visibility from another account/device has not been verified. The menu and diagnostics state these limitations rather than showing a local banner mock.

## Build and sideloading

The GitHub Actions workflow builds/packages a Theos tweak and extracts the dylib artifact. It does not inject or re-sign TikTok’s IPA, install the app, or test runtime UI. ESign injection/signing and on-device testing are separate steps. A successful CI build proves compilation/package creation only.

The package metadata and injection filter remain in `control` and `TikTokTweak.plist`; the filter targets `com.zhiliaoapp.musically`. Verify the bundle identifier and the chosen ESign loader’s runtime expectations against the exact app build before sideloading.

## References

- [TikProfileBanner Android project](https://github.com/vanquzie/TikProfileBanner) describes enabling TikTok’s existing “Add background” editor on Android.
- [VibeTok public GitHub repository](https://github.com/6gr8/VibeTok) contains only a README and version metadata, not the banner implementation source.
- [VibeTok 1.77 announcement](https://www.reddit.com/r/jailbreak/comments/1x40prl/vibetok_v177_tiktok_tweak/) advertises profile-banner uploads; the announcement alone does not verify behavior on TikTok 47.6.
- [ASJTok README](https://github.com/asjrx/ASJTok) describes a menu entry inside TikTok’s own Settings; it documents the UX claim but does not provide tweak source code in that repository.
