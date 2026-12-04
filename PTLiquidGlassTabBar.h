// Included by Tweak.xm after the build/signature guards.
// This helper targets only TikTok 47.6.0's verified TTKTabBar container.
#import <math.h>

@interface PTGlassBackdropView : UIView
@property(nonatomic,strong) UIVisualEffectView *materialView;
@property(nonatomic,strong) CAGradientLayer *orbitGradient;
@property(nonatomic,strong) CAShapeLayer *orbitMask;
@property(nonatomic,strong) CAShapeLayer *orbitSecondary;
@property(nonatomic,strong) NSMutableArray<CALayer *> *orbitParticles;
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
        self.layer.borderColor=[UIColor colorWithRed:1 green:.24 blue:.60 alpha:.82].CGColor;
        self.backgroundColor=[UIColor colorWithRed:.08 green:.025 blue:.09 alpha:.94];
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
        _orbitGradient=[CAGradientLayer layer];
        _orbitGradient.colors=@[(id)[UIColor colorWithRed:1 green:.12 blue:.42 alpha:.82].CGColor,
            (id)[UIColor colorWithRed:1 green:.48 blue:.10 alpha:.72].CGColor,
            (id)[UIColor colorWithRed:.55 green:.10 blue:1 alpha:.52].CGColor,
            (id)[UIColor clearColor].CGColor];
        _orbitGradient.startPoint=CGPointMake(0,0.5);
        _orbitGradient.endPoint=CGPointMake(1,0.5);
        _orbitMask=[CAShapeLayer layer];
        _orbitMask.fillColor=UIColor.clearColor.CGColor;
        _orbitMask.lineWidth=1.5;
        _orbitMask.strokeColor=UIColor.whiteColor.CGColor;
        _orbitGradient.mask=_orbitMask;
        [self.layer addSublayer:_orbitGradient];
        _orbitSecondary=[CAShapeLayer layer];
        _orbitSecondary.fillColor=UIColor.clearColor.CGColor;
        _orbitSecondary.lineWidth=.8;
        _orbitSecondary.strokeColor=[UIColor colorWithRed:1 green:.32 blue:.68 alpha:.48].CGColor;
        [self.layer addSublayer:_orbitSecondary];
        _orbitParticles=[NSMutableArray array];
        NSArray *particleColors=@[[UIColor colorWithRed:1 green:.24 blue:.62 alpha:.75], [UIColor colorWithRed:1 green:.55 blue:.16 alpha:.70], [UIColor colorWithRed:.58 green:.22 blue:1 alpha:.62]];
        for (NSUInteger index=0;index<6;index++) {
            CALayer *particle=[CALayer layer];
            particle.backgroundColor=[(UIColor *)particleColors[index%particleColors.count] CGColor];
            particle.cornerRadius=1.5+(index%2);
            particle.shadowColor=particle.backgroundColor;
            particle.shadowOpacity=.8;
            particle.shadowRadius=4;
            [_orbitParticles addObject:particle];
            [self.layer addSublayer:particle];
        }
        [self updateDarkMaterial:YES];
    }
    return self;
}
- (void)updateDarkMaterial:(BOOL)dark {
    if (self.materialView.effect && self.darkMaterial==dark) return;
    self.darkMaterial=dark;
    self.materialView.effect=[UIBlurEffect effectWithStyle:dark ? UIBlurEffectStyleSystemUltraThinMaterialDark : UIBlurEffectStyleSystemUltraThinMaterialLight];
    self.layer.borderColor=[UIColor colorWithRed:dark ? 1 : .72 green:dark ? .20 : .10 blue:dark ? .48 : .28 alpha:dark ? .38 : .24].CGColor;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    self.materialView.frame=self.bounds;
    CGFloat h=CGRectGetHeight(self.bounds);
    self.layer.cornerRadius=h*.5;
    self.orbitGradient.frame=self.bounds;
    self.orbitMask.frame=self.bounds;
    self.orbitMask.path=[UIBezierPath bezierPathWithOvalInRect:CGRectInset(self.bounds,3.5,4.5)].CGPath;
    self.orbitSecondary.frame=self.bounds;
    self.orbitSecondary.path=[UIBezierPath bezierPathWithOvalInRect:CGRectInset(self.bounds,8,9)].CGPath;
    NSArray<NSValue *> *positions=@[
        [NSValue valueWithCGPoint:CGPointMake(CGRectGetWidth(self.bounds)*.18,8)],
        [NSValue valueWithCGPoint:CGPointMake(CGRectGetWidth(self.bounds)*.38,CGRectGetHeight(self.bounds)-7)],
        [NSValue valueWithCGPoint:CGPointMake(CGRectGetWidth(self.bounds)*.57,7)],
        [NSValue valueWithCGPoint:CGPointMake(CGRectGetWidth(self.bounds)*.76,CGRectGetHeight(self.bounds)-8)],
        [NSValue valueWithCGPoint:CGPointMake(CGRectGetWidth(self.bounds)*.88,CGRectGetHeight(self.bounds)*.34)],
        [NSValue valueWithCGPoint:CGPointMake(CGRectGetWidth(self.bounds)*.09,CGRectGetHeight(self.bounds)*.68)]
    ];
    for (NSUInteger index=0;index<self.orbitParticles.count;index++) {
        CALayer *particle=self.orbitParticles[index];
        CGPoint point=[positions[index] CGPointValue];
        CGFloat size=3+(index%2);
        particle.frame=CGRectMake(point.x-size*.5,point.y-size*.5,size,size);
    }
}
@end

