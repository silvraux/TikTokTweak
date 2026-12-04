#import <UIKit/UIKit.h>
#import <PhotosUI/PhotosUI.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <QuartzCore/QuartzCore.h>
#import <math.h>
#import <stdlib.h>

static NSString * const PTGatePreferenceKey = @"pt_profile_bg_gate";
static NSString * const PTInboxWallpaperOpacityKey = @"pt_inbox_wallpaper_opacity";
static NSString * const PTProfileWallpaperOpacityKey = @"pt_profile_wallpaper_opacity";
static NSString * const PTLayoutCaptureSavedKey = @"pt_layout_capture_saved";
static NSString * const PTLayoutCaptureDateKey = @"pt_layout_capture_date";
static NSString * const PTLayoutCaptureErrorKey = @"pt_layout_capture_error";
static NSString * const PTFYPLayoutEnabledKey = @"pt_fyp_layout_enabled";
static NSString * const PTInboxWallpaperFilename = @"pt_inbox_wallpaper.jpg";
static NSString * const PTProfileWallpaperFilename = @"pt_profile_wallpaper.jpg";
static NSString * const PTWelcomeShownKey = @"pt_firetok_welcome_shown";
static BOOL PTGateEnabled(void) { return [NSUserDefaults.standardUserDefaults boolForKey:PTGatePreferenceKey]; }
static void PTSetGateEnabled(BOOL enabled) { [NSUserDefaults.standardUserDefaults setBool:enabled forKey:PTGatePreferenceKey]; }
static BOOL PTFYPLayoutEnabled(void) {
    NSNumber *value=[NSUserDefaults.standardUserDefaults objectForKey:PTFYPLayoutEnabledKey];
    return value ? value.boolValue : YES;
}
static void PTSetFYPLayoutEnabled(BOOL enabled) { [NSUserDefaults.standardUserDefaults setBool:enabled forKey:PTFYPLayoutEnabledKey]; }
static NSString *PTInboxWallpaperPath(void) {
    NSURL *directory=[NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject;
    return directory ? [directory URLByAppendingPathComponent:PTInboxWallpaperFilename].path : nil;
}
static NSString *PTProfileWallpaperPath(void) {
    NSURL *directory=[NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject;
    return directory ? [directory URLByAppendingPathComponent:PTProfileWallpaperFilename].path : nil;
}
static BOOL PTInboxWallpaperEnabled(void) {
    NSString *path=PTInboxWallpaperPath();
    return path.length && [NSFileManager.defaultManager fileExistsAtPath:path];
}
static CGFloat PTInboxWallpaperOpacity(void) {
    id value=[NSUserDefaults.standardUserDefaults objectForKey:PTInboxWallpaperOpacityKey];
    return value ? MIN(.80,MAX(.12,[value doubleValue])) : .48;
}
static BOOL PTProfileWallpaperEnabled(void) {
    NSString *path=PTProfileWallpaperPath();
    return path.length && [NSFileManager.defaultManager fileExistsAtPath:path];
}
static CGFloat PTProfileWallpaperOpacity(void) {
    id value=[NSUserDefaults.standardUserDefaults objectForKey:PTProfileWallpaperOpacityKey];
    return value ? MIN(.80,MAX(.12,[value doubleValue])) : .48;
}
static NSString *PTLayoutCaptureStatus(void) {
    NSDate *date=[NSUserDefaults.standardUserDefaults objectForKey:PTLayoutCaptureDateKey];
    if (![date isKindOfClass:NSDate.class]) return nil;
    NSDateFormatter *formatter=[NSDateFormatter new];
    formatter.dateStyle=NSDateFormatterShortStyle; formatter.timeStyle=NSDateFormatterShortStyle;
    BOOL saved=[NSUserDefaults.standardUserDefaults boolForKey:PTLayoutCaptureSavedKey];
    NSString *status=[NSString stringWithFormat:@"Last capture %@ at %@",saved ? @"saved" : @"failed",[formatter stringFromDate:date]];
    NSString *detail=[NSUserDefaults.standardUserDefaults stringForKey:PTLayoutCaptureErrorKey];
    return detail.length && !saved ? [status stringByAppendingFormat:@" • %@",detail] : status;
}
static UIWindow *PTWindow(void);
static UIViewController *PTTop(void);
static void PTPresentDiagnosticsResult(BOOL saved, NSError *error);
static NSUInteger PTApplyFYPLayoutToVisibleRoots(void);
static void PTRefreshInboxWallpaperViews(void);
static UIView *PTInboxWallpaperHostView(UIViewController *controller);
static UIView *PTProfileWallpaperHostView(UIViewController *controller);
static void PTApplyProfileWallpaper(UIViewController *controller);
static void PTInstallProfileWallpaperHooks(void);
static void PTInstallSettingsEntryHooks(void);
static void PTInstallProfileMenuLongPress(void);
static void PTInstallFYPMapsTab(void);

static void PTShowWelcomeBanner(void) {
    if ([NSUserDefaults.standardUserDefaults boolForKey:PTWelcomeShownKey]) return;
    UIWindow *window=PTWindow();
    if (!window) return;
    [NSUserDefaults.standardUserDefaults setBool:YES forKey:PTWelcomeShownKey];
    UIVisualEffectView *banner=[[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterialDark]];
    banner.accessibilityViewIsModal=NO;
    banner.layer.cornerRadius=14;
    banner.layer.masksToBounds=YES;
    banner.layer.zPosition=CGFLOAT_MAX;
    banner.alpha=0;
    CGFloat width=MIN(CGRectGetWidth(window.bounds)-32,390);
    banner.frame=CGRectMake((CGRectGetWidth(window.bounds)-width)/2,window.safeAreaInsets.top+10,width,62);
    UILabel *title=[[UILabel alloc] initWithFrame:CGRectMake(16,10,width-32,22)];
    title.text=@"Welcome to firetok";
    title.textColor=UIColor.whiteColor;
    title.font=[UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    UILabel *detail=[[UILabel alloc] initWithFrame:CGRectMake(16,33,width-32,18)];
    detail.text=@"Your local TikTok customizations are ready.";
    detail.textColor=[UIColor colorWithWhite:1 alpha:.78];
    detail.font=[UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
    [banner.contentView addSubview:title];
    [banner.contentView addSubview:detail];
    [window addSubview:banner];
    [UIView animateWithDuration:.25 animations:^{ banner.alpha=1; } completion:^(__unused BOOL finished){
        [UIView animateWithDuration:.25 delay:3.2 options:UIViewAnimationOptionBeginFromCurrentState animations:^{ banner.alpha=0; } completion:^(__unused BOOL done){ [banner removeFromSuperview]; }];
    }];
}

static BOOL PTIsTargetTikTokBuild(void) {
    NSDictionary *info=NSBundle.mainBundle.infoDictionary;
    return [NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.zhiliaoapp.musically"] &&
        [info[@"CFBundleShortVersionString"] isEqualToString:@"47.6.0"] &&
        [info[@"CFBundleVersion"] isEqualToString:@"476038"];
}

static NSInteger (*PTOriginalProfileBgAllowList)(id,SEL)=NULL;
static BOOL (*PTOriginalProfileEnableBg)(id,SEL)=NULL;
static BOOL PTProfileBgAllowListInstalled=NO;
static BOOL PTProfileEnableBgInstalled=NO;
static BOOL PTProfileBackgroundHooksInstalled(void) { return PTProfileBgAllowListInstalled && PTProfileEnableBgInstalled; }
static NSInteger PTProfileBgAllowListHook(id self, SEL _cmd) {
    return PTGateEnabled() ? 1 : (PTOriginalProfileBgAllowList ? PTOriginalProfileBgAllowList(self,_cmd) : 0);
}
static BOOL PTProfileEnableBgHook(id self, SEL _cmd) {
    return PTGateEnabled() ? YES : (PTOriginalProfileEnableBg ? PTOriginalProfileEnableBg(self,_cmd) : NO);
}

static BOOL PTMethodHasSimpleSignature(Method method, char returnCode) {
    if (!method || method_getNumberOfArguments(method)!=2) return NO;
    char *returnType=method_copyReturnType(method);
    char *selfType=method_copyArgumentType(method,0);
    char *selectorType=method_copyArgumentType(method,1);
    BOOL valid=returnType && returnType[0]==returnCode && returnType[1]=='\0' &&
        selfType && selfType[0]=='@' && selfType[1]=='\0' &&
        selectorType && selectorType[0]==':' && selectorType[1]=='\0';
    free(returnType);
    free(selfType);
    free(selectorType);
    return valid;
}
static BOOL PTMethodHasVoidBoolArgumentSignature(Method method) {
    if (!method || method_getNumberOfArguments(method)!=3) return NO;
    char *returnType=method_copyReturnType(method);
    char *selfType=method_copyArgumentType(method,0);
    char *selectorType=method_copyArgumentType(method,1);
    char *argumentType=method_copyArgumentType(method,2);
    BOOL valid=returnType && returnType[0]=='v' && returnType[1]=='\0' &&
        selfType && selfType[0]=='@' && selfType[1]=='\0' &&
        selectorType && selectorType[0]==':' && selectorType[1]=='\0' &&
        argumentType && (argumentType[0]=='B' || argumentType[0]=='c') && argumentType[1]=='\0';
    free(returnType);
    free(selfType);
    free(selectorType);
    free(argumentType);
    return valid;
}
static BOOL PTMethodHasVoidIntegerArgumentSignature(Method method) {
    if (!method || method_getNumberOfArguments(method)!=3) return NO;
    char *returnType=method_copyReturnType(method);
    char *selfType=method_copyArgumentType(method,0);
    char *selectorType=method_copyArgumentType(method,1);
    char *argumentType=method_copyArgumentType(method,2);
    BOOL valid=returnType && returnType[0]=='v' && returnType[1]=='\0' &&
        selfType && selfType[0]=='@' && selfType[1]=='\0' &&
        selectorType && selectorType[0]==':' && selectorType[1]=='\0' &&
        argumentType && (argumentType[0]=='Q' || argumentType[0]=='q' || argumentType[0]=='I' ||
            argumentType[0]=='i' || argumentType[0]=='L' || argumentType[0]=='l') && argumentType[1]=='\0';
    free(returnType);
    free(selfType);
    free(selectorType);
    free(argumentType);
    return valid;
}
static BOOL PTMethodHasVoidTwoObjectArgumentSignature(Method method) {
    if (!method || method_getNumberOfArguments(method)!=4) return NO;
    char *returnType=method_copyReturnType(method);
    char *selfType=method_copyArgumentType(method,0);
    char *selectorType=method_copyArgumentType(method,1);
    char *firstArgumentType=method_copyArgumentType(method,2);
    char *secondArgumentType=method_copyArgumentType(method,3);
    BOOL valid=returnType && returnType[0]=='v' && returnType[1]=='\0' &&
        selfType && selfType[0]=='@' && selfType[1]=='\0' &&
        selectorType && selectorType[0]==':' && selectorType[1]=='\0' &&
        firstArgumentType && firstArgumentType[0]=='@' && firstArgumentType[1]=='\0' &&
        secondArgumentType && secondArgumentType[0]=='@' && secondArgumentType[1]=='\0';
    free(returnType);
    free(selfType);
    free(selectorType);
    free(firstArgumentType);
    free(secondArgumentType);
    return valid;
}
static Method PTDirectMethod(Class cls, SEL selector) {
    if (!cls || !selector) return NULL;
    unsigned int count=0;
    Method *methods=class_copyMethodList(cls,&count);
    Method result=NULL;
    for (unsigned int i=0;i<count;i++) if (method_getName(methods[i])==selector) { result=methods[i]; break; }
    free(methods);
    return result;
}

#import "PTLiquidGlassTabBar.h"
#import "PTLayoutDiagnostics.h"

static NSArray<NSDictionary *> *PTMapPlaces(void) {
    return @[
        @{@"name":@"New York City", @"detail":@"New York, NY", @"category":@"City", @"lat":@40.7128, @"lon":@-74.0060},
        @{@"name":@"Los Angeles", @"detail":@"Los Angeles, CA", @"category":@"City", @"lat":@34.0522, @"lon":@-118.2437},
        @{@"name":@"Chicago", @"detail":@"Chicago, IL", @"category":@"City", @"lat":@41.8781, @"lon":@-87.6298},
        @{@"name":@"Miami", @"detail":@"Miami, FL", @"category":@"City", @"lat":@25.7617, @"lon":@-80.1918},
        @{@"name":@"Seattle", @"detail":@"Seattle, WA", @"category":@"City", @"lat":@47.6062, @"lon":@-122.3321},
        @{@"name":@"Central Park", @"detail":@"New York, NY", @"category":@"Park", @"lat":@40.7829, @"lon":@-73.9654},
        @{@"name":@"Golden Gate Bridge", @"detail":@"San Francisco, CA", @"category":@"Landmark", @"lat":@37.8199, @"lon":@-122.4783},
        @{@"name":@"The Bean", @"detail":@"Chicago, IL", @"category":@"Landmark", @"lat":@41.8826, @"lon":@-87.6233},
        @{@"name":@"South Beach", @"detail":@"Miami Beach, FL", @"category":@"Beach", @"lat":@25.7826, @"lon":@-80.1300}
    ];
}

static CGFloat PTMapLatitudeToY(double latitude, CGRect bounds) {
    return CGRectGetMidY(bounds) - (CGFloat)((latitude-38.0) * 4.5);
}
static CGFloat PTMapLongitudeToX(double longitude, CGRect bounds) {
    return CGRectGetMidX(bounds) + (CGFloat)((longitude+96.0) * 2.3);
}

@interface PTMapsCanvasView : UIView
@property(nonatomic,strong) NSArray<NSDictionary *> *places;
@property(nonatomic,copy) void (^placeTapped)(NSDictionary *place);
@end

@implementation PTMapsCanvasView
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self=[super initWithFrame:frame])) {
        self.backgroundColor=[UIColor colorWithRed:.015 green:.02 blue:.028 alpha:1];
        self.opaque=YES;
        self.layer.cornerRadius=18;
        self.clipsToBounds=YES;
    }
    return self;
}
- (void)setPlaces:(NSArray<NSDictionary *> *)places {
    _places=[places copy];
    for (UIView *subview in [self.subviews copy]) [subview removeFromSuperview];
    for (NSDictionary *place in _places) {
        UIButton *marker=[UIButton buttonWithType:UIButtonTypeSystem];
        marker.accessibilityLabel=place[@"name"];
        marker.accessibilityIdentifier=@"TikTokTweakMapMarker";
        marker.tag=[_places indexOfObjectIdenticalTo:place]+1;
        marker.backgroundColor=[UIColor colorWithRed:1 green:.28 blue:.12 alpha:.95];
        marker.layer.cornerRadius=7;
        marker.layer.borderWidth=2;
        marker.layer.borderColor=[UIColor colorWithWhite:1 alpha:.85].CGColor;
        [marker addTarget:self action:@selector(markerTapped:) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:marker];
    }
    [self setNeedsLayout];
    [self setNeedsDisplay];
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGRect mapBounds=CGRectInset(self.bounds,18,20);
    for (UIView *subview in self.subviews) {
        NSDictionary *place=(subview.tag>0 && subview.tag<=self.places.count) ? self.places[subview.tag-1] : nil;
        if (!place) continue;
        CGFloat x=PTMapLongitudeToX([place[@"lon"] doubleValue],mapBounds);
        CGFloat y=PTMapLatitudeToY([place[@"lat"] doubleValue],mapBounds);
        subview.frame=CGRectMake(x-7,y-7,14,14);
    }
}
- (void)drawRect:(CGRect)rect {
    [super drawRect:rect];
    CGContextRef context=UIGraphicsGetCurrentContext();
    CGContextSetStrokeColorWithColor(context,[UIColor colorWithWhite:.18 alpha:.85].CGColor);
    CGContextSetLineWidth(context,1);
    CGFloat grid=CGRectGetWidth(rect)/7.0;
    for (CGFloat x=grid;x<CGRectGetWidth(rect);x+=grid) { CGContextMoveToPoint(context,x,0); CGContextAddLineToPoint(context,x,CGRectGetHeight(rect)); }
    for (CGFloat y=grid;y<CGRectGetHeight(rect);y+=grid) { CGContextMoveToPoint(context,0,y); CGContextAddLineToPoint(context,CGRectGetWidth(rect),y); }
    CGContextStrokePath(context);
    UIBezierPath *outline=[UIBezierPath bezierPath];
    [outline moveToPoint:CGPointMake(40,CGRectGetHeight(rect)*.35)];
    [outline addCurveToPoint:CGPointMake(CGRectGetWidth(rect)*.42,CGRectGetHeight(rect)*.72) controlPoint1:CGPointMake(100,CGRectGetHeight(rect)*.05) controlPoint2:CGPointMake(210,CGRectGetHeight(rect)*.82)];
    [outline addCurveToPoint:CGPointMake(CGRectGetWidth(rect)-34,CGRectGetHeight(rect)*.28) controlPoint1:CGPointMake(CGRectGetWidth(rect)*.64,CGRectGetHeight(rect)*.72) controlPoint2:CGPointMake(CGRectGetWidth(rect)-90,CGRectGetHeight(rect)*.05)];
    [outline addCurveToPoint:CGPointMake(40,CGRectGetHeight(rect)*.35) controlPoint1:CGPointMake(CGRectGetWidth(rect)-10,CGRectGetHeight(rect)*.62) controlPoint2:CGPointMake(90,CGRectGetHeight(rect)*.78)];
    [[UIColor colorWithRed:.10 green:.48 blue:.50 alpha:.9] setStroke];
    outline.lineWidth=1.5;
    [outline stroke];
    [[UIColor colorWithWhite:.65 alpha:.34] setStroke];
    UIBezierPath *road=[UIBezierPath bezierPath];
    [road moveToPoint:CGPointMake(25,CGRectGetHeight(rect)*.62)];
    [road addCurveToPoint:CGPointMake(CGRectGetWidth(rect)-20,CGRectGetHeight(rect)*.48) controlPoint1:CGPointMake(CGRectGetWidth(rect)*.35,CGRectGetHeight(rect)*.9) controlPoint2:CGPointMake(CGRectGetWidth(rect)*.62,CGRectGetHeight(rect)*.12)];
    road.lineWidth=1;
    [road stroke];
}
- (void)markerTapped:(UIButton *)sender {
    if (sender.tag>0 && sender.tag<=self.places.count && self.placeTapped) self.placeTapped(self.places[sender.tag-1]);
}
@end

@interface PTMapsViewController : UIViewController <UISearchBarDelegate>
@property(nonatomic,strong) UISearchBar *searchBar;
@property(nonatomic,strong) PTMapsCanvasView *mapView;
@property(nonatomic,strong) UISegmentedControl *categoryControl;
@property(nonatomic,strong) UIView *detailCard;
@property(nonatomic,strong) UILabel *detailLabel;
@property(nonatomic,strong) NSArray<NSDictionary *> *visiblePlaces;
@property(nonatomic,strong) NSDictionary *selectedPlace;
@end

@implementation PTMapsViewController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor=[UIColor colorWithRed:.008 green:.01 blue:.015 alpha:1];
    self.view.accessibilityIdentifier=@"TikTokTweakBlackMapsScreen";
    self.title=@"Maps";
    self.visiblePlaces=PTMapPlaces();
    UILabel *title=[[UILabel alloc] initWithFrame:CGRectZero];
    title.text=@"FireTok Maps"; title.textColor=UIColor.whiteColor; title.font=[UIFont systemFontOfSize:26 weight:UIFontWeightBold];
    title.translatesAutoresizingMaskIntoConstraints=NO; [self.view addSubview:title];
    UIButton *close=[UIButton buttonWithType:UIButtonTypeSystem]; [close setTitle:@"Done" forState:UIControlStateNormal]; close.tintColor=[UIColor colorWithRed:1 green:.35 blue:.16 alpha:1]; close.translatesAutoresizingMaskIntoConstraints=NO; [close addTarget:self action:@selector(closeMaps) forControlEvents:UIControlEventTouchUpInside]; [self.view addSubview:close];
    self.searchBar=[[UISearchBar alloc] initWithFrame:CGRectZero]; self.searchBar.placeholder=@"Search cities and destinations"; self.searchBar.delegate=self; self.searchBar.searchBarStyle=UISearchBarStyleMinimal; self.searchBar.translatesAutoresizingMaskIntoConstraints=NO; [self.view addSubview:self.searchBar];
    self.categoryControl=[[UISegmentedControl alloc] initWithItems:@[@"All",@"Cities",@"Places"]]; self.categoryControl.selectedSegmentIndex=0; self.categoryControl.translatesAutoresizingMaskIntoConstraints=NO; [self.categoryControl addTarget:self action:@selector(categoryChanged:) forControlEvents:UIControlEventValueChanged]; [self.view addSubview:self.categoryControl];
    self.mapView=[[PTMapsCanvasView alloc] initWithFrame:CGRectZero]; self.mapView.places=self.visiblePlaces; __weak typeof(self) weakSelf=self; self.mapView.placeTapped=^(NSDictionary *place){ [weakSelf selectPlace:place]; }; self.mapView.translatesAutoresizingMaskIntoConstraints=NO; [self.view addSubview:self.mapView];
    self.detailCard=[UIView new]; self.detailCard.backgroundColor=[UIColor colorWithWhite:.10 alpha:.96]; self.detailCard.layer.cornerRadius=18; self.detailCard.translatesAutoresizingMaskIntoConstraints=NO; [self.view addSubview:self.detailCard];
    self.detailLabel=[[UILabel alloc] initWithFrame:CGRectZero]; self.detailLabel.text=@"Tap a marker to see destination details"; self.detailLabel.textColor=[UIColor colorWithWhite:.78 alpha:1]; self.detailLabel.numberOfLines=0; self.detailLabel.translatesAutoresizingMaskIntoConstraints=NO; [self.detailCard addSubview:self.detailLabel];
    UIButton *route=[UIButton buttonWithType:UIButtonTypeSystem]; route.accessibilityIdentifier=@"TikTokTweakMapNavigateButton"; [route setTitle:@"Navigate" forState:UIControlStateNormal]; route.tintColor=[UIColor colorWithRed:1 green:.35 blue:.16 alpha:1]; route.translatesAutoresizingMaskIntoConstraints=NO; [route addTarget:self action:@selector(navigateToSelectedPlace) forControlEvents:UIControlEventTouchUpInside]; [self.detailCard addSubview:route];
    [NSLayoutConstraint activateConstraints:@[
        [title.leadingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.leadingAnchor constant:18], [title.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:8],
        [close.trailingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.trailingAnchor constant:-18], [close.centerYAnchor constraintEqualToAnchor:title.centerYAnchor],
        [self.searchBar.leadingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.leadingAnchor constant:10], [self.searchBar.trailingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.trailingAnchor constant:-10], [self.searchBar.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:8],
        [self.categoryControl.leadingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.leadingAnchor constant:18], [self.categoryControl.trailingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.trailingAnchor constant:-18], [self.categoryControl.topAnchor constraintEqualToAnchor:self.searchBar.bottomAnchor constant:4],
        [self.mapView.leadingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.leadingAnchor constant:14], [self.mapView.trailingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.trailingAnchor constant:-14], [self.mapView.topAnchor constraintEqualToAnchor:self.categoryControl.bottomAnchor constant:10], [self.mapView.heightAnchor constraintEqualToConstant:340],
        [self.detailCard.leadingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.leadingAnchor constant:14], [self.detailCard.trailingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.trailingAnchor constant:-14], [self.detailCard.topAnchor constraintEqualToAnchor:self.mapView.bottomAnchor constant:10], [self.detailCard.bottomAnchor constraintLessThanOrEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor constant:-14],
        [self.detailLabel.leadingAnchor constraintEqualToAnchor:self.detailCard.leadingAnchor constant:16], [self.detailLabel.topAnchor constraintEqualToAnchor:self.detailCard.topAnchor constant:14], [self.detailLabel.trailingAnchor constraintEqualToAnchor:self.detailCard.trailingAnchor constant:-110], [self.detailLabel.bottomAnchor constraintEqualToAnchor:self.detailCard.bottomAnchor constant:-14],
        [route.trailingAnchor constraintEqualToAnchor:self.detailCard.trailingAnchor constant:-14], [route.centerYAnchor constraintEqualToAnchor:self.detailCard.centerYAnchor]
    ]];
}
- (void)closeMaps { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)selectPlace:(NSDictionary *)place { self.selectedPlace=place; self.detailLabel.text=[NSString stringWithFormat:@"%@\n%@  •  Local route preview in miles",place[@"name"],place[@"detail"]]; }
- (void)categoryChanged:(UISegmentedControl *)sender { [self applyFilter]; }
- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText { [self applyFilter]; }
- (void)applyFilter {
    NSString *query=self.searchBar.text.lowercaseString ?: @"";
    NSInteger category=self.categoryControl.selectedSegmentIndex;
    NSMutableArray *filtered=[NSMutableArray array];
    for (NSDictionary *place in PTMapPlaces()) {
        NSString *type=place[@"category"];
        BOOL matchesCategory=category==0 || (category==1 && [type isEqualToString:@"City"]) || (category==2 && ![type isEqualToString:@"City"]);
        NSString *haystack=[NSString stringWithFormat:@"%@ %@ %@",place[@"name"],place[@"detail"],type].lowercaseString;
        if (matchesCategory && (!query.length || [haystack containsString:query])) [filtered addObject:place];
    }
    self.visiblePlaces=filtered; self.mapView.places=filtered;
}
- (void)navigateToSelectedPlace {
    if (!self.selectedPlace) return;
    double latitude=[self.selectedPlace[@"lat"] doubleValue], longitude=[self.selectedPlace[@"lon"] doubleValue];
    NSString *query=[NSString stringWithFormat:@"%.6f,%.6f",latitude,longitude];
    NSURL *apple=[NSURL URLWithString:[NSString stringWithFormat:@"http://maps.apple.com/?daddr=%@",[query stringByAddingPercentEncodingWithAllowedCharacters:NSCharacterSet.URLQueryAllowedCharacterSet]]];
    if (apple && [UIApplication.sharedApplication canOpenURL:apple]) [UIApplication.sharedApplication openURL:apple options:@{} completionHandler:nil];
}
@end

static void PTPresentMapsScreen(void) {
    UIViewController *presenter=PTTop();
    if (!presenter || !presenter.view.window || presenter.presentedViewController) return;
    UINavigationController *navigation=[[UINavigationController alloc] initWithRootViewController:[PTMapsViewController new]];
    navigation.modalPresentationStyle=UIModalPresentationPageSheet;
    [presenter presentViewController:navigation animated:YES completion:nil];
}

static void PTInstallProfileBackgroundGateHooks(void) {
    if (!PTIsTargetTikTokBuild()) return;
    Class cls=objc_getClass("ABTestCodeGen");
    if (!cls) return;
    Method allowMethod=PTDirectMethod(cls,sel_registerName("profileBgInAllowList"));
    Method enableMethod=PTDirectMethod(cls,sel_registerName("profileEnableBg"));
    if (allowMethod && PTMethodHasSimpleSignature(allowMethod,'q') && !PTOriginalProfileBgAllowList) {
        PTOriginalProfileBgAllowList=(NSInteger(*)(id,SEL))method_setImplementation(allowMethod,(IMP)PTProfileBgAllowListHook);
        PTProfileBgAllowListInstalled=(PTOriginalProfileBgAllowList!=NULL);
    }
    if (enableMethod && PTMethodHasSimpleSignature(enableMethod,'B') && !PTOriginalProfileEnableBg) {
        PTOriginalProfileEnableBg=(BOOL(*)(id,SEL))method_setImplementation(enableMethod,(IMP)PTProfileEnableBgHook);
        PTProfileEnableBgInstalled=(PTOriginalProfileEnableBg!=NULL);
    }
}

static char PTInboxWallpaperViewKey;
static char PTInboxWallpaperPathKey;
static char PTInboxWallpaperHostKey;
static char PTInboxWallpaperActiveHostKey;
static char PTInboxOriginalSurfaceColorKey;
static char PTInboxOriginalBackgroundConfigurationKey;
static char PTInboxOriginalEffectKey;
static char PTProfileWallpaperViewKey;
static char PTProfileWallpaperPathKey;
static char PTProfileWallpaperHostKey;
static char PTWallpaperPickerProfileKey;
static char PTProfileMenuLongPressKey;
static char PTFYPMapsTabKey;
static BOOL PTLayoutCapturePending=NO;
static IMP PTOriginalTableCellLayout=NULL;
static IMP PTOriginalCollectionCellLayout=NULL;
static IMP PTOriginalLikeSetSelected=NULL;
static IMP PTOriginalLikeSendActions=NULL;
static IMP PTOriginalLikeTouchesEnded=NULL;
static IMP PTOriginalLikeViewTouchesEnded=NULL;
static CFTimeInterval PTLastFireLikeTime=0;
static void PTShowFireLike(UIView *button) {
    UIWindow *window=button.window;
    if (!window) return;
    CGPoint center=[button convertPoint:CGPointMake(CGRectGetMidX(button.bounds),CGRectGetMidY(button.bounds)) toView:window];
    UILabel *fire=[[UILabel alloc] initWithFrame:CGRectMake(0,0,96,96)];
    fire.text=@"\U0001F525";
    fire.font=[UIFont systemFontOfSize:72];
    fire.textAlignment=NSTextAlignmentCenter;
    fire.backgroundColor=UIColor.clearColor;
    fire.userInteractionEnabled=NO;
    fire.isAccessibilityElement=NO;
    fire.layer.shadowColor=UIColor.blackColor.CGColor;
    fire.layer.shadowOpacity=.35;
    fire.layer.shadowRadius=5;
    fire.layer.shadowOffset=CGSizeMake(0,2);
    fire.center=center;
    fire.transform=CGAffineTransformMakeScale(.35,.35);
    fire.alpha=0;
    [window addSubview:fire];
    [UIView animateKeyframesWithDuration:.78 delay:0 options:UIViewKeyframeAnimationOptionCalculationModeCubic animations:^{
        [UIView addKeyframeWithRelativeStartTime:0 relativeDuration:.22 animations:^{
            fire.alpha=1;
            fire.transform=CGAffineTransformMakeScale(1.18,1.18);
        }];
        [UIView addKeyframeWithRelativeStartTime:.22 relativeDuration:.45 animations:^{
            fire.transform=CGAffineTransformRotate(CGAffineTransformMakeScale(.94,.94),-.08);
        }];
        [UIView addKeyframeWithRelativeStartTime:.67 relativeDuration:.33 animations:^{
            fire.alpha=0;
            fire.transform=CGAffineTransformMakeScale(1.35,1.35);
        }];
    } completion:^(__unused BOOL finished){ [fire removeFromSuperview]; }];
}
static void PTMaybeShowFireLike(UIView *button) {
    CFTimeInterval now=CACurrentMediaTime();
    if (now-PTLastFireLikeTime<.35) return;
    PTLastFireLikeTime=now;
    PTShowFireLike(button);
}
static void PTLikeSetSelectedHook(id self, SEL _cmd, BOOL selected) {
    BOOL was=[self isSelected];
    if (PTOriginalLikeSetSelected) ((void(*)(id,SEL,BOOL))PTOriginalLikeSetSelected)(self,_cmd,selected);
    if (selected && !was) PTMaybeShowFireLike((UIView *)self);
}
static void PTLikeSendActionsHook(id self, SEL _cmd, UIControlEvents events) {
    if (PTOriginalLikeSendActions)
        ((void(*)(id,SEL,UIControlEvents))PTOriginalLikeSendActions)(self,_cmd,events);
    if ((events & UIControlEventTouchUpInside) != 0) {
        __weak id weakSelf=self;
        dispatch_async(dispatch_get_main_queue(),^{
            id strongSelf=weakSelf;
            if (strongSelf && [strongSelf isSelected]) PTMaybeShowFireLike((UIView *)strongSelf);
        });
    }
}
static BOOL PTIsLikeButtonView(UIView *view) {
    Class likeViewClass=objc_getClass("TikTokFeedInteractionBiz.PlayInteractionLikeView");
    if (!likeViewClass) return NO;
    for (UIView *candidate=view.superview; candidate; candidate=candidate.superview)
        if ([candidate isKindOfClass:likeViewClass]) return YES;
    return NO;
}
static void PTLikeButtonTouchesEndedHook(id self, SEL _cmd, NSSet *touches, UIEvent *event) {
    if (PTOriginalLikeTouchesEnded)
        ((void(*)(id,SEL,NSSet *,UIEvent *))PTOriginalLikeTouchesEnded)(self,_cmd,touches,event);
    if (PTIsLikeButtonView((UIView *)self)) PTMaybeShowFireLike((UIView *)self);
}
static void PTLikeViewTouchesEndedHook(id self, SEL _cmd, NSSet *touches, UIEvent *event) {
    if (PTOriginalLikeViewTouchesEnded)
        ((void(*)(id,SEL,NSSet *,UIEvent *))PTOriginalLikeViewTouchesEnded)(self,_cmd,touches,event);
    PTMaybeShowFireLike((UIView *)self);
}
static void PTInstallLikeAnimationHook(void) {
    if (!PTIsTargetTikTokBuild() || (PTOriginalLikeSetSelected && PTOriginalLikeSendActions &&
        PTOriginalLikeTouchesEnded && PTOriginalLikeViewTouchesEnded)) return;
    Class cls=objc_getClass("AWEFeedVideoButton");
    if (!PTOriginalLikeSetSelected) {
        SEL selector=@selector(setSelected:);
        Method method=PTDirectMethod(cls,selector);
        if (method && PTMethodHasVoidBoolArgumentSignature(method))
            PTOriginalLikeSetSelected=method_setImplementation(method,(IMP)PTLikeSetSelectedHook);
        else if (!method) {
            Method inherited=class_getInstanceMethod(cls,selector);
            if (inherited && PTMethodHasVoidBoolArgumentSignature(inherited) && class_addMethod(cls,selector,(IMP)PTLikeSetSelectedHook,method_getTypeEncoding(inherited)))
                PTOriginalLikeSetSelected=method_getImplementation(inherited);
        }
    }
    if (!PTOriginalLikeSendActions) {
        SEL selector=@selector(sendActionsForControlEvents:);
        Method method=PTDirectMethod(cls,selector);
        if (method && PTMethodHasVoidIntegerArgumentSignature(method))
            PTOriginalLikeSendActions=method_setImplementation(method,(IMP)PTLikeSendActionsHook);
        else if (!method) {
            Method inherited=class_getInstanceMethod(cls,selector);
            if (inherited && PTMethodHasVoidIntegerArgumentSignature(inherited) && class_addMethod(cls,selector,(IMP)PTLikeSendActionsHook,method_getTypeEncoding(inherited)))
                PTOriginalLikeSendActions=method_getImplementation(inherited);
        }
    }
    if (!PTOriginalLikeTouchesEnded) {
        SEL selector=@selector(touchesEnded:withEvent:);
        Method method=PTDirectMethod(cls,selector);
        if (method && PTMethodHasVoidTwoObjectArgumentSignature(method))
            PTOriginalLikeTouchesEnded=method_setImplementation(method,(IMP)PTLikeButtonTouchesEndedHook);
        else if (!method) {
            Method inherited=class_getInstanceMethod(cls,selector);
            if (inherited && PTMethodHasVoidTwoObjectArgumentSignature(inherited) && class_addMethod(cls,selector,(IMP)PTLikeButtonTouchesEndedHook,method_getTypeEncoding(inherited)))
                PTOriginalLikeTouchesEnded=method_getImplementation(inherited);
        }
    }
    Class likeViewClass=objc_getClass("TikTokFeedInteractionBiz.PlayInteractionLikeView");
    if (!PTOriginalLikeViewTouchesEnded && likeViewClass) {
        SEL selector=@selector(touchesEnded:withEvent:);
        Method method=PTDirectMethod(likeViewClass,selector);
        if (method && PTMethodHasVoidTwoObjectArgumentSignature(method))
            PTOriginalLikeViewTouchesEnded=method_setImplementation(method,(IMP)PTLikeViewTouchesEndedHook);
        else if (!method) {
            Method inherited=class_getInstanceMethod(likeViewClass,selector);
            if (inherited && PTMethodHasVoidTwoObjectArgumentSignature(inherited) && class_addMethod(likeViewClass,selector,(IMP)PTLikeViewTouchesEndedHook,method_getTypeEncoding(inherited)))
                PTOriginalLikeViewTouchesEnded=method_getImplementation(inherited);
        }
    }
}
static BOOL PTViewIsInsideActiveInboxHost(UIView *view) {
    for (UIView *candidate=view; candidate; candidate=candidate.superview) {
        if ([objc_getAssociatedObject(candidate,&PTInboxWallpaperActiveHostKey) boolValue]) return YES;
    }
    return NO;
}
static void PTSetScrollSurfaces(UIView *view, BOOL clear) {
    if (!view) return;
    if ([view isKindOfClass:UITabBar.class]) return;
    BOOL preserve=[view isKindOfClass:UIControl.class] || [view isKindOfClass:UILabel.class] ||
        [view isKindOfClass:UIImageView.class];
    BOOL surface=[view isKindOfClass:UIScrollView.class] || [view isKindOfClass:UITableViewCell.class] ||
        [view isKindOfClass:UICollectionViewCell.class] || !preserve;
    if (surface) {
        id saved=objc_getAssociatedObject(view,&PTInboxOriginalSurfaceColorKey);
        if (clear) {
            if (!saved) objc_setAssociatedObject(view,&PTInboxOriginalSurfaceColorKey,view.backgroundColor ?: NSNull.null,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            if (view.backgroundColor && CGColorGetAlpha(view.backgroundColor.CGColor)>.001) view.backgroundColor=UIColor.clearColor;
        } else if (saved) {
            view.backgroundColor=(saved==NSNull.null) ? nil : saved;
            objc_setAssociatedObject(view,&PTInboxOriginalSurfaceColorKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    }
    if ([view isKindOfClass:UITableViewCell.class]) {
        UITableViewCell *cell=(UITableViewCell *)view;
        id savedConfiguration=objc_getAssociatedObject(cell,&PTInboxOriginalBackgroundConfigurationKey);
        if (clear) {
            if (!savedConfiguration) objc_setAssociatedObject(cell,&PTInboxOriginalBackgroundConfigurationKey,
                cell.backgroundConfiguration ?: NSNull.null,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            cell.backgroundConfiguration=nil;
        } else if (savedConfiguration) {
            cell.backgroundConfiguration=(savedConfiguration==NSNull.null) ? nil : savedConfiguration;
            objc_setAssociatedObject(cell,&PTInboxOriginalBackgroundConfigurationKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    }
    if ([view isKindOfClass:UIVisualEffectView.class]) {
        UIVisualEffectView *effectView=(UIVisualEffectView *)view;
        id savedEffect=objc_getAssociatedObject(effectView,&PTInboxOriginalEffectKey);
        if (clear) {
            if (!savedEffect) objc_setAssociatedObject(effectView,&PTInboxOriginalEffectKey,
                effectView.effect ?: NSNull.null,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            effectView.effect=nil;
        } else if (savedEffect) {
            effectView.effect=(savedEffect==NSNull.null) ? nil : savedEffect;
            objc_setAssociatedObject(effectView,&PTInboxOriginalEffectKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    }
    for (UIView *subview in view.subviews) PTSetScrollSurfaces(subview,clear);
}
static void PTApplyInboxWallpaper(UIViewController *controller) {
    if (!PTIsTargetTikTokBuild() || ![NSStringFromClass(controller.class) isEqualToString:@"TTKInboxWidgetViewController"] || !controller.isViewLoaded) return;
    if (!controller.view.window) {
        UIImageView *inactiveWallpaper=objc_getAssociatedObject(controller,&PTInboxWallpaperViewKey);
        inactiveWallpaper.hidden=YES;
        UIView *inactiveHost=objc_getAssociatedObject(controller,&PTInboxWallpaperHostKey);
        if (inactiveHost) PTSetScrollSurfaces(inactiveHost,NO);
        return;
    }
    UIView *host=PTInboxWallpaperHostView(controller);
    if (!host) return;
    UIView *oldHost=objc_getAssociatedObject(controller,&PTInboxWallpaperHostKey);
    if (oldHost && oldHost!=host) {
        objc_setAssociatedObject(oldHost,&PTInboxWallpaperActiveHostKey,@NO,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        PTSetScrollSurfaces(oldHost,NO);
        UIImageView *oldWallpaper=objc_getAssociatedObject(controller,&PTInboxWallpaperViewKey);
        [oldWallpaper removeFromSuperview];
    }
    objc_setAssociatedObject(controller,&PTInboxWallpaperHostKey,host,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(host,&PTInboxWallpaperActiveHostKey,@(PTInboxWallpaperEnabled()),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    UIImageView *wallpaper=objc_getAssociatedObject(controller,&PTInboxWallpaperViewKey);
    if (!PTInboxWallpaperEnabled()) {
        wallpaper.hidden=YES;
        objc_setAssociatedObject(host,&PTInboxWallpaperActiveHostKey,@NO,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        PTSetScrollSurfaces(host,NO);
        return;
    }
    NSString *path=PTInboxWallpaperPath();
    UIImage *image=wallpaper.image;
    if (!wallpaper) {
        wallpaper=[[UIImageView alloc] initWithFrame:host.bounds];
        wallpaper.accessibilityIdentifier=@"TikTokTweakInboxWallpaper";
        wallpaper.contentMode=UIViewContentModeScaleAspectFill;
        wallpaper.clipsToBounds=YES;
        wallpaper.userInteractionEnabled=NO;
        wallpaper.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
        objc_setAssociatedObject(controller,&PTInboxWallpaperViewKey,wallpaper,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [host insertSubview:wallpaper atIndex:0];
    }
    NSString *loadedPath=objc_getAssociatedObject(wallpaper,&PTInboxWallpaperPathKey);
    if (!image || ![loadedPath isEqualToString:path]) {
        wallpaper.image=[UIImage imageWithContentsOfFile:path];
        objc_setAssociatedObject(wallpaper,&PTInboxWallpaperPathKey,path,OBJC_ASSOCIATION_COPY_NONATOMIC);
    }
    wallpaper.alpha=PTInboxWallpaperOpacity();
    wallpaper.hidden=(wallpaper.image==nil);
    if (!CGRectEqualToRect(wallpaper.frame,host.bounds)) wallpaper.frame=host.bounds;
    if (wallpaper.superview!=host) [host insertSubview:wallpaper atIndex:0];
    else if (host.subviews.firstObject!=wallpaper) [host sendSubviewToBack:wallpaper];
    PTSetScrollSurfaces(host,YES);
}

static void PTApplyProfileWallpaper(UIViewController *controller) {
    if (!PTIsTargetTikTokBuild() || ![NSStringFromClass(controller.class) isEqualToString:@"TTKProfileHomeViewController"] || !controller.isViewLoaded) return;
    UIView *host=PTProfileWallpaperHostView(controller);
    if (!host) return;
    if (!controller.view.window) {
        UIImageView *inactiveWallpaper=objc_getAssociatedObject(controller,&PTProfileWallpaperViewKey);
        inactiveWallpaper.hidden=YES;
        UIView *inactiveHost=objc_getAssociatedObject(controller,&PTProfileWallpaperHostKey);
        if (inactiveHost) PTSetScrollSurfaces(inactiveHost,NO);
        return;
    }
    UIView *oldHost=objc_getAssociatedObject(controller,&PTProfileWallpaperHostKey);
    if (oldHost && oldHost!=host) PTSetScrollSurfaces(oldHost,NO);
    objc_setAssociatedObject(controller,&PTProfileWallpaperHostKey,host,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    UIImageView *wallpaper=objc_getAssociatedObject(controller,&PTProfileWallpaperViewKey);
    if (!PTProfileWallpaperEnabled()) {
        wallpaper.hidden=YES;
        PTSetScrollSurfaces(host,NO);
        return;
    }
    NSString *path=PTProfileWallpaperPath();
    if (!wallpaper) {
        wallpaper=[[UIImageView alloc] initWithFrame:host.bounds];
        wallpaper.accessibilityIdentifier=@"TikTokTweakProfileWallpaper";
        wallpaper.contentMode=UIViewContentModeScaleAspectFill;
        wallpaper.clipsToBounds=YES;
        wallpaper.userInteractionEnabled=NO;
        wallpaper.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
        objc_setAssociatedObject(controller,&PTProfileWallpaperViewKey,wallpaper,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    NSString *loadedPath=objc_getAssociatedObject(wallpaper,&PTProfileWallpaperPathKey);
    if (!wallpaper.image || ![loadedPath isEqualToString:path]) {
        wallpaper.image=[UIImage imageWithContentsOfFile:path];
        objc_setAssociatedObject(wallpaper,&PTProfileWallpaperPathKey,path,OBJC_ASSOCIATION_COPY_NONATOMIC);
    }
    CGRect frame=host.bounds;
    if (host==controller.view) frame.size.height=MIN(CGRectGetHeight(frame),MAX(180,host.safeAreaInsets.top+145));
    wallpaper.frame=frame;
    wallpaper.alpha=PTProfileWallpaperOpacity();
    wallpaper.hidden=(wallpaper.image==nil);
    if (wallpaper.superview!=host) [host insertSubview:wallpaper atIndex:0];
    else if (host.subviews.firstObject!=wallpaper) [host sendSubviewToBack:wallpaper];
    PTSetScrollSurfaces(host,YES);
}

static IMP PTOriginalInboxViewDidLoad=NULL;
static IMP PTOriginalInboxViewDidAppear=NULL;
static IMP PTOriginalInboxViewDidLayoutSubviews=NULL;
static IMP PTOriginalProfileWallpaperViewDidAppear=NULL;
static IMP PTOriginalProfileWallpaperViewDidLayoutSubviews=NULL;
static void PTInboxViewDidLoadHook(id self, SEL _cmd) {
    if (PTOriginalInboxViewDidLoad) ((void(*)(id,SEL))PTOriginalInboxViewDidLoad)(self,_cmd);
    PTApplyInboxWallpaper((UIViewController *)self);
}
static void PTInboxViewDidAppearHook(id self, SEL _cmd, BOOL animated) {
    if (PTOriginalInboxViewDidAppear) ((void(*)(id,SEL,BOOL))PTOriginalInboxViewDidAppear)(self,_cmd,animated);
    PTApplyInboxWallpaper((UIViewController *)self);
}
static void PTInboxViewDidLayoutSubviewsHook(id self, SEL _cmd) {
    if (PTOriginalInboxViewDidLayoutSubviews) ((void(*)(id,SEL))PTOriginalInboxViewDidLayoutSubviews)(self,_cmd);
    PTApplyInboxWallpaper((UIViewController *)self);
}
static void PTTableCellLayoutHook(id self, SEL _cmd) {
    if (PTOriginalTableCellLayout) ((void(*)(id,SEL))PTOriginalTableCellLayout)(self,_cmd);
    if (PTViewIsInsideActiveInboxHost((UIView *)self)) PTSetScrollSurfaces((UIView *)self,YES);
}
static void PTCollectionCellLayoutHook(id self, SEL _cmd) {
    if (PTOriginalCollectionCellLayout) ((void(*)(id,SEL))PTOriginalCollectionCellLayout)(self,_cmd);
    if (PTViewIsInsideActiveInboxHost((UIView *)self)) PTSetScrollSurfaces((UIView *)self,YES);
}
static void PTInstallInboxWallpaperHooks(void) {
    if (!PTIsTargetTikTokBuild()) return;
    Class cls=objc_getClass("TTKInboxWidgetViewController");
    if (!cls) return;
    Method tableCellLayout=class_getInstanceMethod(UITableViewCell.class,@selector(layoutSubviews));
    if (tableCellLayout && !PTOriginalTableCellLayout)
        PTOriginalTableCellLayout=method_setImplementation(tableCellLayout,(IMP)PTTableCellLayoutHook);
    Method collectionCellLayout=class_getInstanceMethod(UICollectionViewCell.class,@selector(layoutSubviews));
    if (collectionCellLayout && !PTOriginalCollectionCellLayout)
        PTOriginalCollectionCellLayout=method_setImplementation(collectionCellLayout,(IMP)PTCollectionCellLayoutHook);
    SEL loadSelector=@selector(viewDidLoad);
    SEL appearSelector=@selector(viewDidAppear:);
    SEL layoutSelector=@selector(viewDidLayoutSubviews);
    Method loadMethod=PTDirectMethod(cls,loadSelector);
    Method appearMethod=PTDirectMethod(cls,appearSelector);
    if (loadMethod && PTMethodHasSimpleSignature(loadMethod,'v') && !PTOriginalInboxViewDidLoad) {
        PTOriginalInboxViewDidLoad=method_setImplementation(loadMethod,(IMP)PTInboxViewDidLoadHook);
    }
    if (appearMethod && PTMethodHasVoidBoolArgumentSignature(appearMethod) && !PTOriginalInboxViewDidAppear) {
        PTOriginalInboxViewDidAppear=method_setImplementation(appearMethod,(IMP)PTInboxViewDidAppearHook);
    }
    Method layoutMethod=PTDirectMethod(cls,layoutSelector);
    if (layoutMethod && PTMethodHasSimpleSignature(layoutMethod,'v') && !PTOriginalInboxViewDidLayoutSubviews) {
        PTOriginalInboxViewDidLayoutSubviews=method_setImplementation(layoutMethod,(IMP)PTInboxViewDidLayoutSubviewsHook);
    } else if (!layoutMethod && !PTOriginalInboxViewDidLayoutSubviews) {
        Method inheritedLayoutMethod=class_getInstanceMethod(cls,layoutSelector);
        if (inheritedLayoutMethod && PTMethodHasSimpleSignature(inheritedLayoutMethod,'v') &&
            class_addMethod(cls,layoutSelector,(IMP)PTInboxViewDidLayoutSubviewsHook,method_getTypeEncoding(inheritedLayoutMethod)))
            PTOriginalInboxViewDidLayoutSubviews=method_getImplementation(inheritedLayoutMethod);
    }
}
static void PTProfileWallpaperViewDidAppearHook(id self, SEL _cmd, BOOL animated) {
    if (PTOriginalProfileWallpaperViewDidAppear) ((void(*)(id,SEL,BOOL))PTOriginalProfileWallpaperViewDidAppear)(self,_cmd,animated);
    PTApplyProfileWallpaper((UIViewController *)self);
}
static void PTProfileWallpaperViewDidLayoutSubviewsHook(id self, SEL _cmd) {
    if (PTOriginalProfileWallpaperViewDidLayoutSubviews) ((void(*)(id,SEL))PTOriginalProfileWallpaperViewDidLayoutSubviews)(self,_cmd);
    PTApplyProfileWallpaper((UIViewController *)self);
}
static void PTInstallProfileWallpaperHooks(void) {
    if (!PTIsTargetTikTokBuild()) return;
    Class cls=objc_getClass("TTKProfileHomeViewController");
    if (!cls) return;
    SEL appearSelector=@selector(viewDidAppear:);
    SEL layoutSelector=@selector(viewDidLayoutSubviews);
    Method appearMethod=PTDirectMethod(cls,appearSelector);
    if (appearMethod && PTMethodHasVoidBoolArgumentSignature(appearMethod) && !PTOriginalProfileWallpaperViewDidAppear)
        PTOriginalProfileWallpaperViewDidAppear=method_setImplementation(appearMethod,(IMP)PTProfileWallpaperViewDidAppearHook);
    else if (!appearMethod && !PTOriginalProfileWallpaperViewDidAppear) {
        Method inheritedAppearMethod=class_getInstanceMethod(cls,appearSelector);
        if (inheritedAppearMethod && PTMethodHasVoidBoolArgumentSignature(inheritedAppearMethod) &&
            class_addMethod(cls,appearSelector,(IMP)PTProfileWallpaperViewDidAppearHook,method_getTypeEncoding(inheritedAppearMethod)))
            PTOriginalProfileWallpaperViewDidAppear=method_getImplementation(inheritedAppearMethod);
    }
    Method layoutMethod=PTDirectMethod(cls,layoutSelector);
    if (layoutMethod && PTMethodHasSimpleSignature(layoutMethod,'v') && !PTOriginalProfileWallpaperViewDidLayoutSubviews)
        PTOriginalProfileWallpaperViewDidLayoutSubviews=method_setImplementation(layoutMethod,(IMP)PTProfileWallpaperViewDidLayoutSubviewsHook);
    else if (!layoutMethod && !PTOriginalProfileWallpaperViewDidLayoutSubviews) {
        Method inheritedLayoutMethod=class_getInstanceMethod(cls,layoutSelector);
        if (inheritedLayoutMethod && PTMethodHasSimpleSignature(inheritedLayoutMethod,'v') &&
            class_addMethod(cls,layoutSelector,(IMP)PTProfileWallpaperViewDidLayoutSubviewsHook,method_getTypeEncoding(inheritedLayoutMethod)))
            PTOriginalProfileWallpaperViewDidLayoutSubviews=method_getImplementation(inheritedLayoutMethod);
    }
}
static void PTVisitControllers(UIViewController *controller) {
    if (!controller) return;
    PTApplyInboxWallpaper(controller);
    PTApplyProfileWallpaper(controller);
    for (UIViewController *child in controller.childViewControllers) PTVisitControllers(child);
    if (controller.presentedViewController) PTVisitControllers(controller.presentedViewController);
    if ([controller isKindOfClass:UINavigationController.class]) PTVisitControllers(((UINavigationController *)controller).visibleViewController);
    if ([controller isKindOfClass:UITabBarController.class]) PTVisitControllers(((UITabBarController *)controller).selectedViewController);
}
static void PTRefreshInboxWallpaperViews(void) {
    dispatch_async(dispatch_get_main_queue(),^{
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if (![scene isKindOfClass:UIWindowScene.class]) continue;
            for (UIWindow *window in ((UIWindowScene *)scene).windows) if (window.rootViewController) PTVisitControllers(window.rootViewController);
        }
    });
}

@interface PTProfileBackgroundSettingsController : UITableViewController <PHPickerViewControllerDelegate>
- (void)close;
- (void)gateChanged:(UISwitch *)sender;
- (void)chooseInboxWallpaper;
- (void)removeInboxWallpaper;
- (void)wallpaperOpacityChanged:(UISlider *)sender;
- (void)chooseProfileWallpaper;
- (void)removeProfileWallpaper;
- (void)profileWallpaperOpacityChanged:(UISlider *)sender;
- (void)captureLayoutDiagnostics;
- (void)viewLayoutDiagnostics;
- (void)exportLayoutDiagnostics;
- (void)fypLayoutChanged:(UISwitch *)sender;
- (void)applyFYPLayoutNow;
@end

@interface PTManager : NSObject
@property(nonatomic,strong) UIButton *settingsEntry;
@property(nonatomic,strong) NSTimer *settingsProbeTimer;
+ (instancetype)shared;
- (void)openSettings;
- (void)refresh;
- (void)startSettingsProbe;
- (void)probeSettingsMenus;
- (void)refreshForSettingsController:(UIViewController *)controller;
- (void)profileMenuLongPressed:(UILongPressGestureRecognizer *)gesture;
- (void)mapsTabTapped:(UIButton *)sender;
- (BOOL)installAnchoredFallbackForPage:(UIView *)page;
- (BOOL)isSettingsController:(UIViewController *)controller;
- (BOOL)containsSettingsLabel:(UIView *)view;
@end

static UIColor *PTFireAccentColor(void) {
    return [UIColor colorWithRed:.98 green:.30 blue:.08 alpha:1];
}
static char PTSettingsTableProxyKey;
static NSInteger PTSettingsOriginalSectionForProxySection(NSInteger section, NSInteger insertedBeforeSection) {
    return section>insertedBeforeSection ? section-1 : section;
}
static NSIndexPath *PTSettingsOriginalIndexPath(NSIndexPath *indexPath, NSInteger insertedBeforeSection) {
    if (!indexPath || indexPath.section==insertedBeforeSection) return nil;
    return [NSIndexPath indexPathForRow:indexPath.row inSection:PTSettingsOriginalSectionForProxySection(indexPath.section,insertedBeforeSection)];
}
static void PTSettingsFireTokCellTapped(UITapGestureRecognizer *recognizer) {
    if (recognizer.state==UIGestureRecognizerStateRecognized) [PTManager.shared openSettings];
}
static BOOL PTSettingsContainsText(UIView *view, NSString *text) {
    if (!view || view.hidden || view.alpha<.05) return NO;
    if ([view isKindOfClass:UILabel.class] && [((UILabel *)view).text.lowercaseString containsString:text.lowercaseString]) return YES;
    for (UIView *subview in view.subviews) if (PTSettingsContainsText(subview,text)) return YES;
    return NO;
}

@interface PTSettingsTableProxy : NSObject <UITableViewDataSource, UITableViewDelegate>
@property(nonatomic,weak) id<UITableViewDataSource> originalDataSource;
@property(nonatomic,weak) id<UITableViewDelegate> originalDelegate;
@property(nonatomic,weak) UITableView *tableView;
@property(nonatomic,assign) NSInteger insertedBeforeSection;
- (BOOL)install;
- (void)restore;
@end

@implementation PTSettingsTableProxy
- (NSInteger)originalSectionForProxySection:(NSInteger)section {
    return PTSettingsOriginalSectionForProxySection(section,self.insertedBeforeSection);
}
- (NSInteger)originalSectionCount {
    id<UITableViewDataSource> source=self.originalDataSource;
    if ([source respondsToSelector:@selector(numberOfSectionsInTableView:)]) return [source numberOfSectionsInTableView:self.tableView];
    return 1;
}
- (NSInteger)findSettingsPrivacySection {
    id<UITableViewDataSource> source=self.originalDataSource;
    NSInteger count=[self originalSectionCount];
    if ([source respondsToSelector:@selector(tableView:titleForHeaderInSection:)]) {
        for (NSInteger section=0;section<count;section++)
            if ([[source tableView:self.tableView titleForHeaderInSection:section].lowercaseString isEqualToString:@"settings and privacy"]) return section;
    }
    for (NSInteger section=0;section<count;section++) {
        UIView *header=[self.tableView headerViewForSection:section];
        if (PTSettingsContainsText(header,@"Settings and privacy")) return section;
    }
    for (UITableViewCell *cell in self.tableView.visibleCells) {
        if (!PTSettingsContainsText(cell,@"Settings and privacy")) continue;
        NSIndexPath *path=[self.tableView indexPathForCell:cell];
        if (path) return path.section;
    }
    // Current TikTok 47.6.0 renders “Settings and privacy” as the page title;
    // the first table section is headed “Activity”. Insert the native FireTok
    // row before that section rather than using a coordinate overlay.
    if ([source respondsToSelector:@selector(tableView:titleForHeaderInSection:)]) {
        for (NSInteger section=0;section<count;section++)
            if ([[source tableView:self.tableView titleForHeaderInSection:section].lowercaseString isEqualToString:@"activity"]) return section-1;
    }
    for (NSInteger section=0;section<count;section++) {
        UIView *header=[self.tableView headerViewForSection:section];
        if (PTSettingsContainsText(header,@"Activity")) return section-1;
    }
    // The settings controller has a single primary table even when its page
    // title and section headers are rendered outside the table data source.
    // Use its first section as the stable native insertion point.
    return -1;
}
- (BOOL)install {
    UITableView *table=self.tableView;
    if (!table) return NO;
    id<UITableViewDataSource> source=table.dataSource;
    if (!source || source==self || ![source respondsToSelector:@selector(tableView:numberOfRowsInSection:)]) return NO;
    self.originalDataSource=source;
    self.originalDelegate=table.delegate;
    // FireTok is a synthetic native section immediately below Settings and privacy.
    NSInteger settingsSection=[self findSettingsPrivacySection];
    if (settingsSection==NSNotFound) return NO;
    self.insertedBeforeSection=settingsSection+1;
    objc_setAssociatedObject(table,&PTSettingsTableProxyKey,self,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    table.dataSource=self;
    table.delegate=self;
    [table reloadData];
    return YES;
}
- (void)restore {
    UITableView *table=self.tableView;
    if (!table) return;
    if (table.dataSource==self) table.dataSource=self.originalDataSource;
    if (table.delegate==self) table.delegate=self.originalDelegate;
    objc_setAssociatedObject(table,&PTSettingsTableProxyKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return [self originalSectionCount]+1;
}
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section==self.insertedBeforeSection) return 1;
    NSInteger originalSection=[self originalSectionForProxySection:section];
    return [self.originalDataSource tableView:tableView numberOfRowsInSection:originalSection];
}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section==self.insertedBeforeSection) {
        static NSString * const identifier=@"FireTokNativeSettingsRow";
        UITableViewCell *cell=[tableView dequeueReusableCellWithIdentifier:identifier];
        if (!cell) cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:identifier];
        cell.textLabel.text=@"FireTok";
        cell.detailTextLabel.text=@"Local settings";
        cell.imageView.image=[UIImage systemImageNamed:@"flame.fill"];
        cell.imageView.tintColor=UIColor.secondaryLabelColor;
        cell.textLabel.textColor=UIColor.labelColor;
        cell.detailTextLabel.textColor=UIColor.secondaryLabelColor;
        cell.backgroundColor=UIColor.clearColor;
        cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator;
        cell.tintColor=UIColor.secondaryLabelColor;
        cell.selectionStyle=UITableViewCellSelectionStyleDefault;
        for (UIGestureRecognizer *gesture in [cell.gestureRecognizers copy]) [cell removeGestureRecognizer:gesture];
        [cell addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(fireTokCellTapped:)]];
        return cell;
    }
    NSIndexPath *originalPath=PTSettingsOriginalIndexPath(indexPath,self.insertedBeforeSection);
    return [self.originalDataSource tableView:tableView cellForRowAtIndexPath:originalPath];
}
- (void)fireTokCellTapped:(UITapGestureRecognizer *)recognizer {
    PTSettingsFireTokCellTapped(recognizer);
}
- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section==self.insertedBeforeSection) return nil;
    NSInteger originalSection=[self originalSectionForProxySection:section];
    return [self.originalDataSource respondsToSelector:_cmd] ? [self.originalDataSource tableView:tableView titleForHeaderInSection:originalSection] : nil;
}
- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section==self.insertedBeforeSection) return nil;
    NSInteger originalSection=[self originalSectionForProxySection:section];
    return [self.originalDataSource respondsToSelector:_cmd] ? [self.originalDataSource tableView:tableView titleForFooterInSection:originalSection] : nil;
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section==self.insertedBeforeSection) {
        [tableView deselectRowAtIndexPath:indexPath animated:YES];
        [PTManager.shared openSettings];
        return;
    }
    NSIndexPath *originalPath=PTSettingsOriginalIndexPath(indexPath,self.insertedBeforeSection);
    if ([self.originalDelegate respondsToSelector:_cmd]) [self.originalDelegate tableView:tableView didSelectRowAtIndexPath:originalPath];
}
- (UIView *)tableView:(UITableView *)tableView viewForHeaderInSection:(NSInteger)section {
    if (section==self.insertedBeforeSection) return nil;
    NSInteger originalSection=[self originalSectionForProxySection:section];
    return [self.originalDelegate respondsToSelector:_cmd] ? [self.originalDelegate tableView:tableView viewForHeaderInSection:originalSection] : nil;
}
- (CGFloat)tableView:(UITableView *)tableView heightForHeaderInSection:(NSInteger)section {
    if (section==self.insertedBeforeSection) return 10;
    NSInteger originalSection=[self originalSectionForProxySection:section];
    return [self.originalDelegate respondsToSelector:_cmd] ? [self.originalDelegate tableView:tableView heightForHeaderInSection:originalSection] : UITableViewAutomaticDimension;
}
- (UIView *)tableView:(UITableView *)tableView viewForFooterInSection:(NSInteger)section {
    if (section==self.insertedBeforeSection) return nil;
    NSInteger originalSection=[self originalSectionForProxySection:section];
    return [self.originalDelegate respondsToSelector:_cmd] ? [self.originalDelegate tableView:tableView viewForFooterInSection:originalSection] : nil;
}
- (CGFloat)tableView:(UITableView *)tableView heightForFooterInSection:(NSInteger)section {
    if (section==self.insertedBeforeSection) return 10;
    NSInteger originalSection=[self originalSectionForProxySection:section];
    return [self.originalDelegate respondsToSelector:_cmd] ? [self.originalDelegate tableView:tableView heightForFooterInSection:originalSection] : UITableViewAutomaticDimension;
}
- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section==self.insertedBeforeSection) return 62;
    NSIndexPath *originalPath=PTSettingsOriginalIndexPath(indexPath,self.insertedBeforeSection);
    return [self.originalDelegate respondsToSelector:_cmd] ? [self.originalDelegate tableView:tableView heightForRowAtIndexPath:originalPath] : UITableViewAutomaticDimension;
}
- (CGFloat)tableView:(UITableView *)tableView estimatedHeightForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section==self.insertedBeforeSection) return 62;
    NSIndexPath *originalPath=PTSettingsOriginalIndexPath(indexPath,self.insertedBeforeSection);
    return [self.originalDelegate respondsToSelector:_cmd] ? [self.originalDelegate tableView:tableView estimatedHeightForRowAtIndexPath:originalPath] : 62;
}
- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section==self.insertedBeforeSection) return;
    NSIndexPath *originalPath=PTSettingsOriginalIndexPath(indexPath,self.insertedBeforeSection);
    if ([self.originalDelegate respondsToSelector:_cmd]) [self.originalDelegate tableView:tableView willDisplayCell:cell forRowAtIndexPath:originalPath];
}
- (BOOL)tableView:(UITableView *)tableView shouldHighlightRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section==self.insertedBeforeSection) return YES;
    NSIndexPath *originalPath=PTSettingsOriginalIndexPath(indexPath,self.insertedBeforeSection);
    return [self.originalDelegate respondsToSelector:_cmd] ? [self.originalDelegate tableView:tableView shouldHighlightRowAtIndexPath:originalPath] : YES;
}
- (BOOL)respondsToSelector:(SEL)selector {
    return [super respondsToSelector:selector] || [self.originalDataSource respondsToSelector:selector] || [self.originalDelegate respondsToSelector:selector];
}
- (id)forwardingTargetForSelector:(SEL)selector {
    if ([self.originalDataSource respondsToSelector:selector]) return self.originalDataSource;
    if ([self.originalDelegate respondsToSelector:selector]) return self.originalDelegate;
    return [super forwardingTargetForSelector:selector];
}
@end

