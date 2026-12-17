# FireTok Profile Circle Menu Implementation Plan

> **For agentic workers:** Use the approved Profile-circle design spec and implement task by task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Keep the existing circular Profile FireTok button as the only entry, remove alternate entry paths, and retain an accessible system-style FireTok settings list.

**Architecture:** Keep `PTInstallProfileQuickControls` and its existing `PTManager -openSettings` tap route. Restrict the opener to the target Profile controller and its standalone settings presentation. Remove the Settings-page push path, Profile-menu long-press route and bottom-tab FireTok button. Restyle the existing grouped settings controller with standard UIKit control appearance while preserving all actions and preferences.

**Tech Stack:** Objective-C++/UIKit runtime hooks in `Tweak.xm`, tab-bar support in `PTLiquidGlassTabBar.h`, Python `unittest` source-contract tests, Theos packaging and GitHub Actions CI.

**Spec:** [docs/superpowers/specs/2026-12-16-profile-circle-menu-design.md](../specs/2026-12-16-profile-circle-menu-design.md)

## Global Constraints

- Target guard remains `com.zhiliaoapp.musically`, version `47.6.0`, build `476038`; unknown builds remain untouched.
- Keep the existing circular Profile button and its current host placement as the sole FireTok entry.
- Do not add a native TikTok Settings row, bottom-tab button, or Profile-menu long-press route.
- Open the existing FireTok settings controller from the eligible Profile page as a standalone page sheet.
- Preserve labels, preference keys, feature actions, local-only storage, diagnostics and media behavior.
- Use standard UIKit list, switch, slider, selection and accessibility behavior; preserve a restrained brand accent only where it does not replace system states.
- Preserve TikTok's native tab controls and core Liquid Glass behavior. Apply the separate white-edge plan without reintroducing any removed FireTok tab button or decorative light.

## Review Focus

- Wrong app/build or non-Profile page leaves the UI untouched — `test_profile_circle_is_target_guarded_and_opens_only_from_profile`.
- Repeated refreshes do not duplicate the circle button — `test_profile_circle_button_is_installed_once`.
- The circle remains the sole route; no Settings-page push, long-press, tab button or notification route remains — `test_profile_circle_is_the_only_firetok_entry`.
- Dark/light appearance, larger text, VoiceOver and touch behavior survive the list restyle — `test_firetok_settings_use_system_controls_and_preserve_actions` and `test_firetok_settings_header_and_accessories_support_accessibility`.
- Native tab controls, Create action and glass restoration remain intact — `test_firetok_entry_cleanup_preserves_native_tabs_and_glass`.

---

### Task 1: Add failing Profile-circle and entry-route contracts

**Files:**
- Modify: `tests/test_project_contracts.py`
- Read: `Tweak.xm`
- Read: `PTLiquidGlassTabBar.h`

**Interfaces:** Tests pin the existing Profile-circle identifier/label, target guard, Profile-only tap route, and absence of Settings-row, long-press, tab-button and notification routes. They also pin the native tab controls and glass preservation.

- [x] **Step 1: Add failing contract tests** named `test_profile_circle_is_target_guarded_and_opens_only_from_profile`, `test_profile_circle_button_is_installed_once`, `test_profile_circle_is_the_only_firetok_entry`, and `test_firetok_entry_cleanup_preserves_native_tabs_and_glass`. Slice method/helper/observer regions before assertions so stale text elsewhere cannot satisfy them.
- [x] **Step 2: Run the contracts and verify RED.** The new contracts initially failed on the Settings branch, long-press and tab-button/notification routes as expected.

### Task 2: Keep the Profile circle as the sole entry route

**Files:**
- Modify: `Tweak.xm`
- Modify: `PTLiquidGlassTabBar.h`
- Test: `tests/test_project_contracts.py`

**Interfaces:** Keep `PTInstallProfileQuickControls`, `PTProfileQuickControlsKey`, `PTManager -openSettings`, the `TikTokTweakProfileQuickControlsButton` identifier, and its touch-up-inside action. Remove `PTFindProfileMenuControl`, `PTInstallProfileMenuLongPress`, `PTManager -profileMenuLongPressed:`, `PTProfileMenuLongPressKey`, `PTFireTokTabButton`, `PTTabBarGlassState.fireTokButton`, `PTRemoveFireTokTabButton`, `PTFireTokSlotIsFree`, and the `TikTokTweakFireTokTabTapped` notification producer/observer. Preserve every call site that installs the circular button; remove only long-press installation call sites. Coordinate edits to `PTLiquidGlassTabBar.h` with the separate white-edge plan, and do not revert its Create-LED/RGB removals.

