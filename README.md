# TikTokTweak: local Inbox and profile wallpapers

TikTokTweak is an arm64 Theos tweak for TikTok iOS 47.6.0, build 476038. It keeps `%ctor` and uses guarded runtime `method_setImplementation` wrappers. The project does not use Logos `%hook` blocks.

## Inbox wallpaper

Manage the Inbox wallpaper from FireTok settings, opened with the circular Profile button on your own account. TikTokTweak does not add a floating shortcut icon to the Inbox screen.

The wallpaper is a stable, noninteractive, aspect-fill backplate attached to `TTKInboxWidgetViewController.view` and sized to that controller root's full bounds. It is never attached to the application window. ImageIO creates a display-sized thumbnail off the main thread; a bounded cache reuses it by file identity and pixel size, and stale requests are discarded. Settings refreshes recheck file identity, including when a file at the same path has been replaced. Inbox surfaces are prepared once per activation; cells created later are prepared on their first layout instead of recursively reprocessing the whole tree on every layout pass.

The default opacity is 48 percent. TikTokTweak settings lets you choose a value from 12 to 80 percent. Removing the image restores the saved surface colors.

Open FireTok from the circular Profile button to choose an Inbox image and adjust its controls. No FireTok row is added to TikTok's Settings and privacy screen. Choose one still image from Photos. TikTokTweak stores a JPEG in TikTok's local Documents directory and does not request broad Photos library access.

## Profile wallpaper

Manage the Profile wallpaper from FireTok settings, opened with the circular Profile button. This reuses the existing Profile circle rather than adding a second floating shortcut.

A separate `TTKProfileHomeViewController` hook attaches the same stable backplate to `TTKProfileHomeViewController.view`, sized to the full controller root bounds rather than the header container. Header-specific features, including the FireTok circle and header layout, continue to use the native header-container lookup. Image decoding/downsampling, cache identity, stale-result rejection, refresh-time file-identity checks, and lifecycle restoration follow the Inbox path. The settings menu includes actions to choose, replace, adjust opacity, and remove the image. The profile image is stored separately from the Inbox wallpaper.

Both wallpaper features are local display customizations. Images are not uploaded or synced to TikTok. They do not change what other users see and do not affect individual DM or chat wallpapers. The Profile wallpaper appears only on the signed-in user's own profile and does not hook other people's profile pages.

## FireTok menu and welcome banner

Tap the circular Profile button labelled FireTok to open FireTok settings. This Profile-circle control is the only FireTok entry: there is no native Settings and privacy row, long-press route, or bottom-tab shortcut.

The screen uses a UIKit inset-grouped settings list with standard switches, section headers, a restrained ember accent, and system light and dark colors. The first time it is opened, a local in-app banner says **Welcome to firetok** and dismisses itself. It is not a system notification and is not uploaded or synced.

## Profile background option

The same settings screen includes a switch for TikTok's local `ABTestCodeGen -profileBgInAllowList` and `-profileEnableBg` UI gates. The switch is off by default.

TikTokTweak installs the wrappers only for bundle `com.zhiliaoapp.musically`, version `47.6.0`, build `476038`, and methods with the expected return types and Objective C signatures. TikTok's server still controls account eligibility and whether a save is accepted.

## Profile Video Banner

FireTok settings → **Profile Video Banner** lets you pick a local video (Photos or Files) or paste a direct MP4/MOV URL, and set it as a looping, muted banner in your profile header. Limits: MP4/MOV, ≤25 MB, ≤30 s. **No TikTok feed post is created.**

Two delivery modes:

1. **TikTok's own servers (preferred, on by default — "Use TikTok Servers for Banner").** FireTok forces TikTok's native profile-background gates (`ABTestCodeGen -profileBgInAllowList` / `-profileEnableBg`) on, trims your clip to TikTok's ≤6-second silent looping format (H.264 MP4, saved into Photos), and opens TikTok's own Edit-profile → Background editor. When you save there, **TikTok's servers store and serve the banner, so everyone on TikTok — including stock-TikTok users — can see it**, with no feed post. TikTok still controls whether your account is eligible and whether a save is accepted; if TikTok rejects it, nobody sees it via this path. The exact native editor class on 47.6.0/476038 is not confirmed yet, so the opener is best-effort discovery: if it can't be found, the prepared ≤6 s clip is in Photos for you to pick manually in Edit profile → Background.
2. **FireTok fallback server.** If the TikTok-native path is off, unavailable, or rejected, the tweak uploads to our own stdlib backend in `server/` (`PUT /v1/banners/<username>`, token-protected via `BANNER_TOKENS`), and anyone running the tweak who views your profile fetches and caches it, playing it muted with aspect-fill inside the verified profile header host. Reduce Motion shows the poster frame instead; playback pauses offscreen and on background. This fallback is tweak-users-only.

