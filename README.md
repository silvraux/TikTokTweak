# TikTokTweak — local Inbox and profile wallpapers

This arm64 Theos tweak targets TikTok iOS 47.6.0, build 476038. It keeps `%ctor`, uses guarded runtime `method_setImplementation` wrappers, and contains no Logos `%hook` blocks.

## Inbox wallpaper

The Inbox screen has a photo button for choosing or removing a wallpaper without opening Settings. The wallpaper layer is attached to the nearest full-width, viewport-height ancestor of `TTKInboxWidgetViewController`, rather than the short list widget itself. This is intended to include the top Inbox header and suggestions area and reduce the severe crop caused by fitting the image into only the lower list. Inbox surfaces are made transparent, with transparency re-applied after Inbox layouts so reused or newly created rows do not turn opaque over the wallpaper. The default opacity is 48%, adjustable from 12% to 80% in TikTokTweak settings. Removing the image restores the saved surface colors.

The Settings and privacy screen has a TikTokTweak settings entry with independent Inbox controls. Select one still image from Photos. The tweak stores a JPEG in TikTok's local Documents directory and does not request broad Photos-library access.

## Profile banner wallpaper

A photo button appears as a frontmost overlay on the user's own profile view, positioned relative to the verified profile banner area so it remains visible above clipped or stacked banner subviews. It offers choose/replace and remove actions. A separate `TTKProfileHomeViewController` hook targets the verified `TTKProfileHeaderTopContainerView` returned by `headerTopContainerView`; it does not fall back to tinting the entire profile page. A separate opacity slider and remove action are also available in TikTokTweak settings. The selected image is stored independently from the Inbox wallpaper.

Both wallpaper features are device-local display customizations. Images are not uploaded or synced to TikTok, do not change what other users see, and do not affect individual DM/chat wallpapers. The profile feature applies only to the signed-in user's own profile; it does not hook other people's profile pages.

## Profile-background option

The same settings screen retains a switch for TikTok's local `ABTestCodeGen -profileBgInAllowList` and `-profileEnableBg` UI gates. The switch is off by default. Wrappers are installed only for bundle `com.zhiliaoapp.musically`, version `47.6.0`, build `476038`, and methods with the expected return types and Objective-C signatures. TikTok's server still controls account eligibility and whether a save is accepted. The tweak does not implement a local-video profile-background uploader.

## Limitations and testing

The expanded Inbox host and profile banner behavior need on-device validation in ESign on the exact TikTok build. TikTok's internal view hierarchy can vary, so a successful CI build alone cannot guarantee every Inbox section or every banner surface is transparent on-device. Verify photo selection, header/suggestions coverage, opacity, removal, and switching between tabs. Confirm the banner image remains local and appears only on the signed-in user's own profile.

A successful CI build is not an on-device test. Confirm profile-background UI-gate behavior separately; its device and server acceptance remain unverified.

Maps, FYP overlays, region spoofing, local banner mockups, and unrelated utility features are absent.
