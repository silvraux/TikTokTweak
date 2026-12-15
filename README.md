# TikTokTweak: local Inbox and profile wallpapers

TikTokTweak is an arm64 Theos tweak for TikTok iOS 47.6.0, build 476038. It keeps `%ctor` and uses guarded runtime `method_setImplementation` wrappers. The project does not use Logos `%hook` blocks.

## Inbox wallpaper

Manage the Inbox wallpaper from the TikTokTweak settings menu. TikTokTweak does not add a floating shortcut icon to the Inbox screen.

The wallpaper attaches to the nearest full width, full height ancestor of `TTKInboxWidgetViewController`, not to the shorter list widget. This includes the top Inbox header and suggestions area and avoids the severe crop caused by fitting the image only into the lower list. Inbox surfaces become transparent, and the tweak reapplies that transparency after Inbox layouts so reused and newly created rows do not cover the wallpaper with opaque backgrounds.

The default opacity is 48 percent. TikTokTweak settings lets you choose a value from 12 to 80 percent. Removing the image restores the saved surface colors.

The Settings and privacy screen includes a native looking FireTok settings row in the verified visual gap below Activity and above Account. The row has a flame icon and separate Inbox controls. Choose one still image from Photos. TikTokTweak stores a JPEG in TikTok's local Documents directory and does not request broad Photos library access.

## Profile banner wallpaper

Manage the profile banner from the TikTokTweak settings menu. TikTokTweak does not add a floating shortcut icon to the profile view.

A separate `TTKProfileHomeViewController` hook targets the verified `TTKProfileHeaderTopContainerView` returned by `headerTopContainerView`. It does not tint the entire profile page. The settings menu includes actions to choose, replace, adjust opacity, and remove the image. The profile banner is stored separately from the Inbox wallpaper.

Both wallpaper features are local display customizations. Images are not uploaded or synced to TikTok. They do not change what other users see and do not affect individual DM or chat wallpapers. The profile banner appears only on the signed in user's own profile and does not hook other people's profile pages.

## FireTok menu and welcome banner

Open FireTok settings from the guarded profile menu long press or the FireTok tab button. The menu is not injected into TikTok's Settings and privacy table.

The screen uses a native grouped settings list with a FireTok header, a restrained ember accent, and the system light and dark colors. The first time it is opened, a local in app banner says **Welcome to firetok** and dismisses itself. It is not a system notification and is not uploaded or synced.

## Profile background option

The same settings screen includes a switch for TikTok's local `ABTestCodeGen -profileBgInAllowList` and `-profileEnableBg` UI gates. The switch is off by default.

TikTokTweak installs the wrappers only for bundle `com.zhiliaoapp.musically`, version `47.6.0`, build `476038`, and methods with the expected return types and Objective C signatures. TikTok's server still controls account eligibility and whether a save is accepted. The tweak does not include a local video profile background uploader.

## Limitations and testing

The expanded Inbox host and profile banner behavior still need on device validation in ESign on the exact TikTok build. TikTok's internal view hierarchy can vary, so a successful CI build does not prove that every Inbox section or banner surface is transparent on a device.

Test photo selection, header and suggestions coverage, opacity, removal, and switching between tabs. Confirm that the banner stays local and appears only on the signed in user's own profile.

A successful CI build is not an on device test. Check the profile background UI gate separately. Its device behavior and server acceptance remain unverified.

## FYP safety rollback and glass capsule

The FYP layout uses the verified interaction root, video, action stack, and creator or caption containers for this build. The same layout pass also runs when TikTok displays a user's videos from their profile, so the action buttons use the same left rail in both places.

The action controls move as one native group to the left side, with a noninteractive, accessibility-hidden ultra-thin material glass plate behind them. The creator block stays on the right. Positioning is applied in verified feed-root coordinates rather than transformed view frames, to avoid cumulative/downward drift across layout passes. Native buttons, targets, and actions remain owned by TikTok. The subtitle box is hidden and made noninteractive when the layout is active.

