#import <UIKit/UIKit.h>

static BOOL GetPrefBool(NSString *key, BOOL defaultVal) {
    id val = [[NSUserDefaults standardUserDefaults] objectForKey:key];
    return val ? [val boolValue] : defaultVal;
}

static NSString *GetPrefString(NSString *key, NSString *defaultVal) {
    NSString *val = [[NSUserDefaults standardUserDefaults] stringForKey:key];
    return val.length > 0 ? val : defaultVal;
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

@interface SilvrauxMenuHandler : NSObject
+ (instancetype)shared;
- (void)showMenu;
@end

@implementation SilvrauxMenuHandler

+ (instancetype)shared {
    static SilvrauxMenuHandler *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[SilvrauxMenuHandler alloc] init];
    });
    return instance;
}

- (void)showMenu {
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

@end

%ctor {
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                      object:nil
                                                       queue:[NSOperationQueue mainQueue]
                                                  usingBlock:^(NSNotification *note) {
        UIWindow *win = GetActiveWindow();
        if (win && win.tag != 998877) {
            win.tag = 998877;
            UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:[SilvrauxMenuHandler shared]
                                                                                  action:@selector(showMenu)];
            tap.numberOfTouchesRequired = 3;
            [win addGestureRecognizer:tap];
        }
    }];
}
