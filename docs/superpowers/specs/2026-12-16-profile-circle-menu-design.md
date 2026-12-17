# FireTok Profile Circle Menu Design

**Status:** Approved direction; keep the existing circular Profile control as the sole FireTok entry and remove all alternate routes.

## Intent

Keep the existing circular FireTok control on the Profile screen as the only FireTok entry. Remove the Profile-menu long-press and bottom-tab FireTok button. Do not add a FireTok row to TikTok's native “Settings and privacy” list.

## Goals

- Retain the existing 40-by-40 circular FireTok Profile button and its tap action.
- Open the existing FireTok settings screen from that button using its standalone navigation controller and page-sheet presentation.
- Make the Profile circle the sole FireTok entry point; remove alternate gesture, tab-button, notification and native-Settings routing.
- Keep the FireTok settings screen as a grouped UIKit list with standard switches, section headers, list cells, adaptive system colors and accessible text sizing.
- Preserve existing feature labels, preference keys, local media behavior, diagnostics, and settings actions.
- Preserve TikTok's native tab controls and the Liquid Glass backdrop. The separate white-edge design governs tab-bar lighting.

## Pre-change behavior

Before the revision, `PTInstallProfileQuickControls` created a 40-by-40 round-corner `UIButton` identified as `TikTokTweakProfileQuickControlsButton` and attached it to the Profile wallpaper host. Its tap invoked `PTManager -openSettings`. The same opener also recognized TikTok's Settings page and could push FireTok into that navigation stack. A separate long-press was attached to a detected top-right Profile control. `PTLiquidGlassTabBar.h` added a separate FireTok tab button on eligible public tab bars and sent a notification that invoked the same opener.

Before the revision, `PTProfileBackgroundSettingsController` was already a grouped table controller. It used system grouped backgrounds and labels, but applied FireTok-colored switches, slider tints and selected-cell backgrounds. The revision keeps the grouped controller and its current actions while making the controls and interaction treatment use standard UIKit defaults.

## Approaches considered

1. **Keep the existing Profile circle as the only entry — selected.** The button and its tap route already exist. Retaining them avoids new private TikTok hooks, preserves the requested visual affordance, and requires only removing alternate routes and the Settings-page branch.
2. **Add a native Settings row — rejected by the user's latest instruction.** It is no longer part of scope and would require reverse-engineering private list behavior.
3. **Use a long-press or bottom-tab shortcut — rejected.** Both are explicitly removed so the Profile circle remains the sole entry.

## Constraints and behavior

- Keep the exact guard `com.zhiliaoapp.musically`, version `47.6.0`, build `476038`; unknown builds remain untouched.
- Keep the circle's existing Profile placement and appearance; do not add or move a FireTok tab item.
- A tap from the eligible Profile controller opens the existing FireTok settings page; other pages do not trigger it.
- Do not install gestures on TikTok's native Profile menu control.
- Preserve the current local settings and feature behavior. Do not rename preference keys or add network behavior.
- Use UIKit's system grouped-table, switch, label and selection behavior. Retain a restrained FireTok accent only for branding, not as a replacement for system control states.
- Preserve the tab-bar frosted surface, native controls, Reduce Transparency restoration and the independently specified white edge flow.

## Acceptance and validation

On the exact TikTok build, verify the circular button remains in its current Profile location, is accessible, and opens the FireTok settings screen. Confirm the long-press does not open FireTok, no extra FireTok tab item appears, and no FireTok row appears in TikTok Settings. Verify the FireTok list adapts to light/dark appearance and larger text while switches, sliders, picking/removal actions, diagnostics and preference export still work. Confirm the native tab controls and glass capsule are unchanged except for the separately specified white-edge decoration.
