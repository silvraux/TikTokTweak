# Profile and Inbox Wallpaper Rendering Design

**Status:** Implemented in source; exact-device visual and performance validation remain outstanding and unverified.

## Intent

Make the custom Profile and Inbox wallpapers cover each screen’s full TikTok content area and render smoothly, without obscuring native content, receiving touches, or creating layout overlap. Establish the runtime cause of the reported flicker and lag on the exact supported build instead of treating static code clues as a confirmed diagnosis.

## Goals

- Use one stable, noninteractive screen-level `UIImageView` backplate per eligible Profile or Inbox controller, behind TikTok’s own content.
- Fill the controller’s content view with aspect-fill cropping. The wallpaper follows the screen/controller, not individual scrolling rows or reusable cells. System status/home-indicator UI remains native.
- Load/downsample images off the main thread and cache by file identity and display pixel size; only publish a result on main if the path, host and request generation are still current.
- Bind attach, activation, bounds changes, deactivation and restoration to controller lifecycle. Avoid repeating full hierarchy work on every layout pass, per-cell recursive surface scans, and app-wide controller-tree walks for opacity changes.
- Make only the smallest set of confirmed opaque background surfaces transparent, save their original appearance and restore it when wallpaper is disabled, missing, replaced, or the page is inactive.
- Keep native controls, labels, gestures, scrolling and accessibility in front and fully interactive.

## Current evidence and limits

`Tweak.xm` currently applies Inbox wallpaper in `viewDidLoad`, `viewDidAppear:` and `viewDidLayoutSubviews`; `PTPrepareInboxHost` recursively clears descendant surfaces, and table/collection cell `layoutSubviews` hooks repeat recursive work for reused cells. The Profile layout hook calls `PTApplyProfileWallpaper`, which recursively clears surfaces on each layout. Both apply functions use `imageWithContentsOfFile:` when the wallpaper image/path is not already loaded; `PTRefreshInboxWallpaperViews` walks active windows and controller trees after setting changes. These are plausible sources of main-thread hitches and transient layering changes, not a measured root cause. The project has no exact-device performance trace or validated full-screen Profile/Inbox host mapping.

Before finalizing any root-cause claim, reproduce on TikTok `com.zhiliaoapp.musically` 47.6.0 build `476038` and capture a controlled before/after profile of main-thread work, frame hitches and image dimensions. If the symptom cannot be reproduced or runtime tools are unavailable, report that limitation rather than claim the hypothesis is proven. Use exact-build hierarchy evidence to choose host and surface views; class names or source inspection alone do not establish a private view’s visual role.

**Current device-access status:** exact-build testing remains unavailable. The user later explicitly authorized a code-side fix without waiting for device evidence. Accordingly, the implementation uses each screen controller's own `view` as its stable host rather than guessing a private ancestor, but this source choice does not prove the root maps to the requested visible screen area on device. Runtime profiling and acceptance remain blocked until exact-build access or equivalent evidence is available; do not claim the root cause or on-device behavior is verified.

## Implementation notes

`Tweak.xm` now attaches one full-bounds, noninteractive aspect-fill `UIImageView` to the loaded Profile or Inbox controller root. The Profile circle and header-layout code use a separate `PTProfileHeaderHostView`, preserving the native `headerTopContainerView` selector and `TTKProfileHeaderTopContainerView` fallback. ImageIO thumbnail creation runs on a serial background queue; a bounded cache is keyed by local file identity and requested pixel dimensions, and main-thread publication is guarded against stale generation, path, host, or visibility. Settings refreshes invalidate request deduplication before reapplying controllers, causing file identity to be recalculated for same-path replacements while unchanged thumbnails remain cache hits. Controller disappearance and app resignation invalidate work and restore saved native appearance. Opacity refreshes target weakly registered controllers rather than walking all active window controller trees.

The surface-transparency implementation preserves and restores original colors, table-cell background configurations, and visual effects. In the absence of hierarchy evidence, it retains recursive processing of eligible descendants, but only when first preparing or restoring a host—not on every layout pass. The exact surfaces needed for visibility, and their visual side effects, remain a device-validation item rather than a verified design assumption.

## Approaches considered

1. **Stable screen-level `UIImageView`, lifecycle-bound and cached — selected.** This meets full-screen coverage while retaining standard UIKit compositing, cropping, resizing and accessibility behavior. Off-main ImageIO downsampling, a bounded cache and diff-based layout updates target likely main-thread costs. Keep the view attached only to a verified controller content root and keep it behind native content.
2. **Keep current header/ancestor hosts and optimize their repeat work.** This may reduce hitches but does not meet the requested full-screen Profile wallpaper and leaves the existing broad surface strategy in place.
3. **Replace the image view with a custom `CALayer.contents` renderer.** This adds layer-management and lifecycle complexity without evidence that `UIImageView` compositing is the bottleneck; it is not the default solution.

## Constraints and behavior

- Preserve the exact app/version/build guard and iOS 15+ support floor.
- Keep local-only image storage and no network activity.
- Retain current enable/opacity/remove preferences and native-background fallback when a path is missing or decoding fails.
- Avoid a wallpaper view at the application-window level; its host must be the verified Profile or Inbox content root so it cannot leak onto other screens.
- The main thread owns all UIKit view changes. Decoding/downsampling and cache preparation may run off-main.
- Any hook must have the observed selector signature, be scoped to the exact target controller/build, and preserve the original implementation.

## Acceptance and validation

On the exact target device, verify full controller-area coverage in both screens; aspect-fill crop at portrait and rotated sizes; no overlap with controls, text, navigation or tab-bar interaction; smooth scroll/reuse; no flash during first display, image replacement/removal, tab switching, foreground/background and rotation; correct opacity updates; and restoration of TikTok’s saved surfaces when disabled or unavailable. Compare before/after main-thread and frame-hitch evidence under the same scenario. Host-side contract tests and the Theos build complement, but do not replace, device validation.
