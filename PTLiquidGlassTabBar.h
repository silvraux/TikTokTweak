// Included by Tweak.xm after the build/signature guards.
// This helper targets only TikTok 47.6.0's verified TTKTabBar container.
#import <math.h>

@interface PTGlassBackdropView : UIView
@property(nonatomic,strong) UIVisualEffectView *materialView;
@property(nonatomic,strong) CAShapeLayer *whiteContour;
@property(nonatomic,strong) CAShapeLayer *whiteFlow;
@property(nonatomic,assign) BOOL darkMaterial;
@property(nonatomic,assign) BOOL whiteFlowRequested;
@property(nonatomic,assign) CGRect edgeLayoutBounds;
- (void)setWhiteFlowEnabled:(BOOL)enabled;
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
        _whiteContour=[CAShapeLayer layer];
        _whiteContour.fillColor=UIColor.clearColor.CGColor;
        _whiteContour.strokeColor=[UIColor colorWithWhite:1 alpha:.20].CGColor;
        _whiteContour.lineWidth=.9;
        [self.layer addSublayer:_whiteContour];
        _whiteFlow=[CAShapeLayer layer];
        _whiteFlow.fillColor=UIColor.clearColor.CGColor;
        _whiteFlow.strokeColor=[UIColor colorWithWhite:1 alpha:.78].CGColor;
        _whiteFlow.lineWidth=1.5;
        _whiteFlow.lineCap=kCALineCapRound;
        _whiteFlow.shadowColor=UIColor.whiteColor.CGColor;
        _whiteFlow.shadowOpacity=.42;
        _whiteFlow.shadowRadius=2.5;
        _whiteFlow.shadowOffset=CGSizeZero;
        _whiteFlow.hidden=YES;
        [self.layer addSublayer:_whiteFlow];
        [self updateDarkMaterial:YES];
    }
    return self;
}
- (void)updateDarkMaterial:(BOOL)dark {
    if (self.materialView.effect && self.darkMaterial==dark) return;
    self.darkMaterial=dark;
    self.materialView.effect=[UIBlurEffect effectWithStyle:dark ? UIBlurEffectStyleSystemUltraThinMaterialDark : UIBlurEffectStyleSystemUltraThinMaterialLight];
    self.materialView.backgroundColor=[UIColor colorWithWhite:1 alpha:dark ? .055 : .035];
    self.layer.borderColor=[UIColor colorWithWhite:dark ? 1 : 0 alpha:dark ? .24 : .14].CGColor;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    self.materialView.frame=self.bounds;
    CGFloat h=CGRectGetHeight(self.bounds);
    self.layer.cornerRadius=h*.5;
    if (CGRectEqualToRect(self.edgeLayoutBounds,self.bounds)) {
        [self updateWhiteFlow];
        return;
    }
    self.edgeLayoutBounds=self.bounds;
    CGRect edgeBounds=CGRectInset(self.bounds,1.2,1.2);
    UIBezierPath *edgePath=[UIBezierPath bezierPathWithRoundedRect:edgeBounds cornerRadius:MAX(0,CGRectGetHeight(edgeBounds)*.5)];
    CGFloat width=CGRectGetWidth(edgeBounds), height=CGRectGetHeight(edgeBounds);
    CGFloat radius=MIN(height*.5,width*.5);
    CGFloat perimeter=2*(width+height-4*radius)+2*(CGFloat)M_PI*radius;
    CGFloat segment=MIN(28,MAX(14,perimeter*.085));
    CGFloat gap=MAX(1,perimeter-segment);
    self.whiteContour.frame=self.bounds;
    self.whiteContour.path=edgePath.CGPath;
    self.whiteFlow.frame=self.bounds;
    self.whiteFlow.path=edgePath.CGPath;
    self.whiteFlow.lineDashPattern=@[@(segment),@(gap)];
    [self.whiteFlow removeAnimationForKey:@"TikTokTweakWhiteEdgeFlow"];
    [self updateWhiteFlow];
}
- (void)setWhiteFlowEnabled:(BOOL)enabled {
    self.whiteFlowRequested=enabled;
    [self updateWhiteFlow];
}
- (void)updateWhiteFlow {
    BOOL shouldAnimate=self.whiteFlowRequested && self.window && !self.hidden && CGRectGetWidth(self.bounds)>0 && !UIAccessibilityIsReduceMotionEnabled();
    if (!shouldAnimate) {
        [self.whiteFlow removeAnimationForKey:@"TikTokTweakWhiteEdgeFlow"];
        self.whiteFlow.hidden=YES;
        return;
    }
    self.whiteFlow.hidden=NO;
    if ([self.whiteFlow animationForKey:@"TikTokTweakWhiteEdgeFlow"]) return;
    CGFloat segment=[self.whiteFlow.lineDashPattern.firstObject doubleValue];
    NSNumber *gapValue=self.whiteFlow.lineDashPattern.count>1 ? self.whiteFlow.lineDashPattern[1] : @0;
    CGFloat gap=gapValue.doubleValue;
    CGFloat period=segment+gap;
    if (period<=0) return;
    CABasicAnimation *flow=[CABasicAnimation animationWithKeyPath:@"lineDashPhase"];
    flow.fromValue=@0;
    flow.toValue=@(-period);
    flow.duration=2.4;
    flow.repeatCount=HUGE_VALF;
    flow.removedOnCompletion=NO;
    flow.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
    [self.whiteFlow addAnimation:flow forKey:@"TikTokTweakWhiteEdgeFlow"];
}
- (void)didMoveToWindow {
    [super didMoveToWindow];
    [self updateWhiteFlow];
}
@end

