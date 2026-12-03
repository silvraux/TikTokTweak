#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>
#import <AVFoundation/AVFoundation.h>
#import <LocalAuthentication/LocalAuthentication.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>

static BOOL GetB(NSString *k, BOOL d) { id v = [[NSUserDefaults standardUserDefaults] objectForKey:k]; return v ? [v boolValue] : d; }
static NSString *GetS(NSString *k, NSString *d) { NSString *v = [[NSUserDefaults standardUserDefaults] stringForKey:k]; return v.length ? v : d; }
static float GetF(NSString *k, float d) { id v = [[NSUserDefaults standardUserDefaults] objectForKey:k]; return v ? [v floatValue] : d; }

static UIWindow *ActiveWin(void) {
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes)
        if (s.activationState == UISceneActivationStateForegroundActive && [s isKindOfClass:[UIWindowScene class]])
            for (UIWindow *w in ((UIWindowScene *)s).windows) if (w.isKeyWindow) return w;
    return nil;
}

static UIViewController *TopVC(void) {
    UIViewController *t = ActiveWin().rootViewController;
    while (t.presentedViewController) t = t.presentedViewController;
    return t;
}

@interface ParallelOSMViewController : UIViewController
@property (nonatomic, strong) WKWebView *web;
@end

@implementation ParallelOSMViewController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];
    WKWebViewConfiguration *cfg = [[WKWebViewConfiguration alloc] init];
    cfg.suppressesIncrementalRendering = YES;
    self.web = [[WKWebView alloc] initWithFrame:self.view.bounds configuration:cfg];
    self.web.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.web];
    [self.web loadRequest:[NSURLRequest requestWithURL:[NSURL URLWithString:@"https://openstreetmap.org"]]];

    UIView *bar = [[UIView alloc] initWithFrame:CGRectMake(16, 54, self.view.bounds.size.width - 32, 48)];
    bar.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.85];
    bar.layer.cornerRadius = 14;
    bar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [self.view addSubview:bar];

    UIButton *cls = [UIButton buttonWithType:UIButtonTypeSystem];
    cls.frame = CGRectMake(12, 4, 70, 40);
    [cls setTitle:@"Close" forState:UIControlStateNormal];
    [cls setTitleColor:[UIColor systemRedColor] forState:UIControlStateNormal];
    cls.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    [cls addTarget:self action:@selector(closeMap) forControlEvents:UIControlEventTouchUpInside];
    [bar addSubview:cls];

    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(90, 4, bar.bounds.size.width - 105, 40)];
    lbl.text = @"Free OpenStreetMap (Lite)";
    lbl.textColor = [UIColor whiteColor];
    lbl.font = [UIFont boldSystemFontOfSize:15];
    lbl.textAlignment = NSTextAlignmentRight;
    lbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [bar addSubview:lbl];
}
- (void)closeMap {
    [self.web stopLoading];
    [self.web removeFromSuperview];
    self.web = nil;
    [self dismissViewControllerAnimated:YES completion:nil];
}
@end

static void SafeSwizzle(const char *clsName, const char *selName, IMP rep, IMP *orig) {
    Class c = objc_getClass(clsName);
    if (!c) return;
    Method m = class_getInstanceMethod(c, sel_registerName(selName));
    if (!m) return;
    if (orig) *orig = method_getImplementation(m);
    method_setImplementation(m, rep);
}

static IMP oStory = NULL, oProf = NULL, oType = NULL, oRead = NULL, oRate = NULL;
static void sStory(id s, SEL c, id a) { if (!GetB(@"st_anon_story", YES) && oStory) ((void (*)(id, SEL, id))oStory)(s, c, a); }
static void sProf(id s, SEL c) { if (!GetB(@"st_anon_profile", YES) && oProf) ((void (*)(id, SEL))oProf)(s, c); }
static void sType(id s, SEL c) { if (!GetB(@"st_ghost_dm", YES) && oType) ((void (*)(id, SEL))oType)(s, c); }
static void sRead(id s, SEL c, id a) { if (!GetB(@"st_ghost_dm", YES) && oRead) ((void (*)(id, SEL, id))oRead)(s, c, a); }
static void sRate(id s, SEL c, float r) { float cr = GetF(@"st_playback_rate", 1.0f); if (r > 0 && cr != 1.0f) r = cr; if (oRate) ((void (*)(id, SEL, float))oRate)(s, c, r); }

