#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
#import <AVFoundation/AVFoundation.h>
#import <LocalAuthentication/LocalAuthentication.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>

static BOOL GetPrefBool(NSString *key, BOOL defaultVal) {
    id val = [[NSUserDefaults standardUserDefaults] objectForKey:key];
    return val ? [val boolValue] : defaultVal;
}

static NSString *GetPrefString(NSString *key, NSString *defaultVal) {
    NSString *val = [[NSUserDefaults standardUserDefaults] stringForKey:key];
    return val.length > 0 ? val : defaultVal;
}

static float GetPrefFloat(NSString *key, float defaultVal) {
    id val = [[NSUserDefaults standardUserDefaults] objectForKey:key];
    return val ? [val floatValue] : defaultVal;
}

static UIWindow *GetActiveWindow(void) {
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if (scene.activationState == UISceneActivationStateForegroundActive && [scene isKindOfClass:[UIWindowScene class]]) {
            for (UIWindow *w in ((UIWindowScene *)scene).windows) {
                if (w.isKeyWindow) return w;
            }
        }
    }
    return nil;
}

static UIViewController *TopMostViewController(void) {
    UIWindow *keyWindow = GetActiveWindow();
    UIViewController *top = keyWindow.rootViewController;
    while (top.presentedViewController) {
        top = top.presentedViewController;
    }
    return top;
}

@interface SilvrauxOSMViewController : UIViewController
@property (nonatomic, strong) WKWebView *webView;
@end

@implementation SilvrauxOSMViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];

    WKWebViewConfiguration *config = [[WKWebViewConfiguration alloc] init];
    config.suppressesIncrementalRendering = YES;
    self.webView = [[WKWebView alloc] initWithFrame:self.view.bounds configuration:config];
    self.webView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.webView];

    [self.webView loadRequest:[NSURLRequest requestWithURL:[NSURL URLWithString:@"https://openstreetmap.org"]]];

    UIView *topBar = [[UIView alloc] initWithFrame:CGRectMake(16, 54, self.view.bounds.size.width - 32, 50)];
    topBar.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.85];
    topBar.layer.cornerRadius = 14;
    topBar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [self.view addSubview:topBar];

    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    closeBtn.frame = CGRectMake(12, 5, 75, 40);
    [closeBtn setTitle:@"Close" forState:UIControlStateNormal];
    [closeBtn setTitleColor:[UIColor systemRedColor] forState:UIControlStateNormal];
    closeBtn.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    [closeBtn addTarget:self action:@selector(closeMap) forControlEvents:UIControlEventTouchUpInside];
    [topBar addSubview:closeBtn];

    UILabel *titleLbl = [[UILabel alloc] initWithFrame:CGRectMake(90, 5, topBar.bounds.size.width - 105, 40)];
    titleLbl.text = @"Free OpenStreetMap (Lite)";
    titleLbl.textColor = [UIColor whiteColor];
    titleLbl.font = [UIFont boldSystemFontOfSize:15];
    titleLbl.textAlignment = NSTextAlignmentRight;
    titleLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [topBar addSubview:titleLbl];
}

