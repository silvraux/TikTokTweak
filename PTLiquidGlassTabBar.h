// Included by Tweak.xm after the build/signature guards.
// This helper targets only TikTok 47.6.0's verified TTKTabBar container.
#import <math.h>

@interface PTGlassBackdropView : UIView
@property(nonatomic,strong) UIVisualEffectView *materialView;
@property(nonatomic,strong) CAShapeLayer *ledRim;
@property(nonatomic,strong) CAShapeLayer *ledChase;
@property(nonatomic,strong) CAGradientLayer *rgbFlow;
@property(nonatomic,strong) CAShapeLayer *rgbMask;
@property(nonatomic,assign) BOOL darkMaterial;
- (void)updateDarkMaterial:(BOOL)dark;
@end

@interface PTFireTokTabButton : UIButton
@end

@implementation PTFireTokTabButton
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.accessibilityIdentifier=@"TikTokTweakFireTokTabButton";
        self.accessibilityLabel=@"FireTok local settings";
        self.accessibilityTraits=UIAccessibilityTraitButton;
        self.layer.cornerCurve=kCACornerCurveContinuous;
        self.layer.cornerRadius=18;
        self.layer.borderWidth=.7;
        self.layer.borderColor=[UIColor colorWithRed:1 green:.55 blue:.70 alpha:.72].CGColor;
        self.backgroundColor=[UIColor colorWithRed:.86 green:.02 blue:.25 alpha:.90];
        [self setTitle:@"✦\nFireTok" forState:UIControlStateNormal];
        self.titleLabel.numberOfLines=2;
        self.titleLabel.textAlignment=NSTextAlignmentCenter;
        self.titleLabel.font=[UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];
        [self setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
        [self addTarget:self action:@selector(pt_fireTokTapped:) forControlEvents:UIControlEventTouchUpInside];
    }
    return self;
}
- (void)pt_fireTokTapped:(__unused id)sender {
    [[NSNotificationCenter defaultCenter] postNotificationName:@"TikTokTweakFireTokTabTapped" object:nil];
}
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
        // Light-blue LED: soft rim glow plus a chased highlight flowing around the capsule.
        _ledRim=[CAShapeLayer layer];
        _ledRim.fillColor=UIColor.clearColor.CGColor;
        _ledRim.strokeColor=[UIColor colorWithRed:.42 green:.84 blue:1 alpha:.40].CGColor;
        _ledRim.lineWidth=1;
        _ledRim.shadowColor=[UIColor colorWithRed:.36 green:.80 blue:1 alpha:1].CGColor;
        _ledRim.shadowOpacity=.55;
        _ledRim.shadowRadius=4;
        _ledRim.shadowOffset=CGSizeZero;
        [self.layer addSublayer:_ledRim];
        _ledChase=[CAShapeLayer layer];
        _ledChase.fillColor=UIColor.clearColor.CGColor;
        _ledChase.strokeColor=[UIColor colorWithRed:.64 green:.93 blue:1 alpha:.95].CGColor;
        _ledChase.lineWidth=1.6;
        _ledChase.lineCap=kCALineCapRound;
        _ledChase.lineDashPattern=@[@5,@16];
        _ledChase.shadowColor=[UIColor colorWithRed:.50 green:.88 blue:1 alpha:1].CGColor;
        _ledChase.shadowOpacity=.85;
        _ledChase.shadowRadius=3.5;
        _ledChase.shadowOffset=CGSizeZero;
        CABasicAnimation *ledFlow=[CABasicAnimation animationWithKeyPath:@"lineDashPhase"];
        ledFlow.fromValue=@0;
        ledFlow.toValue=@-21;
        ledFlow.duration=1.3;
        ledFlow.removedOnCompletion=NO;
        ledFlow.repeatCount=HUGE_VALF;
        ledFlow.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
        [_ledChase addAnimation:ledFlow forKey:@"TikTokTweakLEDFlow"];
        [self.layer addSublayer:_ledChase];
        // A conic gradient follows the capsule perimeter. The mask keeps the
        // color movement on the rim instead of covering the native tab items.
        _rgbFlow=[CAGradientLayer layer];
        _rgbFlow.type=kCAGradientLayerConic;
        _rgbFlow.startPoint=CGPointMake(.5,.5);
        _rgbFlow.endPoint=CGPointMake(.5,0);
        _rgbFlow.colors=@[
            (id)[UIColor colorWithRed:1 green:.08 blue:.22 alpha:.95].CGColor,
            (id)[UIColor colorWithRed:1 green:.72 blue:.05 alpha:.95].CGColor,
            (id)[UIColor colorWithRed:.15 green:1 blue:.32 alpha:.95].CGColor,
            (id)[UIColor colorWithRed:.05 green:.78 blue:1 alpha:.95].CGColor,
            (id)[UIColor colorWithRed:.35 green:.18 blue:1 alpha:.95].CGColor,
            (id)[UIColor colorWithRed:1 green:.08 blue:.72 alpha:.95].CGColor,
            (id)[UIColor colorWithRed:1 green:.08 blue:.22 alpha:.95].CGColor
        ];
        _rgbFlow.locations=@[@0,@.17,@.34,@.51,@.68,@.84,@1];
        _rgbFlow.opacity=.86;
        _rgbMask=[CAShapeLayer layer];
        _rgbMask.fillColor=UIColor.clearColor.CGColor;
        _rgbMask.strokeColor=UIColor.whiteColor.CGColor;
        _rgbMask.lineWidth=2.2;
        _rgbMask.fillRule=kCAFillRuleEvenOdd;
        _rgbFlow.mask=_rgbMask;
        CABasicAnimation *rgbRotation=[CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
        rgbRotation.fromValue=@0;
        rgbRotation.toValue=@(M_PI*2);
        rgbRotation.duration=3.8;
        rgbRotation.repeatCount=HUGE_VALF;
        rgbRotation.removedOnCompletion=NO;
        rgbRotation.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
        [_rgbFlow addAnimation:rgbRotation forKey:@"TikTokTweakRGBFlow"];
        [self.layer addSublayer:_rgbFlow];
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
    CGRect ledBounds=CGRectInset(self.bounds,1.2,1.2);
    UIBezierPath *ledPath=[UIBezierPath bezierPathWithRoundedRect:ledBounds cornerRadius:MAX(0,CGRectGetHeight(ledBounds)*.5)];
    self.ledRim.frame=self.bounds;
    self.ledRim.path=ledPath.CGPath;
    self.ledChase.frame=self.bounds;
    self.ledChase.path=ledPath.CGPath;
    self.rgbFlow.frame=self.bounds;
    self.rgbMask.frame=self.bounds;
    self.rgbMask.path=ledPath.CGPath;
}
@end

