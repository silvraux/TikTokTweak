# Comment-wallpaper device checklist

Test only on TikTok iOS 47.6.0 build 476038 with the matching arm64 tweak package. A hosted compile and static repository tests do not establish runtime compatibility.

1. Install the package, fully quit and relaunch TikTok, and open FireTok Settings → Comments.
2. Choose a still image. Confirm the settings row reports it as set, then open a post's comment panel.
3. Confirm the image appears behind the panel only; comment rows, composer, close/send buttons, scrolling, taps, and accessibility remain interactive and readable.
4. Adjust opacity to the minimum, midpoint, and maximum. Confirm no duplicate image views appear during panel resizing, rotation, scrolling, or dismiss/reopen.
5. Remove the image. Confirm the panel's original background returns. Repeat after selecting a replacement image and after app background/foreground.
6. Test light and dark appearance, Reduce Transparency, a long comment list, and a panel presented over video. Confirm non-comment screens do not receive the image.
7. If the feature does not activate, use the local diagnostics tool to inspect the current view tree; do not broaden class matching or clear descendant backgrounds without reviewing evidence.

Record device model, iOS version, TikTok version/build, package commit, and pass/fail for each item. Do not attach screenshots or diagnostic captures containing personal information unless you intend to share them.