@interface PTTabBarGlassState : NSObject
@property(nonatomic,strong) PTGlassBackdropView *backdrop;
@property(nonatomic,strong) PTFireTokTabButton *fireTokButton;
@property(nonatomic,weak) UIView *nativeBackground;
@property(nonatomic,strong) UIColor *nativeBackgroundColor;
@property(nonatomic,strong) UIVisualEffect *nativeEffect;
@property(nonatomic,assign) BOOL nativeOpaque;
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
static BOOL PTFireTokSlotIsFree(UITabBar *bar, CGRect candidate, UIView *ignore) {
    NSMutableArray<UIView *> *controls=[NSMutableArray array];
    PTCollectNativeTabControls(bar,controls,ignore);
    for (UIView *control in controls) {
        CGRect frame=[bar convertRect:control.bounds fromView:control];
        if (CGRectIntersectsRect(CGRectInset(candidate,-3,-3),frame)) return NO;
    }
    return YES;
}
static void PTRemoveFireTokTabButton(UITabBar *bar) {
    for (UIView *subview in [bar.subviews copy])
        if ([subview.accessibilityIdentifier isEqualToString:@"TikTokTweakFireTokTabButton"]) [subview removeFromSuperview];
}
static void PTRestoreLiquidGlassTabBar(UIView *bar) {
    PTTabBarGlassState *state=objc_getAssociatedObject(bar,&PTTabBarGlassStateKey);
    if (!state || state.applying) return;
    state.applying=YES;
    [state.backdrop removeFromSuperview];
    [state.fireTokButton removeFromSuperview];
    PTRemoveFireTokTabButton((UITabBar *)bar);
    if (state.nativeBackground) {
        state.nativeBackground.backgroundColor=state.nativeBackgroundColor;
        if ([state.nativeBackground isKindOfClass:UIVisualEffectView.class]) ((UIVisualEffectView *)state.nativeBackground).effect=state.nativeEffect;
        state.nativeBackground.opaque=state.nativeOpaque;
    }
    objc_setAssociatedObject(bar,&PTTabBarGlassStateKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    state.applying=NO;
}
static void PTApplyLiquidGlassTabBar(UITabBar *bar) {
    if (!NSThread.isMainThread || !PTIsTargetTikTokBuild()) return;
    if (![bar isKindOfClass:UITabBar.class] || bar.items.count!=5 || !bar.window || bar.hidden || bar.alpha<.01) return;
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
        objc_setAssociatedObject(bar,&PTTabBarGlassStateKey,state,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    state.applying=YES;
    if (state.nativeBackground) {
        state.nativeBackground.backgroundColor=UIColor.clearColor;
        state.nativeBackground.opaque=NO;
        if ([state.nativeBackground isKindOfClass:UIVisualEffectView.class]) ((UIVisualEffectView *)state.nativeBackground).effect=nil;
    }
    CGFloat capsuleHeight=MIN(56,MAX(48,activeHeight-4));
    CGRect frame=CGRectMake(12,(activeHeight-capsuleHeight)*.5,width-24,capsuleHeight);
    state.backdrop.frame=frame;
    [state.backdrop updateDarkMaterial:PTGlassNeedsDarkMaterial(bar)];
    // The backdrop is non-interactive and must remain behind every native item.
    // Index zero is deliberate: no native tab item is moved or replaced.
    if (state.backdrop.superview!=bar) [bar insertSubview:state.backdrop atIndex:0];
    else if ([bar.subviews indexOfObject:state.backdrop]!=0) [bar insertSubview:state.backdrop atIndex:0];
    for (UIView *subview in [bar.subviews copy]) {
        if (subview!=state.backdrop && [subview.accessibilityIdentifier isEqualToString:@"TikTokTweakLiquidGlassTabBar"]) [subview removeFromSuperview];
    }
    PTRemoveFireTokTabButton(bar);
    CGFloat buttonSize=58;
    CGRect fireTokFrame=CGRectMake(width-buttonSize-10,(activeHeight-buttonSize)*.5,buttonSize,buttonSize);
    if (PTFireTokSlotIsFree(bar,fireTokFrame,state.backdrop)) {
        state.fireTokButton=[PTFireTokTabButton new];
        state.fireTokButton.frame=fireTokFrame;
        [bar addSubview:state.fireTokButton];
    } else {
        state.fireTokButton=nil;
    }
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
    for (UIViewController *child in controller.childViewControllers) PTApplyLiquidGlassTabBarsForController(child,visited);
    PTApplyLiquidGlassTabBarsForController(controller.presentedViewController,visited);
}
