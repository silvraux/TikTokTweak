# TikTokTweak — Parallel IPA local-tools prototype

This branch replaces the previous guessed private-selector swizzles with a Logos constructor only (`%ctor`) and a local overlay menu. It intentionally contains no `%hook` blocks and makes no TikTok server requests.

## Build

The Theos target is arm64/iOS 15+ and compiles `Tweak.xm`. GitHub Actions packages the tweak for the configured TikTok bundle identifier.

## Implemented local actions

The menu exposes 29 numbered actions: photo selection and local wallpaper preview; opacity; map web view and shortcut; local visual story-ring, banner/GIF, verified-style and +99 previews; theme and menu controls; feature search and ordering; hideable launcher and three-finger reopen; reduced-motion and haptics preferences; brightness shortcut; JSON settings import/export; reset; runtime diagnostics; safe mode; local region label; and on-device username suggestions.

## Important limits

This prototype does not inject into TikTok's private inbox, profile, story-ring, settings, or FYP toolbar cells. The image, badge, banner, count, and region are displayed as local previews/overlays; they do not alter TikTok server data and are not visible to other accounts. The OSM button is a floating local shortcut, not a native TikTok toolbar item. The “location” item explains the permission limitation and does not access location. Username suggestions are generated on-device and are not checked or claimed automatically. TikTok version compatibility and behavior inside the ESign-loaded app require device testing; a successful CI build proves compilation/package creation, not that the injection or app UI integration works.
