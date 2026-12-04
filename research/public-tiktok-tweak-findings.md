# Public TikTok tweak implementation audit

Date: 2026-12-04

## Sources reviewed

- https://github.com/haoict/tiktok-god
- https://raw.githubusercontent.com/haoict/tiktok-god/master/Tweak.xm
- https://github.com/raulsaeed/BHTikTokPlusPlus
- https://raw.githubusercontent.com/raulsaeed/BHTikTokPlusPlus/main/Tweak.x
- https://github.com/kunihir0/DouX
- https://api.github.com/repos/kunihir0/DouX/contents/hooks
- https://github.com/SysAdminDoc/hushfeed
- https://github.com/topics/ios-tweak
- https://github.com/wokejacqueline/TikTok

## Relevant findings

1. The public iOS tweaks use exact TikTok class hooks rather than broad screen-coordinate scans. TikTok God hooks `AWEFeedContainerViewController`, `AWEPlayInteractionViewController`, and `AWEPlayVideoPlayerController`; its UI additions are installed in `viewDidLoad` or explicit lifecycle methods. Source: https://raw.githubusercontent.com/haoict/tiktok-god/master/Tweak.xm
2. BHTikTok++ uses exact class hooks and lifecycle/layout methods, including `TTKProfileRootView -layoutSubviews`, and adds controls using native view/controller ownership. Source: https://raw.githubusercontent.com/raulsaeed/BHTikTokPlusPlus/main/Tweak.x
3. DouX is a large current TikTok project, but its public README and hook directory document feature hooks rather than a verified iOS 47.6 FYP layout implementation. It reinforces that version/build compatibility and restart/install mode matter. Sources: https://github.com/kunihir0/DouX and https://api.github.com/repos/kunihir0/DouX/contents/hooks
4. Hushfeed is Android/Morphe for TikTok 48.0.4, not an iOS runtime source, so it is not a direct implementation reference. Its AMOLED dark-theme concept is separate from our iOS hook. Source: https://github.com/SysAdminDoc/hushfeed
5. The TikTok UI clone is not a runtime tweak and provides no evidence for private iOS class behavior. Source: https://github.com/wokejacqueline/TikTok

## Implication for TikTokTweak

The current project already has the right general safety direction (exact runtime classes and local lifecycle hooks), but the FYP path must be attached to a TikTok-owned feed interaction controller/view lifecycle that is guaranteed to run after the native stack's own layout. A pure `UIView` transform can be overwritten by TikTok's constraint/layout code. The supplied hierarchy shows native stacks have many active constraints, including parent/child constraints on `TTKFeedInteractionStackView`; therefore a successful compile and a one-shot transform are not runtime proof. The next implementation should instrument or hook the exact feed interaction controller/root layout path, verify the mutation with a local-only diagnostic marker/geometry capture, and only then ship a package.
