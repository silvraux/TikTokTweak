# TikTokTweak — local Inbox wallpaper and profile-background gate

This arm64 Theos tweak targets TikTok iOS 47.6.0, build 476038. It keeps `%ctor`, uses guarded runtime `method_setImplementation` wrappers, and contains no Logos `%hook` blocks.

## Inbox wallpaper

The Settings and privacy screen has a TikTokTweak settings entry. Choose **Inbox wallpaper** and pick one still image from Photos. The tweak copies the selected image into TikTok's local Documents directory and places it behind the main Inbox page hosted by `TTKInboxWidgetViewController`. A slider adjusts opacity. Removing the image restores the original scroll-view background colors.

This feature is local to the installed app on this device. It is not uploaded or synced to TikTok, does not alter individual DM/chat wallpapers, and does not change what other users see. The view hook is installed only for TikTok 47.6.0 build 476038 and only on the version-matched Inbox host class. The picker uses `PHPickerViewController` and requests images only; it does not request broad Photos-library access.

## Profile-background option

The same settings screen retains a switch for TikTok's local `ABTestCodeGen -profileBgInAllowList` and `-profileEnableBg` UI gates. The switch is off by default. Wrappers are installed only for bundle `com.zhiliaoapp.musically`, version `47.6.0`, build `476038`, and methods with the expected return types and two-argument Objective-C signatures. TikTok's server still controls account eligibility and whether a save is accepted. The tweak does not implement a local-video profile-background uploader.

## Limitations and testing

The Inbox wallpaper has not yet been tested on-device. The class dump identifies `TTKInboxWidgetViewController` as TikTok's Inbox host, but the actual rendered appearance, opacity, and compatibility with all Inbox subviews must be checked in ESign on the exact app build. Opaque Inbox cards may cover parts of the image; this feature does not modify message-cell content or guarantee every pixel appears beneath every component.

A successful CI build is not an on-device test. Verify the picker, Inbox display, opacity slider, removal, and reopening behavior on the target build. Confirm profile-background UI-gate behavior separately; its device and server acceptance remain unverified.

Maps, FYP overlays, region spoofing, local banner mockups, and unrelated utility features are absent.
