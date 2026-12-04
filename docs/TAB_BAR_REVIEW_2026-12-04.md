# TikTok 47.6.0 Liquid Glass Tab-Bar Review

Date: 2026-12-04
Target: TikTok iOS 47.6.0 / build 476038
Repository: `silvraux/TikTokTweak`

## Review conclusion

The two branches do not contain two independent tab-bar implementations. `main` contains the Liquid Glass work through `8f01877`; `fix/fyp-safe-layout-glass` is one commit ahead of `main` and adds the guarded black Maps tab. Its tab-bar helper is otherwise the same strategy. The Maps branch should not be used as the debugging baseline because it changes unrelated FYP UI and does not improve tab-bar discovery.

The most credible runtime failure is discovery and lifecycle matching, not compilation. The current code requires the live object to have the exact class string `TTKTabBar`, searches only below the custom controller's loaded view, and installs hooks only on the base class. UIKit/TikTok can expose a dynamically subclassed or KVO-backed instance whose `isKindOfClass:` relationship remains valid while its runtime class string differs. TikTok can also reparent or recreate the bar after the controller walk. In either case, the code can compile and silently skip the visual effect.

The supplied hierarchy capture confirms the root controller and a `TTKTabBar` constraint reference, but it does not contain a complete expanded `VIEW ... class=TTKTabBar` record. The capture itself says it is a structural snapshot and warns that roles are not verified class mappings. Therefore it is evidence that TikTok laid out an object named `TTKTabBar`, but not proof that the tweak found the same live instance at the moment it applied the backdrop.

## Branch review

`main` is at `8f01877` and includes commits `a526d61` and `8f01877`. The first custom-host change added support for `TTKTabBar` and gated it on five descendant controls. The second relaxed the count to five or more, added a tint, and retried from `didMoveToWindow`.

`fix/fyp-safe-layout-glass` is at `5ed472a` and differs from `main` by one large `Tweak.xm` commit, `Add guarded black FireTok Maps tab`. It retains the same exact-class `TTKTabBar` strategy and adds a Maps button to the FYP. It is not a better tab-bar fix and violates the requested debugging scope because it changes unrelated FYP UI. No tab-bar code from that branch should be promoted as part of this fix.

Positive patterns in both branches include preserving TikTok-owned controls, making the backdrop non-interactive and accessibility-hidden, keeping it behind native controls, saving native appearance state for Reduce Transparency, and avoiding guessed extra controls on the custom bar.

## External evidence

Apple's `UIVisualEffectView` documentation confirms that the effect depends on content layered behind the view and warns that partial alpha on the effect view or its superviews can make effects look incorrect or not appear. It also recommends using the effect view's `contentView` for subviews. This supports keeping the effect view opaque at the view level, non-interactive, and attached to a verified live hierarchy rather than treating a successful allocation as proof of rendering. [1]

A public GitHits Objective-C example for tab-bar decoration uses an associated object, a non-interactive decoration view, and insertion inside the relevant visual-effect content at index zero. This supports the project's duplicate protection and native-control preservation, but it does not prove TikTok's private container has the same subview structure. [2]

A public runtime-hook example recommends discovering views with `isKindOfClass:` and installing hooks against the class reported by the live object rather than identifying or modifying KVO private subclasses by name. That pattern directly matches the likely failure mode here: exact `NSStringFromClass(view.class)` checks are brittle when the live instance is dynamically subclassed. [3]

The Reddit Liquid Glass tweak discussion is evidence that third-party Liquid Glass implementations have app-specific performance and compatibility limitations, but it contains no TikTok-specific class or tab-bar evidence. It should not be used to infer that TikTok 47.6.0 changed its internals. [4]

The public `haoict/tiktok-god` repository is a historical TikTok tweak for iOS 12–14. Its README documents version-specific support but contains no `TTKTabBar` or current 47.6.0 tab-bar implementation. It is useful evidence that public TikTok tweaks age with private class changes, not evidence for the current class hierarchy. [5]

TikTok's current App Store page reports version 47.9.0, while the target is 47.6.0. That confirms public release metadata is ahead of the target build, but the App Store page does not expose private view classes or prove what changed between 47.6.0 and 47.9.0. [6]

No reliable public source was found that documents `TTKTabBarController_hmd_subfix_`, the exact 47.6.0 `TTKTabBar` implementation, or a TikTok-specific Liquid Glass hook. The external research therefore supports runtime-discovery hardening but cannot establish a confirmed TikTok code change.

## Focused change made

The focused fix in this working tree:

- discovers `TTKTabBar` with `isKindOfClass:` instead of requiring an exact class-string match;
- accepts KVO/dynamic subclasses while retaining the verified `TTKTabBar` superclass gate;
- searches the live active window as a fallback after the controller traversal, covering reparented or recreated bars;
- preserves the five-or-more-visible-control gate for the custom host;
- does not move, replace, or add controls to the custom TikTok bar;
- does not touch FYP layout, subtitles, Search overlay, profile layout, or the Maps branch.

This is a build-level diagnosis and fix. It is not yet an on-device validation. The next device test should confirm that the backdrop accessibility identifier `TikTokTweakLiquidGlassTabBar` exists under the live `TTKTabBar`, remains attached after navigation, and is visible above any opaque TikTok-owned background surface.

## References

[1]: https://developer.apple.com/documentation/uikit/uivisualeffectview "Apple UIVisualEffectView documentation"
[2]: https://github.com/ouyrp/KZWFoundation/blob/149f56c31e7db1fac4dc7ddc92e4427e120ccc0f/KZWFoundation/Classes/Category/UITabBar%2BCustomBadge.m "Public Objective-C UITabBar decoration example"
[3]: https://github.com/ChrisGrant/beautify-ios/blob/7cc023a209438efe1abb9f8a8c8b4d07587e2464/Pod/Classes/BYBeautify.m "Public runtime view-hook example"
[4]: https://www.reddit.com/r/jailbreak/comments/1sjes18/update_on_liquid_glass_tweak/ "Reddit Liquid Glass tweak discussion"
[5]: https://github.com/haoict/tiktok-god "Public historical TikTok tweak repository"
[6]: https://apps.apple.com/us/app/tiktok-videos-music-live/id835599320 "TikTok App Store listing"
