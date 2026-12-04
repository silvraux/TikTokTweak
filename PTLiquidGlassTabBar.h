// Included by Tweak.xm after the build/signature guards. No private UIKit selectors.
#import <math.h>

@interface PTGlassBackdropView : UIView
@property(nonatomic,strong) UIVisualEffectView *materialView;
@property(nonatomic,strong) CAShapeLayer *underline;
@property(nonatomic,assign) BOOL darkMaterial;
- (void)updateDarkMaterial:(BOOL)dark;
@end

@implementation PTGlassBackdropView
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.accessibilityIdentifier=@"TikTokTweakLiquidGlassTabBar";
        self.userInteractionEnabled=NO;
        self.isAccessibilityElement=NO;
        self.accessibilityElementsHidden=YES;
        self.backgroundColor=UIColor.clearColor;
        self.opaque=NO;
        self.clipsToBounds=YES;
        self.layer.cornerCurve=kCACornerCurveContinuous;
        self.layer.borderWidth=.65;
        _materialView=[[UIVisualEffectView alloc] initWithEffect:nil];
        _materialView.userInteractionEnabled=NO;
        _materialView.backgroundColor=UIColor.clearColor;
        _materialView.opaque=NO;
        [self addSubview:_materialView];
        _underline=[CAShapeLayer layer];
        _underline.fillColor=UIColor.clearColor.CGColor;
        _underline.lineWidth=2;
        _underline.lineCap=kCALineCapRound;
        _underline.lineJoin=kCALineJoinRound;
        [self.layer addSublayer:_underline];
        [self updateDarkMaterial:YES];
    }
    return self;
}
- (void)updateDarkMaterial:(BOOL)dark {
    if (self.materialView.effect && self.darkMaterial==dark) return;
    self.darkMaterial=dark;
    // A blur-material approximation, not an unsupported private Liquid Glass API.
    self.materialView.effect=[UIBlurEffect effectWithStyle:dark ?
        UIBlurEffectStyleSystemUltraThinMaterialDark : UIBlurEffectStyleSystemUltraThinMaterialLight];
    self.layer.borderColor=[UIColor colorWithWhite:dark ? 1 : 0 alpha:dark ? .24 : .14].CGColor;
    self.underline.strokeColor=[UIColor colorWithWhite:dark ? 1 : .12 alpha:.78].CGColor;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    self.materialView.frame=self.bounds;
    CGFloat w=CGRectGetWidth(self.bounds), h=CGRectGetHeight(self.bounds);
    self.layer.cornerRadius=h*.5;
    CGFloat inset=MIN(26,w*.15), y=MAX(2,h-7);
    UIBezierPath *path=[UIBezierPath bezierPath];
    [path moveToPoint:CGPointMake(inset,y)];
    [path addCurveToPoint:CGPointMake(w-inset,y)
           controlPoint1:CGPointMake(w*.32,h-2)
           controlPoint2:CGPointMake(w*.68,h-2)];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.underline.frame=self.bounds;
    self.underline.path=path.CGPath;
    [CATransaction commit];
}
@end

@interface PTTabBarGlassState : NSObject
@property(nonatomic,strong) UITabBarAppearance *standardAppearance;
@property(nonatomic,strong) UITabBarAppearance *scrollEdgeAppearance;
@property(nonatomic,strong) UIImage *backgroundImage;
@property(nonatomic,strong) UIImage *shadowImage;
@property(nonatomic,strong) UIColor *backgroundColor;
@property(nonatomic,strong) UIColor *barTintColor;
@property(nonatomic,assign) BOOL translucent;
@property(nonatomic,assign) BOOL opaque;
@property(nonatomic,assign) BOOL applying;
@property(nonatomic,strong) PTGlassBackdropView *backdrop;
@end
@implementation PTTabBarGlassState
@end

@interface PTTabBarGlassOwner : NSObject
@property(nonatomic,weak) UITabBarController *controller;
@end
@implementation PTTabBarGlassOwner
@end

static char PTTabBarGlassOwnerKey;
static char PTTabBarGlassStateKey;
static char PTTabBarLayoutHookKey;
static void PTApplyLiquidGlassTabBar(UITabBar *tabBar);
static BOOL PTGlassColorIsClear(UIColor *color);
static BOOL PTGlassAppearanceIsTransparent(UITabBarAppearance *appearance);
static UITabBarAppearance *PTGlassRestoreAppearance(UITabBarAppearance *current, UITabBarAppearance *native) {
    if (!PTGlassAppearanceIsTransparent(current)) return current;
    UITabBarAppearance *restored=[current copy];
    restored.backgroundEffect=native.backgroundEffect;
    restored.backgroundColor=native.backgroundColor;
    restored.backgroundImage=native.backgroundImage;
    restored.shadowColor=native.shadowColor;
    restored.shadowImage=native.shadowImage;
    return restored;
}

