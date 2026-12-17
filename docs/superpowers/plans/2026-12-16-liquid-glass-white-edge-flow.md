# Liquid Glass White Edge Flow Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the capsule’s RGB/blue decorations with a faint white contour and one soft white highlight traveling continuously around its edge, while preserving native tabs and accessibility behavior.

**Architecture:** In `PTGlassBackdropView`, remove the existing `ledRim`, `ledChase`, `rgbFlow`, and `rgbMask` layer stack and use a static contour plus a single dashed `CAShapeLayer` animated by Core Animation. Remove the separate Create LED; refresh motion state through the existing `PTRefresh` path and retain Reduce Transparency restoration and current native-host guards.

**Tech Stack:** Objective-C / UIKit, Core Animation (`CAShapeLayer` and `CABasicAnimation`), Python `unittest`, Theos, GitHub Actions.

**Spec:** [docs/superpowers/specs/2026-12-16-liquid-glass-white-edge-flow-design.md](../specs/2026-12-16-liquid-glass-white-edge-flow-design.md)

## Global Constraints

- Keep the blur/material, capsule geometry, exact-build host guard, five-native-control check, Reduce Transparency restoration and native controls intact.
- Remove all blue/cyan/RGB decorative animations, including the separate Create-tab light. The requested replacement applies only to the capsule perimeter.
- Keep the effect clipped to the capsule and noninteractive/accessibility-hidden.
- Use a modest continuous speed and restrained glow; do not make the edge obscure native content or compete with tab selection.
- Pause/remove the animation when the bar is not visible and update for Reduce Motion changes; when motion is reduced, retain only the faint static contour, with no frozen bright segment.
- Modify no other tab-bar layout or navigation behavior.

## Review Focus

- **Bounds and supported widths:** a resized or narrow capsule still has one coherent traveling segment around the complete rounded perimeter; pin with `test_white_edge_flow_recomputes_path_and_dash_for_bounds` and exact-device width/rotation checks.
- **Reduce Motion changed at runtime:** the bright segment is removed rather than frozen while the faint contour remains; pin with `test_reduce_motion_shows_contour_without_white_flow_animation` and toggle the setting while TikTok is active.
- **Hidden, detached, or backgrounded bar:** animation stops while not visible and resumes once on return; pin with `test_inactive_liquid_glass_bar_stops_flow_and_resumes_on_refresh` and background/foreground device checks.
- **Reduce Transparency or host-gate failure:** native background/effect/color/opacity restore and the capsule returns when eligible; pin with `test_white_edge_preserves_transparency_restore_and_native_control_guards` and `test_ineligible_glass_host_restores_native_tab_styling`, then toggle both transparency directions on device.
- **Native interaction and accessibility:** no decoration intercepts taps or becomes VoiceOver focus; Create stays native and no separate LED remains; pin with `test_create_led_is_absent_from_liquid_glass_apply_and_restore` plus the exact-device tab-tap and VoiceOver checks.

---

### Task 1: Add failing white-edge source-contract tests

**Files:**
- Modify: `tests/test_project_contracts.py`
- Read: `PTLiquidGlassTabBar.h`
- Read: `Tweak.xm`

**Interfaces:**
- Consumes: current `PTGlassBackdropView`, `PTUpdateCreateLED`, `PTApplyLiquidGlassTabBar`, `PTRestoreLiquidGlassTabBar`, and the existing `PTRefresh`/Reduce Transparency observer path.
- Produces: named source-contract tests pinning the new layer, accessibility, lifecycle, and preservation requirements for Tasks 2–3.