static void StyleViews(UIView *v) {
    if (!v) return;
    NSString *n = NSStringFromClass([v class]);
    if ([n containsString:@"AWEFeedInteraction"] || [n containsString:@"AWEMusicCover"] || [n containsString:@"AWEFeedSticker"]) v.hidden = GetB(@"st_clear_display", NO);
    if (GetB(@"st_comment_bg", NO) && ([n containsString:@"AWECommentPanel"] || [n containsString:@"AWECommentList"] || [n containsString:@"AWECommentInputView"])) {
        NSString *col = GetS(@"st_comment_bg_color", @"Purple");
        if ([col isEqualToString:@"Crimson"]) v.backgroundColor = [UIColor colorWithRed:0.28 green:0.04 blue:0.08 alpha:0.96];
        else if ([col isEqualToString:@"Ocean"]) v.backgroundColor = [UIColor colorWithRed:0.04 green:0.14 blue:0.28 alpha:0.96];
        else if ([col isEqualToString:@"Emerald"]) v.backgroundColor = [UIColor colorWithRed:0.04 green:0.22 blue:0.14 alpha:0.96];
        else if ([col isEqualToString:@"OLED"]) v.backgroundColor = [UIColor blackColor];
        else v.backgroundColor = [UIColor colorWithRed:0.18 green:0.06 blue:0.28 alpha:0.96];
    }
    if (GetB(@"st_oled_black", NO) && ([n containsString:@"AWETabBar"] || [n containsString:@"AWESetting"] || [n containsString:@"AWEProfile"])) v.backgroundColor = [UIColor blackColor];
    for (UIView *sub in v.subviews) StyleViews(sub);
}

static void GrabStrings(UIView *v, NSMutableArray *arr) {
    if (!v || v.hidden) return;
    if ([v isKindOfClass:[UILabel class]] && ((UILabel *)v).text.length > 2) [arr addObject:((UILabel *)v).text];
    if ([v isKindOfClass:[UITextView class]] && ((UITextView *)v).text.length > 2) [arr addObject:((UITextView *)v).text];
    for (UIView *sub in v.subviews) GrabStrings(sub, arr);
}

@interface ParallelManager : NSObject
@property (nonatomic, strong) NSTimer *scrollTimer, *hudTimer;
@property (nonatomic, strong) UIButton *gearBtn;
@property (nonatomic, strong) UILabel *hudLbl;
@property (nonatomic, strong) CAEmitterLayer *emitter;
@property (nonatomic, assign) BOOL unlocked;
@property (nonatomic, assign) NSInteger secs;
@property (nonatomic, assign) CGFloat savedBright;
+ (instancetype)shared;
- (void)openMenu;
- (void)refreshEffects;
- (void)updateScrollTimer;
@end

@interface ParallelMenuVC : UIViewController
@property (nonatomic, strong) CAGradientLayer *grad;
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, strong) UILabel *titleLbl, *subLbl;
@end

