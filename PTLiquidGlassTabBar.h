// Included by Tweak.xm after the build/signature guards.
// This helper targets only TikTok 47.6.0's verified TTKTabBar container.
#import <math.h>

// ============================================================
// Advanced Liquid Glass - Multi-layer glass with dynamic effects
// ============================================================

@interface PTAdvancedGlassBackdropView : UIView
@property(nonatomic,strong) UIVisualEffectView *baseMaterialView;
@property(nonatomic,strong) UIVisualEffectView *overlayMaterialView;
@property(nonatomic,strong) CAGradientLayer *specularHighlightLayer;
@property(nonatomic,strong) CAGradientLayer *edgeReflectionLayer;
@property(nonatomic,strong) CAShapeLayer *capsuleBorderLayer;
@property(nonatomic,strong) CADisplayLink *animationLink;
@property(nonatomic,assign) BOOL darkMaterial;
@property(nonatomic,assign) CGFloat animationPhase;
@property(nonatomic,strong) CAEmitterLayer *rgbFlowEmitter;
@property(nonatomic,strong) CAGradientLayer *rgbFlowGradient;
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