- [x] **Step 1: Add the failing tests**

  Add these methods to `ProjectContracts`, slicing the relevant class/function/observer regions before checking so unrelated text cannot satisfy an assertion:
  - `test_white_edge_flow_uses_single_white_capsule_perimeter_segment`: assert old `ledRim`, `ledChase`, `rgbFlow`, `rgbMask` declarations and RGB/blue/cyan animations are absent; assert the replacement contour and one white dashed flow layer are clipped, noninteractive, and accessibility-hidden; assert a Core Animation dash-phase animation is linear/repeating and dash/gap sizing derives from the capsule perimeter.
  - `test_white_edge_flow_recomputes_path_and_dash_for_bounds`: assert both white layers use the rounded capsule edge path and flow geometry/dash period are refreshed from current bounds in `layoutSubviews`.
  - `test_reduce_motion_shows_contour_without_white_flow_animation`: assert Reduce Motion removes the bright-flow animation/segment while retaining the contour.
  - `test_inactive_liquid_glass_bar_stops_flow_and_resumes_on_refresh`: assert inactive/detached bars stop the flow and the existing refresh/reattach path restores it without duplicate animations.
  - `test_create_led_is_absent_from_liquid_glass_apply_and_restore`: assert `PTUpdateCreateLED`, `createLED` state, its invocation, and the `TikTokTweakCreateButtonLED` decoration are removed; restore contains no obsolete LED cleanup.
  - `test_white_edge_preserves_transparency_restore_and_native_control_guards`: assert the Reduce Transparency fallback still calls `PTRestoreLiquidGlassTabBar`, the exact-build and five-control guards remain, and backdrop interaction/accessibility remain disabled.
  - `test_ineligible_glass_host_restores_native_tab_styling`: assert a bar that fails the verified five-control gate restores its saved native appearance, while hidden/detached bars only pause flow.

- [x] **Step 2: Run the source-contract suite to verify RED**

  Run: `python3 -m unittest discover -s tests -p test_project_contracts.py -v`

  Expected: FAIL only on the newly added white-edge assertions because the current source still has the RGB/blue layers and Create LED and has no Reduce Motion refresh; existing contracts remain green.

### Task 2: Replace the colored capsule decoration with a monochrome edge flow

**Files:**
- Modify: `PTLiquidGlassTabBar.h`
- Test: `tests/test_project_contracts.py`

**Interfaces:**
- Consumes: Task 1 source contracts; existing `PTGlassBackdropView` and its `layoutSubviews` geometry.
- Produces: `PTGlassBackdropView.whiteContour` and `PTGlassBackdropView.whiteFlow`, one faint static white edge and one bright white traveling segment; removes `ledRim`, `ledChase`, `rgbFlow`, and `rgbMask`.

- [x] **Step 1: Implement the single capsule-edge treatment**

  Replace the four old layer properties and their setup/layout with `whiteContour` and `whiteFlow`. Keep the contour faint and the flow white, soft, and restrained. Use one rounded-rectangle edge path inset from the capsule bounds; recalculate its path and derive one dash plus its complementary gap from that path’s perimeter only when `layoutSubviews` updates bounds. Animate `whiteFlow.lineDashPhase` with a linear, repeating Core Animation animation at a modest continuous speed. Keep both layers inside the clipped backdrop; do not add an interior fill or per-frame drawing/layout.

- [x] **Step 2: Run the focused geometry contracts to verify GREEN**

  Run: `python3 -m unittest discover -s tests -p test_project_contracts.py -k test_white_edge_flow -v`

  Expected: both white-edge geometry tests PASS; unrelated integration contracts may remain red until Task 3.

### Task 3: Remove the Create light and wire motion/visibility lifecycle

**Files:**
- Modify: `PTLiquidGlassTabBar.h`
- Modify: `Tweak.xm`
- Test: `tests/test_project_contracts.py`

**Interfaces:**
- Consumes: Task 2 `PTGlassBackdropView.whiteContour` and `whiteFlow`; existing `PTApplyLiquidGlassTabBar`, `PTRestoreLiquidGlassTabBar`, `PTRefresh`, and `UIAccessibilityReduceTransparencyStatusDidChangeNotification` observer.
- Produces: no Create LED path; Reduce Motion-aware flow configuration; flow removed while the bar is not visible and refreshed on return.

- [x] **Step 1: Remove the separate Create LED implementation**

  In `PTLiquidGlassTabBar.h`, delete the `PTTabBarGlassState.createLED` property and the complete `PTUpdateCreateLED` function, remove its call from `PTApplyLiquidGlassTabBar`, and remove obsolete Create-LED cleanup from `PTRestoreLiquidGlassTabBar`. Do not move, restyle, or replace TikTok’s native Create control.