Setup (fallback): run `BANNER_TOKENS='{"your_username":"your-secret"}' python3 server/server.py`, then in FireTok settings open **Banner Server & Token** and enter the server URL + token. Full plan: `docs/superpowers/plans/2026-12-19-profile-video-banner.md`. Device runtime is unverified: test on TikTok 47.6.0 (476038) with one account setting a TikTok-native banner and a second, stock-TikTok account confirming everyone-visible playback; also confirm the fallback on a second tweak user.

## Limitations and testing

The Profile and Inbox code now uses controller-root backplates, asynchronous ImageIO downsampling, caching, generation-checked publication, and lifecycle restoration. This is a source-code change selected to remove synchronous full-image decoding, heuristic ancestor switching, and repeated wallpaper tree work. No hierarchy capture or controlled frame-performance trace from TikTok 47.6.0 build 476038 is available, so the original glitch's root cause and the screens' actual visual coverage/performance remain **unverified on device**. A successful host test suite or CI build does not prove runtime behavior.

On the exact supported build, test photo selection, Profile and Inbox controller-root coverage, opacity, removal, scroll/cell reuse, switching between tabs, and background/foreground restoration. Confirm the images stay local and Profile appears only on the signed-in user's own profile.

A successful CI build is not an on device test. Check the profile background UI gate separately. Its device behavior and server acceptance remain unverified.

## FYP safety rollback and glass capsule

The FYP layout uses the verified interaction root, video, action stack, and creator or caption containers for this build. The same layout pass also runs when TikTok displays a user's videos from their profile, so the action buttons use the same left rail in both places.

The action controls move as one native group to the left side, with a noninteractive, accessibility-hidden ultra-thin material glass plate behind them. The creator block stays on the right. Positioning is applied in verified feed-root coordinates rather than transformed view frames, to avoid cumulative/downward drift across layout passes. Native buttons, targets, and actions remain owned by TikTok. The subtitle box is hidden and made noninteractive when the layout is active.

Fully quit and relaunch TikTok after replacing the injected dylib. The previous binary did not record original parents or constraints, so its live mutations cannot be repaired safely in place. Do not inject the old and new binaries together.

The bottom capsule uses a public API ultra-thin blur and material approximation of Liquid Glass; it is not Apple's native Liquid Glass implementation. A faint white contour and one white flowing light highlight segment run around the capsule edge. There are no RGB, blue, or Create-tab decorative lights. The effect is noninteractive, pauses when the app is inactive, and leaves only the static contour when Reduce Motion is enabled.

On TikTok 47.6.0, build 476038, the capsule attaches only to a verified five control native host. The host is either a public `UITabBar` or TikTok's exact `TTKTabBar` under `TTKTabBarController_hmd_subfix_`. The tweak does not move, resize, replace, or intercept any native tab control.

A single non interactive, accessibility hidden backdrop provides the rounded capsule and its subtle edge. The capsule height excludes the bottom safe area. Layout is reapplied after the verified custom host's guarded `layoutSubviews` method, including size changes. Unknown or custom containers remain native instead of being guessed from screen coordinates.

Reduce Transparency restores the native tab bar styling instead of forcing an opaque glass substitute. Test this fallback in both light and dark modes. Native foreground colors are preserved, but the actual contrast and blur against TikTok's backing surfaces still require device inspection.

If TikTok uses an opaque private background outside public tab bar appearance control, capture its hierarchy instead of hiding arbitrary subviews.

### Capture the missing hierarchy

Tap the circular Profile button, open **Local Layout Diagnostics**, then choose **Capture hierarchy in 10 seconds**. Dismiss the notice, return to the FYP, and keep TikTok in the foreground.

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
