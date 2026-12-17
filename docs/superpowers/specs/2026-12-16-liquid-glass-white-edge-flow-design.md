# Liquid Glass White Edge Flow Design

**Status:** Approved direction; implementation is complete in source, with exact-build visual acceptance still pending.

## Intent

Simplify the Liquid Glass tab-bar decoration by removing all colored and blue decorative lights and replacing them with a single restrained, smoothly flowing white highlight along the capsule edge. Preserve TikTok’s native tab controls and the existing frosted-glass approximation.

## Goals

- Remove the RGB conic rim, cyan/blue LED rim/chase and separate blue light above TikTok’s Create control.
- Add only a white edge treatment: a faint white contour for legibility plus one brighter soft highlight segment that continuously travels around the capsule perimeter. No rainbow, hue shift, colored glow or interior fill from the effect.
- Keep the visual effect on the capsule perimeter and noninteractive; native tab icons, labels, hit targets, selection and accessibility remain unchanged.
- Animate with Core Animation rather than per-frame main-thread layout or drawing. Recompute the edge path only when bounds change.
- Respect accessibility: when Reduce Motion is enabled, show only the faint static white contour; do not freeze the brighter traveling highlight in place. Preserve the current Reduce Transparency behavior that restores the native tab-bar styling.

## Pre-change evidence and limits

Before implementation, `PTLiquidGlassTabBar.h` defined `PTGlassBackdropView` with a blue static `ledRim`, a cyan/blue `ledChase` `CAShapeLayer` animation, and a rotating masked RGB `CAGradientLayer`. It also defined `PTUpdateCreateLED`, which placed a separate animated blue dot above the native Create control. The existing capsule material and verified five-control host logic are independent of these decorative layers and remain unchanged.

## Approaches considered

1. **Single white traveling edge highlight with faint white base stroke — selected.** Use a noninteractive `CAShapeLayer` edge path and one compositor-driven dash/phase animation. This matches the requested flow while removing hue transitions and avoiding per-frame app code. Derive dash sizing from the capsule bounds so it remains a single coherent highlight across supported widths.
2. **Convert the rotating RGB conic gradient into a monochrome rotating gradient.** Rejected as the primary effect: it rotates the entire rim’s brightness and may read as a sweeping glow rather than one clean light traveling along the edge; it also retains an unnecessary gradient/mask stack.
3. **Static white outline only.** Rejected because it removes the requested flowing motion.

## Constraints and behavior

- Keep the blur/material, capsule geometry, exact-build host guard, five-native-control check, Reduce Transparency restoration and native controls intact.
- Remove all blue/cyan/RGB decorative animations, including the separate Create-tab light. The requested replacement applies only to the capsule perimeter.
- Keep the effect clipped to the capsule and noninteractive/accessibility-hidden.
- Use a modest continuous speed and restrained glow; do not make the edge obscure native content or compete with tab selection.
- Pause/remove the animation when the bar is not visible and update for Reduce Motion changes; when motion is reduced, retain only the faint static contour, with no frozen bright segment.
- Modify no other tab-bar layout or navigation behavior.

## Acceptance and validation

Visually inspect on the exact supported build in light and dark appearance and at supported device widths: the white segment travels smoothly around all four sides and rounded corners, the capsule remains a glass surface, and no colored/blue effects remain. Verify Reduce Motion leaves a static restrained edge, Reduce Transparency restores the original native bar, and tab taps, Create action, selection, accessibility and safe-area layout are unchanged. Host-side contract tests and Theos build complement device validation.