- [x] **Step 2: Add Reduce Motion and inactive-bar handling**

  Configure `whiteFlow` from `UIAccessibilityIsReduceMotionEnabled()`: remove its animation and bright segment when enabled while leaving `whiteContour` visible; restore one flow animation when disabled. In the existing `PTApplyLiquidGlassTabBar` inactive path and/or backdrop visibility lifecycle, remove/pause flow while detached, hidden, or otherwise not visible, and restart it once on valid reapplication. In `Tweak.xm`, register `UIAccessibilityReduceMotionStatusDidChangeNotification` beside the existing Reduce Transparency observer and call `PTRefresh()` on the main queue; keep the current Reduce Transparency observer and fallback unchanged.

- [x] **Step 3: Run the new accessibility, removal, and preservation contracts to verify GREEN**

  Run: `python3 -m unittest discover -s tests -p test_project_contracts.py -v`

  Expected: all seven named white-edge contracts and all pre-existing project contracts PASS; no `PTUpdateCreateLED`, `ledRim`, `ledChase`, `rgbFlow`, `rgbMask`, or `TikTokTweakCreateButtonLED` implementation remains.

### Task 4: Run repository, build/CI, and exact-build device gates

**Files:**
- Read: `Makefile`
- Read: `.github/workflows/build.yml`
- Read: `docs/FYP_GLASS_DEVICE_TESTS.md`
- Test: `tests/test_project_contracts.py`

**Interfaces:**
- Consumes: completed Tasks 1–3; CI’s host-suite and Theos package commands; existing exact-build device test guidance.
- Produces: host-suite, package/CI, and recorded-device validation results; no further implementation files.

- [x] **Step 1: Run the full host contract suite**

  Run: `python3 -m unittest discover -s tests -v`

  Expected: PASS with zero failures (and no unexpected skips); latest run: 24 tests passed.

- [ ] **Step 2: Build the Theos package** — BLOCKED locally because `THEOS` is unset in the sandbox.

  Run: `make clean package FINALPACKAGE=1`

  Expected: command exits 0 and produces the package under `packages/`.

- [x] **Step 3: Require the repository CI build and artifact checks** — GitHub Actions run [49957017272](https://github.com/silvraux/TikTokTweak/actions/runs/49957017272) passed for commit `64010e2`, including tests, Theos packaging, package extraction, dylib check, and artifact upload.

  Run the candidate branch through `.github/workflows/build.yml`; its exact gates are `python3 -m unittest discover -s tests -v` followed by `make clean package FINALPACKAGE=1` and the workflow’s package extraction (`ar -x`, `tar -xf data.tar.*`) and dylib check (`find . -name "*.dylib"`).

  Expected: the macOS 15 workflow passes and uploads a non-empty `TikTokTweak-dylib` artifact. Do not alter the workflow for this feature. The successful CI job is package evidence only; it does not establish device rendering or interaction.

- [ ] **Step 4: Validate the exact supported build on device** — BLOCKED pending exact-build device access.

  Install only the candidate package on TikTok `com.zhiliaoapp.musically` version `47.6.0` build `476038`; fully terminate and relaunch. Record device model, iOS version, package revision, TikTok build, appearance, and supported widths, with before/after device screenshots or recording (not synthetic imagery). In light and dark appearance and each supported width, verify the faint white contour and exactly one smooth highlight traverse all capsule sides/corners, with no RGB/blue/cyan glow or Create light. Toggle Reduce Motion while active and verify the segment disappears (not freezes), then returns when disabled; toggle Reduce Transparency both ways and verify native styling restores/returns. With VoiceOver on, verify only native tabs receive focus; tap Home, Friends, Create, Inbox, and Profile, including hit-area edges, and confirm actions, selection, labels, safe-area layout, and native control frames are unchanged. Repeat after tab switches and background/foreground transitions.

  Expected: all visual, accessibility, native-action, transparency, and lifecycle checks pass on the exact build; record any failure as a blocker rather than treating host tests or compilation as runtime proof.
