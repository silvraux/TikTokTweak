# TikTokTweak — local Inbox and profile wallpapers

This arm64 Theos tweak targets TikTok iOS 47.6.0, build 476038. It keeps `%ctor`, uses guarded runtime `method_setImplementation` wrappers, and contains no Logos `%hook` blocks.

## Inbox wallpaper

Inbox wallpaper is managed from the TikTokTweak settings menu; no floating shortcut icon is added to the Inbox screen. The wallpaper layer is attached to the nearest full-width, viewport-height ancestor of `TTKInboxWidgetViewController`, rather than the short list widget itself. This is intended to include the top Inbox header and suggestions area and reduce the severe crop caused by fitting the image into only the lower list. Inbox surfaces are made transparent, with transparency re-applied after Inbox layouts so reused or newly created rows do not turn opaque over the wallpaper. The default opacity is 48%, adjustable from 12% to 80% in TikTokTweak settings. Removing the image restores the saved surface colors.

The Settings and privacy screen has a native-looking FireTok settings row placed in the verified visual gap immediately below the Activity section and above the Account section, with a flame icon and independent Inbox controls. Select one still image from Photos. The tweak stores a JPEG in TikTok's local Documents directory and does not request broad Photos-library access.

## Profile banner wallpaper

Profile banner wallpaper is managed from the TikTokTweak settings menu; no floating shortcut icon is added to the profile view. A separate `TTKProfileHomeViewController` hook targets the verified `TTKProfileHeaderTopContainerView` returned by `headerTopContainerView`; it does not fall back to tinting the entire profile page. The settings menu provides choose/replace, opacity, and remove actions. The selected image is stored independently from the Inbox wallpaper.

Both wallpaper features are device-local display customizations. Images are not uploaded or synced to TikTok, do not change what other users see, and do not affect individual DM/chat wallpapers. The profile feature applies only to the signed-in user's own profile; it does not hook other people's profile pages.

## FireTok menu and welcome banner

The injected settings row is named **FireTok** and opens **FireTok settings**. Its subtitle is **FYP layout, wallpapers, and effects**. On tables that expose TikTok's native **Account** section, a data-source/delegate proxy inserts FireTok as a real one-row synthetic section immediately before Account, translating the original section and index paths so native rows, selection, headers, and callbacks remain intact. This replaces the earlier coordinate overlay that could leave the row under Visibility. If no compatible table is available, the legacy overlay is retained only as a fallback. The FireTok screen uses a restrained ember header, warm accent color, dark grouped cards, and native-style controls. On first activation, a local in-app banner says **Welcome to firetok** and then dismisses automatically; it is not a system notification and is not uploaded or synced.

## Profile-background option

The same settings screen retains a switch for TikTok's local `ABTestCodeGen -profileBgInAllowList` and `-profileEnableBg` UI gates. The switch is off by default. Wrappers are installed only for bundle `com.zhiliaoapp.musically`, version `47.6.0`, build `476038`, and methods with the expected return types and Objective-C signatures. TikTok's server still controls account eligibility and whether a save is accepted. The tweak does not implement a local-video profile-background uploader.

## Limitations and testing

The expanded Inbox host and profile banner behavior need on-device validation in ESign on the exact TikTok build. TikTok's internal view hierarchy can vary, so a successful CI build alone cannot guarantee every Inbox section or every banner surface is transparent on-device. Verify photo selection, header/suggestions coverage, opacity, removal, and switching between tabs. Confirm the banner image remains local and appears only on the signed-in user's own profile.

A successful CI build is not an on-device test. Confirm profile-background UI-gate behavior separately; its device and server acceptance remain unverified.

## FYP safety rollback and glass capsule

The coordinate/text-based FYP rearrangement from `103da99` has been removed. `PTApplyFYPLayout` intentionally does nothing until an on-device hierarchy identifies the actual root, video, action-stack, and creator/caption containers for this build. This patch does **not** implement or claim a verified left action rail or right caption block. It leaves native FYP views, constraints, transforms, targets/actions, and accessibility unchanged. Fully quit and relaunch TikTok after replacing the injected dylib: the previous binary did not record original parents or constraints, so its live mutations cannot be safely repaired in place. Do not inject the old and new binaries together.

The bottom capsule is a public-API ultra-thin blur/material approximation of Liquid Glass, not Apple's native Liquid Glass implementation. On TikTok 47.6.0/build 476038, it attaches only to a verified five-control native host: either a public `UITabBar` or TikTok's exact `TTKTabBar` under `TTKTabBarController_hmd_subfix_`. It does not move, resize, replace, or intercept any native tab control. A single non-interactive, accessibility-hidden backdrop provides the rounded capsule and subtle edge. Its height excludes the bottom safe area. Layout is reapplied after the verified custom host's guarded `layoutSubviews` method, including size changes. Unknown/custom containers remain native rather than being guessed from screen coordinates.

Reduce Transparency restores native tab-bar styling instead of forcing an opaque glass substitute. Test this fallback as well as both light and dark modes. Native foreground colors are preserved; actual contrast and blur against TikTok's backing surfaces still require device inspection. If TikTok uses an opaque private background outside public tab-bar appearance control, capture its hierarchy instead of hiding arbitrary subviews.

### Capture the missing hierarchy

Open **Settings and privacy → FireTok → FireTok settings → Local layout diagnostics → Capture hierarchy in 10 seconds**. Dismiss the notice, return to the FYP, and keep TikTok foregrounded. After the one-shot capture, choose **Export saved diagnostics**, then use **Save to Files** in the standard iOS share sheet. You do not need to copy the long viewer text. Nothing is uploaded or synced automatically. See [the diagnostic guide](docs/LOCAL_LAYOUT_DIAGNOSTICS.md) for scope and limitations.

The left-rail implementation must wait for that evidence. A successful hosted build only verifies compilation/packaging. No exact-device acceptance test or after screenshot has been produced here. Use [the device checklist](docs/FYP_GLASS_DEVICE_TESTS.md) before treating the capsule or native FYP restoration as validated.

## Profile music

Profile music adds a 🎵 music button to the right side of the bio on your own TikTok profile. Tapping it opens a picker where you can:

- **Choose from music library** — attempts to open TikTok's native sound picker if discoverable at runtime; falls back to a manual TikTok sound ID entry field
- **Upload sound file** — pick any audio file from Files (UIDocumentPicker with `kUTTypeAudio`); the file is copied to TikTok's local Documents directory (`pt_profile_music.m4a`) and not uploaded or synced
- **Remove Profile Music** — clears the saved choice

Your selection is stored locally in `NSUserDefaults` (`pt_profile_music`) and remains device-local — nothing is uploaded to TikTok's servers. The music button only appears on the signed-in user's own profile, never on other users' profiles.

## Limitations

Maps, region spoofing, local banner mockups, and unrelated utility features remain absent.