static UIView *PTFindSettingsAnchorView(UIView *view) {
    if (!view || view.hidden || view.alpha<.05) return nil;
    if ([view isKindOfClass:UILabel.class] && [((UILabel *)view).text.lowercaseString containsString:@"settings and privacy"]) return view;
    if ([view.accessibilityLabel.lowercaseString containsString:@"settings and privacy"]) return view;
    for (UIView *subview in view.subviews) {
        UIView *found=PTFindSettingsAnchorView(subview);
        if (found) return found;
    }
    return nil;
}

static UIView *PTFindSettingsAnchorRow(UIView *anchor, UIScrollView **scrollOut) {
    UIView *row=anchor;
    UIScrollView *scroll=nil;
    for (UIView *candidate=anchor; candidate; candidate=candidate.superview) {
        if ([candidate isKindOfClass:UITableViewCell.class] || [candidate isKindOfClass:UICollectionViewCell.class]) row=candidate;
        if ([candidate isKindOfClass:UIScrollView.class]) { scroll=(UIScrollView *)candidate; break; }
    }
    if (scrollOut) *scrollOut=scroll;
    return row;
}

@implementation PTProfileBackgroundSettingsController
- (void)viewDidLoad {
    [super viewDidLoad];
    PTInstallProfileBackgroundGateHooks();
    PTInstallInboxWallpaperHooks();
    self.title=@"TikTokTweak Settings";
    self.tableView.backgroundColor=UIColor.blackColor;
    self.tableView.separatorColor=[UIColor colorWithWhite:1 alpha:.07];
    self.tableView.tintColor=PTFireAccentColor();
    self.tableView.rowHeight=UITableViewAutomaticDimension;
    self.tableView.estimatedRowHeight=60;
    self.navigationItem.leftBarButtonItem=[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(close)];
}
- (void)close {
    UINavigationController *nav=self.navigationController;
    if (nav && nav.viewControllers.firstObject!=self) [nav popViewControllerAnimated:YES];
    else [nav dismissViewControllerAnimated:YES completion:nil];
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 4; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return section==0 ? 6 : (section==1 ? 3 : (section==2 ? 3 : 3));
}
- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return @[@"Appearance", @"Messaging", @"Diagnostics", @"Miscellaneous"][section];
}
- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    return section==3 ? @"All settings are stored and applied locally on this device." : nil;
}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSString *identifier=[NSString stringWithFormat:@"PTSettings-%ld-%ld",(long)indexPath.section,(long)indexPath.row];
    UITableViewCell *cell=[tableView dequeueReusableCellWithIdentifier:identifier];
    if (!cell) cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:identifier];
    cell.accessoryView=nil; cell.accessoryType=UITableViewCellAccessoryNone;
    cell.selectionStyle=UITableViewCellSelectionStyleDefault;
    cell.textLabel.numberOfLines=1; cell.detailTextLabel.numberOfLines=1;
    BOOL destructive=NO;
    if (indexPath.section==0) {
        if (indexPath.row==0) {
            cell.textLabel.text=@"FYP Layout";
            cell.detailTextLabel.text=@"Customize the local FYP layout";
            UISwitch *toggle=[UISwitch new]; toggle.on=PTFYPLayoutEnabled(); toggle.enabled=PTIsTargetTikTokBuild();
            [toggle addTarget:self action:@selector(fypLayoutChanged:) forControlEvents:UIControlEventValueChanged]; cell.accessoryView=toggle; cell.selectionStyle=UITableViewCellSelectionStyleNone;
        } else if (indexPath.row==1) {
            cell.textLabel.text=@"Apply FYP Layout"; cell.detailTextLabel.text=@"Apply the local layout to the visible FYP"; cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator;
        } else if (indexPath.row==2) {
            cell.textLabel.text=PTProfileWallpaperEnabled() ? @"Profile Wallpaper" : @"Profile Wallpaper"; cell.detailTextLabel.text=@"Choose or remove the profile wallpaper"; cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator;
        } else if (indexPath.row==3) {
            cell.textLabel.text=@"Profile Wallpaper Opacity"; cell.detailTextLabel.text=@"Adjust local wallpaper transparency";
            UISlider *slider=[[UISlider alloc] initWithFrame:CGRectMake(0,0,145,32)]; slider.minimumValue=.12f; slider.maximumValue=.80f; slider.value=PTProfileWallpaperOpacity(); slider.enabled=PTProfileWallpaperEnabled(); [slider addTarget:self action:@selector(profileWallpaperOpacityChanged:) forControlEvents:UIControlEventValueChanged]; cell.accessoryView=slider; cell.selectionStyle=UITableViewCellSelectionStyleNone;
        } else if (indexPath.row==4) {
            cell.textLabel.text=@"Remove Profile Wallpaper"; cell.detailTextLabel.text=PTProfileWallpaperEnabled() ? @"Delete the locally saved image" : @"No wallpaper is currently selected"; destructive=PTProfileWallpaperEnabled();
        } else {
            cell.textLabel.text=@"Appearance behavior"; cell.detailTextLabel.text=@"Use TikTok's current appearance; no global display mode is forced"; cell.selectionStyle=UITableViewCellSelectionStyleNone;
        }
    } else if (indexPath.section==1) {
        if (indexPath.row==0) { cell.textLabel.text=@"Inbox Wallpaper"; cell.detailTextLabel.text=@"Customize the local Inbox background"; cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator; }
        else if (indexPath.row==1) { cell.textLabel.text=@"Wallpaper Opacity"; cell.detailTextLabel.text=@"Adjust local wallpaper transparency"; UISlider *slider=[[UISlider alloc] initWithFrame:CGRectMake(0,0,145,32)]; slider.minimumValue=.12f; slider.maximumValue=.80f; slider.value=PTInboxWallpaperOpacity(); slider.enabled=PTInboxWallpaperEnabled(); [slider addTarget:self action:@selector(wallpaperOpacityChanged:) forControlEvents:UIControlEventValueChanged]; cell.accessoryView=slider; cell.selectionStyle=UITableViewCellSelectionStyleNone; }
        else { cell.textLabel.text=@"Remove Inbox Wallpaper"; cell.detailTextLabel.text=PTInboxWallpaperEnabled() ? @"Delete the locally saved image" : @"No wallpaper is currently selected"; destructive=PTInboxWallpaperEnabled(); }
    } else if (indexPath.section==2) {
        if (indexPath.row==0) { cell.textLabel.text=@"Local Layout Diagnostics"; cell.detailTextLabel.text=@"Capture and export local hierarchy information"; cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator; }
        else if (indexPath.row==1) { cell.textLabel.text=@"Capture Hierarchy"; cell.detailTextLabel.text=PTLayoutCapturePending ? @"Capture already scheduled" : @"Capture for a limited duration only"; cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator; }
        else { cell.textLabel.text=@"Export Diagnostics"; cell.detailTextLabel.text=@"Share saved diagnostics locally"; cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator; }
    } else {
        if (indexPath.row==0) { cell.textLabel.text=@"Welcome banner behavior"; cell.detailTextLabel.text=@"Show the local FireTok welcome banner once"; cell.selectionStyle=UITableViewCellSelectionStyleNone; }
        else if (indexPath.row==1) {
            cell.textLabel.text=@"Show profile-background option";
            cell.detailTextLabel.text=@"Local UI option; TikTok controls eligibility";
            UISwitch *toggle=[UISwitch new]; toggle.on=PTGateEnabled() && PTProfileBackgroundHooksInstalled(); toggle.enabled=PTIsTargetTikTokBuild() && PTProfileBackgroundHooksInstalled();
            [toggle addTarget:self action:@selector(gateChanged:) forControlEvents:UIControlEventValueChanged]; cell.accessoryView=toggle; cell.selectionStyle=UITableViewCellSelectionStyleNone;
        } else { cell.textLabel.text=@"FireTok version/build"; cell.detailTextLabel.text=@"TikTok 47.6.0 (476038) • local-only"; cell.selectionStyle=UITableViewCellSelectionStyleNone; }
    }
    cell.backgroundColor=[UIColor colorWithWhite:.105 alpha:1];
    cell.textLabel.textColor=destructive ? UIColor.systemRedColor : UIColor.whiteColor;
    cell.detailTextLabel.textColor=[UIColor colorWithWhite:1 alpha:.62]; cell.tintColor=PTFireAccentColor();
    UIView *selected=[[UIView alloc] init]; selected.backgroundColor=[PTFireAccentColor() colorWithAlphaComponent:.16]; cell.selectedBackgroundView=selected;
    return cell;
}
- (void)tableView:(UITableView *)tableView willDisplayHeaderView:(UIView *)view forSection:(NSInteger)section {
    if (![view isKindOfClass:UITableViewHeaderFooterView.class]) return;
    UITableViewHeaderFooterView *header=(UITableViewHeaderFooterView *)view; header.textLabel.textColor=PTFireAccentColor(); header.textLabel.font=[UIFont systemFontOfSize:13 weight:UIFontWeightSemibold]; header.textLabel.text=[header.textLabel.text uppercaseString];
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section==0 && indexPath.row==1) [self applyFYPLayoutNow];
    else if (indexPath.section==0 && indexPath.row==2) [self chooseProfileWallpaper];
    else if (indexPath.section==0 && indexPath.row==4 && PTProfileWallpaperEnabled()) [self removeProfileWallpaper];
    else if (indexPath.section==1 && indexPath.row==0) [self chooseInboxWallpaper];
    else if (indexPath.section==1 && indexPath.row==2 && PTInboxWallpaperEnabled()) [self removeInboxWallpaper];
    else if (indexPath.section==2 && indexPath.row==0) [self viewLayoutDiagnostics];
    else if (indexPath.section==2 && indexPath.row==1) [self captureLayoutDiagnostics];
    else if (indexPath.section==2 && indexPath.row==2) [self exportLayoutDiagnostics];
}
- (void)fypLayoutChanged:(UISwitch *)sender { PTSetFYPLayoutEnabled(sender.on); [self.tableView reloadData]; if (sender.on) [self applyFYPLayoutNow]; }
- (void)applyFYPLayoutNow {
    if (!PTFYPLayoutEnabled()) return; NSUInteger applied=PTApplyFYPLayoutToVisibleRoots();
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:(applied ? @"FYP layout applied" : @"FYP containers not found") message:(applied ? [NSString stringWithFormat:@"Applied to %lu verified live FYP container%@.",(unsigned long)applied,applied==1 ? @"" : @"s"] : @"Open the For You feed, wait for a video to settle, and try again.") preferredStyle:UIAlertControllerStyleAlert]; [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]]; [self presentViewController:alert animated:YES completion:nil];
}
- (void)captureLayoutDiagnostics {
    if (PTLayoutCapturePending) return; PTLayoutCapturePending=YES; [self.tableView reloadData]; __weak typeof(self) weakSelf=self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(10*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ NSError *error=nil; BOOL saved=PTCaptureLocalLayoutDiagnostics(&error); PTLayoutCapturePending=NO; [NSUserDefaults.standardUserDefaults setBool:saved forKey:PTLayoutCaptureSavedKey]; [NSUserDefaults.standardUserDefaults setObject:NSDate.date forKey:PTLayoutCaptureDateKey]; if (error.localizedDescription.length) [NSUserDefaults.standardUserDefaults setObject:error.localizedDescription forKey:PTLayoutCaptureErrorKey]; else [NSUserDefaults.standardUserDefaults removeObjectForKey:PTLayoutCaptureErrorKey]; if (weakSelf.isViewLoaded && weakSelf.view.window) [weakSelf.tableView reloadData]; PTPresentDiagnosticsResult(saved,error); });
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"Capture scheduled" message:@"Return to the screen you want to inspect. The one-shot capture finishes in 10 seconds." preferredStyle:UIAlertControllerStyleAlert]; [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]]; [self presentViewController:alert animated:YES completion:nil];
}
- (void)viewLayoutDiagnostics { NSError *error=nil; NSString *path=PTLocalLayoutDiagnosticsPath(); NSString *text=path.length ? [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:&error] : nil; UIViewController *viewer=[UIViewController new]; viewer.title=@"Local layout diagnostics"; UITextView *textView=[[UITextView alloc] initWithFrame:CGRectZero]; textView.editable=NO; textView.selectable=YES; textView.font=[UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightRegular]; textView.backgroundColor=UIColor.systemBackgroundColor; textView.textColor=UIColor.labelColor; textView.text=text ?: error.localizedDescription ?: PTLayoutCaptureStatus() ?: @"No capture saved yet."; viewer.view=textView; [self.navigationController pushViewController:viewer animated:YES]; }
- (void)exportLayoutDiagnostics { NSString *path=PTLocalLayoutDiagnosticsPath(); if (!path.length || ![NSFileManager.defaultManager fileExistsAtPath:path]) { UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"No diagnostics file" message:@"Capture a hierarchy first, then try again." preferredStyle:UIAlertControllerStyleAlert]; [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]]; [self presentViewController:alert animated:YES completion:nil]; return; } UIActivityViewController *share=[[UIActivityViewController alloc] initWithActivityItems:@[[NSURL fileURLWithPath:path isDirectory:NO]] applicationActivities:nil]; share.excludedActivityTypes=@[UIActivityTypeAssignToContact,UIActivityTypeAddToReadingList]; UIPopoverPresentationController *popover=share.popoverPresentationController; if (popover) { popover.sourceView=self.view; popover.sourceRect=CGRectMake(CGRectGetMidX(self.view.bounds),CGRectGetMaxY(self.view.bounds)-80,1,1); } [self presentViewController:share animated:YES completion:nil]; }
- (void)chooseInboxWallpaper { if (!PTIsTargetTikTokBuild()) return; PHPickerConfiguration *configuration=[[PHPickerConfiguration alloc] init]; configuration.filter=[PHPickerFilter imagesFilter]; configuration.selectionLimit=1; PHPickerViewController *picker=[[PHPickerViewController alloc] initWithConfiguration:configuration]; picker.delegate=self; objc_setAssociatedObject(picker,&PTWallpaperPickerProfileKey,@NO,OBJC_ASSOCIATION_RETAIN_NONATOMIC); [self presentViewController:picker animated:YES completion:nil]; }
- (void)chooseProfileWallpaper { if (!PTIsTargetTikTokBuild()) return; PHPickerConfiguration *configuration=[[PHPickerConfiguration alloc] init]; configuration.filter=[PHPickerFilter imagesFilter]; configuration.selectionLimit=1; PHPickerViewController *picker=[[PHPickerViewController alloc] initWithConfiguration:configuration]; picker.delegate=self; objc_setAssociatedObject(picker,&PTWallpaperPickerProfileKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC); [self presentViewController:picker animated:YES completion:nil]; }
- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results { [picker dismissViewControllerAnimated:YES completion:nil]; NSItemProvider *provider=results.firstObject.itemProvider; if (!provider || ![provider canLoadObjectOfClass:UIImage.class]) return; __weak typeof(self) weakSelf=self; [provider loadObjectOfClass:UIImage.class completionHandler:^(UIImage *image,NSError *error){ dispatch_async(dispatch_get_main_queue(),^{ if (!image || error) return; NSData *data=UIImageJPEGRepresentation(image,.90); BOOL profile=[objc_getAssociatedObject(picker,&PTWallpaperPickerProfileKey) boolValue]; NSString *path=profile ? PTProfileWallpaperPath() : PTInboxWallpaperPath(); NSError *writeError=nil; if (!data || !path.length || ![data writeToFile:path options:NSDataWritingAtomic error:&writeError]) { UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"Couldn't save wallpaper" message:writeError.localizedDescription ?: @"The selected image could not be saved on this device." preferredStyle:UIAlertControllerStyleAlert]; [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]]; [weakSelf presentViewController:alert animated:YES completion:nil]; return; } [weakSelf.tableView reloadData]; PTRefreshInboxWallpaperViews(); }); }]; }
- (void)removeInboxWallpaper { NSString *path=PTInboxWallpaperPath(); if (path.length) [NSFileManager.defaultManager removeItemAtPath:path error:nil]; [self.tableView reloadData]; PTRefreshInboxWallpaperViews(); }
- (void)removeProfileWallpaper { NSString *path=PTProfileWallpaperPath(); if (path.length) [NSFileManager.defaultManager removeItemAtPath:path error:nil]; [self.tableView reloadData]; PTRefreshInboxWallpaperViews(); }
- (void)wallpaperOpacityChanged:(UISlider *)sender { [NSUserDefaults.standardUserDefaults setDouble:sender.value forKey:PTInboxWallpaperOpacityKey]; PTRefreshInboxWallpaperViews(); }
- (void)profileWallpaperOpacityChanged:(UISlider *)sender { [NSUserDefaults.standardUserDefaults setDouble:sender.value forKey:PTProfileWallpaperOpacityKey]; PTRefreshInboxWallpaperViews(); }
- (void)gateChanged:(UISwitch *)sender { if (!PTIsTargetTikTokBuild() || !PTProfileBackgroundHooksInstalled()) { sender.on=NO; PTSetGateEnabled(NO); return; } PTSetGateEnabled(sender.on); }
@end