- (void)closeMap {
    [self.webView stopLoading];
    [self.webView removeFromSuperview];
    self.webView = nil;
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end

static void SafeSwizzleVoidNoArgs(const char *className, const char *selName, IMP replacementIMP, IMP *origIMPOut) {
    Class cls = objc_getClass(className);
    if (!cls) return;
    SEL sel = sel_registerName(selName);
    Method m = class_getInstanceMethod(cls, sel);
    if (!m) return;
    if (origIMPOut) *origIMPOut = method_getImplementation(m);
    method_setImplementation(m, replacementIMP);
}

static IMP orig_markStoryViewed = NULL;
static void swizzled_markStoryViewed(id self, SEL _cmd, id arg1) {
    if (GetPrefBool(@"st_anon_story", YES)) return;
    if (orig_markStoryViewed) ((void (*)(id, SEL, id))orig_markStoryViewed)(self, _cmd, arg1);
}

static IMP orig_reportProfileView = NULL;
static void swizzled_reportProfileView(id self, SEL _cmd) {
    if (GetPrefBool(@"st_anon_profile", YES)) return;
    if (orig_reportProfileView) ((void (*)(id, SEL))orig_reportProfileView)(self, _cmd);
}

static IMP orig_sendTyping = NULL;
static void swizzled_sendTyping(id self, SEL _cmd) {
    if (GetPrefBool(@"st_ghost_dm", YES)) return;
    if (orig_sendTyping) ((void (*)(id, SEL))orig_sendTyping)(self, _cmd);
}

static IMP orig_markRead = NULL;
static void swizzled_markRead(id self, SEL _cmd, id arg1) {
    if (GetPrefBool(@"st_ghost_dm", YES)) return;
    if (orig_markRead) ((void (*)(id, SEL, id))orig_markRead)(self, _cmd, arg1);
}

static IMP orig_playerSetRate = NULL;
static void swizzled_playerSetRate(id self, SEL _cmd, float rate) {
    float customRate = GetPrefFloat(@"st_playback_rate", 1.0f);
    if (rate > 0.0f && customRate != 1.0f) {
        rate = customRate;
    }
    if (orig_playerSetRate) ((void (*)(id, SEL, float))orig_playerSetRate)(self, _cmd, rate);
}

static UIColor *SelectedCommentColor(void) {
    NSString *theme = GetPrefString(@"st_comment_bg_color", @"Purple");
    if ([theme isEqualToString:@"Crimson"]) return [UIColor colorWithRed:0.28 green:0.04 blue:0.08 alpha:0.96];
    if ([theme isEqualToString:@"Ocean"]) return [UIColor colorWithRed:0.04 green:0.14 blue:0.28 alpha:0.96];
    if ([theme isEqualToString:@"Emerald"]) return [UIColor colorWithRed:0.04 green:0.22 blue:0.14 alpha:0.96];
    if ([theme isEqualToString:@"OLED"]) return [UIColor colorWithRed:0.0 green:0.0 blue:0.0 alpha:0.98];
    return [UIColor colorWithRed:0.18 green:0.06 blue:0.28 alpha:0.96];
}

static void ApplyUIStylesOnce(UIView *root, BOOL clearUI, BOOL oledBlack, BOOL commentBG, UIColor *commentTint) {
    if (!root) return;
    NSString *clsName = NSStringFromClass([root class]);

    if ([clsName containsString:@"AWEFeedInteraction"] ||
        [clsName containsString:@"AWEMusicCover"] ||
        [clsName containsString:@"AWEFeedSticker"]) {
        root.hidden = clearUI;
    }

    if (commentBG && ([clsName containsString:@"AWECommentPanel"] ||
                      [clsName containsString:@"AWECommentList"] ||
                      [clsName containsString:@"AWECommentInputView"])) {
        root.backgroundColor = commentTint;
    }

    if (oledBlack && !commentBG && ([clsName containsString:@"AWETabBar"] ||
                                    [clsName containsString:@"AWESetting"] ||
                                    [clsName containsString:@"AWEProfile"])) {
        root.backgroundColor = [UIColor blackColor];
    }

    for (UIView *sub in root.subviews) {
        ApplyUIStylesOnce(sub, clearUI, oledBlack, commentBG, commentTint);
    }
}

static void CollectVisibleStrings(UIView *root, NSMutableArray<NSString *> *outStrings) {
    if (!root || root.hidden) return;
    if ([root isKindOfClass:[UILabel class]]) {
        NSString *t = ((UILabel *)root).text;
        if (t.length > 2) [outStrings addObject:t];
    } else if ([root isKindOfClass:[UITextView class]]) {
        NSString *t = ((UITextView *)root).text;
        if (t.length > 2) [outStrings addObject:t];
    }
    for (UIView *sub in root.subviews) {
        CollectVisibleStrings(sub, outStrings);
    }
}

@interface SilvrauxMenuHandler : NSObject
@property (nonatomic, strong) NSTimer *autoScrollTimer;
@property (nonatomic, strong) NSTimer *sessionTimer;
@property (nonatomic, strong) UIButton *settingsGearBtn;
@property (nonatomic, strong) UILabel *hudLabel;
@property (nonatomic, strong) CAEmitterLayer *particleLayer;
@property (nonatomic, assign) BOOL isUnlockedThisSession;
@property (nonatomic, assign) NSInteger sessionSeconds;
@property (nonatomic, assign) CGFloat savedBrightness;
+ (instancetype)shared;
- (void)showMenu;
- (void)refreshOverlaysAndEffects;
- (void)restartAutoScrollIfNeeded;
- (void)applyFeatureFlags;
- (void)promptBiometricLockIfNeeded;
- (void)triggerHapticIfEnabled;
@end

@interface SilvrauxGradientMenuVC : UIViewController
@property (nonatomic, strong) CAGradientLayer *gradientLayer;
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@end

@implementation SilvrauxGradientMenuVC

- (NSArray *)colorsForTheme:(NSString *)theme {
    if ([theme isEqualToString:@"Midnight Purple"]) {
        return @[
            (__bridge id)[UIColor colorWithRed:0.16 green:0.06 blue:0.32 alpha:1.0].CGColor,
            (__bridge id)[UIColor colorWithRed:0.36 green:0.14 blue:0.62 alpha:1.0].CGColor,
            (__bridge id)[UIColor colorWithRed:0.08 green:0.04 blue:0.18 alpha:1.0].CGColor
        ];
    } else if ([theme isEqualToString:@"Sunset Rose"]) {
        return @[
            (__bridge id)[UIColor colorWithRed:1.00 green:0.78 blue:0.72 alpha:1.0].CGColor,
            (__bridge id)[UIColor colorWithRed:0.90 green:0.32 blue:0.52 alpha:1.0].CGColor,
            (__bridge id)[UIColor colorWithRed:0.32 green:0.08 blue:0.22 alpha:1.0].CGColor
        ];
    } else if ([theme isEqualToString:@"Emerald Mint"]) {
        return @[
            (__bridge id)[UIColor colorWithRed:0.86 green:1.00 blue:0.94 alpha:1.0].CGColor,
            (__bridge id)[UIColor colorWithRed:0.18 green:0.72 blue:0.56 alpha:1.0].CGColor,
            (__bridge id)[UIColor colorWithRed:0.04 green:0.28 blue:0.24 alpha:1.0].CGColor
        ];
    } else if ([theme isEqualToString:@"OLED Black"]) {
        return @[
            (__bridge id)[UIColor colorWithRed:0.06 green:0.06 blue:0.08 alpha:1.0].CGColor,
            (__bridge id)[UIColor colorWithRed:0.00 green:0.00 blue:0.00 alpha:1.0].CGColor
        ];
    }
@implementation SilvrauxMenuHandler

+ (instancetype)shared {
    static SilvrauxMenuHandler *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[SilvrauxMenuHandler alloc] init];
        instance.savedBrightness = -1.0;
    });
    return instance;
}

