# TikTokTweak wallpaper audit

## Scope

Audited commit `295ef88` on `main`, targeting TikTok iOS `47.6.0` build `476038`, arm64 Theos packaging for ESign.

## Verified in this environment

- The repository is clean at the requested starting commit before the local patch.
- GitHub Actions workflow `Build TikTokTweak` completed successfully for `295ef88` (run `47241764348`). This verifies compilation and Debian package extraction in the hosted macOS workflow only; it does not verify TikTok's runtime view hierarchy.
- `git diff --check` passes after the local stabilization patch.
- Wallpaper files use TikTok's local Documents directory and the code does not add upload/sync behavior.
- The implementation retains `%ctor`, guarded `method_setImplementation` wrappers, and the active-notification refresh path. No Logos `%hook`, MapKit, FYP/Maps overlay, region spoofing, or video-banner code was added.
- Profile music uses guarded runtime `method_setImplementation` wrappers and stores selections locally in `NSUserDefaults` plus a cached audio file in Documents. No upload/sync behavior is implemented.

## Local stabilization patch

1. Inbox host discovery now skips `UIScrollView` ancestors. This avoids attaching the wallpaper to a scrolling container, which could make the wallpaper move with reused Inbox rows instead of remaining behind the screen-level content.
2. Profile wallpaper application now hides its wallpaper and button and restores previously cleared surfaces when the profile controller is offscreen. The active path explicitly unhides the button again, preventing stale hidden state after returning to the profile.
3. The existing `PTSetScrollSurfaces` logic already preserves `UIControl` instances, so native controls are not intentionally made transparent by that pass.

## Important findings not verifiable without the exact device

- The Inbox host heuristic can still fall back to `TTKInboxWidgetViewController.view` if no qualifying ancestor exists. The actual 47.6.0 hierarchy must confirm that the selected host includes the header and suggestions area.
- The profile button is placed in the profile controller's root view using the discovered banner frame. The actual hierarchy must confirm that it is below the status bar and does not cover TikTok's native profile actions.
- The class name `TTKProfileHomeViewController` is used as the profile scope gate, but ownership of a profile must be confirmed on-device. The signed-in user's own profile and another user's profile should both be tested; no other-user wallpaper should be applied.
- Touch routing, cell reuse, tab switching, background/foreground transitions, image replacement, removal, clipping, and opacity require runtime testing.
- No before/after screenshots or screen recording were produced because no device or ESign-installed TikTok instance is available in this environment.

## Required exact-build device matrix

On the exact arm64 package installed through ESign on TikTok 47.6.0 build 476038:

1. Set an Inbox wallpaper. Verify the header, all visible rows, and suggestions show the wallpaper behind them. Scroll through reused rows, switch tabs, background/foreground the app, replace the image, and remove it. Confirm original backgrounds return after removal.
2. Confirm the Inbox photo button is visible, tappable, below the safe area, and clear of TikTok's header/search controls. Verify scrolling and row taps are unaffected.
3. Set a profile banner wallpaper from the signed-in user's profile. Verify the button is visible below the status bar, above clipped/stacked banner content, and clear of native profile actions. Verify the picker and remove actions operate on the profile image only.
4. Visit another user's profile and verify neither the wallpaper nor the profile button appears there.
5. Set profile music from your own profile. Verify the 🎵 button appears on the right side of the bio, tapping it opens the picker, and selecting a library sound ID or uploading a local audio file saves the choice. Verify the button updates to show the selected title. Remove music and verify the button reverts to "Music".
6. Visit another user's profile and verify neither the music button nor any music indicator appears there.
5. Repeat after app background/foreground and navigation away/back. Check for flicker, duplicate/stale layers, incorrect cropping, opacity errors, and blocked touch events.
6. Capture before/after screenshots or a short recording and record device model, iOS version, TikTok version/build, package version, and ESign installation details.

## Deferred low-risk features

Only after the matrix passes: a non-destructive wallpaper preview before saving; reposition/zoom controls stored locally per wallpaper; one-tap reset for image plus opacity; and separate enable/opacity settings. These are proposals only and are not included in the stabilization patch.
