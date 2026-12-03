#import <UIKit/UIKit.h>
#import <MapKit/MapKit.h>
#import <CoreLocation/CoreLocation.h>
#import <CoreTelephony/CTCarrier.h>

// Helper to read/write saved settings
static BOOL GetPrefBool(NSString *key, BOOL defaultVal) {
    id val = [[NSUserDefaults standardUserDefaults] objectForKey:key];
    return val ? [val boolValue] : defaultVal;
}

static NSString *GetPrefString(NSString *key, NSString *defaultVal) {
    NSString *val = [[NSUserDefaults standardUserDefaults] stringForKey:key];
    return val.length > 0 ? val : defaultVal;
}

// ==========================================
// 1. OPENSTREETMAP INTERACTIVE VIEWER
// ==========================================
@interface SilvrauxOSMViewController : UIViewController <MKMapViewDelegate>
@property (nonatomic, strong) MKMapView *mapView;
@property (nonatomic, strong) UILabel *coordLabel;
@end

@implementation SilvrauxOSMViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor systemBackgroundColor];

    self.mapView = [[MKMapView alloc] initWithFrame:self.view.bounds];
    self.mapView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.mapView.delegate = self;
    [self.view addSubview:self.mapView];

    // Load Free OpenStreetMap Tiles
    MKTileOverlay *osmOverlay = [[MKTileOverlay alloc] initWithURLTemplate:@"https://openstreetmap.org{z}/{x}/{y}.png"];
    osmOverlay.canReplaceMapContent = YES;
    [self.mapView addOverlay:osmOverlay level:MKOverlayLevelAboveLabels];

    // Top Close & Save Pin Bar
    UIView *topBar = [[UIView alloc] initWithFrame:CGRectMake(16, 54, self.view.bounds.size.width - 32, 50)];
    topBar.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.8];
    topBar.layer.cornerRadius = 14;
    topBar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [self.view addSubview:topBar];

    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    closeBtn.frame = CGRectMake(12, 5, 70, 40);
    [closeBtn setTitle:@"Close" forState:UIControlStateNormal];
    [closeBtn setTitleColor:[UIColor systemRedColor] forState:UIControlStateNormal];
    closeBtn.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    [closeBtn addTarget:self action:@selector(closeMap) forControlEvents:UIControlEventTouchUpInside];
    [topBar addSubview:closeBtn];

    UIButton *pinBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    pinBtn.frame = CGRectMake(topBar.bounds.size.width - 125, 5, 115, 40);
    pinBtn.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    [pinBtn setTitle:@"Set Center Pin" forState:UIControlStateNormal];
    [pinBtn setTitleColor:[UIColor systemGreenColor] forState:UIControlStateNormal];
    pinBtn.titleLabel.font = [UIFont boldSystemFontOfSize:14];
    [pinBtn addTarget:self action:@selector(saveCenterLocation) forControlEvents:UIControlEventTouchUpInside];
    [topBar addSubview:pinBtn];

    self.coordLabel = [[UILabel alloc] initWithFrame:CGRectMake(16, self.view.bounds.size.height - 90, self.view.bounds.size.width - 32, 40)];
    self.coordLabel.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.75];
    self.coordLabel.textColor = [UIColor whiteColor];
    self.coordLabel.textAlignment = NSTextAlignmentCenter;
    self.coordLabel.font = [UIFont monospacedSystemFontOfSize:13 weight:UIFontWeightMedium];
    self.coordLabel.layer.cornerRadius = 10;
    self.coordLabel.clipsToBounds = YES;
    self.coordLabel.text = @"OpenStreetMap • Pan & Tap 'Set Center Pin'";
    self.coordLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin;
    [self.view addSubview:self.coordLabel];
}

- (MKOverlayRenderer *)mapView:(MKMapView *)mapView rendererForOverlay:(id<MKOverlay>)overlay {
    if ([overlay isKindOfClass:[MKTileOverlay class]]) {
        return [[MKTileOverlayRenderer alloc] initWithTileOverlay:overlay];
    }
    return nil;
}

- (void)saveCenterLocation {
    CLLocationCoordinate2D center = self.mapView.centerCoordinate;
    [[NSUserDefaults standardUserDefaults] setDouble:center.latitude forKey:@"st_lat"];
    [[NSUserDefaults standardUserDefaults] setDouble:center.longitude forKey:@"st_lon"];
    [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"st_spoof_gps"];
    [[NSUserDefaults standardUserDefaults] synchronize];

    [self.mapView removeAnnotations:self.mapView.annotations];
    MKPointAnnotation *pin = [[MKPointAnnotation alloc] init];
    pin.coordinate = center;
    pin.title = @"Spoofed Pin";
    [self.mapView addAnnotation:pin];

    self.coordLabel.text = [NSString stringWithFormat:@"Saved: %.4f, %.4f", center.latitude, center.longitude];
}