@implementation PTManager
+ (instancetype)shared { static PTManager *manager; static dispatch_once_t once; dispatch_once(&once,^{ manager=[PTManager new]; }); return manager; }
- (instancetype)init {
    if ((self=[super init])) {
        __weak typeof(self) weakSelf=self;
        [[NSNotificationCenter defaultCenter] addObserverForName:@"TikTokTweakFireTokTabTapped" object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note){
            [weakSelf openSettings];
        }];
    }
    return self;
}
- (void)profileMenuLongPressed:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state==UIGestureRecognizerStateBegan) [self openSettings];
}
- (void)mapsTabTapped:(__unused UIButton *)sender { PTPresentMapsScreen(); }
- (void)startSettingsProbe {
    if (self.settingsProbeTimer) return;
    self.settingsProbeTimer=[NSTimer scheduledTimerWithTimeInterval:.5 target:self selector:@selector(probeSettingsMenus) userInfo:nil repeats:YES];
}
- (void)probeSettingsMenus {
    if (!PTIsTargetTikTokBuild()) return;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class] || scene.activationState!=UISceneActivationStateForegroundActive) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows) {
            // TikTok may host the profile drawer in a separate overlay window.
            // Do not discard it by window level; the exact anchor-text gate below
            // keeps this scan scoped to the real Settings and privacy drawer.
            if (window.hidden || window.alpha<.05 || !window.rootViewController) continue;
            NSMutableArray<UIViewController *> *pending=[NSMutableArray arrayWithObject:window.rootViewController];
            while (pending.count) {
                UIViewController *controller=pending.lastObject;
                [pending removeLastObject];
                if ([self isSettingsController:controller]) [self refreshForSettingsController:controller];
                [pending addObjectsFromArray:controller.childViewControllers];
                if (controller.presentedViewController) [pending addObject:controller.presentedViewController];
            }
        }
    }
}
- (void)openSettings {
    PTInstallProfileBackgroundGateHooks();
    PTInstallInboxWallpaperHooks();
    PTInstallSettingsEntryHooks();
    UIViewController *top=PTTop();
    if (!top || ![self isSettingsController:top]) return;
    PTProfileBackgroundSettingsController *controller=[[PTProfileBackgroundSettingsController alloc] initWithStyle:UITableViewStyleInsetGrouped];
    controller.navigationItem.largeTitleDisplayMode=UINavigationItemLargeTitleDisplayModeNever;
    if (top.navigationController) [top.navigationController pushViewController:controller animated:YES];
    else {
        UINavigationController *navigation=[[UINavigationController alloc] initWithRootViewController:controller];
        navigation.modalPresentationStyle=UIModalPresentationPageSheet;
        [top presentViewController:navigation animated:YES completion:nil];
    }
}
- (void)refresh {
    UIViewController *top=PTTop();
    if (![self isSettingsController:top]) {
        [self.settingsEntry removeFromSuperview];
        return;
    }
    [self refreshForSettingsController:top];
}
- (BOOL)installAnchoredFallbackForPage:(UIView *)page {
    UIView *anchor=PTFindSettingsAnchorView(page);
    if (!anchor) return NO;
    UIScrollView *scroll=nil;
    UIView *row=PTFindSettingsAnchorRow(anchor,&scroll);
    if (!scroll || !row || row==scroll) return NO;
    if (!self.settingsEntry) {
        self.settingsEntry=[UIButton buttonWithType:UIButtonTypeSystem];
        self.settingsEntry.accessibilityIdentifier=@"FireTokAnchoredSettingsRow";
        UIButtonConfiguration *configuration=[UIButtonConfiguration plainButtonConfiguration];
        configuration.title=@"FireTok";
        configuration.subtitle=@"Local settings";
        configuration.image=[UIImage systemImageNamed:@"flame.fill"];
        configuration.imagePlacement=NSDirectionalRectEdgeLeading;
        configuration.imagePadding=8;
        configuration.contentInsets=NSDirectionalEdgeInsetsMake(7,4,7,16);
        configuration.baseForegroundColor=UIColor.labelColor;
        self.settingsEntry.configuration=configuration;
        self.settingsEntry.backgroundColor=UIColor.clearColor;
        self.settingsEntry.layer.cornerRadius=0;
        [self.settingsEntry addTarget:self action:@selector(openSettings) forControlEvents:UIControlEventTouchUpInside];
    }
    CGRect rowRect=[row convertRect:row.bounds toView:scroll];
    CGFloat width=CGRectGetWidth(rowRect);
    CGFloat x=CGRectGetMinX(rowRect);
    if (width<CGRectGetWidth(scroll.bounds)*.5) { x=16; width=MAX(0,CGRectGetWidth(scroll.bounds)-32); }
    CGFloat height=MAX(52,CGRectGetHeight(rowRect));
    CGFloat y=CGRectGetMaxY(rowRect)+1;
    self.settingsEntry.frame=CGRectMake(x,y,width,height);
    if (self.settingsEntry.superview!=scroll) {
        [self.settingsEntry removeFromSuperview];
        [scroll addSubview:self.settingsEntry];
    }
    CGSize contentSize=scroll.contentSize;
    CGFloat requiredHeight=CGRectGetMaxY(self.settingsEntry.frame)+8;
    if (requiredHeight>contentSize.height) {
        contentSize.height=requiredHeight;
        scroll.contentSize=contentSize;
    }
    [scroll bringSubviewToFront:self.settingsEntry];
    return YES;
}
- (void)refreshForSettingsController:(UIViewController *)controller {
    // FireTok is intentionally not injected into TikTok's Settings and privacy
    // table. It is opened only by the guarded profile-menu long press.
    [self.settingsEntry removeFromSuperview];
}
- (BOOL)isSettingsController:(UIViewController *)controller {
    if (!controller) return NO;
    if ([NSStringFromClass(controller.class) isEqualToString:@"TTKSettingsViewController"]) return YES;
    return [self containsSettingsLabel:controller.viewIfLoaded];
}
- (BOOL)containsSettingsLabel:(UIView *)view {
    if (!view || view.hidden || view.alpha<.05) return NO;
    if ([view isKindOfClass:UILabel.class] && [((UILabel *)view).text.lowercaseString containsString:@"settings and privacy"]) return YES;
    if ([view.accessibilityLabel.lowercaseString containsString:@"settings and privacy"]) return YES;
    for (UIView *subview in view.subviews) if ([self containsSettingsLabel:subview]) return YES;
    return NO;
}
@end