@interface PTTabBarGlassState : NSObject
@property(nonatomic,strong) PTGlassBackdropView *backdrop;
@property(nonatomic,weak) UIView *nativeBackground;
@property(nonatomic,strong) UIColor *nativeBackgroundColor;
@property(nonatomic,strong) UIVisualEffect *nativeEffect;
@property(nonatomic,assign) BOOL nativeOpaque;
@property(nonatomic,strong) UIColor *hostBackgroundColor;
@property(nonatomic,assign) BOOL hostOpaque;
@property(nonatomic,assign) BOOL applying;
@end
@implementation PTTabBarGlassState
@end

static char PTTabBarGlassStateKey;

static UIView *PTFindExactView(UIView *view, NSString *className) {
    if (!view) return nil;
    if ([NSStringFromClass(view.class) isEqualToString:className]) return view;
    for (UIView *child in view.subviews) {
        UIView *found=PTFindExactView(child,className);
        if (found) return found;
    }
    return nil;
}
static UIView *PTFindTTKTabBar(UIView *view) {
    if (!view) return nil;
    Class tabBarClass=objc_getClass("TTKTabBar");
    if (tabBarClass && [view isKindOfClass:tabBarClass]) return view;
    for (UIView *child in view.subviews) {
        UIView *found=PTFindTTKTabBar(child);
        if (found) return found;
    }
    return nil;
}
static BOOL PTGlassNeedsDarkMaterial(UIView *bar) {
    if (bar.traitCollection.userInterfaceStyle==UIUserInterfaceStyleDark) return YES;
    CGFloat r=0,g=0,b=0,a=0;
    UIColor *color=bar.tintColor;
    if ([color getRed:&r green:&g blue:&b alpha:&a] && a>.05) return .2126*r+.7152*g+.0722*b>.60;
    return YES;
}
static void PTCollectNativeTabControls(UIView *view, NSMutableArray<UIView *> *controls, UIView *ignore) {
    if (!view || view==ignore || view.hidden || view.alpha<.01) return;
    if ([view isKindOfClass:UIControl.class]) [controls addObject:view];
    for (UIView *subview in view.subviews) PTCollectNativeTabControls(subview,controls,ignore);
}
static BOOL PTContainsNativeTabControl(UIView *view, UIView *ignore) {
    if (!view || view==ignore || view.hidden || view.alpha<.01) return NO;
    if ([view isKindOfClass:UIControl.class]) return YES;
    for (UIView *subview in view.subviews)
        if (PTContainsNativeTabControl(subview,ignore)) return YES;
    return NO;
}
static void PTRestoreLiquidGlassTabBar(UIView *bar) {
    PTTabBarGlassState *state=objc_getAssociatedObject(bar,&PTTabBarGlassStateKey);
    if (!state || state.applying) return;
    state.applying=YES;
    [state.backdrop removeFromSuperview];
    if (state.nativeBackground) {
        state.nativeBackground.backgroundColor=state.nativeBackgroundColor;
        if ([state.nativeBackground isKindOfClass:UIVisualEffectView.class]) ((UIVisualEffectView *)state.nativeBackground).effect=state.nativeEffect;
        state.nativeBackground.opaque=state.nativeOpaque;
    }
    Class ttkTabBarClass=objc_getClass("TTKTabBar");
    if (ttkTabBarClass && [bar isKindOfClass:ttkTabBarClass]) {
        bar.backgroundColor=state.hostBackgroundColor;
        bar.opaque=state.hostOpaque;
    }
    objc_setAssociatedObject(bar,&PTTabBarGlassStateKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    state.applying=NO;
}
static BOOL PTIsVerifiedFiveItemTabHost(UIView *bar) {
    if (!bar) return NO;
    Class ttkTabBarClass=objc_getClass("TTKTabBar");
    // TTKTabBar subclasses UITabBar, but its center Create control is not a
    // UITabBarItem. Check the verified custom host before the public branch.
    if (ttkTabBarClass && [bar isKindOfClass:ttkTabBarClass]) {
        NSMutableArray<UIView *> *controls=[NSMutableArray array];
        PTCollectNativeTabControls(bar,controls,nil);
        // The exact TTKTabBar class plus five visible native controls is the
        // verified gate; no control is moved, replaced, or used for hit testing.
        return controls.count>=5;
    }
    if ([bar isKindOfClass:UITabBar.class]) return ((UITabBar *)bar).items.count==5;
    return NO;
}
static void PTApplyLiquidGlassTabBar(UIView *bar) {
    if (!NSThread.isMainThread || !PTIsTargetTikTokBuild()) return;
    PTTabBarGlassState *state=objc_getAssociatedObject(bar,&PTTabBarGlassStateKey);
    if (!PTIsVerifiedFiveItemTabHost(bar)) { PTRestoreLiquidGlassTabBar(bar); return; }
    if (!bar.window || bar.hidden || bar.alpha<.01) {
        [state.backdrop setWhiteFlowEnabled:NO];
        return;
    }
    if (UIAccessibilityIsReduceTransparencyEnabled()) { PTRestoreLiquidGlassTabBar(bar); return; }
    CGFloat width=CGRectGetWidth(bar.bounds), height=CGRectGetHeight(bar.bounds);
    CGFloat activeHeight=height-MAX(0,bar.safeAreaInsets.bottom);
    if (!isfinite(width) || !isfinite(activeHeight) || width<240 || activeHeight<44) { PTRestoreLiquidGlassTabBar(bar); return; }
    if (!state) {
        state=[PTTabBarGlassState new];
        state.backdrop=[PTGlassBackdropView new];
        UIView *background=PTFindExactView(bar,@"TTKTabBarBlurView");
        if (!background) background=PTFindExactView(bar,@"_TtC17TikTokTabBarBasicP33_74EF2DAB8CF3A9784BF86DCCE4B15BC820TabBarBackgroundView");
        state.nativeBackground=background;
        state.nativeBackgroundColor=background.backgroundColor;
        state.nativeOpaque=background.opaque;
        if ([background isKindOfClass:UIVisualEffectView.class]) state.nativeEffect=((UIVisualEffectView *)background).effect;
        state.hostBackgroundColor=bar.backgroundColor;
        state.hostOpaque=bar.opaque;
        objc_setAssociatedObject(bar,&PTTabBarGlassStateKey,state,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    state.applying=YES;
    if (state.nativeBackground) {
        state.nativeBackground.backgroundColor=UIColor.clearColor;
        state.nativeBackground.opaque=NO;
        if ([state.nativeBackground isKindOfClass:UIVisualEffectView.class]) ((UIVisualEffectView *)state.nativeBackground).effect=nil;
    }
    Class ttkTabBarClass=objc_getClass("TTKTabBar");
    if (ttkTabBarClass && [bar isKindOfClass:ttkTabBarClass]) {
        bar.backgroundColor=UIColor.clearColor;
        bar.opaque=NO;
    }
    CGFloat capsuleHeight=MIN(56,MAX(48,activeHeight-4));
    CGRect frame=CGRectMake(12,(activeHeight-capsuleHeight)*.5,width-24,capsuleHeight);
    state.backdrop.frame=frame;
    [state.backdrop updateDarkMaterial:PTGlassNeedsDarkMaterial(bar)];
    // Keep TikTok's native controls and containers untouched. Place the
    // backdrop above any opaque background sibling but below the first direct
    // child that owns a native control. Index zero can be visually invisible
    // when TikTok puts a full-size opaque surface there.
    NSUInteger insertionIndex=bar.subviews.count;
    for (NSUInteger i=0;i<bar.subviews.count;i++) {
        UIView *subview=bar.subviews[i];
        if (subview==state.backdrop) continue;
        if (PTContainsNativeTabControl(subview,state.backdrop)) { insertionIndex=i; break; }
    }
    if (state.backdrop.superview!=bar || [bar.subviews indexOfObject:state.backdrop]!=insertionIndex)
        [bar insertSubview:state.backdrop atIndex:insertionIndex];
    for (UIView *subview in [bar.subviews copy]) {
        if (subview!=state.backdrop && [subview.accessibilityIdentifier isEqualToString:@"TikTokTweakLiquidGlassTabBar"]) [subview removeFromSuperview];
    }
    [state.backdrop setNeedsLayout];
    [state.backdrop layoutIfNeeded];
    [state.backdrop setWhiteFlowEnabled:YES];
    state.applying=NO;
}

static void PTSetLiquidGlassTabBarFlowInView(UIView *view, BOOL enabled) {
    if (!view) return;
    if ([view isKindOfClass:PTGlassBackdropView.class])
        [(PTGlassBackdropView *)view setWhiteFlowEnabled:enabled];
    for (UIView *subview in view.subviews) PTSetLiquidGlassTabBarFlowInView(subview,enabled);
}
static void PTPauseLiquidGlassTabBarAnimations(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(),^{ PTPauseLiquidGlassTabBarAnimations(); });
        return;
    }
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows)
            PTSetLiquidGlassTabBarFlowInView(window,NO);
    }
}

static void PTApplyLiquidGlassTabBarsForController(UIViewController *controller, NSHashTable *visited) {
    if (!controller || [visited containsObject:controller]) return;
    [visited addObject:controller];
    if ([controller isKindOfClass:UITabBarController.class]) {
        UITabBar *bar=((UITabBarController *)controller).tabBar;
        // The controller-owned bar and its five public native items are the
        // only verified target. Unknown/custom containers remain unchanged.
        if (bar.items.count==5) PTApplyLiquidGlassTabBar(bar);
    }
    if ([NSStringFromClass(controller.class) isEqualToString:@"TTKTabBarController_hmd_subfix_"] && controller.isViewLoaded) {
        UIView *bar=PTFindTTKTabBar(controller.view);
        if (bar) PTApplyLiquidGlassTabBar(bar);
    }
    for (UIViewController *child in controller.childViewControllers) PTApplyLiquidGlassTabBarsForController(child,visited);
    PTApplyLiquidGlassTabBarsForController(controller.presentedViewController,visited);
}
static void PTApplyLiquidGlassTabBarInWindow(UIWindow *window) {
    if (!window) return;
    UIView *bar=PTFindTTKTabBar(window);
    if (bar) PTApplyLiquidGlassTabBar(bar);
}