- (void)closeMap {
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end

// ==========================================
// 2. REGION & CARRIER SPOOFING
// ==========================================
%hook NSLocale
- (NSString *)countryCode {
    if (GetPrefBool(@"st_region_enabled", NO)) {
        return GetPrefString(@"st_country_code", @"SG");
    }
    return %orig;
}
- (NSString *)regionCode {
    if (GetPrefBool(@"st_region_enabled", NO)) {
        return GetPrefString(@"st_country_code", @"SG");
    }
    return %orig;
}
%end

%hook CTCarrier
- (NSString *)isoCountryCode {
    if (GetPrefBool(@"st_region_enabled", NO)) {
        return [GetPrefString(@"st_country_code", @"SG") lowercaseString];
    }
    return %orig;
}
%end

// ==========================================
// 3. OPTIONAL GPS SPOOF FROM OPENSTREETMAP PIN
// ==========================================
%hook CLLocation
- (CLLocationCoordinate2D)coordinate {
    if (GetPrefBool(@"st_spoof_gps", NO)) {
        double lat = [[NSUserDefaults standardUserDefaults] doubleForKey:@"st_lat"];
        double lon = [[NSUserDefaults standardUserDefaults] doubleForKey:@"st_lon"];
        if (lat != 0.0 || lon != 0.0) {
            return CLLocationCoordinate2DMake(lat, lon);
        }
    }
    return %orig;
}
%end

// ==========================================
// 4. ANTI-SCREENSHOT & RECORDING BYPASS
// ==========================================
%hook UIScreen
- (BOOL)isCaptured {
    if (GetPrefBool(@"st_anti_ss", YES)) {
        return NO;
    }
    return %orig;
}
%end

// ==========================================
// 5. ANONYMOUS STORY / PROFILE VIEW GUARDS
// ==========================================
%group TikTokInternalHooks
%hook AWEStoryViewModel
- (void)markStoryAsViewed:(id)arg1 {
    if (GetPrefBool(@"st_anon_story", YES)) return;
    %orig;
}
%end

%hook AWEUserProfileViewController
- (void)reportProfileView {
    if (GetPrefBool(@"st_anon_profile", YES)) return;
    %orig;
}
%end
%end

// ==========================================
// 6. IN-APP SETTINGS MENU (3-FINGER TAP ANYWHERE)
// ==========================================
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
    BOOL anonStory = GetPrefBool(@"st_anon_story", YES);
    BOOL anonProfile = GetPrefBool(@"st_anon_profile", YES);
    BOOL antiSS = GetPrefBool(@"st_anti_ss", YES);
    BOOL gpsOn = GetPrefBool(@"st_spoof_gps", NO);

    NSString *statusMsg = [NSString stringWithFormat:@"Region Spoof: %@ (%@)\nAnon Story: %@ | Anon Profile: %@\nAnti-Screenshot: %@ | OSM GPS Pin: %@",
                           regionOn ? @"ON" : @"OFF", code,
                           anonStory ? @"ON" : @"OFF",
                           anonProfile ? @"ON" : @"OFF",
                           antiSS ? @"ON" : @"OFF",
                           gpsOn ? @"ON" : @"OFF"];

    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"Silvraux TikTokTweak"
                                                                   message:statusMsg
                                                            preferredStyle:UIAlertControllerStyleActionSheet];

    // Open Free OpenStreetMap Viewer
    [sheet addAction:[UIAlertAction actionWithTitle:@"🗺️ Open Free OpenStreetMap" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        SilvrauxOSMViewController *mapVC = [[SilvrauxOSMViewController alloc] init];
        mapVC.modalPresentationStyle = UIModalPresentationFullScreen;
        [topVC presentViewController:mapVC animated:YES completion:nil];
    }]];

    // Toggle GPS Pin Spoof
    [sheet addAction:[UIAlertAction actionWithTitle:[NSString stringWithFormat:@"📍 Toggle OSM GPS Pin (%@)", gpsOn ? @"ON" : @"OFF"] style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        [[NSUserDefaults standardUserDefaults] setBool:!gpsOn forKey:@"st_spoof_gps"];
    }]];

        // Region Spoofer Picker (Unlocks Profile Banner / Inbox Background flags)
    [sheet addAction:[UIAlertAction actionWithTitle:@"🌍 Change Spoof Region (SG / GB / BR / US / OFF)" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        UIAlertController *regAlert = [UIAlertController alertControllerWithTitle:@"Select Region (Restart App After)"
                                                                          message:@"SG & GB often unlock Profile Banner & Inbox Background rollouts."
                                                                   preferredStyle:UIAlertControllerStyleAlert];
        for (NSString *c in @[@"SG", @"GB", @"BR", @"JP", @"US"]) {
            [regAlert addAction:[UIAlertAction actionWithTitle:c style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
                [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"st_region_enabled"];
                [[NSUserDefaults standardUserDefaults] setObject:c forKey:@"st_country_code"];
            }]];
        }
        [regAlert addAction:[UIAlertAction actionWithTitle:@"Disable Region Spoof" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a) {
            [[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"st_region_enabled"];
        }]];
        [regAlert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
        [topVC presentViewController:regAlert animated:YES completion:nil];
    }]];

    // Toggle Anonymous Story View
    [sheet addAction:[UIAlertAction actionWithTitle:[NSString stringWithFormat:@"👁️ Anonymous Story View (%@)", anonStory ? @"ON" : @"OFF"] style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        [[NSUserDefaults standardUserDefaults] setBool:!anonStory forKey:@"st_anon_story"];
    }]];

    // Toggle Anonymous Profile View
    [sheet addAction:[UIAlertAction actionWithTitle:[NSString stringWithFormat:@"🕵️ Anonymous Profile View (%@)", anonProfile ? @"ON" : @"OFF"] style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        [[NSUserDefaults standardUserDefaults] setBool:!anonProfile forKey:@"st_anon_profile"];
    }]];

    // Toggle Anti-Screenshot
    [sheet addAction:[UIAlertAction actionWithTitle:[NSString stringWithFormat:@"📸 Anti-Screenshot / Recording (%@)", antiSS ? @"ON" : @"OFF"] style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        [[NSUserDefaults standardUserDefaults] setBool:!antiSS forKey:@"st_anti_ss"];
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

%ctor {
    %init;
    if (objc_getClass("AWEStoryViewModel") || objc_getClass("AWEUserProfileViewController")) {
        %init(TikTokInternalHooks);
    }
}