- (void)triggerHapticIfEnabled {
    if (GetPrefBool(@"st_haptics", YES)) {
        UIImpactFeedbackGenerator *gen = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
        [gen impactOccurred];
    }
}

- (void)promptBiometricLockIfNeeded {
    if (!GetPrefBool(@"st_faceid_lock", NO) || self.isUnlockedThisSession) return;
    LAContext *ctx = [[LAContext alloc] init];
    NSError *err = nil;
    if ([ctx canEvaluatePolicy:LAPolicyDeviceOwnerAuthentication error:&err]) {
        [ctx evaluatePolicy:LAPolicyDeviceOwnerAuthentication
            localizedReason:@"Unlock Parallel IPA"
                      reply:^(BOOL success, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (success) {
                    self.isUnlockedThisSession = YES;
                } else {
                    exit(0);
                }
            });
        }];
    }
}

- (void)applyFeatureFlags {
    if (GetPrefBool(@"st_unlock_banners", YES)) {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        [ud setBool:YES forKey:@"enable_profile_banner"];
        [ud setBool:YES forKey:@"enable_profile_background"];
        [ud setBool:YES forKey:@"enable_inbox_background"];
        [ud setBool:YES forKey:@"enable_im_chat_wallpaper"];
        [ud synchronize];
    }
}