static NSUInteger PTCountFYPTopTabLabels(UIView *view) {
    if (!view || view.hidden || view.alpha<.05) return 0;
    NSUInteger count=0;
    if ([view isKindOfClass:UILabel.class]) {
        NSString *text=((UILabel *)view).text.lowercaseString ?: @"";
        if ([text containsString:@"for you"] || [text containsString:@"following"] || [text containsString:@"community"]) count++;
    }
    for (UIView *subview in view.subviews) count+=PTCountFYPTopTabLabels(subview);
    return count;
}

static UIView *PTFindFYPTopTabHost(UIView *view) {
    if (!view || view.hidden || view.alpha<.05) return nil;
    if (PTCountFYPTopTabLabels(view)>=2 && CGRectGetWidth(view.bounds)>=180 && CGRectGetHeight(view.bounds)<=180) return view;
    for (UIView *subview in view.subviews) {
        UIView *found=PTFindFYPTopTabHost(subview);
        if (found) return found;
    }
    return nil;
}

static void PTInstallFYPMapsTab(void) {
    if (!PTIsTargetTikTokBuild()) return;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class] || scene.activationState!=UISceneActivationStateForegroundActive) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows) {
            if (window.hidden || window.alpha<.05 || !window.rootViewController) continue;
            if (!PTFindViewOfRuntimeClass(window, @"TTKFeedInteractionRootView")) continue;
            UIView *host=PTFindFYPTopTabHost(window.rootViewController.view);
            if (!host || objc_getAssociatedObject(host,&PTFYPMapsTabKey)) continue;
            CGFloat rightEdge=0, top=CGFLOAT_MAX, bottom=0;
            for (UIView *subview in host.subviews) {
                if (![subview isKindOfClass:UILabel.class]) continue;
                NSString *text=((UILabel *)subview).text.lowercaseString ?: @"";
                if (![text containsString:@"for you"] && ![text containsString:@"following"] && ![text containsString:@"community"]) continue;
                CGRect frame=[subview convertRect:subview.bounds toView:host];
                rightEdge=MAX(rightEdge,CGRectGetMaxX(frame)); top=MIN(top,CGRectGetMinY(frame)); bottom=MAX(bottom,CGRectGetMaxY(frame));
            }
            CGFloat available=CGRectGetWidth(host.bounds)-rightEdge;
            if (available<76 || top==CGFLOAT_MAX) continue;
            UIButton *maps=[UIButton buttonWithType:UIButtonTypeSystem];
            maps.accessibilityIdentifier=@"TikTokTweakMapsTopTab"; maps.accessibilityLabel=@"Maps"; maps.accessibilityTraits=UIAccessibilityTraitButton;
            [maps setTitle:@"Maps" forState:UIControlStateNormal]; maps.titleLabel.font=[UIFont systemFontOfSize:14 weight:UIFontWeightSemibold]; maps.tintColor=[UIColor colorWithRed:1 green:.35 blue:.16 alpha:1]; maps.backgroundColor=[UIColor colorWithWhite:.12 alpha:.92]; maps.layer.cornerRadius=14;
            maps.frame=CGRectMake(rightEdge+6,MAX(0,top-8),MIN(68,available-8),MIN(36,MAX(30,bottom-top+16)));
            [maps addTarget:PTManager.shared action:@selector(mapsTabTapped:) forControlEvents:UIControlEventTouchUpInside];
            [host addSubview:maps];
            objc_setAssociatedObject(host,&PTFYPMapsTabKey,maps,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            return;
        }
    }
}

