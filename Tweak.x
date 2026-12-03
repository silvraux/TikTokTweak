#import <UIKit/UIKit.h>

static BOOL GetPrefBool(NSString *key, BOOL defaultVal) {
    id val = [[NSUserDefaults standardUserDefaults] objectForKey:key];
    return val ? [val boolValue] : defaultVal;
}

static NSString *GetPrefString(NSString *key, NSString *defaultVal) {
    NSString *val = [[NSUserDefaults standardUserDefaults] stringForKey:key];
    return val.length > 0 ? val : defaultVal;
}

static UIViewController *TopMostViewController(void) {
    UIWindow *keyWindow = nil;
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if (scene.activationState == UISceneActivationStateForegroundActive && [scene isKindOfClass:[UIWindowScene class]]) {
            for (UIWindow *w in ((UIWindowScene *)scene).windows) {
                if (w.isKeyWindow) { keyWindow = w; break; }
            }
        }
    }
    UIViewController *top = keyWindow.rootViewController;
    while (top.presentedViewController) {
        top = top.presentedViewController;
    }
    return top;
}

static void ShowSilvrauxMenu(void) {
    UIViewController *topVC = TopMostViewController();
    if (!topVC) return;

    BOOL regionOn = GetPrefBool(@"st_region_enabled", NO);
    NSString *code = GetPrefString(@"st_country_code", @"SG");

    NSString *statusMsg = [NSString stringWithFormat:@"Region Override: %@ (%@)",
                           regionOn ? @"ON" : @"OFF", code];

    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"Silvraux TikTokTweak"
                                                                   message:statusMsg
                                                            preferredStyle:UIAlertControllerStyleActionSheet];

    [sheet addAction:[UIAlertAction actionWithTitle:@"🌍 Set App Region Override (SG / GB / BR / JP / US / OFF)" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        UIAlertController *regAlert = [UIAlertController alertControllerWithTitle:@"Select Region (Restart App After)"
                                                                          message:@"Sets per-app AppleLanguages country override safely."
                                                                   preferredStyle:UIAlertControllerStyleAlert];
        for (NSString *c in @[@"SG", @"GB", @"BR", @"JP", @"US"]) {
            [regAlert addAction:[UIAlertAction actionWithTitle:c style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
                [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"st_region_enabled"];
                [[NSUserDefaults standardUserDefaults] setObject:c forKey:@"st_country_code"];
                NSString *langRegion = [NSString stringWithFormat:@"en_%@", c];
                [[NSUserDefaults standardUserDefaults] setObject:@[langRegion] forKey:@"AppleLanguages"];
                [[NSUserDefaults standardUserDefaults] synchronize];
            }]];
        }
        [regAlert addAction:[UIAlertAction actionWithTitle:@"Disable Region Override" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
            [[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"st_region_enabled"];
            [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"AppleLanguages"];
            [[NSUserDefaults standardUserDefaults] synchronize];
        }]];
        [regAlert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
        [topVC presentViewController:regAlert animated:YES completion:nil];
    }]];

    [sheet addAction:[UIAlertAction actionWithTitle:@"Close" style:UIAlertActionStyleCancel handler:nil]];
    [topVC presentViewController:sheet animated:YES completion:nil];
}

%hook UIWindow
- (void)becomeKeyWindow {
    %orig;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        UITapGestureRecognizer *threeFingerTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleSilvrauxMenuTap)];
        threeFingerTap.numberOfTouchesRequired = 3;
        [self addGestureRecognizer:threeFingerTap];
    });
}

%new
- (void)handleSilvrauxMenuTap {
    ShowSilvrauxMenu();
}
%end