static void PTRestoreLiquidGlassTabBar(UITabBar *tabBar) {
    PTTabBarGlassState *state=objc_getAssociatedObject(tabBar,&PTTabBarGlassStateKey);
    if (!state || state.applying) return;
    state.applying=YES;
    [state.backdrop removeFromSuperview];
    // Restore only tweak-owned backgrounds, retaining current native item attributes.
    tabBar.standardAppearance=PTGlassRestoreAppearance(tabBar.standardAppearance,state.standardAppearance);
    if (tabBar.scrollEdgeAppearance) tabBar.scrollEdgeAppearance=state.scrollEdgeAppearance ?
        PTGlassRestoreAppearance(tabBar.scrollEdgeAppearance,state.scrollEdgeAppearance) : nil;
    if (tabBar.backgroundImage && CGSizeEqualToSize(tabBar.backgroundImage.size,CGSizeZero)) tabBar.backgroundImage=state.backgroundImage;
    if (tabBar.shadowImage && CGSizeEqualToSize(tabBar.shadowImage.size,CGSizeZero)) tabBar.shadowImage=state.shadowImage;
    if (PTGlassColorIsClear(tabBar.backgroundColor)) tabBar.backgroundColor=state.backgroundColor;
    if (PTGlassColorIsClear(tabBar.barTintColor)) tabBar.barTintColor=state.barTintColor;
    if (tabBar.translucent) tabBar.translucent=state.translucent;
    if (!tabBar.opaque) tabBar.opaque=state.opaque;
    objc_setAssociatedObject(tabBar,&PTTabBarGlassStateKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
static void PTInstallTabBarLayoutHook(UITabBar *tabBar) {
    // Hook only the real UITabBar subclass returned by a native controller.
    Class cls=object_getClass(tabBar);
    if (!cls || [objc_getAssociatedObject(cls,&PTTabBarLayoutHookKey) boolValue]) return;
    SEL selector=@selector(layoutSubviews);
    Method method=class_getInstanceMethod(cls,selector);
    if (!PTMethodHasSimpleSignature(method,'v')) return;
    IMP original=method_getImplementation(method);
    if (!original) return;
    IMP wrapper=imp_implementationWithBlock(^(UITabBar *bar) {
        ((void(*)(id,SEL))original)(bar,selector);
        PTApplyLiquidGlassTabBar(bar);
    });
    if (!wrapper) return;
    Method direct=PTDirectMethod(cls,selector);
    if (direct) method_setImplementation(direct,wrapper);
    else if (!class_addMethod(cls,selector,wrapper,method_getTypeEncoding(method))) {
        imp_removeBlock(wrapper);
        return;
    }
    objc_setAssociatedObject(cls,&PTTabBarLayoutHookKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
static BOOL PTGlassColorIsClear(UIColor *color) {
    return color && CGColorGetAlpha(color.CGColor)<.001;
}
static UITabBarAppearance *PTGlassTransparentAppearance(UITabBarAppearance *native) {
    UITabBarAppearance *appearance=[native copy];
    if (!appearance) return nil;
    // Do not replace TikTok's icon/title attributes with UIKit defaults.
    appearance.backgroundEffect=nil;
    appearance.backgroundColor=UIColor.clearColor;
    appearance.backgroundImage=[UIImage new];
    appearance.shadowColor=UIColor.clearColor;
    appearance.shadowImage=[UIImage new];
    return appearance;
}
static BOOL PTGlassAppearanceIsTransparent(UITabBarAppearance *appearance) {
    return appearance && !appearance.backgroundEffect && PTGlassColorIsClear(appearance.backgroundColor) &&
        PTGlassColorIsClear(appearance.shadowColor) && appearance.backgroundImage &&
        CGSizeEqualToSize(appearance.backgroundImage.size,CGSizeZero) && appearance.shadowImage &&
        CGSizeEqualToSize(appearance.shadowImage.size,CGSizeZero);
}
static BOOL PTGlassNeedsDarkMaterial(UITabBar *tabBar) {
    // Follow native foreground contrast, without changing native icon or text colors.
    UIColor *foreground=tabBar.standardAppearance.stackedLayoutAppearance.normal.iconColor ?:
        tabBar.unselectedItemTintColor ?: tabBar.tintColor;
    CGFloat r=0,g=0,b=0,a=0;
    if ([[foreground resolvedColorWithTraitCollection:tabBar.traitCollection] getRed:&r green:&g blue:&b alpha:&a] && a>.05)
        return .2126*r+.7152*g+.0722*b>.60;
    return tabBar.barStyle==UIBarStyleBlack || tabBar.traitCollection.userInterfaceStyle==UIUserInterfaceStyleDark;
}
static void PTApplyLiquidGlassTabBar(UITabBar *tabBar) {
    if (!NSThread.isMainThread || !PTIsTargetTikTokBuild() || ![tabBar isKindOfClass:UITabBar.class]) return;
    PTTabBarGlassState *state=objc_getAssociatedObject(tabBar,&PTTabBarGlassStateKey);
    if (state.applying) return;
    PTTabBarGlassOwner *registration=objc_getAssociatedObject(tabBar,&PTTabBarGlassOwnerKey);
    UITabBarController *owner=registration.controller;
    if (!owner || !owner.isViewLoaded || owner.tabBar!=tabBar) {
        PTRestoreLiquidGlassTabBar(tabBar);
        return;
    }
    // Unknown/custom navigation and accessibility fallback retain their native appearance.
    if (tabBar.items.count!=5 || UIAccessibilityIsReduceTransparencyEnabled()) {
        PTRestoreLiquidGlassTabBar(tabBar);
        return;
    }
    if (tabBar.hidden || !tabBar.window || tabBar.alpha<.01) return;
    CGRect bounds=tabBar.bounds;
    CGFloat activeHeight=CGRectGetHeight(bounds)-tabBar.safeAreaInsets.bottom;
    if (!isfinite(activeHeight) || !isfinite(CGRectGetWidth(bounds)) || activeHeight<32 || CGRectGetWidth(bounds)<160) {
        PTRestoreLiquidGlassTabBar(tabBar);
        return;
    }
    PTInstallTabBarLayoutHook(tabBar);
    if (!state) {
        state=[PTTabBarGlassState new];
        state.standardAppearance=[tabBar.standardAppearance copy];
        state.scrollEdgeAppearance=[tabBar.scrollEdgeAppearance copy];
        state.backgroundImage=tabBar.backgroundImage;
        state.shadowImage=tabBar.shadowImage;
        state.backgroundColor=tabBar.backgroundColor;
        state.barTintColor=tabBar.barTintColor;
        state.translucent=tabBar.translucent;
        state.opaque=tabBar.opaque;
        state.backdrop=[[PTGlassBackdropView alloc] initWithFrame:CGRectZero];
        objc_setAssociatedObject(tabBar,&PTTabBarGlassStateKey,state,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    state.applying=YES;
    if (!PTGlassAppearanceIsTransparent(tabBar.standardAppearance)) {
        state.standardAppearance=[tabBar.standardAppearance copy];
        tabBar.standardAppearance=PTGlassTransparentAppearance(tabBar.standardAppearance);
    }
    UITabBarAppearance *edge=tabBar.scrollEdgeAppearance;
    if (!PTGlassAppearanceIsTransparent(edge)) {
        state.scrollEdgeAppearance=[edge copy];
        tabBar.scrollEdgeAppearance=PTGlassTransparentAppearance(edge ?: tabBar.standardAppearance);
    }
    if (!tabBar.backgroundImage || !CGSizeEqualToSize(tabBar.backgroundImage.size,CGSizeZero)) {
        state.backgroundImage=tabBar.backgroundImage;
        tabBar.backgroundImage=[UIImage new];
    }
    if (!tabBar.shadowImage || !CGSizeEqualToSize(tabBar.shadowImage.size,CGSizeZero)) {
        state.shadowImage=tabBar.shadowImage;
        tabBar.shadowImage=[UIImage new];
    }
    if (!PTGlassColorIsClear(tabBar.backgroundColor)) {
        state.backgroundColor=tabBar.backgroundColor;
        tabBar.backgroundColor=UIColor.clearColor;
    }
    if (!PTGlassColorIsClear(tabBar.barTintColor)) {
        state.barTintColor=tabBar.barTintColor;
        tabBar.barTintColor=UIColor.clearColor;
    }
    if (!tabBar.translucent) { state.translucent=NO; tabBar.translucent=YES; }
    if (tabBar.opaque) { state.opaque=YES; tabBar.opaque=NO; }
    PTGlassBackdropView *glass=state.backdrop;
    CGFloat height=MIN(64,activeHeight-4);
    CGRect frame=CGRectMake(CGRectGetMinX(bounds)+12,CGRectGetMinY(bounds)+(activeHeight-height)*.5,
        CGRectGetWidth(bounds)-24,height);
    if (!CGRectEqualToRect(glass.frame,frame)) glass.frame=frame;
    [glass updateDarkMaterial:PTGlassNeedsDarkMaterial(tabBar)];
    if (glass.superview!=tabBar) [tabBar insertSubview:glass atIndex:0];
    else if (tabBar.subviews.firstObject!=glass) [tabBar sendSubviewToBack:glass];
    [glass setNeedsLayout];
    state.applying=NO;
}
static void PTApplyLiquidGlassTabBarsForController(UIViewController *controller, NSHashTable *visited) {
    if (!controller || [visited containsObject:controller]) return;
    [visited addObject:controller];
    if ([controller isKindOfClass:UITabBarController.class] && controller.isViewLoaded) {
        UITabBarController *owner=(UITabBarController *)controller;
        UITabBar *bar=owner.tabBar;
        if ([bar isKindOfClass:UITabBar.class]) {
            PTTabBarGlassOwner *registration=objc_getAssociatedObject(bar,&PTTabBarGlassOwnerKey);
            if (!registration) {
                registration=[PTTabBarGlassOwner new];
                objc_setAssociatedObject(bar,&PTTabBarGlassOwnerKey,registration,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
            registration.controller=owner;
            PTApplyLiquidGlassTabBar(bar);
        }
    }
    for (UIViewController *child in controller.childViewControllers)
        PTApplyLiquidGlassTabBarsForController(child,visited);
    PTApplyLiquidGlassTabBarsForController(controller.presentedViewController,visited);
}