static IMP PTOriginalSettingsViewDidAppear=NULL;
static void PTSettingsViewDidAppearHook(id self, SEL _cmd, BOOL animated) {
    if (PTOriginalSettingsViewDidAppear) ((void(*)(id,SEL,BOOL))PTOriginalSettingsViewDidAppear)(self,_cmd,animated);
    dispatch_async(dispatch_get_main_queue(),^{
        [PTManager.shared refreshForSettingsController:(UIViewController *)self];
    });
}
static void PTInstallSettingsEntryHooks(void) {
    if (!PTIsTargetTikTokBuild() || PTOriginalSettingsViewDidAppear) return;
    Class cls=objc_getClass("TTKSettingsViewController");
    Method method=PTDirectMethod(cls,@selector(viewDidAppear:));
    if (method && PTMethodHasVoidBoolArgumentSignature(method))
        PTOriginalSettingsViewDidAppear=method_setImplementation(method,(IMP)PTSettingsViewDidAppearHook);
}

static UIControl *PTFindProfileMenuControl(UIView *view, UIView *root) {
    if (!view || view.hidden || view.alpha<.05) return nil;
    UIControl *best=nil;
    if ([view isKindOfClass:UIControl.class]) {
        NSString *marker=[NSString stringWithFormat:@"%@ %@ %@",NSStringFromClass(view.class),view.accessibilityIdentifier ?: @"",view.accessibilityLabel ?: @""].lowercaseString;
        CGRect frame=[view convertRect:view.bounds toView:root];
        BOOL semantic=[marker containsString:@"menu"] || [marker containsString:@"more"] || [marker containsString:@"options"];
        BOOL topRight=CGRectGetMinY(frame)<=CGRectGetHeight(root.bounds)*.35 && CGRectGetMinX(frame)>=CGRectGetWidth(root.bounds)*.55;
        BOOL usable=CGRectGetWidth(frame)>=24 && CGRectGetWidth(frame)<=88 && CGRectGetHeight(frame)>=24 && CGRectGetHeight(frame)<=88;
        if (semantic && topRight && usable) best=(UIControl *)view;
    }
    for (UIView *subview in view.subviews) {
        UIControl *candidate=PTFindProfileMenuControl(subview,root);
        if (candidate) best=candidate;
    }
    return best;
}

