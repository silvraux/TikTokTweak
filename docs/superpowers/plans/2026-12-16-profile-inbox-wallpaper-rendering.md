# Profile and Inbox Wallpaper Rendering Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Render each enabled local Profile and Inbox wallpaper as a stable, noninteractive, aspect-fill backplate over the exact-build-verified full controller content root, without obscuring native UI or doing repeated broad work.

**Architecture:** Retain one controller-associated `UIImageView` per eligible controller; make host choice conditional on exact-build hierarchy and visual evidence. Move decode/downsampling off-main with an identity-and-pixel-size cache and generation-checked main-thread publication; bind attachment, visibility, geometry, transparency snapshots, and restoration to lifecycle and differential updates.

**Tech Stack:** Objective-C++, UIKit, ImageIO, Foundation, Theos, Python `unittest` contract tests.

**Spec:** [docs/superpowers/specs/2026-12-16-profile-inbox-wallpaper-rendering-design.md](../specs/2026-12-16-profile-inbox-wallpaper-rendering-design.md)

## Current status

- Exact-build hierarchy and controlled performance evidence are unavailable, so Task 1 remains **BLOCKED**. No Profile/Inbox wallpaper host, full-screen geometry, or transparency implementation was changed.
- GitHub Actions run [49957017272](https://github.com/silvraux/TikTokTweak/actions/runs/49957017272) passed the repository test suite and package build for the related FireTok update. This is build evidence only, not wallpaper-root, rendering, or device-performance validation.

## Global Constraints

- Preserve the exact app/version/build guard and iOS 15+ support floor: `com.zhiliaoapp.musically`, `47.6.0`, build `476038`, iOS 15+.
- Keep local-only image storage and no network activity.
- Retain current enable/opacity/remove preferences and native-background fallback when a path is missing or decoding fails.
- Avoid a wallpaper view at the application-window level; its host must be the verified Profile or Inbox content root so it cannot leak onto other screens.
- The main thread owns all UIKit view changes. Decoding/downsampling and cache preparation may run off-main.
- Any hook must have the observed selector signature, be scoped to the exact target controller/build, and preserve the original implementation.
- Keep native controls, labels, gestures, scrolling and accessibility in front and fully interactive.

## Review Focus

1. Full-root mapping, safe areas, and native navigation/tab UI in both screens and rotated bounds — Task 2 pins this with `test_profile_inbox_backplates_use_evidence_verified_roots`.
2. Missing, corrupt, replaced, or stale asynchronous image requests — Task 3 pins this with `test_wallpaper_decode_rejects_stale_results_and_falls_back`.
3. File replacement and changing display pixel dimensions selecting the correct cached thumbnail — Task 3 pins this with `test_wallpaper_cache_keys_file_identity_and_pixel_size`.
4. Opaque background/effect surfaces and exact restoration across disable, missing image, host change, and inactivity — Task 4 pins this with `test_wallpaper_transparency_is_minimal_and_restored`.
5. Reused cells and native control/accessibility interaction without recursive or per-cell scans — Task 4 pins this with `test_wallpaper_backplates_avoid_cell_scans_and_preserve_interaction`.

---

### Task 1: Exact-build evidence gate — BLOCKED

**Files:**
- Read: `Tweak.xm`
- Read: `docs/LOCAL_LAYOUT_DIAGNOSTICS.md`
- Evidence input: exact-build Inbox/Profile hierarchy captures and controlled performance trace; do not add captures to the repository unless separately approved.

**Gate:** Device/runtime access is unavailable or uncertain. Keep this task BLOCKED until the user supplies exact-build evidence or access. Static source observations are hypotheses, not a proven root cause. No host selection or private visual-role mapping is approved before this gate passes.

- [ ] Reproduce the reported flicker/lag on TikTok `com.zhiliaoapp.musically` 47.6.0 build `476038`; record whether it reproduces and the controlled scenario.
- [ ] Capture Profile and Inbox hierarchy using the one-shot procedure in `docs/LOCAL_LAYOUT_DIAGNOSTICS.md`; correlate candidate controller content roots, safe areas, tab/navigation bounds, and visible content with actual screen evidence.
- [ ] Profile before and after under the same scenario: main-thread work, frame hitches, and source/display image dimensions; retain enough evidence to distinguish a measured cause from a plausible code path.
- [ ] Mark the gate PASS only with evidence identifying a controller-owned full content root for each screen and runtime-verified hook availability/signatures. Otherwise leave it BLOCKED and report the missing evidence; do not guess private classes/selectors or claim the hypothesis is proven.

### Task 2: Evidence-gated full-root backplates and lifecycle

**Files:**
- Modify: `Tweak.xm`
- Test: `tests/test_project_contracts.py`

**Interfaces:**
- Existing extension points: `PTInboxWallpaperHostView`, `PTProfileWallpaperHostView`, `PTApplyInboxWallpaper`, `PTApplyProfileWallpaper`, `PTInboxViewDidLoadHook`, `PTInboxViewDidAppearHook`, `PTInboxViewDidLayoutSubviewsHook`, `PTProfileWallpaperViewDidAppearHook`, `PTProfileWallpaperViewDidLayoutSubviewsHook`, `PTInstallInboxWallpaperHooks`, and `PTInstallProfileWallpaperHooks`.
- Consume Task 1 evidence for host selection. Do not add or infer private class/selector names or signatures beyond that evidence.

- [ ] **Step 1: Write the failing contract test**

Add `ProjectContracts.test_profile_inbox_backplates_use_evidence_verified_roots` to assert that both wallpaper apply paths use the Task 1-recorded controller content root, each controller owns one stable wallpaper view, and the image view is aspect-fill, clipped, noninteractive, accessibility-hidden, and inserted behind native content. Include the evidence identifier/host decision as an explicit fixture or checked-in evidence reference; do not encode a guessed private mapping.

- [ ] **Step 2: Run it to verify RED**

Run: `python3 tests/test_project_contracts.py ProjectContracts.test_profile_inbox_backplates_use_evidence_verified_roots -v`
Expected: FAIL because current host selection uses `PTInboxWallpaperHostView`'s inferred largest-ancestor search and `PTProfileWallpaperHostView`'s header container rather than an evidence-verified full content root; current profile frame can be truncated to a banner.

- [ ] **Step 3: Implement evidence-backed full-root attachment**

Update `PTInboxWallpaperHostView` and `PTProfileWallpaperHostView` only according to Task 1 evidence; update `PTApplyInboxWallpaper` and `PTApplyProfileWallpaper` to preserve one controller-associated `UIImageView`, cover the selected root bounds with aspect-fill, and keep it behind native content. Keep the wallpaper attached to its controller root, never the window. Use the existing `viewDidLoad`, `viewDidAppear:`, and `viewDidLayoutSubviews` hook functions for attach/activation/layout; add a disappearance/deactivation hook only after verifying its exact-build implementation and signature, preserving the original IMP. Inactivity hides the backplate and restores any saved surfaces.

- [ ] **Step 4: Run the contract test to verify GREEN**

Run: `python3 tests/test_project_contracts.py ProjectContracts.test_profile_inbox_backplates_use_evidence_verified_roots -v`
Expected: PASS with the test bound to Task 1 evidence, no unverified private mapping, and no window-level attachment.

### Task 3: Asynchronous ImageIO downsampling and cache

**Files:**
- Modify: `Tweak.xm`
- Modify: `Makefile`
- Test: `tests/test_project_contracts.py`

**Interfaces:**
- Consume the existing `PTInboxWallpaperPath`, `PTProfileWallpaperPath`, `PTInboxWallpaperOpacity`, and `PTProfileWallpaperOpacity` helpers and the per-controller image/path associated-object state.
- New helper names/signatures are implementation-owned; keep them prefixed `PT` and do not change settings/storage preferences.

- [ ] **Step 1: Write failing contract tests**

Add `ProjectContracts.test_wallpaper_decode_runs_off_main_and_downsamples_to_pixel_bounds`, `ProjectContracts.test_wallpaper_cache_keys_file_identity_and_pixel_size`, and `ProjectContracts.test_wallpaper_decode_rejects_stale_results_and_falls_back`. Assert ImageIO thumbnail creation on a background queue, cache identity includes file identity and requested pixel dimensions, publication is main-thread-only and requires current path/host/request generation, and missing/decode failure preserves native backgrounds.

- [ ] **Step 2: Run each test to verify RED**

Run each named test with `python3 tests/test_project_contracts.py ProjectContracts.<test_name> -v`.
Expected: each fails because current `PTApplyInboxWallpaper` and `PTApplyProfileWallpaper` call `imageWithContentsOfFile:` synchronously and have no dimension-keyed cache or stale-request generation guard.

- [ ] **Step 3: Implement the minimal asynchronous loader/cache**

Use ImageIO thumbnail downsampling to the controller's display pixel size, keyed by stable file identity plus pixel width/height, with a bounded cache. Invalidate or distinguish replaced files. Decode off-main; publish on main only if the controller, host, path, and request generation still match. On disabled/missing/invalid input, invalidate pending publication, hide the image, and restore native surfaces. Import ImageIO in `Tweak.xm` and add `ImageIO` explicitly to `TikTokTweak_FRAMEWORKS` in `Makefile`; the current framework list does not include it.

- [ ] **Step 4: Run the three contract tests to verify GREEN**

Run: `python3 tests/test_project_contracts.py ProjectContracts.test_wallpaper_decode_runs_off_main_and_downsamples_to_pixel_bounds -v`, then the same command with `test_wallpaper_cache_keys_file_identity_and_pixel_size` and `test_wallpaper_decode_rejects_stale_results_and_falls_back`.
Expected: all PASS; no UIKit mutation or full-resolution decode occurs on the background worker.

### Task 4: Differential layout, minimal transparency, and scan removal

**Files:**
- Modify: `Tweak.xm`
- Test: `tests/test_project_contracts.py`

**Interfaces:**
- Existing extension points: `PTApplyInboxWallpaper`, `PTApplyProfileWallpaper`, `PTSetScrollSurfaces`, `PTPrepareInboxHost`, `PTResetInboxHost`, `PTTableCellLayoutHook`, `PTCollectionCellLayoutHook`, `PTVisitControllers`, and `PTRefreshInboxWallpaperViews`.
- Surface candidates must be confirmed in Task 1 evidence. Save original appearance before mutation and restore the exact saved value; preserve the existing preference behavior.

- [ ] **Step 1: Write failing contract tests**

Add `ProjectContracts.test_wallpaper_layout_updates_only_on_differences`, `ProjectContracts.test_wallpaper_transparency_is_minimal_and_restored`, and `ProjectContracts.test_wallpaper_backplates_avoid_cell_scans_and_preserve_interaction`. Assert unchanged bounds/host/order/opacity do not trigger redundant hierarchy or frame work; only evidence-confirmed opaque surfaces are changed; saved background colors, table-cell background configurations, and visual effects restore exactly on disable/missing/replaced/inactive paths; and the wallpaper path no longer recursively clears descendants, hooks table/collection cell `layoutSubviews`, or walks all window controller trees for wallpaper refresh. Assert the backplate cannot intercept touches or accessibility and native controls/labels remain above it.

- [ ] **Step 2: Run each test to verify RED**

Run each named test with `python3 tests/test_project_contracts.py ProjectContracts.<test_name> -v`.
Expected: failures identify current repeated host/frame/order/alpha writes in `PTApplyInboxWallpaper`/`PTApplyProfileWallpaper`, recursive `PTSetScrollSurfaces` calls (including cell hooks), broad `PTVisitControllers` refresh traversal, and unscoped Profile transparency changes.

- [ ] **Step 3: Implement lifecycle-bound differential updates and targeted restoration**

Make apply/refresh work idempotent by comparing host, image request, bounds, ordering, and opacity before changing UIKit state. Replace `PTSetScrollSurfaces`/`PTPrepareInboxHost` recursive clearing and the per-cell hooks with only the minimal confirmed surface set; retain and restore original colors/configurations/effects on disable, missing/decode failure, host replacement, and inactivity. Replace wallpaper use of `PTVisitControllers` in `PTRefreshInboxWallpaperViews` with updates to already-active eligible controller references or their own verified lifecycle callbacks; do not traverse app-wide controller trees. Remove obsolete recursive/cell hooks if no other feature uses them.

- [ ] **Step 4: Run the three contract tests to verify GREEN**

Run: `python3 tests/test_project_contracts.py ProjectContracts.test_wallpaper_layout_updates_only_on_differences -v`, then the same command with `test_wallpaper_transparency_is_minimal_and_restored` and `test_wallpaper_backplates_avoid_cell_scans_and_preserve_interaction`.
Expected: all PASS; only confirmed surfaces change and restore, no recursive/per-cell or app-wide wallpaper scans remain, and the image view is noninteractive beneath native UI.

### Task 5: Documentation, full verification, and device acceptance record

**Files:**
- Modify: `README.md`
- Modify: `docs/LOCAL_LAYOUT_DIAGNOSTICS.md`
- Create: `docs/PROFILE_INBOX_WALLPAPER_TESTS.md`
- Modify: `tests/test_project_contracts.py`

- [ ] **Step 1: Write the failing documentation contract test**

Add `ProjectContracts.test_wallpaper_docs_state_and_device_gate` to assert the README and device checklist describe full controller-area Profile/Inbox backplates, local-only storage, the exact supported build, and that device acceptance/root-cause status remains unverified until recorded evidence exists; ensure the diagnostics guide directs users to capture both pages and explains structural evidence is not visual-role proof.

- [ ] **Step 2: Run it to verify RED**

Run: `python3 tests/test_project_contracts.py ProjectContracts.test_wallpaper_docs_state_and_device_gate -v`
Expected: FAIL because the current README describes an Inbox ancestor and Profile header banner and does not specify this full-root rendering/performance evidence gate.

- [ ] **Step 3: Update documentation and acceptance checklist**

Document the final evidence-backed root choice without inventing private mappings, current feature behavior, native fallback/restoration, and the required device checks from the spec: portrait/rotated aspect-fill, content/control/tab-bar interaction, scroll/reuse, first display, replace/remove, switching, foreground/background, opacity, and saved-surface restoration. Record build/tool versions, scenario, before/after main-thread/frame-hitch measurements, image dimensions, hierarchy evidence reference, and PASS/BLOCKED per check. State plainly that unavailable device access leaves runtime acceptance blocked and that CI/source tests do not prove runtime behavior.

- [ ] **Step 4: Run documentation test to verify GREEN**

Run: `python3 tests/test_project_contracts.py ProjectContracts.test_wallpaper_docs_state_and_device_gate -v`
Expected: PASS with device results either evidence-backed or explicitly BLOCKED.

- [ ] **Step 5: Run full repository contract suite**

Run: `python3 -m unittest discover -s tests -v`
Expected: all tests PASS (or only explicitly documented environment-dependent skips).

- [ ] **Step 6: Verify Theos build or supplied CI build**

Run locally with Theos configured: `make clean package FINALPACKAGE=1`.
Expected: package builds successfully for the Makefile target `iphone:clang:latest:15.0`, arm64. If Theos is unavailable, run the supplied GitHub Actions `Build TikTokTweak` workflow; it runs `python3 -m unittest discover -s tests -v` and `make clean package FINALPACKAGE=1`. Record build result; do not present a build as device validation.

- [ ] **Step 7: Complete or explicitly leave device validation blocked**

On exact TikTok 47.6.0 build 476038, execute every acceptance scenario in `docs/PROFILE_INBOX_WALLPAPER_TESTS.md` and compare controlled before/after performance evidence. Expected: all visual, interaction, restoration, and performance criteria recorded PASS; if device/runtime evidence is still unavailable, record BLOCKED and make no root-cause or on-device success claim.
