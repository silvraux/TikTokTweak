#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <math.h>

// Keep the enhancements scoped to the exact TikTok build this tweak supports.
static BOOL PTEnhancementsTargetBuild(void) {
    NSDictionary *info=NSBundle.mainBundle.infoDictionary;
    return [NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.zhiliaoapp.musically"] &&
        [info[@"CFBundleShortVersionString"] isEqualToString:@"47.6.0"] &&
        [info[@"CFBundleVersion"] isEqualToString:@"476038"];
}

static __weak UIImageView *PTActiveInboxWallpaperView=nil;
static IMP PTOriginalEnhancementSetAlpha=NULL;
static IMP PTOriginalEnhancementSetBackgroundColor=NULL;
static IMP PTOriginalEnhancementTabBarLayout=NULL;

static BOOL PTViewBelongsToInboxController(UIView *view) {
    if (!view) return NO;
    UIResponder *responder=view;
    while (responder) {
        if ([responder isKindOfClass:UIViewController.class] &&
            [NSStringFromClass(((UIViewController *)responder).class) isEqualToString:@"TTKInboxWidgetViewController"]) {
            UIViewController *controller=(UIViewController *)responder;
            return controller.isViewLoaded && controller.view.window && controller.view.window==view.window;
        }
        responder=responder.nextResponder;
    }
    return NO;
}

static BOOL PTShouldClearInboxSurface(UIView *view) {
    UIImageView *wallpaper=PTActiveInboxWallpaperView;
    if (!wallpaper || wallpaper.hidden || wallpaper.alpha<=.01 || !wallpaper.window || view.window!=wallpaper.window) return NO;
    if ([view isKindOfClass:UIImageView.class] || [view isKindOfClass:UILabel.class] ||
        [view isKindOfClass:UIControl.class] || [view isKindOfClass:UITabBar.class]) return NO;
    return PTViewBelongsToInboxController(view);
}

static void PTEnhancementSetAlphaHook(id self, SEL _cmd, CGFloat alpha) {
    UIView *view=(UIView *)self;
    BOOL isInboxWallpaper=[view isKindOfClass:UIImageView.class] &&
        [view.accessibilityIdentifier isEqualToString:@"TikTokTweakInboxWallpaper"];
    if (isInboxWallpaper) {
        PTActiveInboxWallpaperView=(UIImageView *)view;
        // A fully opaque image removes native surface colors beneath it. Chat
        // labels, avatars, controls and touch targets remain in their normal layers.
        alpha=1.0;
    }
    if (PTOriginalEnhancementSetAlpha)
        ((void(*)(id,SEL,CGFloat))PTOriginalEnhancementSetAlpha)(self,_cmd,alpha);
}

static void PTEnhancementSetBackgroundColorHook(id self, SEL _cmd, UIColor *color) {
    UIView *view=(UIView *)self;
    if (PTShouldClearInboxSurface(view)) color=UIColor.clearColor;
    if (PTOriginalEnhancementSetBackgroundColor)
        ((void(*)(id,SEL,id))PTOriginalEnhancementSetBackgroundColor)(self,_cmd,color);
}

static UIView *PTFindLiquidGlassBackdrop(UIView *view) {
    if (!view) return nil;
    if ([view.accessibilityIdentifier isEqualToString:@"TikTokTweakLiquidGlassTabBar"]) return view;
    for (UIView *child in view.subviews) {
        UIView *found=PTFindLiquidGlassBackdrop(child);
        if (found) return found;
    }
    return nil;
}

static CAShapeLayer *PTFindFlowingLEDLayer(UIView *backdrop) {
    for (CALayer *layer in backdrop.layer.sublayers)
        if ([layer.name isEqualToString:@"TikTokTweakFlowingBlueLED"]) return (CAShapeLayer *)layer;
    return nil;
}

static void PTUpdateFlowingTabBarLED(UIView *bar) {
    UIView *backdrop=PTFindLiquidGlassBackdrop(bar);
    if (!backdrop || CGRectIsEmpty(backdrop.bounds)) return;

    CAShapeLayer *led=PTFindFlowingLEDLayer(backdrop);
    if (!led) {
        led=[CAShapeLayer layer];
        led.name=@"TikTokTweakFlowingBlueLED";
        led.fillColor=UIColor.clearColor.CGColor;
        led.strokeColor=[UIColor colorWithRed:.48 green:.84 blue:1 alpha:.98].CGColor;
        led.lineWidth=2.2;
        led.lineCap=kCALineCapRound;
        led.lineJoin=kCALineJoinRound;
        led.shadowColor=[UIColor colorWithRed:.28 green:.72 blue:1 alpha:1].CGColor;
        led.shadowOpacity=.85;
        led.shadowRadius=5;
        led.shadowOffset=CGSizeZero;
        led.contentsScale=UIScreen.mainScreen.scale;
        [backdrop.layer addSublayer:led];
    }

    CGRect track=CGRectInset(backdrop.bounds,2.1,2.1);
    CGFloat radius=MAX(0,CGRectGetHeight(track)*.5);
    led.frame=backdrop.bounds;
    led.path=[UIBezierPath bezierPathWithRoundedRect:track cornerRadius:radius].CGPath;
    led.hidden=UIAccessibilityIsReduceTransparencyEnabled();
    if (led.hidden) {
        [led removeAllAnimations];
        return;
    }
    if (UIAccessibilityIsReduceMotionEnabled()) {
        [led removeAnimationForKey:@"PTFlowingLEDStart"];
        [led removeAnimationForKey:@"PTFlowingLEDEnd"];
        led.strokeStart=.43;
        led.strokeEnd=.57;
        return;
    }
    if (![led animationForKey:@"PTFlowingLEDStart"]) {
        CABasicAnimation *start=[CABasicAnimation animationWithKeyPath:@"strokeStart"];
        start.fromValue=@0;
        start.toValue=@.84;
        start.duration=4.2;
        start.repeatCount=HUGE_VALF;
        start.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
        [led addAnimation:start forKey:@"PTFlowingLEDStart"];

        CABasicAnimation *end=[CABasicAnimation animationWithKeyPath:@"strokeEnd"];
        end.fromValue=@.16;
        end.toValue=@1;
        end.duration=4.2;
        end.repeatCount=HUGE_VALF;
        end.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
        [led addAnimation:end forKey:@"PTFlowingLEDEnd"];
    }
}

static void PTEnhancementTabBarLayoutHook(id self, SEL _cmd) {
    if (PTOriginalEnhancementTabBarLayout)
        ((void(*)(id,SEL))PTOriginalEnhancementTabBarLayout)(self,_cmd);
    PTUpdateFlowingTabBarLED((UIView *)self);
}

static BOOL PTClassHasOwnMethod(Class cls, SEL selector) {
    unsigned int count=0;
    Method *methods=class_copyMethodList(cls,&count);
    BOOL found=NO;
    for (unsigned int i=0;i<count;i++) {
        if (method_getName(methods[i])==selector) { found=YES; break; }
    }
    free(methods);
    return found;
}

static void PTInstallVisualEnhancementHooks(void) {
    if (!PTEnhancementsTargetBuild()) return;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        Method alphaMethod=class_getInstanceMethod(UIView.class,@selector(setAlpha:));
        if (alphaMethod)
            PTOriginalEnhancementSetAlpha=method_setImplementation(alphaMethod,(IMP)PTEnhancementSetAlphaHook);

        Method backgroundMethod=class_getInstanceMethod(UIView.class,@selector(setBackgroundColor:));
        if (backgroundMethod)
            PTOriginalEnhancementSetBackgroundColor=method_setImplementation(backgroundMethod,(IMP)PTEnhancementSetBackgroundColorHook);
    });

    Class tabBarClass=objc_getClass("TTKTabBar");
    SEL layoutSelector=@selector(layoutSubviews);
    if (!tabBarClass || PTClassHasOwnMethod(tabBarClass,sel_registerName("pt_flowingLEDHookInstalled"))) return;
    Method layoutMethod=class_getInstanceMethod(tabBarClass,layoutSelector);
    if (!layoutMethod) return;
    if (PTClassHasOwnMethod(tabBarClass,layoutSelector)) {
        PTOriginalEnhancementTabBarLayout=method_setImplementation(layoutMethod,(IMP)PTEnhancementTabBarLayoutHook);
    } else if (class_addMethod(tabBarClass,layoutSelector,(IMP)PTEnhancementTabBarLayoutHook,method_getTypeEncoding(layoutMethod))) {
        PTOriginalEnhancementTabBarLayout=method_getImplementation(layoutMethod);
    }
    // A private marker prevents a repeated installer from wrapping the hook.
    class_addMethod(tabBarClass,sel_registerName("pt_flowingLEDHookInstalled"),(IMP)PTEnhancementTabBarLayoutHook,"v@:");
}

%ctor {
    PTInstallVisualEnhancementHooks();
}
