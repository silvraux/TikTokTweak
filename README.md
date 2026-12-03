# TikTokTweak — Parallel IPA settings prototype

This Theos tweak targets TikTok iOS **47.6** as supplied by the user. It keeps `%ctor` and uses a guarded `method_setImplementation` wrapper for `UIViewController`’s `viewDidAppear:` lifecycle callback; it contains no Logos `%hook` blocks.

## Current behavior

The map/OpenStreetMap feature has been removed from the source and build links. The previous floating gear, FYP map button, local banner/GIF, badge, inbox-count, story-ring, and inbox-image overlays have also been removed. The settings screen now uses UIKit's native inset-grouped table rows, system search, standard navigation, and disclosure indicators. It pushes onto the existing navigation stack when one is available. The **Parallel IPA** entry is styled as a standard settings row, but is still attached by the tweak; it is not inserted into TikTok's private settings data source or rendered by TikTok's own settings controller. Its exact placement and navigation appearance need on-device confirmation with TikTok 47.6.

The UIKit settings list includes local utilities such as image selection and preview, settings import/export, brightness control, diagnostics, and username suggestions. Several former mock features are now status messages rather than pretend server-side controls. The inbox image is stored locally and previewed in the tweak; it is not injected into TikTok’s inbox.

## Profile background status

The supplied TikTok 47.6.0 (build 476038) IPA was inspected statically. Its `TIKTOKProfileEditMainViewController` uses TikTok’s `profileBackgroundCoordinator`, constructs a native edit request, calls `startEditFlowFrom:request:completion:`, and handles the result with `p_applyProfileBackgroundEditResult:`. The binary also contains TikTok’s profile-background service and save-result telemetry. The menu now has an opt-in, local UI-gate toggle for the exact `ABTestCodeGen -profileBgInAllowList` and `-profileEnableBg` accessors found in that build. It is guarded to bundle `com.zhiliaoapp.musically`, version `47.6.0`, build `476038`, and checks each method's exact Objective-C type encoding before swizzling. The override is off by default; while off, each wrapper returns TikTok's original value. Enabling it may expose native UI, but does not authorize the account or alter TikTok's server-side eligibility/configuration.

The native selection route uses the internal `aweme://` scheme, which the app’s `Info.plist` does not register for external URL dispatch. The framework contains `GBLRouterImpl` route-opening methods, but static inspection has not established a safe, initialized app-owned router instance or the exact UID/context contract for this route. The menu therefore does not dispatch the route. If TikTok exposes the option after enabling the local gate, navigate through TikTok's own Profile → Edit profile flow and select its background editor. This route is not runtime-verified.

The inspected native editor components cover image/video editing; GIF acceptance is not established. No native save was performed, and on-device behavior or visibility from another account/device has not been verified. A successful edit would depend on TikTok's own editor and server acceptance. The menu and diagnostics state these limitations rather than showing a local banner mock.

## Build and sideloading

The GitHub Actions workflow builds/packages a Theos tweak and extracts the dylib artifact. It does not inject or re-sign TikTok’s IPA, install the app, or test runtime UI. ESign injection/signing and on-device testing are separate steps. A successful CI build proves compilation/package creation only.

The package metadata and injection filter remain in `control` and `TikTokTweak.plist`; the filter targets `com.zhiliaoapp.musically`. Verify the bundle identifier and the chosen ESign loader’s runtime expectations against the exact app build before sideloading.

## References

- [TikProfileBanner Android project](https://github.com/vanquzie/TikProfileBanner) describes enabling TikTok’s existing “Add background” editor on Android.
- [VibeTok public GitHub repository](https://github.com/6gr8/VibeTok) contains only a README and version metadata, not the banner implementation source.
- [VibeTok 1.77 announcement](https://www.reddit.com/r/jailbreak/comments/1x40prl/vibetok_v177_tiktok_tweak/) advertises profile-banner uploads; the announcement alone does not verify behavior on TikTok 47.6.
- [ASJTok README](https://github.com/asjrx/ASJTok) describes a menu entry inside TikTok’s own Settings; it documents the UX claim but does not provide tweak source code in that repository.
