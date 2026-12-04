# TikTok 47.6.0 build 476038: stabilization validation

This patch is a safety rollback plus a testable glass capsule and local diagnostics. It is not the final left-rail/right-caption implementation. No device tests below have been performed in the cloud environment.

## Install and native FYP restoration

Replace the previous injected TikTokTweak binary; do not load both versions. Fully terminate TikTok and relaunch it. The old implementation lost original view parents/constraints, so a hot reload cannot reliably restore its changes.

On the exact requested build, confirm Community, Following, and For You stay native with no overlap. Confirm the status bar remains clear and the enlarged upper-left artifact is gone. Check creator text, video, and all action controls retain native sizes and ownership. Swipe through multiple pages, including reused cells, then switch between FYP, Inbox, Profile, and Settings. Check no stale or duplicated controls remain. Repeat with light and dark appearance, size/orientation changes supported by TikTok, and background/foreground transitions.

The requested left action rail and right creator/caption block are **deferred**, not passing acceptance criteria. The code intentionally leaves those native until actual containers have been identified. Do not mark them implemented based on successful compilation or the presence of a diagnostic file.

## Capsule

Verify a centered rounded capsule appears behind all five native tab items. There must be no full-width opaque white rectangle. Confirm a subtle translucent material and edge, and a visible curved underline inside its lower edge. Verify the home-indicator safe area is not included in the capsule height. On a video with changing light/dark content, check the real backdrop is visible through the material rather than an opaque backing surface.

Tap Home, Friends, Create, Inbox, and Profile, including the outer edges of each native hit area. Confirm all native actions behave unchanged, including Create. Neither the capsule nor underline should be a VoiceOver focus target. Check VoiceOver still identifies native tabs and feed controls.

Repeat in light/dark mode and after tab switches, FYP swipes, supported rotation/size changes, and foregrounding. Verify there is exactly one capsule and underline. Enable Reduce Transparency: the capsule should be removed and the saved native appearance restored. Disable it: the capsule should return. Native tab-bar bounds, native item frames, icon/title colors, and target/actions must not be changed by the tweak.

If no capsule appears, the real native bar may not be a five-item UITabBar owned by a UITabBarController. Capture the actual hierarchy; do not add coordinate-based discovery. If an opaque private background remains, identify its exact class and owner first; do not indiscriminately hide background views.

## Capture evidence for the next patch

Use the explicit one-shot capture in TikTokTweak settings. Return to the FYP before the ten-second delay expires and keep the app active. View the saved local diagnostics after capture. It records hierarchy/geometry and action-selector metadata, not captions, account content, images, or network data. Capture overwrites the previous file; preserve any needed copy yourself before another capture. No automatic export, upload, sync, or clipboard write occurs.

Identify the root FYP controller, content/video container, complete action-stack container including avatar and related actions, creator/caption container, and real tab controller/bar. Check their ownership paths against two different feed pages and after reuse. Compare Inbox, Profile, and Settings captures before choosing exact class gates. A class name containing 'feed' or 'profile', or a position near a screen edge, is not proof of ownership.

Only after this evidence exists should a follow-up move verified containers using their own layout/constraints or reversible transforms. Preserve native targets, actions, accessibility, and hierarchy. Hook only validated lifecycle/reuse methods with checked signatures; restore changes on scope exit. Do not invent private class names or use text matching to select top labels.

Record device model, iOS version, package commit, TikTok version/build, light/dark mode, and installation method. Capture before/after screenshots or a screen recording on the device. The supplied broken screenshot is a before image only; no synthetic after image should be presented as runtime evidence.
