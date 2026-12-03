#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <stdlib.h>

static NSString * const PTGatePreferenceKey = @"pt_profile_bg_gate";
static BOOL PTGateEnabled(void) { return [NSUserDefaults.standardUserDefaults boolForKey:PTGatePreferenceKey]; }
static void PTSetGateEnabled(BOOL enabled) { [NSUserDefaults.standardUserDefaults setBool:enabled forKey:PTGatePreferenceKey]; }
static UIWindow *PTWindow(void);
static UIViewController *PTTop(void);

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

static void PTInstallProfileBackgroundGateHooks(void) {
    if (!PTIsTargetTikTokBuild()) return;
    Class cls=objc_getClass("ABTestCodeGen");
    if (!cls) return;
    unsigned int count=0;
    Method *methods=class_copyMethodList(cls,&count);
    Method allowMethod=NULL, enableMethod=NULL;
    SEL allowSel=sel_registerName("profileBgInAllowList");
    SEL enableSel=sel_registerName("profileEnableBg");
    for (unsigned int i=0; i<count; i++) {
        SEL selector=method_getName(methods[i]);
        if (selector==allowSel) allowMethod=methods[i];
        else if (selector==enableSel) enableMethod=methods[i];
    }
    free(methods);
    if (allowMethod && PTMethodHasSimpleSignature(allowMethod,'q') && !PTOriginalProfileBgAllowList) {
        PTOriginalProfileBgAllowList=(NSInteger(*)(id,SEL))method_setImplementation(allowMethod,(IMP)PTProfileBgAllowListHook);
        PTProfileBgAllowListInstalled=(PTOriginalProfileBgAllowList!=NULL);
    }
    if (enableMethod && PTMethodHasSimpleSignature(enableMethod,'B') && !PTOriginalProfileEnableBg) {
        PTOriginalProfileEnableBg=(BOOL(*)(id,SEL))method_setImplementation(enableMethod,(IMP)PTProfileEnableBgHook);
        PTProfileEnableBgInstalled=(PTOriginalProfileEnableBg!=NULL);
    }
}

@interface PTProfileBackgroundSettingsController : UITableViewController
- (void)close;
- (void)gateChanged:(UISwitch *)sender;
@end

@interface PTManager : NSObject
@property(nonatomic,strong) UIButton *settingsEntry;
+ (instancetype)shared;
- (void)openSettings;
- (void)refresh;
- (BOOL)isSettingsController:(UIViewController *)controller;
- (BOOL)containsSettingsLabel:(UIView *)view;
@end