Fully quit and relaunch TikTok after replacing the injected dylib. The previous binary did not record original parents or constraints, so its live mutations cannot be repaired safely in place. Do not inject the old and new binaries together.

The bottom capsule uses a public API ultra thin blur and material approximation of Liquid Glass. It is not Apple's native Liquid Glass implementation. A light blue LED rim surrounds the capsule, with a chased highlight moving along it. A masked RGB light flows around the rim. A small blue LED rises above the Create tab. These are decorative, non interactive layers and are removed with the capsule.

On TikTok 47.6.0, build 476038, the capsule attaches only to a verified five control native host. The host is either a public `UITabBar` or TikTok's exact `TTKTabBar` under `TTKTabBarController_hmd_subfix_`. The tweak does not move, resize, replace, or intercept any native tab control.

A single non interactive, accessibility hidden backdrop provides the rounded capsule and its subtle edge. The capsule height excludes the bottom safe area. Layout is reapplied after the verified custom host's guarded `layoutSubviews` method, including size changes. Unknown or custom containers remain native instead of being guessed from screen coordinates.

Reduce Transparency restores the native tab bar styling instead of forcing an opaque glass substitute. Test this fallback in both light and dark modes. Native foreground colors are preserved, but the actual contrast and blur against TikTok's backing surfaces still require device inspection.

If TikTok uses an opaque private background outside public tab bar appearance control, capture its hierarchy instead of hiding arbitrary subviews.

### Capture the missing hierarchy

Open **Settings and privacy, then FireTok, then FireTok settings, then Local layout diagnostics, then Capture hierarchy in 10 seconds**. Dismiss the notice, return to the FYP, and keep TikTok in the foreground.

After the one shot capture, choose **Export saved diagnostics**, then choose **Save to Files** in the standard iOS share sheet. You do not need to copy the long viewer text. Nothing is uploaded or synced automatically. See [the diagnostic guide](docs/LOCAL_LAYOUT_DIAGNOSTICS.md) for scope and limitations.

The left rail and profile video layout still need exact device validation. A successful hosted build verifies compilation and packaging only. No exact device acceptance test or after screenshot has been produced here. Use [the device checklist](docs/FYP_GLASS_DEVICE_TESTS.md) before treating the capsule, profile layout, or native FYP restoration as validated.

## Profile music

Profile music adds a music button to the right of the bio on your own TikTok profile. Tapping it opens a picker with these options.

1. **Choose from music library.** TikTokTweak tries to open TikTok's native sound picker when it can find it at runtime. If that is not possible, it shows a field for entering a TikTok sound ID manually.
2. **Upload sound file.** Choose an audio file from Files by using `UIDocumentPicker` with `kUTTypeAudio`. The file is copied to TikTok's local Documents directory as `pt_profile_music.m4a`. It is not uploaded or synced.
3. **Remove Profile Music.** Clear the saved choice.

The selection is stored locally in `NSUserDefaults` under `pt_profile_music`. The music button appears only on the signed in user's own profile, never on another user's profile.

## Comment-panel wallpaper

The **Comments** section of FireTok settings lets you choose, adjust, or remove a local comment-panel wallpaper. The image is stored in TikTok's Documents directory and rendered behind a conservatively detected comment container; the module leaves child controls and comment content untouched. It is gated to TikTok 47.6.0 build 476038. TikTok's private class names may differ, so the feature requires exact-device validation and may remain inactive if no eligible panel is found. See the [feature notes](features/comment-wallpaper/README.md) and [device checklist](docs/COMMENT_WALLPAPER_TESTS.md).

## Local preferences export

The FireTok settings menu includes **Export Local Preferences** under About. It creates a shareable JSON file containing the current FYP and profile-background toggles, wallpaper opacity values, and welcome-banner preference. The export is user initiated and excludes image/audio files, diagnostics, account information, and credentials; it includes the comment-wallpaper opacity preference. Sharing is handled by the standard iOS share sheet; no automatic upload or import is performed.

## Limitations

Maps, region spoofing, local banner mockups, and unrelated utility features are not included.