@implementation ParallelMenuVC
- (NSArray *)themeColors:(NSString *)t {
    if ([t isEqualToString:@"Midnight Purple"]) return @[(__bridge id)[UIColor colorWithRed:0.16 green:0.06 blue:0.32 alpha:1].CGColor, (__bridge id)[UIColor colorWithRed:0.36 green:0.14 blue:0.62 alpha:1].CGColor, (__bridge id)[UIColor colorWithRed:0.08 green:0.04 blue:0.18 alpha:1].CGColor];
    if ([t isEqualToString:@"Sunset Rose"]) return @[(__bridge id)[UIColor colorWithRed:1.0 green:0.78 blue:0.72 alpha:1].CGColor, (__bridge id)[UIColor colorWithRed:0.90 green:0.32 blue:0.52 alpha:1].CGColor, (__bridge id)[UIColor colorWithRed:0.32 green:0.08 blue:0.22 alpha:1].CGColor];
    if ([t isEqualToString:@"Emerald Mint"]) return @[(__bridge id)[UIColor colorWithRed:0.86 green:1.0 blue:0.94 alpha:1].CGColor, (__bridge id)[UIColor colorWithRed:0.18 green:0.72 blue:0.56 alpha:1].CGColor, (__bridge id)[UIColor colorWithRed:0.04 green:0.28 blue:0.24 alpha:1].CGColor];
    if ([t isEqualToString:@"OLED Black"]) return @[(__bridge id)[UIColor colorWithRed:0.06 green:0.06 blue:0.08 alpha:1].CGColor, (__bridge id)[UIColor blackColor].CGColor];
    return @[(__bridge id)[UIColor colorWithRed:0.97 green:0.99 blue:1.0 alpha:1].CGColor, (__bridge id)[UIColor colorWithRed:0.56 green:0.88 blue:0.96 alpha:1].CGColor, (__bridge id)[UIColor colorWithRed:0.04 green:0.46 blue:0.62 alpha:1].CGColor];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.45];
    CGFloat w = self.view.bounds.size.width - 28, h = self.view.bounds.size.height * 0.78;
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(14, (self.view.bounds.size.height - h) / 2.0, w, h)];
    card.layer.cornerRadius = 26;
    card.clipsToBounds = YES;
    card.layer.borderWidth = 1.2;
    card.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.5].CGColor;
    [self.view addSubview:card];

    self.grad = [CAGradientLayer layer];
    self.grad.frame = card.bounds;
    self.grad.startPoint = CGPointMake(0.1, 0.0);
    self.grad.endPoint = CGPointMake(0.9, 1.0);
    [card.layer insertSublayer:self.grad atIndex:0];

    self.titleLbl = [[UILabel alloc] initWithFrame:CGRectMake(20, 18, w - 90, 28)];
    self.titleLbl.text = @"Parallel IPA";
    self.titleLbl.font = [UIFont systemFontOfSize:22 weight:UIFontWeightHeavy];
    [card addSubview:self.titleLbl];

    self.subLbl = [[UILabel alloc] initWithFrame:CGRectMake(20, 46, w - 90, 18)];
    self.subLbl.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [card addSubview:self.subLbl];

    UIButton *xBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    xBtn.frame = CGRectMake(w - 64, 18, 46, 36);
    xBtn.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.65];
    xBtn.layer.cornerRadius = 18;
    [xBtn setTitle:@"✕" forState:UIControlStateNormal];
    [xBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    xBtn.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    [xBtn addTarget:self action:@selector(closeMenu) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:xBtn];

    self.scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(14, 74, w - 28, h - 88)];
    [card addSubview:self.scroll];
    [self reloadRows];
}

