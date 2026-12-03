# TikTokTweak — native profile-background option

This arm64 Theos tweak targets TikTok iOS 47.6.0, build 476038. It keeps `%ctor`, uses guarded `method_setImplementation` wrappers, and has no Logos `%hook` blocks.

## What it does

The Settings and privacy screen gets one Profile background entry. Its UIKit screen has one switch for TikTok's local `ABTestCodeGen -profileBgInAllowList` and `-profileEnableBg` UI gates. The switch is off by default. The wrappers are installed only for bundle `com.zhiliaoapp.musically`, version `47.6.0`, build `476038`, and methods with the expected return types and two-argument Objective-C signatures; argument-offset formatting no longer causes the signature check to fail. The screen reports whether both wrappers installed. When the switch is off, calls return TikTok's original values.

After enabling it, go to TikTok Profile → Edit profile and look for TikTok's own profile-background option. The tweak does not dispatch an unverified internal route, add an upload endpoint, or fabricate server responses. TikTok's server remains authoritative.

## What has not been verified

This is a local UI-gate change, not a server-side feature. The user reports that the background option did not appear on an account that did not already have it. That demonstrates the previous build did not produce the desired result; it does not establish whether the local hooks installed, because the previous signature check compared the entire encoding string exactly. This revision fixes that check and exposes installation status, but its device behavior has not yet been tested. TikTok's acceptance of a save and cross-account visibility remain unverified. GIF support is also unverified; do not assume it works.

The Profile background entry is attached by the tweak to the detected Settings and privacy page. It is not inserted into TikTok's private settings data source. Maps, FYP overlays, local banner mockups, and unrelated utility features are absent from this version.

## Build and test

GitHub Actions builds the dylib/package only. A successful CI run is not an on-device or server-visibility test. ESign injection/signing, opening the editor, saving through TikTok, and checking visibility from another account must be tested separately on the exact TikTok build.
