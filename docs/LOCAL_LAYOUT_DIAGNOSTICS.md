# Local layout diagnostics

This opt-in tool captures UIKit **structure and geometry**, not a screenshot or TikTok content. Its purpose is to collect device evidence for the real FYP root, video/content, action-rail and creator containers, and for the native tab controller and tab bar bounds. A runtime class name, controller relationship or matching rectangle is **evidence, not a verified mapping of a private class to a UI role**. No private class names are guessed here, and the diagnostics helper does not reposition any views or modify layout.

The supported target is exactly **`com.zhiliaoapp.musically`, version `47.6.0`, build `476038`, on iOS 15+**. A successful write is not proof that the intended page was captured or that a candidate container has the intended role.

## Capture on the actual device

Use **Settings → TikTokTweak settings → Local layout diagnostics**. Choose **Capture hierarchy in 10 seconds**, then promptly navigate to the desired native TikTok page. This is one explicit, one-shot capture request, not recurring collection. Keep TikTok **in the foreground**, keep the device unlocked, and let the page settle before the delay expires. Do not leave the diagnostics viewer, a confirmation alert, a picker or another overlay onscreen when collecting the target hierarchy. The helper observes the current hierarchy; it does not dismiss UI or force a layout pass. If a completion alert appears, it is shown after the capture and is not part of that snapshot.

Collect and inspect these snapshots in order:

1. **FYP, first video/page:** schedule the capture, navigate to For You, wait for its ordinary resting layout, then wait for the capture to finish.
2. **FYP, second video/page:** preserve the first result if needed, schedule another capture, return to For You, and advance to a different video/page before the timer expires. Compare the root/content/action/creator structures across the two captures rather than trusting a single instance.
3. **Inbox:** repeat the explicit request and navigate to Inbox before capture.
4. **Profile:** repeat the request and navigate to Profile before capture.
5. **Native Settings:** repeat the request, then return to TikTok's own Settings page, not the tweak's settings controller or its diagnostics viewer.

After each capture, reopen **Local layout diagnostics → View saved local diagnostics**. The viewer is read-only and selectable; it shows only the most recently saved file. Review it **before** scheduling another capture. There is no automatic export from the device, network transfer, share sheet or programmatic pasteboard write. The helper does not maintain a history or label which page you visited. If separate comparisons are needed, preserve each result manually through an authorized local device/sandbox file workflow and name it by page outside the helper. A selectable viewer does not itself export anything; any user-invoked selection/copy behavior belongs to the standard viewer UI.

Every successful explicit capture **overwrites** the previous saved capture. Leaving the app foreground or navigating too late can produce the wrong page or a window-selection error; a delay is not a guarantee that the desired page will be ready. Do not use lifecycle hooks or app-launch behavior to trigger capture.

## API and integration contract

`PTLayoutDiagnostics.h` is an Objective-C++ header intended for inclusion once in `Tweak.xm`, after the definition of `PTIsTargetTikTokBuild()` (in this integration, after the `PTDirectMethod` helper). It imports its own UIKit, QuartzCore and runtime dependencies and defines only prefixed helpers plus these APIs:

```objc
static BOOL PTCaptureLocalLayoutDiagnostics(NSError **error);
static NSString *PTLocalLayoutDiagnosticsPath(void);
```

`PTCaptureLocalLayoutDiagnostics` is **synchronous and main-thread-only**. The settings action owns the explicit 10-second `dispatch_after` on the main queue; the helper contains no timer, dispatch, hooks or automatic capture. A background-thread call is rejected rather than dispatched. The helper clears a supplied error pointer on entry, verifies the exact app/build, selects a suitable window, collects a bounded snapshot, and publishes the file. `YES` means the bounded snapshot was saved, not that it is complete or semantically verified. `NO` returns a useful `NSError` when an error pointer is supplied; passing `NULL` is supported. No suitable foreground window, a build mismatch, unavailable cache directory, write/protection/backup-exclusion failure, or an inspection exception causes failure. The error domain is `TikTokTweak.LocalLayoutDiagnostics`, with codes 1–8 for main-thread, build, window, cache-path, directory preparation, staging, atomic publication and exception failures respectively. Filesystem failures include the underlying error domain and numeric code, not object or exception descriptions.

`PTLocalLayoutDiagnosticsPath()` computes the sandbox-local path without capturing, creating directories or checking file existence. It can return `nil` if the cache directory is unavailable. A viewer must distinguish a missing/evicted file from a capture failure and must not call the capture API just to populate the viewer.

The destination is:

```text
<App sandbox>/Library/Caches/TikTokTweak/layout-hierarchy.txt
```

The helper prepares the directory with `NSFileProtectionCompleteUntilFirstUserAuthentication` and backup exclusion, writes a uniquely named staging file with the same protection and explicit backup exclusion, then uses a same-directory atomic rename to replace the destination while retaining the staging metadata. Until publication succeeds, an existing capture is not replaced. Ordinary staging failures remove the staging file. A process termination or an unexpected exception during staging can leave a temporary file in the excluded cache directory. Caches can be purged by iOS; this is not durable storage or encrypted archival storage. The protection class permits access after the first unlock following boot, including later device locks; it is not the stricter `Complete` protection class.