@implementation PTProfileBackgroundSettingsController
- (void)viewDidLoad {
    [super viewDidLoad];
    PTInstallProfileBackgroundGateHooks();
    self.title=@"Profile background";
    self.tableView.backgroundColor=UIColor.systemGroupedBackgroundColor;
    self.tableView.rowHeight=UITableViewAutomaticDimension;
    self.tableView.estimatedRowHeight=64;
    self.navigationItem.leftBarButtonItem=[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(close)];
}
- (void)close {
    UINavigationController *nav=self.navigationController;
    if (nav && nav.viewControllers.firstObject!=self) [nav popViewControllerAnimated:YES];
    else [nav dismissViewControllerAnimated:YES completion:nil];
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 2; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return 1; }
- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return section==0 ? @"TikTok's profile-background editor" : @"How to try it";
}
- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section==0) return @"This only changes two local UI gates. It does not grant account access or change TikTok's server settings.";
    return @"After turning this on, go to TikTok Profile → Edit profile and look for TikTok's own background option. If it remains absent while both local hooks are active, TikTok has not made the native editor available to this account/build. TikTok controls whether it appears and whether a save is accepted.";
}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *identifier=@"PTProfileBackgroundGateCell";
    UITableViewCell *cell=[tableView dequeueReusableCellWithIdentifier:identifier];
    if (!cell) cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:identifier];
    if (indexPath.section==0) {
        cell.textLabel.text=@"Show profile-background option";
        cell.detailTextLabel.text=!PTIsTargetTikTokBuild() ? @"Unavailable: requires TikTok 47.6.0 build 476038" : (PTProfileBackgroundHooksInstalled() ? @"Local UI hooks active • TikTok still controls account eligibility" : @"Local hooks not attached • native feature may remain unavailable");
        UISwitch *toggle=[UISwitch new];
        toggle.on=PTGateEnabled() && PTProfileBackgroundHooksInstalled();
        toggle.enabled=PTIsTargetTikTokBuild() && PTProfileBackgroundHooksInstalled();
        [toggle addTarget:self action:@selector(gateChanged:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView=toggle;
        cell.selectionStyle=UITableViewCellSelectionStyleNone;
    } else {
        cell.textLabel.text=@"Open TikTok Profile, then Edit profile. If the native background editor option appears, complete the selection and save inside TikTok.";
        cell.textLabel.numberOfLines=0;
        cell.detailTextLabel.text=@"No custom uploader or route dispatch is included.";
        cell.accessoryView=nil;
        cell.selectionStyle=UITableViewCellSelectionStyleNone;
    }
    return cell;
}
- (void)gateChanged:(UISwitch *)sender {
    if (!PTIsTargetTikTokBuild() || !PTProfileBackgroundHooksInstalled()) { sender.on=NO; PTSetGateEnabled(NO); return; }
    PTSetGateEnabled(sender.on);
}
@end

@implementation PTManager
+ (instancetype)shared { static PTManager *manager; static dispatch_once_t once; dispatch_once(&once,^{ manager=[PTManager new]; }); return manager; }
- (void)openSettings {
    PTInstallProfileBackgroundGateHooks();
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
    UIView *page=top.viewIfLoaded;
    if (!page || ![self isSettingsController:top]) { [self.settingsEntry removeFromSuperview]; return; }
    if (!self.settingsEntry) {
        self.settingsEntry=[UIButton buttonWithType:UIButtonTypeSystem];
        self.settingsEntry.accessibilityIdentifier=@"TikTokProfileBackgroundSettingsEntry";
        UIButtonConfiguration *row=[UIButtonConfiguration plainButtonConfiguration];
        row.title=@"Profile background";
        row.image=[UIImage systemImageNamed:@"chevron.right"];
        row.imagePlacement=NSDirectionalRectEdgeTrailing;
        row.contentInsets=NSDirectionalEdgeInsetsMake(0,16,0,16);
        row.baseForegroundColor=UIColor.labelColor;
        self.settingsEntry.configuration=row;
        self.settingsEntry.backgroundColor=UIColor.secondarySystemGroupedBackgroundColor;
        [self.settingsEntry addTarget:self action:@selector(openSettings) forControlEvents:UIControlEventTouchUpInside];
    }
    if (self.settingsEntry.superview!=page) { [self.settingsEntry removeFromSuperview]; [page addSubview:self.settingsEntry]; }
    UIView *list=nil;
    for (UIView *subview in page.subviews) if ([subview isKindOfClass:UITableView.class] || [subview isKindOfClass:UIScrollView.class]) { list=subview; break; }
    CGFloat height=50, width=MAX(0,page.bounds.size.width-32);
    CGFloat y=list ? CGRectGetMinY(list.frame)+MAX(0,CGRectGetHeight(list.frame)-height-24) : MAX(12,page.bounds.size.height-page.safeAreaInsets.bottom-height-12);
    self.settingsEntry.frame=CGRectMake(16,y,width,height);
    self.settingsEntry.layer.cornerRadius=12;
    self.settingsEntry.clipsToBounds=YES;
    self.settingsEntry.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleTopMargin;
    [page bringSubviewToFront:self.settingsEntry];
}
- (BOOL)isSettingsController:(UIViewController *)controller {
    if (!controller) return NO;
    NSString *title=(controller.title ?: controller.navigationItem.title).lowercaseString;
    if ([title containsString:@"settings and privacy"]) return YES;
    if ([self containsSettingsLabel:controller.viewIfLoaded]) return YES;
    return [self containsSettingsLabel:controller.navigationController.navigationBar];
}
- (BOOL)containsSettingsLabel:(UIView *)view {
    if (!view || view.hidden || view.alpha<.05) return NO;
    if ([view isKindOfClass:UILabel.class] && [((UILabel *)view).text.lowercaseString containsString:@"settings and privacy"]) return YES;
    if ([view.accessibilityLabel.lowercaseString containsString:@"settings and privacy"]) return YES;
    for (UIView *subview in view.subviews) if ([self containsSettingsLabel:subview]) return YES;
    return NO;
}
@end

static UIWindow *PTWindow(void) {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (scene.activationState!=UISceneActivationStateForegroundActive || ![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows) if (window.isKeyWindow) return window;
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
static void PTRefresh(void) { dispatch_async(dispatch_get_main_queue(),^{ [PTManager.shared refresh]; }); }
static IMP PTOriginalViewDidAppear=NULL;
static void PTViewDidAppearHook(UIViewController *self, SEL _cmd, BOOL animated) {
    if (PTOriginalViewDidAppear) ((void(*)(id,SEL,BOOL))PTOriginalViewDidAppear)(self,_cmd,animated);
    PTInstallProfileBackgroundGateHooks();
    PTRefresh();
}
static void PTInstallViewDidAppearHook(void) {
    Method method=class_getInstanceMethod(UIViewController.class,@selector(viewDidAppear:));
    if (method && !PTOriginalViewDidAppear) PTOriginalViewDidAppear=method_setImplementation(method,(IMP)PTViewDidAppearHook);
}
%ctor {
    @autoreleasepool {
        PTInstallProfileBackgroundGateHooks();
        PTInstallViewDidAppearHook();
        [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
            PTInstallProfileBackgroundGateHooks();
            PTRefresh();
        }];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(NSEC_PER_SEC)),dispatch_get_main_queue(),^{ PTInstallProfileBackgroundGateHooks(); PTRefresh(); });
    }
}
