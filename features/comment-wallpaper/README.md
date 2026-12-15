# Comment-panel wallpaper

## User-facing controls

FireTok Settings → **Comments** offers image selection, opacity from 12% to 80%, and removal. The selected image is stored only in TikTok's Documents directory as `pt_comment_wallpaper.jpg`; the opacity is a local `NSUserDefaults` preference. Image selection uses `PHPickerViewController` and does not request broad Photos-library access. The preference backup includes the opacity but never embeds the image.

## Runtime scope

The implementation runs only in TikTok bundle `com.zhiliaoapp.musically`, version `47.6.0`, build `476038`. It inspects loaded runtime class names—not user-visible comment text—and considers only large `UIView` subclasses whose class name includes `comment` and a container marker (`panel`, `container`, `root`, `sheet`, `list`, `section`, or `contentview`). Names indicating cells, rows, items, avatars, buttons, labels, badges, and icons are excluded. The eligible host must be visible and large enough to plausibly represent a panel.

For a matching host, a noninteractive, accessibility-hidden `UIImageView` is inserted at the back of that host. Only that host's background color and opaque flag are temporarily adjusted so the image can show through; both are restored when the image is removed. Descendant content, controls, gestures, row backgrounds, network requests, and TikTok comment data are not modified. Layout method hooks are installed only on matching classes that directly implement the validated `void layoutSubviews` signature.

## Limitations

TikTok's comment-panel classes are private and may change or use names that do not match the conservative markers. If no eligible host exists, settings still let the user select a local image, but it will not be displayed. Opaque nested surfaces may cover portions of the image; the implementation deliberately does not clear arbitrary child backgrounds. The supported class name was not confirmed against a live 47.6.0 device hierarchy in this development environment. This is a heuristic fallback, not a claim of device validation.

The implementation does not alter moderation, visibility, comment content, viewer tracking, or any account/network state. Use the test matrix in [the device checklist](../../docs/COMMENT_WALLPAPER_TESTS.md) before relying on this feature.