static void PTInstallProfileMenuLongPress(void) {
    if (!PTIsTargetTikTokBuild()) return;
    UIViewController *top=PTTop();
    if (![top isKindOfClass:objc_getClass("TTKProfileHomeViewController")] || !top.isViewLoaded || !top.view.window) return;
    UIControl *menu=PTFindProfileMenuControl(top.view,top.view);
    if (!menu || objc_getAssociatedObject(menu,&PTProfileMenuLongPressKey)) return;
    UILongPressGestureRecognizer *gesture=[[UILongPressGestureRecognizer alloc] initWithTarget:PTManager.shared action:@selector(profileMenuLongPressed:)];
    gesture.minimumPressDuration=.70;
    gesture.cancelsTouchesInView=YES;
    [menu addGestureRecognizer:gesture];
    objc_setAssociatedObject(menu,&PTProfileMenuLongPressKey,gesture,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static UIWindow *PTWindow(void) {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (scene.activationState!=UISceneActivationStateForegroundActive || ![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows) if (window.isKeyWindow) return window;
    }
    return nil;
}
static UIView *PTInboxWallpaperHostView(UIViewController *controller) {
    UIView *base=controller.view;
    UIWindow *window=base.window ?: PTWindow();
    if (!window) return base;
    CGSize screenSize=window.bounds.size;
    CGFloat contentBottom=screenSize.height;
    UITabBar *tabBar=controller.tabBarController.tabBar;
    if (tabBar.window) {
        CGRect tabBarFrame=[tabBar convertRect:tabBar.bounds toView:window];
        contentBottom=CGRectGetMinY(tabBarFrame);
    }
    UIView *bestCandidate=nil;
    CGFloat bestHeight=0;
    for (UIView *candidate=base.superview; candidate && candidate!=window; candidate=candidate.superview) {
        CGRect frame=[candidate convertRect:candidate.bounds toView:window];
        BOOL scrolling=[candidate isKindOfClass:UIScrollView.class] || [candidate isKindOfClass:UITableViewCell.class] ||
            [candidate isKindOfClass:UICollectionViewCell.class];
        if (!scrolling && CGRectGetWidth(frame)>=screenSize.width*.92 &&
            CGRectGetMinY(frame)<=screenSize.height*.18 && CGRectGetMaxY(frame)>=contentBottom-4 &&
            CGRectGetHeight(frame)>bestHeight) {
            bestCandidate=candidate;
            bestHeight=CGRectGetHeight(frame);
        }
    }
    return bestCandidate ?: base;
}
static UIView *PTProfileWallpaperHostView(UIViewController *controller) {
    SEL selector=sel_registerName("headerTopContainerView");
    Class bannerClass=objc_getClass("TTKProfileHeaderTopContainerView");
    if ([controller respondsToSelector:selector]) {
        UIView *header=((UIView *(*)(id,SEL))objc_msgSend)(controller,selector);
        if (header && [header isKindOfClass:UIView.class]) return header;
    }
    if (bannerClass && controller.isViewLoaded) {
        NSMutableArray<UIView *> *pending=[NSMutableArray arrayWithObject:controller.view];
        while (pending.count) {
            UIView *view=pending.lastObject;
            [pending removeLastObject];
            if ([view isKindOfClass:bannerClass]) return view;
            [pending addObjectsFromArray:view.subviews];
        }
    }
    return nil;
}
static UIViewController *PTTop(void) {
    UIViewController *controller=PTWindow().rootViewController;
    while (controller) {
        if (controller.presentedViewController) { controller=controller.presentedViewController; continue; }
        if ([controller isKindOfClass:UINavigationController.class] && ((UINavigationController *)controller).visibleViewController) { controller=((UINavigationController *)controller).visibleViewController; continue; }
        if ([controller isKindOfClass:UITabBarController.class] && ((UITabBarController *)controller).selectedViewController) { controller=((UITabBarController *)controller).selectedViewController; continue; }
        break;
    }
    return controller;
}
static void PTPresentDiagnosticsResult(BOOL saved, NSError *error) {
    dispatch_async(dispatch_get_main_queue(),^{
        UIViewController *presenter=PTTop();
        if ([presenter isKindOfClass:UIAlertController.class]) presenter=presenter.presentingViewController;
        if (!presenter || !presenter.view.window) return;
        if (presenter.presentedViewController && [presenter.presentedViewController isKindOfClass:UIAlertController.class]) {
            [presenter.presentedViewController dismissViewControllerAnimated:YES completion:^{ PTPresentDiagnosticsResult(saved,error); }];
            return;
        }
        UIAlertController *result=[UIAlertController alertControllerWithTitle:saved ? @"Local diagnostics saved" : @"Capture unavailable"
            message:saved ? @"The one-shot hierarchy capture was saved locally. Use View saved local diagnostics or Export saved diagnostics." : (error.localizedDescription ?: @"The one-shot capture failed before it could be saved.")
            preferredStyle:UIAlertControllerStyleAlert];
        [result addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
        [presenter presentViewController:result animated:YES completion:nil];
    });
}
static char PTFYPBaseTransformKey;
static char PTFYPBaseFrameKey;
static char PTFYPLayoutRootKey;
static char PTFYPBurstScheduledKey;
static BOOL PTViewHasExactClass(UIView *view, NSString *className) {
    if (!view) return NO;
    if ([NSStringFromClass(view.class) isEqualToString:className]) return YES;
    for (UIView *child in view.subviews) if (PTViewHasExactClass(child,className)) return YES;
    return NO;
}
static UIView *PTFindExactDescendant(UIView *view, NSString *className) {
    if (!view) return nil;
    if ([NSStringFromClass(view.class) isEqualToString:className]) return view;
    for (UIView *child in view.subviews) {
        UIView *found=PTFindExactDescendant(child,className);
        if (found) return found;
    }
    return nil;
}
static UIView *PTFindViewOfRuntimeClass(UIView *view, NSString *className) {
    if (!view) return nil;
    Class target=objc_getClass(className.UTF8String);
    if (target && [view isKindOfClass:target]) return view;
    for (UIView *child in view.subviews) {
        UIView *found=PTFindViewOfRuntimeClass(child,className);
        if (found) return found;
    }
    return nil;
}
static BOOL PTIsFYPInteractionStack(UIView *view) {
    NSString *className=NSStringFromClass(view.class);
    return [className isEqualToString:@"TTKFeedInteractionStackView"] ||
        [className isEqualToString:@"TTKFeedRightInteractionStackView"];
}
static void PTApplyFYPGroupTransform(UIView *group, CGRect baseFrame, CGAffineTransform baseTransform, CGPoint targetOrigin) {
    if (!group) return;
    CGFloat dx=targetOrigin.x-CGRectGetMinX(baseFrame);
    CGFloat dy=targetOrigin.y-CGRectGetMinY(baseFrame);
    group.transform=CGAffineTransformTranslate(baseTransform,dx,dy);
}
static UIView *PTFindFYPSearchLabel(UIView *view) {
    if (!view || view.hidden || view.alpha<.05) return nil;
    if ([view isKindOfClass:UILabel.class]) {
        NSString *text=((UILabel *)view).text.lowercaseString ?: @"";
        if ([text hasPrefix:@"search"] && [text containsString:@"·"]) return view;
    }
    for (UIView *subview in view.subviews) {
        UIView *found=PTFindFYPSearchLabel(subview);
        if (found) return found;
    }
    return nil;
}
static UIView *PTFindFYPSearchContainer(UIView *label, UIView *root) {
    UIView *best=label;
    CGFloat rootWidth=CGRectGetWidth(root.bounds);
    for (UIView *candidate=label; candidate && candidate!=root; candidate=candidate.superview) {
        CGRect frame=[candidate convertRect:candidate.bounds toView:root];
        if (CGRectGetWidth(frame)>=rootWidth*.55 && CGRectGetHeight(frame)>=28 && CGRectGetHeight(frame)<=110) best=candidate;
    }
    return best;
}
static void PTHideFYPSubtitleViews(UIView *view) {
    if (!view) return;
    NSString *className=NSStringFromClass(view.class);
    NSString *identifier=view.accessibilityIdentifier.lowercaseString ?: @"";
    NSString *accessibilityLabel=view.accessibilityLabel.lowercaseString ?: @"";
    BOOL isSubtitle=[className rangeOfString:@"Subtitle" options:NSCaseInsensitiveSearch].location!=NSNotFound ||
        [className rangeOfString:@"ClosedCaption" options:NSCaseInsensitiveSearch].location!=NSNotFound ||
        [className rangeOfString:@"Caption" options:NSCaseInsensitiveSearch].location!=NSNotFound ||
        [identifier containsString:@"subtitle"] || [identifier containsString:@"caption"] ||
        [accessibilityLabel containsString:@"subtitle"] || [accessibilityLabel containsString:@"closed caption"];
    BOOL isDescription=[className rangeOfString:@"Description" options:NSCaseInsensitiveSearch].location!=NSNotFound ||
        [identifier containsString:@"description"] || [accessibilityLabel containsString:@"description"];
    if (isSubtitle && !isDescription) view.hidden=YES;
    for (UIView *subview in view.subviews) PTHideFYPSubtitleViews(subview);
}
static BOOL PTApplyFYPLayoutToInteractionRoot(UIView *interactionRoot) {
    if (!PTIsTargetTikTokBuild() || !PTFYPLayoutEnabled() || !interactionRoot || !interactionRoot.window) return NO;
    UIView *main=PTFindExactDescendant(interactionRoot,@"TTKFeedInteractionMainView");
    // Apply to the same verified interaction-root structure in organic FYP and ads.
    // The exact root/main/stack markers are the scope gate; no coordinate or ad-name heuristic is used.
    if (!main) return NO;
    UIView *actions=nil, *creatorAndCaption=nil;
    NSMutableArray *pending=[NSMutableArray arrayWithObject:main];
    while (pending.count) {
        UIView *candidate=pending.lastObject;
        [pending removeLastObject];
        // TikTok 47.6.0 uses the generic stack for creator/caption and a distinct
        // TTKFeedRightInteractionStackView for the live action controls.
        if (PTIsFYPInteractionStack(candidate)) {
            if (PTViewHasExactClass(candidate,@"TTKRightInteractionAreaBackgroundView")) actions=candidate;
            if (PTViewHasExactClass(candidate,@"AWEPlayInteractionAuthorView") && PTViewHasExactClass(candidate,@"AWEPlayInteractionDescriptionLabel")) creatorAndCaption=candidate;
        }
        [pending addObjectsFromArray:candidate.subviews];
    }
    if (!actions || !creatorAndCaption || actions==creatorAndCaption) return NO;
    UIView *searchLabel=PTFindFYPSearchLabel(interactionRoot);
    UIView *search=searchLabel ? PTFindFYPSearchContainer(searchLabel,interactionRoot) : nil;
    if (!objc_getAssociatedObject(actions,&PTFYPBaseTransformKey)) {
        objc_setAssociatedObject(actions,&PTFYPBaseTransformKey,[NSValue valueWithCGAffineTransform:actions.transform],OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(actions,&PTFYPBaseFrameKey,[NSValue valueWithCGRect:actions.frame],OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (!objc_getAssociatedObject(creatorAndCaption,&PTFYPBaseTransformKey)) {
        objc_setAssociatedObject(creatorAndCaption,&PTFYPBaseTransformKey,[NSValue valueWithCGAffineTransform:creatorAndCaption.transform],OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(creatorAndCaption,&PTFYPBaseFrameKey,[NSValue valueWithCGRect:creatorAndCaption.frame],OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    CGRect rootBounds=interactionRoot.bounds;
    CGRect actionFrame=[objc_getAssociatedObject(actions,&PTFYPBaseFrameKey) CGRectValue];
    CGRect captionFrame=[objc_getAssociatedObject(creatorAndCaption,&PTFYPBaseFrameKey) CGRectValue];
    CGAffineTransform actionBase=[objc_getAssociatedObject(actions,&PTFYPBaseTransformKey) CGAffineTransformValue];
    CGAffineTransform captionBase=[objc_getAssociatedObject(creatorAndCaption,&PTFYPBaseTransformKey) CGAffineTransformValue];
    CGFloat leftX=MAX(8,CGRectGetMinX(rootBounds)+12);
    CGFloat rightX=MAX(leftX+CGRectGetWidth(actionFrame)+12,CGRectGetMaxX(rootBounds)-CGRectGetWidth(captionFrame)-12);
    CGFloat actionY=MIN(MAX(CGRectGetMinY(actionFrame),CGRectGetMinY(rootBounds)+150),CGRectGetMaxY(rootBounds)-CGRectGetHeight(actionFrame)-12);
    CGFloat captionY=MIN(MAX(CGRectGetMinY(captionFrame),CGRectGetMaxY(rootBounds)-CGRectGetHeight(captionFrame)-12),CGRectGetMaxY(rootBounds)-CGRectGetHeight(captionFrame)-12);
    PTApplyFYPGroupTransform(actions,actionFrame,actionBase,CGPointMake(leftX,actionY));
    PTApplyFYPGroupTransform(creatorAndCaption,captionFrame,captionBase,CGPointMake(rightX,captionY));
    search.hidden=YES;
    PTHideFYPSubtitleViews(interactionRoot);
    if (interactionRoot.superview) PTHideFYPSubtitleViews(interactionRoot.superview);
    objc_setAssociatedObject(interactionRoot,&PTFYPLayoutRootKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return YES;
}
static void PTApplyFYPLayout(UIViewController *controller) {
    if (!PTIsTargetTikTokBuild() || !controller || !controller.isViewLoaded || !controller.view.window) return;
    // TikTok wraps this verified root in NSKVONotifying_ at runtime; isKindOfClass keeps the gate exact while accepting that KVO subclass.
    PTHideFYPSubtitleViews(controller.view);
    UIView *root=PTFindViewOfRuntimeClass(controller.view, @"TTKFeedInteractionRootView");
    PTHideFYPSubtitleViews(root);
    PTApplyFYPLayoutToInteractionRoot(root);
}
static NSUInteger PTApplyFYPLayoutToVisibleRoots(void) {
    if (!PTIsTargetTikTokBuild() || !PTFYPLayoutEnabled()) return 0;
    NSUInteger applied=0;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class] || scene.activationState!=UISceneActivationStateForegroundActive) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows) {
            if (window.windowLevel!=UIWindowLevelNormal || window.hidden || window.alpha<=.01 || !window.rootViewController) continue;
            UIView *root=PTFindViewOfRuntimeClass(window, @"TTKFeedInteractionRootView");
            if (root) {
                PTHideFYPSubtitleViews(root);
                if (PTApplyFYPLayoutToInteractionRoot(root)) applied++;
            }
        }
    }
    return applied;
}
static UIView *PTFYPInteractionRootAncestor(UIView *view) {
    Class rootClass=objc_getClass("TTKFeedInteractionRootView");
    for (UIView *candidate=view; candidate; candidate=candidate.superview)
        if (rootClass && [candidate isKindOfClass:rootClass]) return candidate;
    return nil;
}
static IMP PTOriginalFYPInteractionLayout=NULL;
static IMP PTOriginalFYPRuntimeRootLayout=NULL;
static IMP PTOriginalFYPInteractionMainLayout=NULL;
static IMP PTOriginalFYPInteractionStackLayout=NULL;
static IMP PTOriginalFYPRightInteractionStackLayout=NULL;
static IMP PTOriginalFYPFeedCellLayout=NULL;
static IMP PTOriginalFYPRuntimeFeedCellLayout=NULL;
static void PTScheduleFYPLayoutBurst(UIView *root) {
    if (!root || [objc_getAssociatedObject(root,&PTFYPBurstScheduledKey) boolValue]) return;
    objc_setAssociatedObject(root,&PTFYPBurstScheduledKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak UIView *weakRoot=root;
    NSArray<NSNumber *> *delays=@[@0.016,@0.050,@0.120,@0.250];
    for (NSUInteger index=0; index<delays.count; index++) {
        NSTimeInterval delay=delays[index].doubleValue;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(delay*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
            UIView *scheduledRoot=weakRoot;
            if (scheduledRoot) {
                PTApplyFYPLayoutToInteractionRoot(scheduledRoot);
                if (index==delays.count-1) objc_setAssociatedObject(scheduledRoot,&PTFYPBurstScheduledKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
        });
    }
}
static void PTFYPInteractionLayoutHook(id self, SEL _cmd) {
    if (PTOriginalFYPInteractionLayout) ((void(*)(id,SEL))PTOriginalFYPInteractionLayout)(self,_cmd);
    UIView *root=(UIView *)self;
    PTApplyFYPLayoutToInteractionRoot(root);
    PTScheduleFYPLayoutBurst(root);
}
static void PTFYPRuntimeRootLayoutHook(id self, SEL _cmd) {
    if (PTOriginalFYPRuntimeRootLayout) ((void(*)(id,SEL))PTOriginalFYPRuntimeRootLayout)(self,_cmd);
    UIView *root=(UIView *)self;
    PTApplyFYPLayoutToInteractionRoot(root);
    PTScheduleFYPLayoutBurst(root);
}
static void PTFYPInteractionMainLayoutHook(id self, SEL _cmd) {
    if (PTOriginalFYPInteractionMainLayout) ((void(*)(id,SEL))PTOriginalFYPInteractionMainLayout)(self,_cmd);
    UIView *root=PTFYPInteractionRootAncestor((UIView *)self);
    if (!root) return;
    PTApplyFYPLayoutToInteractionRoot(root);
    PTScheduleFYPLayoutBurst(root);
}
static void PTFYPInteractionStackLayoutHook(id self, SEL _cmd) {
    if (PTOriginalFYPInteractionStackLayout) ((void(*)(id,SEL))PTOriginalFYPInteractionStackLayout)(self,_cmd);
    UIView *root=PTFYPInteractionRootAncestor((UIView *)self);
    if (!root) return;
    PTApplyFYPLayoutToInteractionRoot(root);
    PTScheduleFYPLayoutBurst(root);
}
static void PTFYPRightInteractionStackLayoutHook(id self, SEL _cmd) {
    if (PTOriginalFYPRightInteractionStackLayout) ((void(*)(id,SEL))PTOriginalFYPRightInteractionStackLayout)(self,_cmd);
    UIView *root=PTFYPInteractionRootAncestor((UIView *)self);
    if (!root) return;
    PTApplyFYPLayoutToInteractionRoot(root);
    PTScheduleFYPLayoutBurst(root);
}
static void PTFYPFeedCellLayoutHook(id self, SEL _cmd) {
    if (PTOriginalFYPFeedCellLayout) ((void(*)(id,SEL))PTOriginalFYPFeedCellLayout)(self,_cmd);
    UIViewController *controller=(UIViewController *)self;
    UIView *root=controller.isViewLoaded ? PTFindViewOfRuntimeClass(controller.view, @"TTKFeedInteractionRootView") : nil;
    if (!root) return;
    PTApplyFYPLayoutToInteractionRoot(root);
    PTScheduleFYPLayoutBurst(root);
}
static void PTFYPRuntimeFeedCellLayoutHook(id self, SEL _cmd) {
    if (PTOriginalFYPRuntimeFeedCellLayout) ((void(*)(id,SEL))PTOriginalFYPRuntimeFeedCellLayout)(self,_cmd);
    UIViewController *controller=(UIViewController *)self;
    UIView *root=controller.isViewLoaded ? PTFindViewOfRuntimeClass(controller.view, @"TTKFeedInteractionRootView") : nil;
    if (!root) return;
    PTApplyFYPLayoutToInteractionRoot(root);
    PTScheduleFYPLayoutBurst(root);
}
static void PTInstallFYPLayoutHook(void) {
    if (!PTIsTargetTikTokBuild()) return;
    SEL selector=@selector(layoutSubviews);
    if (!PTOriginalFYPInteractionLayout) {
        Class cls=objc_getClass("TTKFeedInteractionRootView");
        Method method=PTDirectMethod(cls,selector);
        if (method && PTMethodHasSimpleSignature(method,'v')) PTOriginalFYPInteractionLayout=method_setImplementation(method,(IMP)PTFYPInteractionLayoutHook);
        else {
            Method inherited=class_getInstanceMethod(cls,selector);
            if (inherited && PTMethodHasSimpleSignature(inherited,'v') && class_addMethod(cls,selector,(IMP)PTFYPInteractionLayoutHook,method_getTypeEncoding(inherited)))
                PTOriginalFYPInteractionLayout=method_getImplementation(inherited);
        }
    }
    if (!PTOriginalFYPRuntimeRootLayout) {
        Class cls=objc_getClass("NSKVONotifying_TTKFeedInteractionRootView");
        Method method=PTDirectMethod(cls,selector);
        if (method && PTMethodHasSimpleSignature(method,'v')) PTOriginalFYPRuntimeRootLayout=method_setImplementation(method,(IMP)PTFYPRuntimeRootLayoutHook);
        else {
            Method inherited=class_getInstanceMethod(cls,selector);
            if (inherited && PTMethodHasSimpleSignature(inherited,'v') && class_addMethod(cls,selector,(IMP)PTFYPRuntimeRootLayoutHook,method_getTypeEncoding(inherited)))
                PTOriginalFYPRuntimeRootLayout=method_getImplementation(inherited);
        }
    }
    if (!PTOriginalFYPInteractionStackLayout) {
        Class cls=objc_getClass("TTKFeedInteractionStackView");
        Method method=PTDirectMethod(cls,selector);
        if (method && PTMethodHasSimpleSignature(method,'v')) PTOriginalFYPInteractionStackLayout=method_setImplementation(method,(IMP)PTFYPInteractionStackLayoutHook);
        else {
            Method inherited=class_getInstanceMethod(cls,selector);
            if (inherited && PTMethodHasSimpleSignature(inherited,'v') && class_addMethod(cls,selector,(IMP)PTFYPInteractionStackLayoutHook,method_getTypeEncoding(inherited)))
                PTOriginalFYPInteractionStackLayout=method_getImplementation(inherited);
        }
    }
    if (!PTOriginalFYPRightInteractionStackLayout) {
        Class cls=objc_getClass("TTKFeedRightInteractionStackView");
        Method method=PTDirectMethod(cls,selector);
        if (method && PTMethodHasSimpleSignature(method,'v')) PTOriginalFYPRightInteractionStackLayout=method_setImplementation(method,(IMP)PTFYPRightInteractionStackLayoutHook);
        else {
            Method inherited=class_getInstanceMethod(cls,selector);
            if (inherited && PTMethodHasSimpleSignature(inherited,'v') && class_addMethod(cls,selector,(IMP)PTFYPRightInteractionStackLayoutHook,method_getTypeEncoding(inherited)))
                PTOriginalFYPRightInteractionStackLayout=method_getImplementation(inherited);
        }
    }
    if (!PTOriginalFYPInteractionMainLayout) {
        Class cls=objc_getClass("TTKFeedInteractionMainView");
        Method method=PTDirectMethod(cls,selector);
        if (method && PTMethodHasSimpleSignature(method,'v')) PTOriginalFYPInteractionMainLayout=method_setImplementation(method,(IMP)PTFYPInteractionMainLayoutHook);
        else {
            Method inherited=class_getInstanceMethod(cls,selector);
            if (inherited && PTMethodHasSimpleSignature(inherited,'v') && class_addMethod(cls,selector,(IMP)PTFYPInteractionMainLayoutHook,method_getTypeEncoding(inherited)))
                PTOriginalFYPInteractionMainLayout=method_getImplementation(inherited);
        }
    }
    SEL controllerSelector=@selector(viewDidLayoutSubviews);
    if (!PTOriginalFYPFeedCellLayout) {
        Class cls=objc_getClass("AWEFeedCellViewController");
        Method method=PTDirectMethod(cls,controllerSelector);
        if (method && PTMethodHasSimpleSignature(method,'v')) PTOriginalFYPFeedCellLayout=method_setImplementation(method,(IMP)PTFYPFeedCellLayoutHook);
        else {
            Method inherited=class_getInstanceMethod(cls,controllerSelector);
            if (inherited && PTMethodHasSimpleSignature(inherited,'v') && class_addMethod(cls,controllerSelector,(IMP)PTFYPFeedCellLayoutHook,method_getTypeEncoding(inherited)))
                PTOriginalFYPFeedCellLayout=method_getImplementation(inherited);
        }
    }
    if (!PTOriginalFYPRuntimeFeedCellLayout) {
        Class cls=objc_getClass("NSKVONotifying_AWEFeedCellViewController_hmd_subfix_");
        Method method=PTDirectMethod(cls,controllerSelector);
        if (method && PTMethodHasSimpleSignature(method,'v')) PTOriginalFYPRuntimeFeedCellLayout=method_setImplementation(method,(IMP)PTFYPRuntimeFeedCellLayoutHook);
        else {
            Method inherited=class_getInstanceMethod(cls,controllerSelector);
            if (inherited && PTMethodHasSimpleSignature(inherited,'v') && class_addMethod(cls,controllerSelector,(IMP)PTFYPRuntimeFeedCellLayoutHook,method_getTypeEncoding(inherited)))
                PTOriginalFYPRuntimeFeedCellLayout=method_getImplementation(inherited);
        }
    }
}
static void PTRefresh(void) {
    dispatch_async(dispatch_get_main_queue(),^{
        if (PTIsTargetTikTokBuild()) {
            PTInstallFYPLayoutHook();
            PTInstallLikeAnimationHook();
            for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
                if (![scene isKindOfClass:UIWindowScene.class]) continue;
                if (scene.activationState!=UISceneActivationStateForegroundActive) continue;
                NSHashTable *visited=[NSHashTable weakObjectsHashTable];
                for (UIWindow *window in ((UIWindowScene *)scene).windows)
                    if (window.windowLevel==UIWindowLevelNormal)
                        PTApplyLiquidGlassTabBarsForController(window.rootViewController,visited);
            }
        }
        PTApplyFYPLayout(PTTop());
        PTInstallInboxWallpaperHooks();
        PTInstallProfileWallpaperHooks();
        PTInstallSettingsEntryHooks();
        PTInstallProfileMenuLongPress();
        PTInstallFYPMapsTab();
        [PTManager.shared startSettingsProbe];
        [PTManager.shared refresh];
        PTRefreshInboxWallpaperViews();
        PTShowWelcomeBanner();
    });
}
static IMP PTOriginalViewDidAppear=NULL;
static void PTViewDidAppearHook(UIViewController *self, SEL _cmd, BOOL animated) {
    if (PTOriginalViewDidAppear) ((void(*)(id,SEL,BOOL))PTOriginalViewDidAppear)(self,_cmd,animated);
    PTInstallProfileBackgroundGateHooks();
    PTInstallInboxWallpaperHooks();
    PTInstallProfileWallpaperHooks();
    PTInstallSettingsEntryHooks();
    PTInstallProfileMenuLongPress();
    PTInstallFYPMapsTab();
    PTRefresh();
}
static void PTInstallViewDidAppearHook(void) {
    Method method=class_getInstanceMethod(UIViewController.class,@selector(viewDidAppear:));
    if (method && !PTOriginalViewDidAppear) PTOriginalViewDidAppear=method_setImplementation(method,(IMP)PTViewDidAppearHook);
}
%ctor {
    @autoreleasepool {
        PTInstallProfileBackgroundGateHooks();
        PTInstallFYPLayoutHook();
        PTInstallLikeAnimationHook();
        PTInstallInboxWallpaperHooks();
        PTInstallProfileWallpaperHooks();
        PTInstallSettingsEntryHooks();
        PTInstallViewDidAppearHook();
        [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
            PTInstallProfileBackgroundGateHooks();
            PTInstallFYPLayoutHook();
            PTInstallLikeAnimationHook();
            PTInstallInboxWallpaperHooks();
            PTInstallProfileWallpaperHooks();
            PTInstallSettingsEntryHooks();
            PTInstallProfileMenuLongPress();
            PTInstallFYPMapsTab();
            PTRefresh();
        }];
        [[NSNotificationCenter defaultCenter] addObserverForName:UIAccessibilityReduceTransparencyStatusDidChangeNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
            PTRefresh();
        }];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(NSEC_PER_SEC)),dispatch_get_main_queue(),^{ PTInstallProfileBackgroundGateHooks(); PTInstallFYPLayoutHook(); PTInstallInboxWallpaperHooks(); PTInstallProfileWallpaperHooks(); PTInstallSettingsEntryHooks(); PTInstallProfileMenuLongPress(); PTInstallFYPMapsTab(); PTRefresh(); });
    }
}