- [x] **Step 1: Remove the native Settings branch from `PTManager -openSettings`.** Require the target TikTok build, a loaded visible `TTKProfileHomeViewController`, and no already-presented controller; present the existing `PTProfileBackgroundSettingsController` in its standalone page-sheet navigation controller. Remove `isSettingsController:` and `containsSettingsLabel:` declarations/implementations if no remaining code calls them. Do not add a native Settings row or infer private list selectors.
- [x] **Step 2: Remove the Profile-menu long-press and quick-controls routes.** Delete the finder, installer, gesture state, manager callback and every call site in `PTRefresh`, `PTViewDidAppearHook`, the activation observer and `%ctor`. Remove the unreferenced `openQuickControls` method and `PTFireTokQuickControlsController`; leave the Profile-circle installer and its existing call sites intact.
- [x] **Step 3: Remove the bottom-tab FireTok route.** Delete `PTFireTokTabButton`, its state/insertion/removal helpers, and the notification observer/producer. Preserve all TikTok-owned tab controls, Create action, native-background restoration and glass backdrop. Keep the separate white-edge changes when editing the same header.
- [x] **Step 4: Run the entry contracts and verify GREEN.** The route contracts pass: the Profile circle remains in the eligible Profile path, alternate FireTok routes are absent, and native controls/glass preservation assertions pass.

### Task 3: Restyle the existing FireTok grouped settings list

**Files:**
- Modify: `Tweak.xm`
- Test: `tests/test_project_contracts.py`

**Interfaces:** Restyle `PTProfileBackgroundSettingsController : UITableViewController` and its existing section, cell, switch, slider and selection methods. Preserve current row labels, preference keys, selector/action mappings, media workflows, diagnostics and local-only behavior.

- [x] **Step 1: Add the failing contract** `test_firetok_settings_use_system_controls_and_preserve_actions`. It asserts native grouped setup, adaptive semantic colors, Dynamic Type labels, unmodified system switches/sliders, default selection feedback, and preservation of key actions.
- [x] **Step 2: Run it to verify RED.** The contract failed on the existing table tint override as expected.
- [x] **Step 3: Use standard UIKit interaction styling.** Retain grouped sections and clear headers. Remove custom selected backgrounds and per-control accent tint overrides; keep system switch/slider behavior and existing FireTok brand header. Size the header from preferred Dynamic Type fonts and refresh it on content-size changes; give each accessory switch/slider its row label and detail hint. Do not change row order, actions, stored values or preference keys.
- [x] **Step 4: Run the contract and verify GREEN.** The native-style and preservation contract passes.

### Task 4: Update navigation documentation and verify the repository

**Files:**
- Modify: `README.md`
- Modify: `docs/LOCAL_LAYOUT_DIAGNOSTICS.md`
- Modify: `tests/test_project_contracts.py`
- Read: `Makefile`
- Read: `.github/workflows/build.yml`

- [x] **Step 1: Add failing documentation contract** `test_documentation_describes_only_profile_circle_access_and_white_edge`. It asserts docs direct users to the Profile circle, explicitly state there is no native Settings row, long-press or tab shortcut, and give accurate diagnostic navigation.
- [x] **Step 2: Run it to verify RED.** The documentation contract failed on the old route and glass claims as expected.
- [x] **Step 3: Update FireTok navigation and lighting claims.** Document the retained Profile circle, white-only edge, and remove canceled native Settings and alternate-route directions. Preserve unrelated product and privacy documentation.
- [x] **Step 4: Run the doc contract and full host suite.** The complete host contract suite passes (24 tests), including the settings-header/accessibility contract.
- [x] **Step 5: Build and verify CI.** Local packaging remains unavailable because `THEOS` is unset in this sandbox. After push, GitHub Actions run [49957017272](https://github.com/silvraux/TikTokTweak/actions/runs/49957017272) passed the repository contracts, Theos package build, and dylib artifact upload. A package build is not device acceptance.
- [ ] **Step 6: Verify on exact TikTok build 47.6.0 (476038).** BLOCKED pending exact-build device access. Confirm Profile-circle placement, accessibility and open/dismiss behavior; absence of other FireTok entry points; native control behavior in light/dark appearance and larger text; and unchanged tab actions/layout. Do not claim runtime verification.