- (void)reloadRows {
@implementation ParallelManager
+ (instancetype)shared { static ParallelManager *i; static dispatch_once_t o; dispatch_once(&o, ^{ i = [ParallelManager new]; i.savedBright = -1; }); return i; }
- (void)openMenu {
    if (GetB(@"st_haptics", YES)) [[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium] impactOccurred];
    ParallelMenuVC *vc = [ParallelMenuVC new];
    vc.modalPresentationStyle = UIModalPresentationOverFullScreen;
    vc.modalTransitionStyle = UIModalTransitionCrossDissolve;
    [TopVC() presentViewController:vc animated:YES completion:nil];
}
- (void)updateScrollTimer {
    [self.scrollTimer invalidate]; self.scrollTimer = nil;
    if (GetB(@"st_autoscroll", NO)) {
        self.scrollTimer = [NSTimer scheduledTimerWithTimeInterval:12.0 repeats:YES block:^(NSTimer *t) {
            for (UIView *v in ActiveWin().rootViewController.view.subviews)
                if ([v isKindOfClass:[UIScrollView class]] && ((UIScrollView *)v).pagingEnabled) {
                    UIScrollView *sv = (UIScrollView *)v;
                    if (sv.contentOffset.y + sv.bounds.size.height < sv.contentSize.height)
                        [sv setContentOffset:CGPointMake(0, sv.contentOffset.y + sv.bounds.size.height) animated:YES];
                }
        }];
    }
}
- (void)refreshEffects {
    UIWindow *w = ActiveWin(); if (!w) return;
    if (!self.gearBtn) {
        self.gearBtn = [UIButton buttonWithType:UIButtonTypeSystem];
        self.gearBtn.frame = CGRectMake(w.bounds.size.width - 54, 108, 38, 38);
        self.gearBtn.backgroundColor = [UIColor colorWithRed:0.04 green:0.46 blue:0.62 alpha:0.88];
        self.gearBtn.layer.cornerRadius = 19;
        self.gearBtn.layer.borderWidth = 1.2;
        self.gearBtn.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.75].CGColor;
        [self.gearBtn setTitle:@"⚙️" forState:UIControlStateNormal];
        [self.gearBtn addTarget:self action:@selector(openMenu) forControlEvents:UIControlEventTouchUpInside];
    }
    if (!self.gearBtn.superview) [w addSubview:self.gearBtn];
    [w bringSubviewToFront:self.gearBtn];
    self.gearBtn.hidden = GetB(@"st_hide_gear", NO);

    if (GetB(@"st_particles", NO)) {
        if (!self.emitter) {
            self.emitter = [CAEmitterLayer layer];
            self.emitter.emitterPosition = CGPointMake(w.bounds.size.width / 2.0, -10);
            self.emitter.emitterShape = kCAEmitterLayerLine;
            self.emitter.emitterSize = CGSizeMake(w.bounds.size.width, 1);
            CAEmitterCell *c = [CAEmitterCell emitterCell];
            c.birthRate = 10; c.lifetime = 8; c.velocity = 55; c.yAcceleration = 12; c.scale = 0.25; c.alphaSpeed = -0.08;
            UIGraphicsBeginImageContextWithOptions(CGSizeMake(12, 12), NO, 0);
            [[[UIColor whiteColor] colorWithAlphaComponent:0.85] setFill];
            [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(0, 0, 12, 12)] fill];
            c.contents = (__bridge id)UIGraphicsGetImageFromCurrentImageContext().CGImage;
            UIGraphicsEndImageContext();
            self.emitter.emitterCells = @[c];
        }
        if (!self.emitter.superview) [w.layer addSublayer:self.emitter];
    } else { [self.emitter removeFromSuperlayer]; self.emitter = nil; }

    w.layer.borderWidth = GetB(@"st_neon_border", NO) ? 2.5 : 0.0;
    w.layer.borderColor = [UIColor systemCyanColor].CGColor;
    w.layer.cornerRadius = GetB(@"st_neon_border", NO) ? 44.0 : 0.0;

    if (GetB(@"st_watch_hud", NO)) {
        if (!self.hudLbl) {
            self.hudLbl = [[UILabel alloc] initWithFrame:CGRectMake(16, 56, 110, 24)];
            self.hudLbl.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.7];
            self.hudLbl.textColor = [UIColor systemCyanColor];
            self.hudLbl.font = [UIFont monospacedDigitSystemFontOfSize:11 weight:UIFontWeightBold];
            self.hudLbl.textAlignment = NSTextAlignmentCenter;
            self.hudLbl.layer.cornerRadius = 12; self.hudLbl.clipsToBounds = YES;
        }
        if (!self.hudLbl.superview) [w addSubview:self.hudLbl];
        self.hudLbl.hidden = NO;
        if (!self.hudTimer) self.hudTimer = [NSTimer scheduledTimerWithTimeInterval:1 repeats:YES block:^(NSTimer *t) { self.secs++; self.hudLbl.text = [NSString stringWithFormat:@"⏱️ %ldm %02lds", (long)(self.secs/60), (long)(self.secs%60)]; }];
    } else { self.hudLbl.hidden = YES; [self.hudTimer invalidate]; self.hudTimer = nil; }
    StyleViews(w);
}
@end

%ctor {
    SafeSwizzle("AWEStoryViewModel", "markStoryAsViewed:", (IMP)sStory, &oStory);
    SafeSwizzle("AWEUserProfileViewController", "reportProfileView", (IMP)sProf, &oProf);
    SafeSwizzle("AWEIMChatViewController", "sendTypingStatus", (IMP)sType, &oType);
    SafeSwizzle("AWEIMMessageConversation", "markAllMessagesAsRead:", (IMP)sRead, &oRead);
    SafeSwizzle("AVPlayer", "setRate:", (IMP)sRate, &oRate);

    if (GetB(@"st_unlock_banners", YES)) {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        for (NSString *k in @[@"enable_profile_banner", @"enable_profile_background", @"enable_inbox_background", @"enable_im_chat_wallpaper"]) [ud setBool:YES forKey:k];
    }

    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *n) {
        if (GetB(@"st_faceid_lock", NO) && ![ParallelManager shared].unlocked) {
            LAContext *ctx = [LAContext new];
            if ([ctx canEvaluatePolicy:LAPolicyDeviceOwnerAuthentication error:nil])
                [ctx evaluatePolicy:LAPolicyDeviceOwnerAuthentication localizedReason:@"Unlock Parallel IPA" reply:^(BOOL ok, NSError *e) { dispatch_async(dispatch_get_main_queue(), ^{ if (ok) [ParallelManager shared].unlocked = YES; else exit(0); }); }];
        }
        UIWindow *w = ActiveWin();
        if (w && w.tag != 998877) {
            w.tag = 998877;
            UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:[ParallelManager shared] action:@selector(openMenu)];
            tap.numberOfTouchesRequired = 3;
            [w addGestureRecognizer:tap];
        }
        [[ParallelManager shared] refreshEffects];
        [[ParallelManager shared] updateScrollTimer];
    }];
}
