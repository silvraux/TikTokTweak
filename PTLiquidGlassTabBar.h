// Included by Tweak.xm after the build/signature guards.
// This helper targets only TikTok 47.6.0's verified TTKTabBar container.
#import <math.h>

@interface PTGlassBackdropView : UIView
@property(nonatomic,strong) UIVisualEffectView *materialView;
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
        [self updateDarkMaterial:YES];
    }
    return self;
}
- (void)updateDarkMaterial:(BOOL)dark {
    if (self.materialView.effect && self.darkMaterial==dark) return;
    self.darkMaterial=dark;
    self.materialView.effect=[UIBlurEffect effectWithStyle:dark ? UIBlurEffectStyleSystemUltraThinMaterialDark : UIBlurEffectStyleSystemUltraThinMaterialLight];
    self.layer.borderColor=[UIColor colorWithWhite:dark ? 1 : 0 alpha:dark ? .24 : .14].CGColor;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    self.materialView.frame=self.bounds;
    CGFloat h=CGRectGetHeight(self.bounds);
    self.layer.cornerRadius=h*.5;
}
@end

@interface PTTabBarGlassState : NSObject
@property(nonatomic,strong) PTGlassBackdropView *backdrop;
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