- (void)refreshOverlaysAndEffects {
    UIWindow *win = GetActiveWindow();
    if (!win) return;

    if (!self.settingsGearBtn) {
        UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
        btn.frame = CGRectMake(win.bounds.size.width - 54, 108, 38, 38);
        btn.backgroundColor = [[UIColor colorWithRed:0.04 green:0.46 blue:0.62 alpha:1.0] colorWithAlphaComponent:0.88];
        btn.layer.cornerRadius = 19;
        btn.layer.borderWidth = 1.2;
        btn.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.75].CGColor;
        [btn setTitle:@"⚙️" forState:UIControlStateNormal];
        btn.titleLabel.font = [UIFont systemFontOfSize:18];
        [btn addTarget:self action:@selector(showMenu) forControlEvents:UIControlEventTouchUpInside];
        self.settingsGearBtn = btn;
    }
    if (!self.settingsGearBtn.superview) [win addSubview:self.settingsGearBtn];
    [win bringSubviewToFront:self.settingsGearBtn];
    self.settingsGearBtn.hidden = GetPrefBool(@"st_hide_gear", NO);

    BOOL particlesOn = GetPrefBool(@"st_particles", NO);
    if (particlesOn) {
        if (!self.particleLayer) {
            CAEmitterLayer *emitter = [CAEmitterLayer layer];
            emitter.emitterPosition = CGPointMake(win.bounds.size.width / 2.0, -10);
            emitter.emitterShape = kCAEmitterLayerLine;
            emitter.emitterSize = CGSizeMake(win.bounds.size.width, 1);

            CAEmitterCell *flake = [CAEmitterCell emitterCell];
            flake.birthRate = 10.0;
            flake.lifetime = 8.0;
            flake.velocity = 55.0;
            flake.velocityRange = 25.0;
            flake.yAcceleration = 12.0;
            flake.scale = 0.25;
            flake.scaleRange = 0.15;
            flake.alphaSpeed = -0.08;

            UIGraphicsBeginImageContextWithOptions(CGSizeMake(12, 12), NO, 0);
            [[[UIColor whiteColor] colorWithAlphaComponent:0.85] setFill];
            [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(0, 0, 12, 12)] fill];
            UIImage *dot = UIGraphicsGetImageFromCurrentImageContext();
            UIGraphicsEndImageContext();

            flake.contents = (__bridge id)dot.CGImage;
            emitter.emitterCells = @[flake];
            self.particleLayer = emitter;
        }
        if (!self.particleLayer.superview) [win.layer addSublayer:self.particleLayer];
    } else if (self.particleLayer) {
        [self.particleLayer removeFromSuperlayer];
        self.particleLayer = nil;
    }

    if (GetPrefBool(@"st_neon_border", NO)) {
        win.layer.borderWidth = 2.5;
        win.layer.borderColor = [UIColor systemCyanColor].CGColor;
        win.layer.cornerRadius = 44.0;
    } else {
        win.layer.borderWidth = 0.0;
    }

    BOOL hudOn = GetPrefBool(@"st_watch_hud", NO);
    if (hudOn) {
        if (!self.hudLabel) {
            UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(16, 56, 110, 24)];
            lbl.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.7];
            lbl.textColor = [UIColor systemCyanColor];
            lbl.font = [UIFont monospacedDigitSystemFontOfSize:11 weight:UIFontWeightBold];
            lbl.textAlignment = NSTextAlignmentCenter;
            lbl.layer.cornerRadius = 12;
            lbl.clipsToBounds = YES;
            lbl.text = @"⏱️ 0m 00s";
            self.hudLabel = lbl;
        }
        if (!self.hudLabel.superview) [win addSubview:self.hudLabel];
        [win bringSubviewToFront:self.hudLabel];
        self.hudLabel.hidden = NO;

        if (!self.sessionTimer) {
            self.sessionTimer = [NSTimer scheduledTimerWithTimeInterval:1.0 repeats:YES block:^(NSTimer *t) {
                self.sessionSeconds++;
                NSInteger mins = self.sessionSeconds / 60;
                NSInteger secs = self.sessionSeconds % 60;
                self.hudLabel.text = [NSString stringWithFormat:@"⏱️ %ldm %02lds", (long)mins, (long)secs];
            }];
        }
    } else {
        self.hudLabel.hidden = YES;
        [self.sessionTimer invalidate];
        self.sessionTimer = nil;
    }

    BOOL clearUI = GetPrefBool(@"st_clear_display", NO);
    BOOL oled = GetPrefBool(@"st_oled_black", NO);
    BOOL commentBG = GetPrefBool(@"st_comment_bg", NO);
    ApplyUIStylesOnce(win, clearUI, oled, commentBG, SelectedCommentColor());
}