@interface PTTabBarGlassState : NSObject
@property(nonatomic,strong) PTGlassBackdropView *backdrop;
@property(nonatomic,strong) PTFireTokTabButton *fireTokButton;
@property(nonatomic,strong) UIView *createLED;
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
static BOOL PTFireTokSlotIsFree(UIView *bar, CGRect candidate, UIView *ignore) {
    NSMutableArray<UIView *> *controls=[NSMutableArray array];
    PTCollectNativeTabControls(bar,controls,ignore);
    for (UIView *control in controls) {
        CGRect frame=[bar convertRect:control.bounds fromView:control];
        if (CGRectIntersectsRect(CGRectInset(candidate,-3,-3),frame)) return NO;
    }
    return YES;
}
static void PTRemoveFireTokTabButton(UIView *bar) {
    for (UIView *subview in [bar.subviews copy])
        if ([subview.accessibilityIdentifier isEqualToString:@"TikTokTweakFireTokTabButton"]) [subview removeFromSuperview];
}
static UIView *PTFindCreateTabControl(UIView *bar, UIView *ignore) {
    NSMutableArray<UIView *> *controls=[NSMutableArray array];
    PTCollectNativeTabControls(bar,controls,ignore);
    CGFloat targetX=CGRectGetMidX(bar.bounds);
    UIView *best=nil;
    CGFloat bestDistance=CGFLOAT_MAX;
    CGFloat bestArea=0;
    for (UIView *control in controls) {
        CGRect frame=[bar convertRect:control.bounds fromView:control];
        if (!isfinite(CGRectGetMidX(frame)) || CGRectIsEmpty(frame)) continue;
        CGFloat distance=fabs(CGRectGetMidX(frame)-targetX);
        CGFloat area=CGRectGetWidth(frame)*CGRectGetHeight(frame);
        if (distance<bestDistance-1 || (fabs(distance-bestDistance)<=1 && area>bestArea)) {
            best=control;
            bestDistance=distance;
            bestArea=area;
        }
    }
    // TikTok's verified five-item layout places Create in the center slot.
    // Refuse to guess if the closest native control is not near that slot.
    return best && bestDistance<=MAX(28,CGRectGetWidth(bar.bounds)*.12) ? best : nil;
}
static void PTUpdateCreateLED(PTTabBarGlassState *state, UIView *bar) {
    UIView *createControl=PTFindCreateTabControl(bar,state.backdrop);
    if (!createControl) {
        [state.createLED removeFromSuperview];
        state.createLED=nil;
        return;
    }
    CGRect controlFrame=[bar convertRect:createControl.bounds fromView:createControl];
    CGFloat centerX=CGRectGetMidX(controlFrame);
    CGFloat startY=CGRectGetMidY(controlFrame)-9;
    if (!state.createLED) {
        UIView *led=[[UIView alloc] initWithFrame:CGRectZero];
        led.accessibilityIdentifier=@"TikTokTweakCreateButtonLED";
        led.isAccessibilityElement=NO;
        led.userInteractionEnabled=NO;
        led.opaque=NO;
        led.backgroundColor=[UIColor colorWithRed:.42 green:.82 blue:1 alpha:1];
        led.layer.cornerRadius=2;
        led.layer.shadowColor=[UIColor colorWithRed:.28 green:.72 blue:1 alpha:1].CGColor;
        led.layer.shadowOpacity=.95;
        led.layer.shadowRadius=5;
        led.layer.shadowOffset=CGSizeZero;
        CABasicAnimation *rise=[CABasicAnimation animationWithKeyPath:@"transform.translation.y"];
        rise.fromValue=@0;
        rise.toValue=@-17;
        rise.duration=1.05;
        rise.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
        CAKeyframeAnimation *fade=[CAKeyframeAnimation animationWithKeyPath:@"opacity"];
        fade.values=@[@1,@.9,@0];
        fade.keyTimes=@[@0,@.38,@1];
        fade.duration=1.05;
        fade.timingFunctions=@[[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut],
                               [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseIn]];
        CAAnimationGroup *animation=[CAAnimationGroup animation];
        animation.animations=@[rise,fade];
        animation.duration=1.05;
        animation.repeatCount=HUGE_VALF;
        animation.removedOnCompletion=NO;
        animation.fillMode=kCAFillModeBoth;
        [led.layer addAnimation:animation forKey:@"TikTokTweakCreateLEDRise"];
        state.createLED=led;
    }
    state.createLED.frame=CGRectMake(centerX-2,startY-2,4,4);
    state.createLED.layer.zPosition=CGFLOAT_MAX;
    if (state.createLED.superview!=bar) [bar addSubview:state.createLED];
    else [bar bringSubviewToFront:state.createLED];
}
static void PTRestoreLiquidGlassTabBar(UIView *bar) {
    PTTabBarGlassState *state=objc_getAssociatedObject(bar,&PTTabBarGlassStateKey);
    if (!state || state.applying) return;
    state.applying=YES;
    [state.backdrop removeFromSuperview];
    [state.fireTokButton removeFromSuperview];
    [state.createLED removeFromSuperview];
    PTRemoveFireTokTabButton((UITabBar *)bar);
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
    if (!PTIsVerifiedFiveItemTabHost(bar) || !bar.window || bar.hidden || bar.alpha<.01) return;
    if (UIAccessibilityIsReduceTransparencyEnabled()) { PTRestoreLiquidGlassTabBar(bar); return; }
    CGFloat width=CGRectGetWidth(bar.bounds), height=CGRectGetHeight(bar.bounds);
    CGFloat activeHeight=height-MAX(0,bar.safeAreaInsets.bottom);
    if (!isfinite(width) || !isfinite(activeHeight) || width<240 || activeHeight<44) { PTRestoreLiquidGlassTabBar(bar); return; }
    PTTabBarGlassState *state=objc_getAssociatedObject(bar,&PTTabBarGlassStateKey);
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
    PTRemoveFireTokTabButton(bar);
    CGFloat buttonSize=58;
    CGRect fireTokFrame=CGRectMake(width-buttonSize-10,(activeHeight-buttonSize)*.5,buttonSize,buttonSize);
    if ([bar isKindOfClass:UITabBar.class] && PTFireTokSlotIsFree(bar,fireTokFrame,state.backdrop)) {
        state.fireTokButton=[PTFireTokTabButton new];
        state.fireTokButton.frame=fireTokFrame;
        [bar addSubview:state.fireTokButton];
    } else {
        state.fireTokButton=nil;
    }
    PTUpdateCreateLED(state,bar);
    [state.backdrop setNeedsLayout];
    state.applying=NO;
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