## What is recorded

The helper searches `foregroundActive` `UIWindowScene` instances for non-hidden windows with alpha greater than `0.01`, normal window level, nonempty bounds and a root controller. It prefers a key window, then the largest bounds area. It records the eligible-window count and whether the selected window was key. Only **one** selected window is captured. Equal-ranked windows in multiple active scenes have unspecified selection order; if this matters, leave only the intended app window active. Keyboard/alert-level windows are not selected. A normal-level modal or overlay inside the selected window is still part of the snapshot.

The file includes:

- Runtime class names and numeric hierarchy paths: `root/children[n]` and `/presented` for controllers, `window/subviews[n]` for views. Loaded controller views are linked to indexed view paths. No unloaded controller view is forced to load. Tab-controller selection/counts and navigation-controller visible/top classes are included.
- Actual view frames in parent coordinates, local bounds, parent-frame and local-bounds rectangles converted into the selected window's coordinate system, safe-area insets and converted safe-area rectangles, affine and 3D layer transforms, hidden/alpha/opaque/clipping state, autoresizing information, child counts, next-responder class and the first controller owner found in a bounded responder walk.
- Installed constraints: endpoint runtime classes and indexed owner/view paths, numeric attributes/relation, multiplier, constant, priority and active state. Layout guides are represented by their class and owning view path, never their identifier. A shared owner path does not identify a particular guide. Constraint identifiers and descriptions are not read. Constraints installed on ancestors appear on those ancestors; this is not an Auto Layout solver dump.
- `UIControl` target **classes** and action selector names, event masks and basic enabled/selected/highlighted state. No targets or actions are invoked. Nil targets are marked as responder-chain queries. Modern `UIAction` handlers, gesture-recognizer targets and private action dispatch are not exhaustively represented by this public target/action API.
- `UITabBar` native frame/bounds geometry, item count, selected index, style, translucency, item positioning/width/spacing, and standard/scroll-edge appearance classes. Appearance output includes effect/layout classes and presence-only flags for colors and background/shadow images; no image data, color descriptions, item titles, text attributes or other item content is recorded.

These are live model-layer rectangles, not presentation-layer animation geometry or proof of visible pixels. The window's own `frameParent` is in its native external coordinate space; its window-coordinate frame/bounds entries are the window bounds. Converted transformed rectangles are axis-aligned bounding boxes and should be interpreted together with the recorded transforms. Hidden/offscreen descendants and retained child controllers are included, so presence in the file does not prove visibility. Geometry may already reflect other enabled tweaks, including this tweak's existing tab styling; “native” identifies UIKit's actual objects and current properties, not an untouched stock-app baseline.

## Bounds and privacy

A capture indexes at most **2,500 view nodes** through depth **40** and visits at most **256 controller nodes** through depth **32**. It records at most **16 installed constraints per view**, **16 targets per control** and **32 target/action entries per control**. Runtime class and selector names are capped at 192 UTF-16 units. The UTF-8 output is bounded below **1 MiB**; whole lines that would exceed the reserved ceiling are replaced with an explicit truncation marker. Node/depth/constraint/action caps and summary flags signal incomplete inspection. A cap reached exactly may conservatively indicate possible omission even when nothing remains. Numeric paths are local to that capture; they are not stable object identities across captures. `unindexed` endpoints may be outside the captured window or omitted by a cap.

Only allowlisted structural properties are formatted. The helper never serializes view/controller/constraint/target descriptions, memory addresses, visible text, label/button/tab titles, accessibility labels or identifiers, usernames, captions, images, URLs, requests, accounts or network state. It does not inspect text-bearing properties, take screenshots, perform networking, open a share sheet, write the pasteboard, or automatically log to the console. Exception reasons are deliberately discarded because they can embed user data or addresses. Structural class/selector names and rectangles still reveal app internals; keep these files local unless you deliberately authorize sharing them through a separate workflow.

## Using the evidence for a future patch

Compare both actual-device FYP snapshots first. Follow the selected controller, its attached view path, ancestor/descendant relationships and stable geometry to propose candidates for the full-page root, video/content region, action rail and creator block. Then compare Inbox/Profile/Settings captures to avoid confusing a shared tab/content wrapper with an FYP-only container. Check the tab controller, the actual `UITabBar` bounds and any existing styling or safe-area effects independently. A private-looking name alone is not evidence of ownership or purpose.

Only a future, separately reviewed patch should move **confirmed containers**, with exact-build guards and validation of both FYP examples and the other native tabs. Do not reposition leaves based on text/identifiers, invent class mappings from these notes, or treat a structural snapshot as proof that gestures, playback or navigation remain correct after a layout change.

**Validation status:** this implementation has been source-reviewed in a non-iOS environment. No actual TikTok/iOS runtime capture, on-device class mapping, geometry validation, protection-attribute verification or FYP layout change is claimed. Those require the exact device/app build and the explicit captures above.