- (void)restartAutoScrollIfNeeded {
    [self.autoScrollTimer invalidate];
    self.autoScrollTimer = nil;

    if (GetPrefBool(@"st_autoscroll", NO)) {
        self.autoScrollTimer = [NSTimer scheduledTimerWithTimeInterval:12.0 repeats:YES block:^(NSTimer *timer) {
            UIWindow *win = GetActiveWindow();
            if (!win) return;
            for (UIView *v in win.rootViewController.view.subviews) {
                if ([v isKindOfClass:[UIScrollView class]]) {
                    UIScrollView *sv = (UIScrollView *)v;
                    if (sv.pagingEnabled && sv.contentSize.height > sv.bounds.size.height) {
                        CGFloat nextY = sv.contentOffset.y + sv.bounds.size.height;
                        if (nextY < sv.contentSize.height) {
                            [self triggerHapticIfEnabled];
                            [sv setContentOffset:CGPointMake(0, nextY) animated:YES];
                        }
                    }
                }
            }
        }];
    }
}

- (void)showMenu {
    [self triggerHapticIfEnabled];
    UIViewController *topVC = TopMostViewController();
    if (!topVC) return;

    SilvrauxGradientMenuVC *menuVC = [[SilvrauxGradientMenuVC alloc] init];
    menuVC.modalPresentationStyle = UIModalPresentationOverFullScreen;
    menuVC.modalTransitionStyle = UIModalTransitionCrossDissolve;
    [topVC presentViewController:menuVC animated:YES completion:nil];
}

@end

%ctor {
    SafeSwizzleVoidNoArgs("AWEStoryViewModel", "markStoryAsViewed:", (IMP)swizzled_markStoryViewed, &orig_markStoryViewed);
    SafeSwizzleVoidNoArgs("AWEUserProfileViewController", "reportProfileView", (IMP)swizzled_reportProfileView, &orig_reportProfileView);
    SafeSwizzleVoidNoArgs("AWEIMChatViewController", "sendTypingStatus", (IMP)swizzled_sendTyping, &orig_sendTyping);
    SafeSwizzleVoidNoArgs("AWEIMMessageConversation", "markAllMessagesAsRead:", (IMP)swizzled_markRead, &orig_markRead);
    SafeSwizzleVoidNoArgs("AVPlayer", "setRate:", (IMP)swizzled_playerSetRate, &orig_playerSetRate);

    [[SilvrauxMenuHandler shared] applyFeatureFlags];

    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                      object:nil
                                                       queue:[NSOperationQueue mainQueue]
                                                  usingBlock:^(NSNotification *note) {
        [[SilvrauxMenuHandler shared] promptBiometricLockIfNeeded];
        UIWindow *win = GetActiveWindow();
        if (win && win.tag != 998877) {
            win.tag = 998877;
            UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:[SilvrauxMenuHandler shared]
                                                                                  action:@selector(showMenu)];
            tap.numberOfTouchesRequired = 3;
            [win addGestureRecognizer:tap];
        }
        [[SilvrauxMenuHandler shared] refreshOverlaysAndEffects];
        [[SilvrauxMenuHandler shared] restartAutoScrollIfNeeded];
    }];
}
