#import <UIKit/UIKit.h>
#import <objc/runtime.h>

// Tweak.xm still creates its legacy circular profile shortcut. Suppress only
// that specifically identified button when UIKit attaches it; the native
// FireTok row in TikTok's Settings and privacy table remains the entry point.
static IMP PTOriginalButtonDidMoveToWindow = NULL;

static BOOL PTIsTargetTikTokBuild(void) {
    NSDictionary *info = NSBundle.mainBundle.infoDictionary;
    return [NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.zhiliaoapp.musically"] &&
        [info[@"CFBundleShortVersionString"] isEqualToString:@"47.6.0"] &&
        [info[@"CFBundleVersion"] isEqualToString:@"476038"];
}

static void PTFireTokButtonDidMoveToWindow(id self, SEL selector) {
    if (PTOriginalButtonDidMoveToWindow)
        ((void (*)(id, SEL))PTOriginalButtonDidMoveToWindow)(self, selector);

    UIButton *button = (UIButton *)self;
    if (![button.accessibilityIdentifier isEqualToString:@"TikTokTweakProfileQuickControlsButton"]) return;

    button.hidden = YES;
    button.enabled = NO;
    button.accessibilityElementsHidden = YES;
    button.isAccessibilityElement = NO;
}

%ctor {
    @autoreleasepool {
        if (!PTIsTargetTikTokBuild()) return;

        SEL selector = @selector(didMoveToWindow);
        Method inheritedMethod = class_getInstanceMethod(UIButton.class, selector);
        if (!inheritedMethod) return;

        PTOriginalButtonDidMoveToWindow = method_getImplementation(inheritedMethod);
        class_addMethod(UIButton.class, selector, (IMP)PTFireTokButtonDidMoveToWindow,
                       method_getTypeEncoding(inheritedMethod));
    }
}
