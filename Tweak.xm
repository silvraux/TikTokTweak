#import <UIKit/UIKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <PhotosUI/PhotosUI.h>
#import <ImageIO/ImageIO.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <QuartzCore/QuartzCore.h>
#import <math.h>
#import <stdlib.h>
#import <stdint.h>

static NSString * const PTGatePreferenceKey = @"pt_profile_bg_gate";
static NSString * const PTInboxWallpaperOpacityKey = @"pt_inbox_wallpaper_opacity";
static NSString * const PTProfileWallpaperOpacityKey = @"pt_profile_wallpaper_opacity";
static NSString * const PTCommentWallpaperOpacityKey = @"pt_comment_wallpaper_opacity";
static NSString * const PTCommentWallpaperFilename = @"pt_comment_wallpaper.jpg";
static NSString * const PTLayoutCaptureSavedKey = @"pt_layout_capture_saved";
static NSString * const PTLayoutCaptureDateKey = @"pt_layout_capture_date";
static NSString * const PTLayoutCaptureErrorKey = @"pt_layout_capture_error";
static NSString * const PTFYPLayoutEnabledKey = @"pt_fyp_layout_enabled";
static NSString * const PTInboxWallpaperFilename = @"pt_inbox_wallpaper.jpg";
static NSString * const PTProfileWallpaperFilename = @"pt_profile_wallpaper.jpg";
static NSString * const PTWelcomeShownKey = @"pt_firetok_welcome_shown";
static NSString * const PTProfileHeaderLayoutKey = @"pt_profile_header_layout";
static NSString * const PTProfileMusicKey = @"pt_profile_music";
static NSString * const PTProfileMusicFilename = @"pt_profile_music.m4a";
static NSString * const PTProfileVideoBannerBaseURLKey = @"pt_banner_base_url";
static NSString * const PTProfileVideoBannerTokenKey = @"pt_banner_token";
static NSString * const PTProfileVideoBannerUsernameKey = @"pt_banner_username";
static NSString * const PTProfileVideoBannerLocalEnabledKey = @"pt_banner_local_enabled";
static NSString * const PTProfileVideoBannerNativeEnabledKey = @"pt_banner_native_enabled";
static NSString * const PTProfileVideoBannerNativeClipFilename = @"pt_profile_banner_tiktok.mp4";
static NSString * const PTProfileVideoBannerFilename = @"pt_profile_banner.mp4";
static NSString * const PTProfileVideoBannerPosterFilename = @"pt_profile_banner_poster.jpg";
static NSNumber *PTTransientFYPLayoutOverride=nil;
static NSNumber *PTTransientInboxWallpaperOverride=nil;
static NSNumber *PTTransientProfileWallpaperOverride=nil;
static NSNumber *PTTransientProfileBackgroundOverride=nil;
static BOOL PTGateEnabled(void) { return PTTransientProfileBackgroundOverride ? PTTransientProfileBackgroundOverride.boolValue : [NSUserDefaults.standardUserDefaults boolForKey:PTGatePreferenceKey]; }
static void PTSetGateEnabled(BOOL enabled) { [NSUserDefaults.standardUserDefaults setBool:enabled forKey:PTGatePreferenceKey]; }
static BOOL PTFYPLayoutEnabled(void) {
    if (PTTransientFYPLayoutOverride) return PTTransientFYPLayoutOverride.boolValue;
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
static NSString *PTCommentWallpaperPath(void) {
    NSURL *directory=[NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject;
    return directory ? [directory URLByAppendingPathComponent:PTCommentWallpaperFilename].path : nil;
}
static BOOL PTCommentWallpaperEnabled(void) {
    NSString *path=PTCommentWallpaperPath();
    return path.length && [NSFileManager.defaultManager fileExistsAtPath:path];
}
static CGFloat PTCommentWallpaperOpacity(void) {
    id value=[NSUserDefaults.standardUserDefaults objectForKey:PTCommentWallpaperOpacityKey];
    return value ? MIN(.80,MAX(.12,[value doubleValue])) : .42;
}
static BOOL PTInboxWallpaperEnabled(void) {
    if (PTTransientInboxWallpaperOverride) return PTTransientInboxWallpaperOverride.boolValue && PTInboxWallpaperPath().length && [NSFileManager.defaultManager fileExistsAtPath:PTInboxWallpaperPath()];
    NSString *path=PTInboxWallpaperPath();
    return path.length && [NSFileManager.defaultManager fileExistsAtPath:path];
}
static CGFloat PTInboxWallpaperOpacity(void) {
    id value=[NSUserDefaults.standardUserDefaults objectForKey:PTInboxWallpaperOpacityKey];
    return value ? MIN(.80,MAX(.12,[value doubleValue])) : .48;
}
static BOOL PTProfileWallpaperEnabled(void) {
    if (PTTransientProfileWallpaperOverride) return PTTransientProfileWallpaperOverride.boolValue && PTProfileWallpaperPath().length && [NSFileManager.defaultManager fileExistsAtPath:PTProfileWallpaperPath()];
    NSString *path=PTProfileWallpaperPath();
    return path.length && [NSFileManager.defaultManager fileExistsAtPath:path];
}
static NSString *PTProfileMusicPath(void) {
    NSURL *directory=[NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject;
    return directory ? [directory URLByAppendingPathComponent:PTProfileMusicFilename].path : nil;
}

static NSDictionary *PTProfileMusicInfo(void) {
    id value=[NSUserDefaults.standardUserDefaults objectForKey:PTProfileMusicKey];
    if (![value isKindOfClass:NSDictionary.class]) return nil;
    return value;
}

static BOOL PTProfileMusicEnabled(void) {
    NSDictionary *info=PTProfileMusicInfo();
    if (!info) return NO;
    NSString *source=info[@"source"];
    if ([source isEqualToString:@"local"]) {
        NSString *path=PTProfileMusicPath();
        return path.length && [NSFileManager.defaultManager fileExistsAtPath:path];
    }
    return YES;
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
static void PTSetCaptureOverlayVisible(BOOL visible);
static NSUInteger PTApplyFYPLayoutToVisibleRoots(void);
static void PTRefreshInboxWallpaperViews(void);
static void PTDeactivateWallpaperControllers(void);
static void PTInvalidateWallpaperRequests(BOOL profile);
static UIView *PTInboxWallpaperHostView(UIViewController *controller);
static UIView *PTProfileWallpaperHostView(UIViewController *controller);
static UIView *PTProfileHeaderHostView(UIViewController *controller);
static void PTApplyInboxWallpaper(UIViewController *controller);
static void PTApplyProfileWallpaper(UIViewController *controller);
static void PTApplyProfileHeaderLayout(UIViewController *controller);
static void PTApplyProfileMusicToHeader(UIViewController *controller);
static void PTApplyProfileVideoBanner(UIViewController *controller);
static void PTDeactivateProfileVideoBanners(void);
static BOOL PTProfileVideoBannerConfigured(void);
static NSString *PTProfileVideoBannerUsernameForHeader(UIView *header);
static BOOL PTProfileVideoBannerLocalReady(void);
static BOOL PTProfileVideoBannerLocalEnabled(void);
static void PTSetProfileVideoBannerLocalEnabled(BOOL enabled);
static NSString *PTProfileVideoBannerPosterPath(void);
static NSString *PTProfileVideoBannerPath(void);
static NSString *PTBannerNormalizeUsername(NSString *raw);
static void PTBannerUploadLocalVideo(NSString *username, void (^completion)(BOOL,NSError *));
static void PTBannerUploadPoster(NSString *username);
static void PTBannerDeleteRemote(NSString *username, void (^completion)(BOOL));
static BOOL PTBannerValidateVideoFile(NSURL *url, NSError **error);
static NSString *PTBannerDocumentsPath(NSString *filename);
static void PTBannerGeneratePoster(NSURL *videoURL, NSString *posterPath, void (^completion)(BOOL));
static BOOL PTProfileVideoBannerNativeEnabled(void);
static void PTSetProfileVideoBannerNativeEnabled(BOOL enabled);
static BOOL PTProfileVideoBannerNativeReady(void);
static void PTBannerExportNativeClip(NSURL *sourceURL, void (^completion)(NSURL *, NSError *));
static void PTProfileMusicButtonTapped(UIView *button);
static void PTApplyFYPLayout(UIViewController *controller);
static void PTInstallProfileWallpaperHooks(void);
static UIView *PTFindProfileViewOfClass(UIView *view, NSString *className);
static BOOL PTIsProfileHeaderController(UIViewController *controller);

// Forward declarations for classes used before definition
@interface PTManager : NSObject
+ (instancetype)shared;
- (void)openSettings;
- (void)openProfileMusicPicker;
- (void)profileMusicButtonTapped:(id)sender;
@end
@class PTProfileMusicPickerController;
static void PTInstallLiquidGlassTabBarHook(void);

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
#import "PTCommentWallpaper.h"
// PTProfileVideoBanner.h is included later (just before the settings
// controller) because it reuses PTProfileHeaderHostView /
// PTFindProfileViewOfClass / PTIsProfileHeaderController defined below.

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
static char PTInboxWallpaperHostKey;
static char PTInboxWallpaperActiveHostKey;
static char PTInboxOriginalSurfaceColorKey;
static char PTInboxOriginalBackgroundConfigurationKey;
static char PTInboxOriginalEffectKey;
static char PTProfileWallpaperViewKey;
static char PTProfileWallpaperHostKey;
static char PTProfileWallpaperPreparedKey;
static char PTProfileWallpaperActiveHostKey;
static char PTWallpaperCellPreparedKey;
static char PTWallpaperLayoutKeyKey;
static char PTWallpaperRequestKeyKey;
static char PTWallpaperLoadedCacheKey;
static char PTWallpaperGenerationKey;
static char PTWallpaperPickerProfileKey;
static char PTProfileQuickControlsKey;
static char PTProfileHeaderAvatarBaseKey;
static char PTProfileHeaderIdentityBaseKey;
static char PTProfileHeaderAvatarTransformKey;
static char PTProfileHeaderIdentityTransformKey;
static char PTProfileMusicButtonKey;
static char PTInboxHostPreparedKey;
static NSHashTable<UIViewController *> *PTInboxWallpaperControllers;
static NSHashTable<UIViewController *> *PTProfileWallpaperControllers;
static BOOL PTLayoutCapturePending=NO;
static UIWindow *PTCaptureOverlayWindow=nil;
static id PTCaptureOverlayTarget=nil;
static NSUInteger PTCaptureOverlayGeneration=0;
static NSString * const PTCaptureOverlayIdentifier=@"TikTokTweakDiagnosticsCapture";

// Opt-in diagnostics affordance: a single floating button that captures the screen as it is right now,
// so pages that are several navigations deep (and behind these settings) can be captured in place.
@interface PTDiagnosticsCaptureWindow : UIWindow @end
@implementation PTDiagnosticsCaptureWindow
- (BOOL)canBecomeKeyWindow { return NO; }
@end

@interface PTDiagnosticsCaptureHandler : NSObject
- (void)captureTapped:(UIButton *)sender;
@end
@implementation PTDiagnosticsCaptureHandler
- (void)captureTapped:(UIButton *)sender {
    UIWindow *window=PTCaptureOverlayWindow;
    window.hidden=YES; // Out of the way for the snapshot, though it is excluded from capture either way.
    NSError *error=nil;
    BOOL saved=PTCaptureLocalLayoutDiagnostics(&error);
    [NSUserDefaults.standardUserDefaults setBool:saved forKey:PTLayoutCaptureSavedKey];
    [NSUserDefaults.standardUserDefaults setObject:NSDate.date forKey:PTLayoutCaptureDateKey];
    if (error.localizedDescription.length) [NSUserDefaults.standardUserDefaults setObject:error.localizedDescription forKey:PTLayoutCaptureErrorKey];
    else [NSUserDefaults.standardUserDefaults removeObjectForKey:PTLayoutCaptureErrorKey];
    // Report in place, then step aside: an alert here would cover the page just captured and need a second tap.
    NSUInteger generation=++PTCaptureOverlayGeneration;
    [sender setTitle:(saved ? @"Saved" : @"Failed") forState:UIControlStateNormal];
    sender.enabled=NO;
    window.hidden=NO;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(1200*NSEC_PER_MSEC)),dispatch_get_main_queue(),^{
        if (generation==PTCaptureOverlayGeneration) PTSetCaptureOverlayVisible(NO);
    });
}
@end

static BOOL PTCaptureOverlayVisible(void) { return PTCaptureOverlayWindow!=nil && !PTCaptureOverlayWindow.hidden; }
static void PTSetCaptureOverlayVisible(BOOL visible) {
    if (!visible) {
        PTCaptureOverlayGeneration++;
        PTCaptureOverlayWindow.hidden=YES;
        PTCaptureOverlayWindow=nil; PTCaptureOverlayTarget=nil;
        return;
    }
    if (PTCaptureOverlayVisible() || !PTIsTargetTikTokBuild()) return;
    UIWindowScene *scene=nil;
    for (UIScene *candidate in UIApplication.sharedApplication.connectedScenes) {
        if ([candidate isKindOfClass:UIWindowScene.class] && candidate.activationState==UISceneActivationStateForegroundActive) { scene=(UIWindowScene *)candidate; break; }
    }
    if (!scene) return;
    CGRect screen=scene.screen.bounds;
    CGRect frame=CGRectMake(CGRectGetMaxX(screen)-132,CGRectGetMaxY(screen)-140,116,44);
    // The window covers exactly the button and stays below alert-level windows: nothing else on screen is
    // covered, so TikTok and any alert that appears stay fully tappable while the button is up.
    PTCaptureOverlayWindow=[[PTDiagnosticsCaptureWindow alloc] initWithWindowScene:scene];
    PTCaptureOverlayWindow.windowLevel=UIWindowLevelAlert-1;
    PTCaptureOverlayWindow.backgroundColor=UIColor.clearColor;
    PTCaptureOverlayWindow.accessibilityIdentifier=PTCaptureOverlayIdentifier;
    PTCaptureOverlayTarget=[PTDiagnosticsCaptureHandler new];
    UIButton *button=[UIButton buttonWithType:UIButtonTypeSystem];
    button.frame=CGRectMake(0,0,frame.size.width,frame.size.height);
    button.backgroundColor=[UIColor colorWithWhite:0 alpha:.78];
    button.layer.cornerRadius=22; button.layer.masksToBounds=YES;
    [button setTitle:@"Capture now" forState:UIControlStateNormal];
    [button setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    button.titleLabel.font=[UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    button.accessibilityHint=@"Saves a local hierarchy capture of what is on screen right now.";
    [button addTarget:PTCaptureOverlayTarget action:@selector(captureTapped:) forControlEvents:UIControlEventTouchUpInside];
    UIViewController *root=[UIViewController new];
    root.view=button;
    PTCaptureOverlayWindow.rootViewController=root;
    PTCaptureOverlayWindow.frame=frame;
    PTCaptureOverlayWindow.hidden=NO;
    NSUInteger generation=++PTCaptureOverlayGeneration;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(180*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
        if (generation==PTCaptureOverlayGeneration) PTSetCaptureOverlayVisible(NO);
    });
}
static IMP PTOriginalTableCellLayout=NULL;
static IMP PTOriginalCollectionCellLayout=NULL;
static IMP PTOriginalLiquidGlassTabBarLayout=NULL;
static IMP PTOriginalLiquidGlassTabBarDidMoveToWindow=NULL;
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
static BOOL PTViewIsInsideActiveWallpaperHost(UIView *view) {
    for (UIView *candidate=view; candidate; candidate=candidate.superview) {
        if ([objc_getAssociatedObject(candidate,&PTInboxWallpaperActiveHostKey) boolValue] ||
            [objc_getAssociatedObject(candidate,&PTProfileWallpaperActiveHostKey) boolValue]) return YES;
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
            if (cell.backgroundConfiguration) cell.backgroundConfiguration=nil;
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
            if (effectView.effect) effectView.effect=nil;
        } else if (savedEffect) {
            effectView.effect=(savedEffect==NSNull.null) ? nil : savedEffect;
            objc_setAssociatedObject(effectView,&PTInboxOriginalEffectKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    }
    if (clear && ([view isKindOfClass:UITableViewCell.class] || [view isKindOfClass:UICollectionViewCell.class]))
        objc_setAssociatedObject(view,&PTWallpaperCellPreparedKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    else if (!clear)
        objc_setAssociatedObject(view,&PTWallpaperCellPreparedKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    for (UIView *subview in view.subviews) PTSetScrollSurfaces(subview,clear);
}
static void PTPrepareInboxHost(UIView *host) {
    if (!host) return;
    if ([objc_getAssociatedObject(host,&PTInboxHostPreparedKey) boolValue]) return;
    PTSetScrollSurfaces(host,YES);
    objc_setAssociatedObject(host,&PTInboxHostPreparedKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
static void PTResetInboxHost(UIView *host) {
    if (!host) return;
    // Only walk the tree when this host was actually prepared; otherwise every
    // refresh would restore the whole Inbox hierarchy for no reason.
    if ([objc_getAssociatedObject(host,&PTInboxHostPreparedKey) boolValue]) PTSetScrollSurfaces(host,NO);
    objc_setAssociatedObject(host,&PTInboxHostPreparedKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(host,&PTInboxWallpaperActiveHostKey,@NO,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
static void PTPrepareProfileWallpaperHost(UIView *host) {
    if (!host || [objc_getAssociatedObject(host,&PTProfileWallpaperPreparedKey) boolValue]) return;
    PTSetScrollSurfaces(host,YES);
    objc_setAssociatedObject(host,&PTProfileWallpaperPreparedKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
static void PTResetProfileWallpaperHost(UIView *host) {
    if (!host) return;
    if ([objc_getAssociatedObject(host,&PTProfileWallpaperPreparedKey) boolValue]) PTSetScrollSurfaces(host,NO);
    objc_setAssociatedObject(host,&PTProfileWallpaperPreparedKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(host,&PTProfileWallpaperActiveHostKey,@NO,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
static NSCache<NSString *,UIImage *> *PTWallpaperImageCache(void) {
    static NSCache<NSString *,UIImage *> *cache;
    static dispatch_once_t once;
    dispatch_once(&once,^{ cache=[NSCache new]; cache.countLimit=8; cache.totalCostLimit=32*1024*1024; });
    return cache;
}
static dispatch_queue_t PTWallpaperDecodeQueue(void) {
    static dispatch_queue_t queue;
    static dispatch_once_t once;
    dispatch_once(&once,^{ queue=dispatch_queue_create("com.tiktoktweak.wallpaper.decode",DISPATCH_QUEUE_SERIAL); });
    return queue;
}
static NSString *PTWallpaperCacheKeyForPath(NSString *path, CGSize pixelSize) {
    if (!path.length || !isfinite(pixelSize.width) || !isfinite(pixelSize.height) || pixelSize.width<1 || pixelSize.height<1) return nil;
    NSDictionary *attributes=[NSFileManager.defaultManager attributesOfItemAtPath:path error:nil];
    if (!attributes) return nil;
    NSNumber *fileSize=attributes[NSFileSize] ?: @0;
    NSNumber *fileNumber=attributes[NSFileSystemFileNumber] ?: @0;
    NSNumber *fileSystem=attributes[NSFileSystemNumber] ?: @0;
    NSDate *modified=attributes[NSFileModificationDate] ?: NSDate.distantPast;
    return [NSString stringWithFormat:@"%@|%@|%@|%@|%.6f|%lux%lu",path,fileSystem,fileNumber,fileSize,modified.timeIntervalSince1970,(unsigned long)ceil(pixelSize.width),(unsigned long)ceil(pixelSize.height)];
}
static UIImage *PTCreateWallpaperThumbnail(NSString *path, CGSize pixelSize) {
    NSString *cacheKey=PTWallpaperCacheKeyForPath(path,pixelSize);
    if (!cacheKey) return nil;
    UIImage *cached=[PTWallpaperImageCache() objectForKey:cacheKey];
    if (cached) return cached;
    NSURL *url=[NSURL fileURLWithPath:path isDirectory:NO];
    CGImageSourceRef imageSource=CGImageSourceCreateWithURL((__bridge CFURLRef)url,NULL);
    if (!imageSource) return nil;
    CGFloat maxPixel=MAX(pixelSize.width,pixelSize.height);
    NSDictionary *options=@{(__bridge NSString *)kCGImageSourceCreateThumbnailFromImageAlways:@YES,
                            (__bridge NSString *)kCGImageSourceCreateThumbnailWithTransform:@YES,
                            (__bridge NSString *)kCGImageSourceShouldCacheImmediately:@YES,
                            (__bridge NSString *)kCGImageSourceThumbnailMaxPixelSize:@((NSUInteger)ceil(maxPixel))};
    CGImageRef thumbnail=CGImageSourceCreateThumbnailAtIndex(imageSource,0,(__bridge CFDictionaryRef)options);
    CFRelease(imageSource);
    if (!thumbnail) return nil;
    UIImage *image=[UIImage imageWithCGImage:thumbnail scale:1 orientation:UIImageOrientationUp];
    NSUInteger cost=CGImageGetBytesPerRow(thumbnail)*CGImageGetHeight(thumbnail);
    CGImageRelease(thumbnail);
    if (image) [PTWallpaperImageCache() setObject:image forKey:cacheKey cost:cost];
    return image;
}
static void PTInvalidateWallpaperImageRequest(UIImageView *wallpaper) {
    if (!wallpaper) return;
    NSString *layoutKey=objc_getAssociatedObject(wallpaper,&PTWallpaperLayoutKeyKey);
    NSString *requestKey=objc_getAssociatedObject(wallpaper,&PTWallpaperRequestKeyKey);
    if (!layoutKey && !requestKey) return;
    NSUInteger requestGeneration=[objc_getAssociatedObject(wallpaper,&PTWallpaperGenerationKey) unsignedIntegerValue]+1;
    objc_setAssociatedObject(wallpaper,&PTWallpaperGenerationKey,@(requestGeneration),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(wallpaper,&PTWallpaperLayoutKeyKey,nil,OBJC_ASSOCIATION_COPY_NONATOMIC);
    objc_setAssociatedObject(wallpaper,&PTWallpaperRequestKeyKey,nil,OBJC_ASSOCIATION_COPY_NONATOMIC);
    objc_setAssociatedObject(wallpaper,&PTWallpaperLoadedCacheKey,nil,OBJC_ASSOCIATION_COPY_NONATOMIC);
}
static void PTRequestWallpaperImage(UIViewController *controller, UIView *host, UIImageView *wallpaper, NSString *path, CGSize pixelSize, BOOL profile) {
    if (!NSThread.isMainThread || !controller || !host || !wallpaper || !path.length) return;
    NSString *layoutKey=[NSString stringWithFormat:@"%@|%.0fx%.0f",path,(double)ceil(pixelSize.width),(double)ceil(pixelSize.height)];
    NSString *previousLayoutKey=objc_getAssociatedObject(wallpaper,&PTWallpaperLayoutKeyKey);
    if ([previousLayoutKey isEqualToString:layoutKey]) return;
    NSUInteger requestGeneration=[objc_getAssociatedObject(wallpaper,&PTWallpaperGenerationKey) unsignedIntegerValue]+1;
    objc_setAssociatedObject(wallpaper,&PTWallpaperGenerationKey,@(requestGeneration),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(wallpaper,&PTWallpaperLayoutKeyKey,layoutKey,OBJC_ASSOCIATION_COPY_NONATOMIC);
    NSString *cacheKey=PTWallpaperCacheKeyForPath(path,pixelSize);
    if (!cacheKey) {
        wallpaper.image=nil;
        objc_setAssociatedObject(wallpaper,&PTWallpaperRequestKeyKey,nil,OBJC_ASSOCIATION_COPY_NONATOMIC);
        objc_setAssociatedObject(wallpaper,&PTWallpaperLoadedCacheKey,nil,OBJC_ASSOCIATION_COPY_NONATOMIC);
        return;
    }
    objc_setAssociatedObject(wallpaper,&PTWallpaperRequestKeyKey,cacheKey,OBJC_ASSOCIATION_COPY_NONATOMIC);
    UIImage *cached=[PTWallpaperImageCache() objectForKey:cacheKey];
    if (cached) {
        wallpaper.image=cached;
        objc_setAssociatedObject(wallpaper,&PTWallpaperLoadedCacheKey,cacheKey,OBJC_ASSOCIATION_COPY_NONATOMIC);
        return;
    }
    __weak UIViewController *weakController=controller;
    __weak UIView *weakHost=host;
    __weak UIImageView *weakWallpaper=wallpaper;
    dispatch_async(PTWallpaperDecodeQueue(),^{
        UIImage *image=PTCreateWallpaperThumbnail(path,pixelSize);
        dispatch_async(dispatch_get_main_queue(),^{
            UIViewController *strongController=weakController;
            UIView *strongHost=weakHost;
            UIImageView *strongWallpaper=weakWallpaper;
            if (!strongController || !strongHost || !strongWallpaper) return;
            NSUInteger currentGeneration=[objc_getAssociatedObject(strongWallpaper,&PTWallpaperGenerationKey) unsignedIntegerValue];
            NSString *currentRequest=objc_getAssociatedObject(strongWallpaper,&PTWallpaperRequestKeyKey);
            const void *hostKey=profile ? &PTProfileWallpaperHostKey : &PTInboxWallpaperHostKey;
            NSString *currentPath=profile ? PTProfileWallpaperPath() : PTInboxWallpaperPath();
            BOOL enabled=profile ? PTProfileWallpaperEnabled() : PTInboxWallpaperEnabled();
            NSString *currentCacheKey=PTWallpaperCacheKeyForPath(currentPath,pixelSize);
            if (currentGeneration!=requestGeneration || ![currentRequest isEqualToString:cacheKey] ||
                objc_getAssociatedObject(strongController,hostKey)!=strongHost || !strongController.view.window ||
                !enabled || ![currentPath isEqualToString:path] || ![currentCacheKey isEqualToString:cacheKey]) return;
            strongWallpaper.image=image;
            if (image) objc_setAssociatedObject(strongWallpaper,&PTWallpaperLoadedCacheKey,cacheKey,OBJC_ASSOCIATION_COPY_NONATOMIC);
            else objc_setAssociatedObject(strongWallpaper,&PTWallpaperLoadedCacheKey,nil,OBJC_ASSOCIATION_COPY_NONATOMIC);
            if (profile) PTApplyProfileWallpaper(strongController);
            else PTApplyInboxWallpaper(strongController);
        });
    });
}
static void PTRegisterWallpaperController(UIViewController *controller, BOOL profile) {
    if (!controller || !NSThread.isMainThread) return;
    if (profile) {
        if (!PTProfileWallpaperControllers) PTProfileWallpaperControllers=[NSHashTable weakObjectsHashTable];
        [PTProfileWallpaperControllers addObject:controller];
    } else {
        if (!PTInboxWallpaperControllers) PTInboxWallpaperControllers=[NSHashTable weakObjectsHashTable];
        [PTInboxWallpaperControllers addObject:controller];
    }
}
static CGSize PTWallpaperPixelSizeForHost(UIView *host) {
    CGFloat scale=host.window.screen.scale ?: UIScreen.mainScreen.scale ?: 1;
    return CGSizeMake(MAX(1,ceil(CGRectGetWidth(host.bounds)*scale)),MAX(1,ceil(CGRectGetHeight(host.bounds)*scale)));
}
static void PTInvalidateWallpaperRequests(BOOL profile) {
    NSHashTable<UIViewController *> *registry=profile ? PTProfileWallpaperControllers : PTInboxWallpaperControllers;
    const void *viewKey=profile ? &PTProfileWallpaperViewKey : &PTInboxWallpaperViewKey;
    for (UIViewController *controller in registry.allObjects)
        PTInvalidateWallpaperImageRequest(objc_getAssociatedObject(controller,viewKey));
}
static void PTApplyInboxWallpaper(UIViewController *controller) {
    if (!PTIsTargetTikTokBuild() || ![NSStringFromClass(controller.class) isEqualToString:@"TTKInboxWidgetViewController"] || !controller.isViewLoaded) return;
    PTRegisterWallpaperController(controller,NO);
    UIView *host=PTInboxWallpaperHostView(controller);
    if (!host) return;
    UIImageView *wallpaper=objc_getAssociatedObject(controller,&PTInboxWallpaperViewKey);
    if (!wallpaper) {
        wallpaper=[[UIImageView alloc] initWithFrame:host.bounds];
        wallpaper.accessibilityIdentifier=@"TikTokTweakInboxWallpaper";
        wallpaper.accessibilityElementsHidden=YES;
        wallpaper.isAccessibilityElement=NO;
        wallpaper.contentMode=UIViewContentModeScaleAspectFill;
        wallpaper.clipsToBounds=YES;
        wallpaper.userInteractionEnabled=NO;
        wallpaper.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
        objc_setAssociatedObject(controller,&PTInboxWallpaperViewKey,wallpaper,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    UIView *oldHost=objc_getAssociatedObject(controller,&PTInboxWallpaperHostKey);
    if (oldHost && oldHost!=host) {
        PTResetInboxHost(oldHost);
        [wallpaper removeFromSuperview];
        PTInvalidateWallpaperImageRequest(wallpaper);
    }
    objc_setAssociatedObject(controller,&PTInboxWallpaperHostKey,host,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (!controller.view.window) {
        wallpaper.hidden=YES;
        PTInvalidateWallpaperImageRequest(wallpaper);
        PTResetInboxHost(host);
        return;
    }
    if (!PTInboxWallpaperEnabled()) {
        wallpaper.hidden=YES;
        PTInvalidateWallpaperImageRequest(wallpaper);
        PTResetInboxHost(host);
        return;
    }
    NSString *path=PTInboxWallpaperPath();
    if (!CGRectEqualToRect(wallpaper.frame,host.bounds)) wallpaper.frame=host.bounds;
    PTRequestWallpaperImage(controller,host,wallpaper,path,PTWallpaperPixelSizeForHost(host),NO);
    if (!wallpaper.image) {
        wallpaper.hidden=YES;
        PTResetInboxHost(host);
        return;
    }
    if (wallpaper.superview!=host) [host insertSubview:wallpaper atIndex:0];
    else if (host.subviews.firstObject!=wallpaper) [host sendSubviewToBack:wallpaper];
    if (fabs(wallpaper.alpha-PTInboxWallpaperOpacity())>.001) wallpaper.alpha=PTInboxWallpaperOpacity();
    wallpaper.hidden=NO;
    objc_setAssociatedObject(host,&PTInboxWallpaperActiveHostKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    PTPrepareInboxHost(host);
}

static void PTApplyProfileWallpaper(UIViewController *controller) {
    if (!PTIsTargetTikTokBuild() || ![NSStringFromClass(controller.class) isEqualToString:@"TTKProfileHomeViewController"] || !controller.isViewLoaded) return;
    PTRegisterWallpaperController(controller,YES);
    UIView *host=PTProfileWallpaperHostView(controller);
    if (!host) return;
    UIImageView *wallpaper=objc_getAssociatedObject(controller,&PTProfileWallpaperViewKey);
    if (!wallpaper) {
        wallpaper=[[UIImageView alloc] initWithFrame:host.bounds];
        wallpaper.accessibilityIdentifier=@"TikTokTweakProfileWallpaper";
        wallpaper.accessibilityElementsHidden=YES;
        wallpaper.isAccessibilityElement=NO;
        wallpaper.contentMode=UIViewContentModeScaleAspectFill;
        wallpaper.clipsToBounds=YES;
        wallpaper.userInteractionEnabled=NO;
        wallpaper.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
        objc_setAssociatedObject(controller,&PTProfileWallpaperViewKey,wallpaper,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    UIView *oldHost=objc_getAssociatedObject(controller,&PTProfileWallpaperHostKey);
    if (oldHost && oldHost!=host) {
        PTResetProfileWallpaperHost(oldHost);
        [wallpaper removeFromSuperview];
        PTInvalidateWallpaperImageRequest(wallpaper);
    }
    objc_setAssociatedObject(controller,&PTProfileWallpaperHostKey,host,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (!controller.view.window) {
        wallpaper.hidden=YES;
        PTInvalidateWallpaperImageRequest(wallpaper);
        PTResetProfileWallpaperHost(host);
        return;
    }
    if (!PTProfileWallpaperEnabled()) {
        wallpaper.hidden=YES;
        PTInvalidateWallpaperImageRequest(wallpaper);
        PTResetProfileWallpaperHost(host);
        return;
    }
    NSString *path=PTProfileWallpaperPath();
    if (!CGRectEqualToRect(wallpaper.frame,host.bounds)) wallpaper.frame=host.bounds;
    PTRequestWallpaperImage(controller,host,wallpaper,path,PTWallpaperPixelSizeForHost(host),YES);
    if (!wallpaper.image) {
        wallpaper.hidden=YES;
        PTResetProfileWallpaperHost(host);
        return;
    }
    if (wallpaper.superview!=host) [host insertSubview:wallpaper atIndex:0];
    else if (host.subviews.firstObject!=wallpaper) [host sendSubviewToBack:wallpaper];
    if (fabs(wallpaper.alpha-PTProfileWallpaperOpacity())>.001) wallpaper.alpha=PTProfileWallpaperOpacity();
    wallpaper.hidden=NO;
    objc_setAssociatedObject(host,&PTProfileWallpaperActiveHostKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    PTPrepareProfileWallpaperHost(host);
}

static void PTDeactivateWallpaperForController(UIViewController *controller, BOOL profile) {
    const void *viewKey=profile ? &PTProfileWallpaperViewKey : &PTInboxWallpaperViewKey;
    const void *hostKey=profile ? &PTProfileWallpaperHostKey : &PTInboxWallpaperHostKey;
    UIImageView *wallpaper=objc_getAssociatedObject(controller,viewKey);
    wallpaper.hidden=YES;
    PTInvalidateWallpaperImageRequest(wallpaper);
    UIView *host=objc_getAssociatedObject(controller,hostKey);
    if (profile) PTResetProfileWallpaperHost(host);
    else PTResetInboxHost(host);
}
static void PTDeactivateWallpaperControllers(void) {
    for (UIViewController *controller in PTInboxWallpaperControllers.allObjects) PTDeactivateWallpaperForController(controller,NO);
    for (UIViewController *controller in PTProfileWallpaperControllers.allObjects) PTDeactivateWallpaperForController(controller,YES);
}

static IMP PTOriginalInboxViewDidLoad=NULL;
static IMP PTOriginalInboxViewDidAppear=NULL;
static IMP PTOriginalInboxViewDidDisappear=NULL;
static IMP PTOriginalInboxViewDidLayoutSubviews=NULL;
static IMP PTOriginalProfileWallpaperViewDidAppear=NULL;
static IMP PTOriginalProfileWallpaperViewDidDisappear=NULL;
static IMP PTOriginalProfileWallpaperViewDidLayoutSubviews=NULL;
static IMP PTOriginalProfileHeaderOwnerViewDidLayoutSubviews=NULL;
static void PTInboxViewDidLoadHook(id self, SEL _cmd) {
    if (PTOriginalInboxViewDidLoad) ((void(*)(id,SEL))PTOriginalInboxViewDidLoad)(self,_cmd);
    PTApplyInboxWallpaper((UIViewController *)self);
}
static void PTInboxViewDidAppearHook(id self, SEL _cmd, BOOL animated) {
    if (PTOriginalInboxViewDidAppear) ((void(*)(id,SEL,BOOL))PTOriginalInboxViewDidAppear)(self,_cmd,animated);
    PTApplyInboxWallpaper((UIViewController *)self);
}
static void PTInboxViewDidDisappearHook(id self, SEL _cmd, BOOL animated) {
    if (PTOriginalInboxViewDidDisappear) ((void(*)(id,SEL,BOOL))PTOriginalInboxViewDidDisappear)(self,_cmd,animated);
    PTDeactivateWallpaperForController((UIViewController *)self,NO);
}
static void PTInboxViewDidLayoutSubviewsHook(id self, SEL _cmd) {
    if (PTOriginalInboxViewDidLayoutSubviews) ((void(*)(id,SEL))PTOriginalInboxViewDidLayoutSubviews)(self,_cmd);
    PTApplyInboxWallpaper((UIViewController *)self);
}
static void PTTableCellLayoutHook(id self, SEL _cmd) {
    if (PTOriginalTableCellLayout) ((void(*)(id,SEL))PTOriginalTableCellLayout)(self,_cmd);
    if (!PTViewIsInsideActiveWallpaperHost((UIView *)self) || [objc_getAssociatedObject((UIView *)self,&PTWallpaperCellPreparedKey) boolValue]) return;
    PTSetScrollSurfaces((UIView *)self,YES);
}
static void PTCollectionCellLayoutHook(id self, SEL _cmd) {
    if (PTOriginalCollectionCellLayout) ((void(*)(id,SEL))PTOriginalCollectionCellLayout)(self,_cmd);
    if (!PTViewIsInsideActiveWallpaperHost((UIView *)self) || [objc_getAssociatedObject((UIView *)self,&PTWallpaperCellPreparedKey) boolValue]) return;
    PTSetScrollSurfaces((UIView *)self,YES);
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
    SEL disappearSelector=@selector(viewDidDisappear:);
    SEL layoutSelector=@selector(viewDidLayoutSubviews);
    Method loadMethod=PTDirectMethod(cls,loadSelector);
    Method appearMethod=PTDirectMethod(cls,appearSelector);
    Method disappearMethod=PTDirectMethod(cls,disappearSelector);
    if (loadMethod && PTMethodHasSimpleSignature(loadMethod,'v') && !PTOriginalInboxViewDidLoad) {
        PTOriginalInboxViewDidLoad=method_setImplementation(loadMethod,(IMP)PTInboxViewDidLoadHook);
    }
    if (appearMethod && PTMethodHasVoidBoolArgumentSignature(appearMethod) && !PTOriginalInboxViewDidAppear) {
        PTOriginalInboxViewDidAppear=method_setImplementation(appearMethod,(IMP)PTInboxViewDidAppearHook);
    }
    if (disappearMethod && PTMethodHasVoidBoolArgumentSignature(disappearMethod) && !PTOriginalInboxViewDidDisappear)
        PTOriginalInboxViewDidDisappear=method_setImplementation(disappearMethod,(IMP)PTInboxViewDidDisappearHook);
    else if (!disappearMethod && !PTOriginalInboxViewDidDisappear) {
        Method inheritedDisappearMethod=class_getInstanceMethod(cls,disappearSelector);
        if (inheritedDisappearMethod && PTMethodHasVoidBoolArgumentSignature(inheritedDisappearMethod) &&
            class_addMethod(cls,disappearSelector,(IMP)PTInboxViewDidDisappearHook,method_getTypeEncoding(inheritedDisappearMethod)))
            PTOriginalInboxViewDidDisappear=method_getImplementation(inheritedDisappearMethod);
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
    PTApplyProfileHeaderLayout((UIViewController *)self);
    PTApplyProfileMusicToHeader((UIViewController *)self);
    PTApplyProfileVideoBanner((UIViewController *)self);
    PTApplyFYPLayout((UIViewController *)self);
}
static void PTProfileWallpaperViewDidDisappearHook(id self, SEL _cmd, BOOL animated) {
    if (PTOriginalProfileWallpaperViewDidDisappear) ((void(*)(id,SEL,BOOL))PTOriginalProfileWallpaperViewDidDisappear)(self,_cmd,animated);
    PTDeactivateWallpaperForController((UIViewController *)self,YES);
    PTDeactivateProfileVideoBanners();
}
static void PTProfileWallpaperViewDidLayoutSubviewsHook(id self, SEL _cmd) {
    if (PTOriginalProfileWallpaperViewDidLayoutSubviews) ((void(*)(id,SEL))PTOriginalProfileWallpaperViewDidLayoutSubviews)(self,_cmd);
    PTApplyProfileWallpaper((UIViewController *)self);
    PTApplyProfileHeaderLayout((UIViewController *)self);
    PTApplyProfileMusicToHeader((UIViewController *)self);
    PTApplyProfileVideoBanner((UIViewController *)self);
    PTApplyFYPLayout((UIViewController *)self);
}
static void PTProfileHeaderOwnerViewDidLayoutSubviewsHook(id self, SEL _cmd) {
    if (PTOriginalProfileHeaderOwnerViewDidLayoutSubviews) ((void(*)(id,SEL))PTOriginalProfileHeaderOwnerViewDidLayoutSubviews)(self,_cmd);
    PTApplyProfileHeaderLayout((UIViewController *)self);
    PTApplyFYPLayout((UIViewController *)self);
}
static void PTInstallProfileHeaderOwnerHook(void) {
    if (!PTIsTargetTikTokBuild() || PTOriginalProfileHeaderOwnerViewDidLayoutSubviews) return;
    Class cls=objc_getClass("AWEPrivatePostWorkViewController");
    if (!cls) cls=objc_getClass("AWEPrivatePostWorkViewController_hmd_subfix_");
    if (!cls) return;
    SEL selector=@selector(viewDidLayoutSubviews);
    Method method=PTDirectMethod(cls,selector);
    if (method && PTMethodHasSimpleSignature(method,'v')) {
        PTOriginalProfileHeaderOwnerViewDidLayoutSubviews=method_setImplementation(method,(IMP)PTProfileHeaderOwnerViewDidLayoutSubviewsHook);
    } else {
        Method inherited=class_getInstanceMethod(cls,selector);
        if (inherited && PTMethodHasSimpleSignature(inherited,'v') && class_addMethod(cls,selector,(IMP)PTProfileHeaderOwnerViewDidLayoutSubviewsHook,method_getTypeEncoding(inherited)))
            PTOriginalProfileHeaderOwnerViewDidLayoutSubviews=method_getImplementation(inherited);
    }
}
static void PTApplyProfileMusicToHeader(UIViewController *controller) {
    if (!PTIsTargetTikTokBuild()) return;
    NSString *className=NSStringFromClass(controller.class);
    if (![className isEqualToString:@"TTKProfileHomeViewController"] &&
        ![className hasPrefix:@"TTKProfileHomeViewController_"] &&
        ![className hasPrefix:@"AWEUserProfileSlidingViewController_"] &&
        ![className hasPrefix:@"AWEPrivatePostWorkViewController_"]) return;
    if (!controller.isViewLoaded || !controller.view) return;
    if (!PTProfileMusicEnabled()) {
        UIButton *oldButton=objc_getAssociatedObject(controller,&PTProfileMusicButtonKey);
        if (oldButton) oldButton.hidden=YES;
        return;
    }
    UIButton *button=objc_getAssociatedObject(controller,&PTProfileMusicButtonKey);
    if (!button) {
        button=[UIButton buttonWithType:UIButtonTypeSystem];
        [button setTitle:@"\U0001FAB5" forState:UIControlStateNormal];
        button.titleLabel.font=[UIFont systemFontOfSize:20];
        [button addTarget:[PTManager shared] action:@selector(profileMusicButtonTapped:) forControlEvents:UIControlEventTouchUpInside];
        button.layer.cornerRadius=8;
        button.layer.masksToBounds=YES;
        button.backgroundColor=[UIColor systemBackgroundColor];
        objc_setAssociatedObject(controller,&PTProfileMusicButtonKey,button,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [controller.view addSubview:button];
    }
    NSDictionary *info=PTProfileMusicInfo();
    if (info) {
        [button setTitle:[NSString stringWithFormat:@"\U0001FAB5 %@",info[@"title"] ?: @"Music"] forState:UIControlStateNormal];
    } else {
        [button setTitle:@"\U0001FAB5 Music" forState:UIControlStateNormal];
    }
    button.hidden=NO;
    CGSize sz=[button.titleLabel.text sizeWithAttributes:@{NSFontAttributeName:button.titleLabel.font}];
    button.frame=CGRectMake(CGRectGetWidth(controller.view.bounds)-sz.width-24, CGRectGetHeight(controller.view.bounds)-sz.height-24, sz.width+16, sz.height+12);
    [controller.view bringSubviewToFront:button];
}

static void PTProfileMusicButtonTapped(UIView *button) {
    [[PTManager shared] openProfileMusicPicker];
}

static void PTInstallProfileWallpaperHooks(void) {
    if (!PTIsTargetTikTokBuild()) return;
    Class cls=objc_getClass("TTKProfileHomeViewController");
    if (!cls) cls=objc_getClass("TTKProfileHomeViewController_hmd_subfix_");
    if (!cls) return;
    SEL appearSelector=@selector(viewDidAppear:);
    SEL disappearSelector=@selector(viewDidDisappear:);
    SEL layoutSelector=@selector(viewDidLayoutSubviews);
    Method appearMethod=PTDirectMethod(cls,appearSelector);
    Method disappearMethod=PTDirectMethod(cls,disappearSelector);
    if (appearMethod && PTMethodHasVoidBoolArgumentSignature(appearMethod) && !PTOriginalProfileWallpaperViewDidAppear)
        PTOriginalProfileWallpaperViewDidAppear=method_setImplementation(appearMethod,(IMP)PTProfileWallpaperViewDidAppearHook);
    else if (!appearMethod && !PTOriginalProfileWallpaperViewDidAppear) {
        Method inheritedAppearMethod=class_getInstanceMethod(cls,appearSelector);
        if (inheritedAppearMethod && PTMethodHasVoidBoolArgumentSignature(inheritedAppearMethod) &&
            class_addMethod(cls,appearSelector,(IMP)PTProfileWallpaperViewDidAppearHook,method_getTypeEncoding(inheritedAppearMethod)))
            PTOriginalProfileWallpaperViewDidAppear=method_getImplementation(inheritedAppearMethod);
    }
    if (disappearMethod && PTMethodHasVoidBoolArgumentSignature(disappearMethod) && !PTOriginalProfileWallpaperViewDidDisappear)
        PTOriginalProfileWallpaperViewDidDisappear=method_setImplementation(disappearMethod,(IMP)PTProfileWallpaperViewDidDisappearHook);
    else if (!disappearMethod && !PTOriginalProfileWallpaperViewDidDisappear) {
        Method inheritedDisappearMethod=class_getInstanceMethod(cls,disappearSelector);
        if (inheritedDisappearMethod && PTMethodHasVoidBoolArgumentSignature(inheritedDisappearMethod) &&
            class_addMethod(cls,disappearSelector,(IMP)PTProfileWallpaperViewDidDisappearHook,method_getTypeEncoding(inheritedDisappearMethod)))
            PTOriginalProfileWallpaperViewDidDisappear=method_getImplementation(inheritedDisappearMethod);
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
    PTInstallProfileHeaderOwnerHook();
}
static void PTRefreshInboxWallpaperViews(void) {
    dispatch_async(dispatch_get_main_queue(),^{
        PTInvalidateWallpaperRequests(NO);
        PTInvalidateWallpaperRequests(YES);
        for (UIViewController *controller in PTInboxWallpaperControllers.allObjects) PTApplyInboxWallpaper(controller);
        for (UIViewController *controller in PTProfileWallpaperControllers.allObjects) {
            PTApplyProfileWallpaper(controller);
            PTApplyProfileHeaderLayout(controller);
            PTApplyProfileMusicToHeader(controller);
            PTApplyProfileVideoBanner(controller);
        }
    });
}

static void PTLiquidGlassTabBarLayoutHook(id self, SEL _cmd) {
    if (PTOriginalLiquidGlassTabBarLayout) ((void(*)(id,SEL))PTOriginalLiquidGlassTabBarLayout)(self,_cmd);
    PTApplyLiquidGlassTabBar((UIView *)self);
}
static void PTLiquidGlassTabBarDidMoveToWindowHook(id self, SEL _cmd) {
    if (PTOriginalLiquidGlassTabBarDidMoveToWindow) ((void(*)(id,SEL))PTOriginalLiquidGlassTabBarDidMoveToWindow)(self,_cmd);
    dispatch_async(dispatch_get_main_queue(),^{ PTApplyLiquidGlassTabBar((UIView *)self); });
}
static void PTInstallLiquidGlassTabBarHook(void) {
    if (!PTIsTargetTikTokBuild()) return;
    Class cls=objc_getClass("TTKTabBar");
    if (!cls) return;
    SEL selector=@selector(layoutSubviews);
    if (!PTOriginalLiquidGlassTabBarLayout) {
        Method method=PTDirectMethod(cls,selector);
        if (method && PTMethodHasSimpleSignature(method,'v')) {
            PTOriginalLiquidGlassTabBarLayout=method_setImplementation(method,(IMP)PTLiquidGlassTabBarLayoutHook);
        } else {
            Method inherited=class_getInstanceMethod(cls,selector);
            if (inherited && PTMethodHasSimpleSignature(inherited,'v') &&
                class_addMethod(cls,selector,(IMP)PTLiquidGlassTabBarLayoutHook,method_getTypeEncoding(inherited)))
                PTOriginalLiquidGlassTabBarLayout=method_getImplementation(inherited);
        }
    }
    if (!PTOriginalLiquidGlassTabBarDidMoveToWindow) {
        SEL attachSelector=@selector(didMoveToWindow);
        Method method=PTDirectMethod(cls,attachSelector);
        if (method && PTMethodHasSimpleSignature(method,'v')) {
            PTOriginalLiquidGlassTabBarDidMoveToWindow=method_setImplementation(method,(IMP)PTLiquidGlassTabBarDidMoveToWindowHook);
        } else {
            Method inherited=class_getInstanceMethod(cls,attachSelector);
            if (inherited && PTMethodHasSimpleSignature(inherited,'v') &&
                class_addMethod(cls,attachSelector,(IMP)PTLiquidGlassTabBarDidMoveToWindowHook,method_getTypeEncoding(inherited)))
                PTOriginalLiquidGlassTabBarDidMoveToWindow=method_getImplementation(inherited);
        }
    }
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
- (void)chooseCommentWallpaper;
- (void)removeCommentWallpaper;
- (void)commentWallpaperOpacityChanged:(UISlider *)sender;
- (void)captureLayoutDiagnostics;
- (void)viewLayoutDiagnostics;
- (void)exportLayoutDiagnostics;
- (void)fypLayoutChanged:(UISwitch *)sender;
- (void)applyFYPLayoutNow;
- (UIView *)fireTokHeaderViewWithWidth:(CGFloat)width;
- (void)chooseProfileMusic;
- (void)removeProfileMusic;
- (void)chooseProfileVideoBanner;
- (void)editBannerServerSettings;
- (void)removeProfileVideoBanner;
- (void)profileVideoBannerEnabledChanged:(UISwitch *)sender;
- (void)profileVideoBannerNativeChanged:(UISwitch *)sender;
- (void)saveProfileVideoBannerFromURL:(NSURL *)sourceURL;
@end

@interface PTProfileMusicPickerController : UITableViewController <UIDocumentPickerDelegate>
@end

static UIColor *PTFireAccentColor(void) {
    return [UIColor colorWithRed:.98 green:.30 blue:.08 alpha:1];
}
@implementation PTProfileBackgroundSettingsController
- (void)viewDidLoad {
    [super viewDidLoad];
    PTInstallProfileBackgroundGateHooks();
    PTInstallInboxWallpaperHooks();
    self.title=@"FireTok";
    self.tableView.backgroundColor=UIColor.systemGroupedBackgroundColor;
    self.tableView.separatorColor=UIColor.separatorColor;
    self.tableView.rowHeight=UITableViewAutomaticDimension;
    self.tableView.estimatedRowHeight=64;
    self.tableView.sectionHeaderTopPadding=0;
    self.tableView.tableHeaderView=[self fireTokHeaderViewWithWidth:CGRectGetWidth(self.tableView.bounds)];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(fireTokContentSizeCategoryChanged:) name:UIContentSizeCategoryDidChangeNotification object:nil];
    self.navigationItem.largeTitleDisplayMode=UINavigationItemLargeTitleDisplayModeNever;
    self.navigationItem.leftBarButtonItem=[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(close)];
}
- (UIView *)fireTokHeaderViewWithWidth:(CGFloat)width {
    CGFloat headerWidth=width>0 ? width : 320;
    CGFloat textWidth=MAX(1,headerWidth-44);
    UIView *header=[[UIView alloc] initWithFrame:CGRectMake(0,0,headerWidth,96)];
    UIImageView *icon=[[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"flame.fill"]];
    icon.tintColor=PTFireAccentColor();
    icon.contentMode=UIViewContentModeScaleAspectFit;
    UILabel *title=[UILabel new];
    title.text=@"FireTok";
    title.font=[UIFont preferredFontForTextStyle:UIFontTextStyleTitle2];
    title.textColor=UIColor.labelColor;
    title.adjustsFontForContentSizeCategory=YES;
    UILabel *subtitle=[UILabel new];
    subtitle.text=@"Local TikTok customizations";
    subtitle.font=[UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
    subtitle.textColor=UIColor.secondaryLabelColor;
    subtitle.adjustsFontForContentSizeCategory=YES;
    subtitle.numberOfLines=0;
    NSDictionary *titleAttributes=@{NSFontAttributeName:title.font};
    NSDictionary *subtitleAttributes=@{NSFontAttributeName:subtitle.font};
    CGFloat titleHeight=ceil([title.text sizeWithAttributes:titleAttributes].height);
    CGRect subtitleBounds=[subtitle.text boundingRectWithSize:CGSizeMake(textWidth,CGFLOAT_MAX) options:NSStringDrawingUsesLineFragmentOrigin attributes:subtitleAttributes context:nil];
    CGFloat subtitleHeight=ceil(CGRectGetHeight(subtitleBounds));
    CGFloat headerHeight=MAX(96,12+titleHeight+3+subtitleHeight+12);
    header.frame=CGRectMake(0,0,headerWidth,headerHeight);
    icon.frame=CGRectMake(0,(headerHeight-32)*.5,32,32);
    title.frame=CGRectMake(44,12,textWidth,titleHeight);
    subtitle.frame=CGRectMake(44,CGRectGetMaxY(title.frame)+3,textWidth,subtitleHeight);
    [header addSubview:icon]; [header addSubview:title]; [header addSubview:subtitle];
    header.backgroundColor=UIColor.clearColor;
    return header;
}
- (void)fireTokContentSizeCategoryChanged:(NSNotification *)notification {
    if (!self.isViewLoaded) return;
    self.tableView.tableHeaderView=[self fireTokHeaderViewWithWidth:CGRectGetWidth(self.tableView.bounds)];
}
- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self name:UIContentSizeCategoryDidChangeNotification object:nil];
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    UIView *header=self.tableView.tableHeaderView;
    CGFloat width=CGRectGetWidth(self.tableView.bounds);
    if (header && width>0 && fabs(CGRectGetWidth(header.frame)-width)>.5) {
        self.tableView.tableHeaderView=[self fireTokHeaderViewWithWidth:width];
    }
}
- (void)close {
    UINavigationController *nav=self.navigationController;
    if (nav && nav.viewControllers.firstObject!=self) [nav popViewControllerAnimated:YES];
    else [nav dismissViewControllerAnimated:YES completion:nil];
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 5; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return section==0 ? 11 : (section==1 ? 3 : (section==2 ? 4 : (section==3 ? 4 : 3)));
}
- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return @[@"Appearance", @"Inbox", @"Diagnostics", @"About", @"Comments"][section];
}
- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section==0) return @"Prepare a clip for TikTok to review manually in its Edit profile > Background screen. TikTok has not received it until you select it and tap Save. Optional FireTok fallback is separate.";
    if (section==1) return @"The Inbox image is drawn behind TikTok's own Inbox content and never leaves this device.";
    if (section==2) return @"Captures are saved locally and are never uploaded automatically.";
    if (section==3) return @"FireTok 1.1.0 • TikTok 47.6.0 (476038) • banner sync optional";
    return @"Local image shown only behind an eligible comment panel. TikTok's buttons, text and scrolling remain native.";
}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSString *identifier=[NSString stringWithFormat:@"PTSettings-%ld-%ld",(long)indexPath.section,(long)indexPath.row];
    UITableViewCell *cell=[tableView dequeueReusableCellWithIdentifier:identifier];
    if (!cell) cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:identifier];
    cell.accessoryView=nil; cell.accessoryType=UITableViewCellAccessoryNone;
    cell.selectionStyle=UITableViewCellSelectionStyleDefault;
    cell.textLabel.font=[UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    cell.textLabel.adjustsFontForContentSizeCategory=YES;
    cell.textLabel.numberOfLines=0;
    cell.detailTextLabel.font=[UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
    cell.detailTextLabel.adjustsFontForContentSizeCategory=YES;
    cell.detailTextLabel.numberOfLines=0;
    BOOL destructive=NO;
    if (indexPath.section==0) {
        if (indexPath.row==0) {
            cell.textLabel.text=@"FYP Layout";
            cell.detailTextLabel.text=@"Customize the local FYP layout";
            UISwitch *toggle=[UISwitch new]; toggle.on=PTFYPLayoutEnabled(); toggle.enabled=PTIsTargetTikTokBuild();
            toggle.accessibilityLabel=cell.textLabel.text; toggle.accessibilityHint=cell.detailTextLabel.text;
            [toggle addTarget:self action:@selector(fypLayoutChanged:) forControlEvents:UIControlEventValueChanged]; cell.accessoryView=toggle; cell.selectionStyle=UITableViewCellSelectionStyleNone;
        } else if (indexPath.row==1) {
            cell.textLabel.text=@"Apply FYP Layout"; cell.detailTextLabel.text=@"Apply the local layout to the visible FYP"; cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator;
        } else if (indexPath.row==2) {
            cell.textLabel.text=@"Profile Wallpaper"; cell.detailTextLabel.text=PTProfileWallpaperEnabled() ? @"On · tap to replace" : @"Not set · tap to choose"; cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator;
        } else if (indexPath.row==3) {
            cell.textLabel.text=@"Profile Wallpaper Opacity"; cell.detailTextLabel.text=@"Adjust local wallpaper transparency";
            UISlider *slider=[[UISlider alloc] initWithFrame:CGRectMake(0,0,145,32)]; slider.minimumValue=.12f; slider.maximumValue=.80f; slider.value=PTProfileWallpaperOpacity(); slider.enabled=PTProfileWallpaperEnabled(); slider.accessibilityLabel=cell.textLabel.text; slider.accessibilityHint=cell.detailTextLabel.text; [slider addTarget:self action:@selector(profileWallpaperOpacityChanged:) forControlEvents:UIControlEventValueChanged]; cell.accessoryView=slider; cell.selectionStyle=UITableViewCellSelectionStyleNone;
        } else if (indexPath.row==4) {
            cell.textLabel.text=@"Remove Profile Wallpaper"; cell.detailTextLabel.text=PTProfileWallpaperEnabled() ? @"Delete the locally saved image" : @"No wallpaper is currently selected"; destructive=PTProfileWallpaperEnabled();
        } else if (indexPath.row==5) {
            NSString *musicTitle=PTProfileMusicEnabled() ? (PTProfileMusicInfo()[@"title"] ?: @"TikTok Music") : nil;
            cell.textLabel.text=@"Profile Music"; cell.detailTextLabel.text=musicTitle ? [NSString stringWithFormat:@"%@ · tap to change",musicTitle] : @"Not set · tap to choose"; cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator;
        } else if (indexPath.row==6) {
            NSString *state=PTProfileVideoBannerNativeReady() ? @"Clip prepared in Photos · not uploaded to TikTok yet" : (PTProfileVideoBannerLocalReady() ? @"Local clip ready · optional FireTok fallback" : @"Not set · tap to choose a video");
            cell.textLabel.text=@"Profile Video Banner"; cell.detailTextLabel.text=state; cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator;
        } else if (indexPath.row==7) {
            cell.textLabel.text=@"Prepare Clip for TikTok"; cell.detailTextLabel.text=@"Prepares a 6-second clip in Photos; select it and tap Save in TikTok to upload";
            UISwitch *toggle=[UISwitch new]; toggle.on=PTProfileVideoBannerNativeEnabled(); toggle.accessibilityLabel=cell.textLabel.text; toggle.accessibilityHint=cell.detailTextLabel.text;
            [toggle addTarget:self action:@selector(profileVideoBannerNativeChanged:) forControlEvents:UIControlEventValueChanged]; cell.accessoryView=toggle; cell.selectionStyle=UITableViewCellSelectionStyleNone;
        } else if (indexPath.row==10) {
            cell.textLabel.text=@"Show Video Banner"; cell.detailTextLabel.text=@"Play fallback banners on profiles you view (FireTok users only)";
            UISwitch *toggle=[UISwitch new]; toggle.on=PTProfileVideoBannerLocalEnabled(); toggle.accessibilityLabel=cell.textLabel.text; toggle.accessibilityHint=cell.detailTextLabel.text;
            [toggle addTarget:self action:@selector(profileVideoBannerEnabledChanged:) forControlEvents:UIControlEventValueChanged]; cell.accessoryView=toggle; cell.selectionStyle=UITableViewCellSelectionStyleNone;
        } else if (indexPath.row==8) {
            cell.textLabel.text=@"Remove Video Banner"; cell.detailTextLabel.text=PTProfileVideoBannerLocalReady() ? @"Delete local and server banner" : @"No banner is currently set"; destructive=PTProfileVideoBannerLocalReady();
        } else if (indexPath.row==9) {
            cell.textLabel.text=@"Banner Server & Token"; cell.detailTextLabel.text=PTProfileVideoBannerConfigured() ? @"Tap to change server URL / upload token" : @"Tap to set your banner server URL + token"; cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator;
        } else {
            cell.textLabel.text=@"Appearance behavior"; cell.detailTextLabel.text=@"Use TikTok's current appearance; no global display mode is forced"; cell.selectionStyle=UITableViewCellSelectionStyleNone;
        }
    } else if (indexPath.section==1) {
        if (indexPath.row==0) { cell.textLabel.text=@"Inbox Wallpaper"; cell.detailTextLabel.text=PTInboxWallpaperEnabled() ? @"On · tap to replace" : @"Not set · tap to choose"; cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator; }
        else if (indexPath.row==1) { cell.textLabel.text=@"Wallpaper Opacity"; cell.detailTextLabel.text=@"Adjust local wallpaper transparency"; UISlider *slider=[[UISlider alloc] initWithFrame:CGRectMake(0,0,145,32)]; slider.minimumValue=.12f; slider.maximumValue=.80f; slider.value=PTInboxWallpaperOpacity(); slider.enabled=PTInboxWallpaperEnabled(); slider.accessibilityLabel=cell.textLabel.text; slider.accessibilityHint=cell.detailTextLabel.text; [slider addTarget:self action:@selector(wallpaperOpacityChanged:) forControlEvents:UIControlEventValueChanged]; cell.accessoryView=slider; cell.selectionStyle=UITableViewCellSelectionStyleNone; }
        else { cell.textLabel.text=@"Remove Inbox Wallpaper"; cell.detailTextLabel.text=PTInboxWallpaperEnabled() ? @"Delete the locally saved image" : @"No wallpaper is currently selected"; destructive=PTInboxWallpaperEnabled(); }
    } else if (indexPath.section==2) {
        if (indexPath.row==0) { cell.textLabel.text=@"Local Layout Diagnostics"; cell.detailTextLabel.text=@"Capture and export local hierarchy information"; cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator; }
        else if (indexPath.row==1) { cell.textLabel.text=@"Capture Hierarchy"; cell.detailTextLabel.text=PTLayoutCapturePending ? @"Capture already scheduled" : @"Capture in 10 seconds"; cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator; }
        else if (indexPath.row==2) { cell.textLabel.text=@"Capture Now Button"; cell.detailTextLabel.text=PTCaptureOverlayVisible() ? @"On · tap to hide the button" : @"Capture the current screen in place"; }
        else { cell.textLabel.text=@"Export Diagnostics"; cell.detailTextLabel.text=@"Share saved diagnostics locally"; cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator; }
    } else if (indexPath.section==3) {
        if (indexPath.row==0) { cell.textLabel.text=@"Welcome banner behavior"; cell.detailTextLabel.text=@"Show the local FireTok welcome banner once"; cell.selectionStyle=UITableViewCellSelectionStyleNone; }
        else if (indexPath.row==1) {
            cell.textLabel.text=@"Show profile-background option";
            cell.detailTextLabel.text=@"Local UI option; TikTok controls eligibility";
            UISwitch *toggle=[UISwitch new]; toggle.on=PTGateEnabled() && PTProfileBackgroundHooksInstalled(); toggle.enabled=PTIsTargetTikTokBuild() && PTProfileBackgroundHooksInstalled();
            toggle.accessibilityLabel=cell.textLabel.text; toggle.accessibilityHint=cell.detailTextLabel.text;
            [toggle addTarget:self action:@selector(gateChanged:) forControlEvents:UIControlEventValueChanged]; cell.accessoryView=toggle; cell.selectionStyle=UITableViewCellSelectionStyleNone;
        } else if (indexPath.row==2) { cell.textLabel.text=@"FireTok version/build"; cell.detailTextLabel.text=@"TikTok 47.6.0 (476038) • local-only"; cell.selectionStyle=UITableViewCellSelectionStyleNone; }
        else { cell.textLabel.text=@"Export Local Preferences"; cell.detailTextLabel.text=@"Share a JSON backup of FireTok toggles and opacity values"; cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator; }
    } else {
        if (indexPath.row==0) { cell.textLabel.text=@"Comment Wallpaper"; cell.detailTextLabel.text=PTCommentWallpaperEnabled() ? @"On · tap to replace" : @"Not set · tap to choose"; cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator; }
        else if (indexPath.row==1) { cell.textLabel.text=@"Comment Wallpaper Opacity"; cell.detailTextLabel.text=@"Adjust the local image transparency"; UISlider *slider=[[UISlider alloc] initWithFrame:CGRectMake(0,0,145,32)]; slider.minimumValue=.12f; slider.maximumValue=.80f; slider.value=PTCommentWallpaperOpacity(); slider.enabled=PTCommentWallpaperEnabled(); slider.accessibilityLabel=cell.textLabel.text; slider.accessibilityHint=cell.detailTextLabel.text; [slider addTarget:self action:@selector(commentWallpaperOpacityChanged:) forControlEvents:UIControlEventValueChanged]; cell.accessoryView=slider; cell.selectionStyle=UITableViewCellSelectionStyleNone; }
        else { cell.textLabel.text=@"Remove Comment Wallpaper"; cell.detailTextLabel.text=PTCommentWallpaperEnabled() ? @"Delete the locally saved image" : @"No wallpaper is currently selected"; destructive=PTCommentWallpaperEnabled(); }
    }
    cell.textLabel.textColor=destructive ? UIColor.systemRedColor : UIColor.labelColor;
    cell.detailTextLabel.textColor=UIColor.secondaryLabelColor;
    return cell;
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section==0 && indexPath.row==1) [self applyFYPLayoutNow];
    else if (indexPath.section==0 && indexPath.row==2) [self chooseProfileWallpaper];
    else if (indexPath.section==0 && indexPath.row==4 && PTProfileWallpaperEnabled()) [self removeProfileWallpaper];
    else if (indexPath.section==0 && indexPath.row==5) [self chooseProfileMusic];
    else if (indexPath.section==0 && indexPath.row==6) [self chooseProfileVideoBanner];
    else if (indexPath.section==0 && indexPath.row==8 && PTProfileVideoBannerLocalReady()) [self removeProfileVideoBanner];
    else if (indexPath.section==0 && indexPath.row==9) [self editBannerServerSettings];
    else if (indexPath.section==1 && indexPath.row==0) [self chooseInboxWallpaper];
    else if (indexPath.section==1 && indexPath.row==2 && PTInboxWallpaperEnabled()) [self removeInboxWallpaper];
    else if (indexPath.section==2 && indexPath.row==0) [self viewLayoutDiagnostics];
    else if (indexPath.section==2 && indexPath.row==1) [self captureLayoutDiagnostics];
    else if (indexPath.section==2 && indexPath.row==2) [self toggleCaptureOverlay];
    else if (indexPath.section==2 && indexPath.row==3) [self exportLayoutDiagnostics];
    else if (indexPath.section==3 && indexPath.row==3) [self exportLocalPreferences];
    else if (indexPath.section==4 && indexPath.row==0) [self chooseCommentWallpaper];
    else if (indexPath.section==4 && indexPath.row==2 && PTCommentWallpaperEnabled()) [self removeCommentWallpaper];
}
- (void)exportLocalPreferences {
    NSUserDefaults *defaults=NSUserDefaults.standardUserDefaults;
    NSDictionary *backup=@{
        @"formatVersion": @1,
        @"exportedAt": [[NSISO8601DateFormatter new] stringFromDate:[NSDate date]],
        @"tiktokBuild": @"47.6.0 (476038)",
        @"preferences": @{
            PTFYPLayoutEnabledKey: @(PTFYPLayoutEnabled()),
            PTGatePreferenceKey: @(PTGateEnabled()),
            PTInboxWallpaperOpacityKey: @(PTInboxWallpaperOpacity()),
            PTProfileWallpaperOpacityKey: @(PTProfileWallpaperOpacity()),
            PTCommentWallpaperOpacityKey: @(PTCommentWallpaperOpacity()),
            PTWelcomeShownKey: @([defaults boolForKey:PTWelcomeShownKey])
        },
        @"note": @"Local display preferences only. Media, diagnostics, account details, and credentials are not included."
    };
    NSError *error=nil;
    NSData *data=[NSJSONSerialization dataWithJSONObject:backup options:NSJSONWritingPrettyPrinted error:&error];
    if (!data) {
        UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"Couldn't export preferences" message:error.localizedDescription ?: @"The JSON backup could not be created." preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
        return;
    }
    NSURL *url=[NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:@"FireTok-Preferences.json"]];
    if (![data writeToURL:url options:NSDataWritingAtomic error:&error]) {
        UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"Couldn't save preferences" message:error.localizedDescription ?: @"The JSON backup could not be written." preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
        return;
    }
    UIActivityViewController *share=[[UIActivityViewController alloc] initWithActivityItems:@[url] applicationActivities:nil];
    share.excludedActivityTypes=@[UIActivityTypeAssignToContact,UIActivityTypeAddToReadingList];
    UIPopoverPresentationController *popover=share.popoverPresentationController;
    if (popover) { popover.sourceView=self.view; popover.sourceRect=CGRectMake(CGRectGetMidX(self.view.bounds),CGRectGetMidY(self.view.bounds),1,1); }
    [self presentViewController:share animated:YES completion:nil];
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
- (void)toggleCaptureOverlay {
    if (!PTIsTargetTikTokBuild()) return;
    // No alert: this row is tapped on the way out of these settings, and an alert would have to be dismissed
    // before the page to capture could be opened. The row's detail text reports the button's state.
    PTSetCaptureOverlayVisible(!PTCaptureOverlayVisible());
    [self.tableView reloadData];
}
- (void)viewLayoutDiagnostics { NSError *error=nil; NSString *path=PTLocalLayoutDiagnosticsPath(); NSString *text=path.length ? [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:&error] : nil; UIViewController *viewer=[UIViewController new]; viewer.title=@"Local layout diagnostics"; UITextView *textView=[[UITextView alloc] initWithFrame:CGRectZero]; textView.editable=NO; textView.selectable=YES; textView.font=[UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightRegular]; textView.backgroundColor=UIColor.systemBackgroundColor; textView.textColor=UIColor.labelColor; textView.text=text ?: error.localizedDescription ?: PTLayoutCaptureStatus() ?: @"No capture saved yet."; viewer.view=textView; [self.navigationController pushViewController:viewer animated:YES]; }
- (void)exportLayoutDiagnostics { NSString *path=PTLocalLayoutDiagnosticsPath(); if (!path.length || ![NSFileManager.defaultManager fileExistsAtPath:path]) { UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"No diagnostics file" message:@"Capture a hierarchy first, then try again." preferredStyle:UIAlertControllerStyleAlert]; [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]]; [self presentViewController:alert animated:YES completion:nil]; return; } UIActivityViewController *share=[[UIActivityViewController alloc] initWithActivityItems:@[[NSURL fileURLWithPath:path isDirectory:NO]] applicationActivities:nil]; share.excludedActivityTypes=@[UIActivityTypeAssignToContact,UIActivityTypeAddToReadingList]; UIPopoverPresentationController *popover=share.popoverPresentationController; if (popover) { popover.sourceView=self.view; popover.sourceRect=CGRectMake(CGRectGetMidX(self.view.bounds),CGRectGetMaxY(self.view.bounds)-80,1,1); } [self presentViewController:share animated:YES completion:nil]; }
- (void)chooseInboxWallpaper { if (!PTIsTargetTikTokBuild()) return; PHPickerConfiguration *configuration=[[PHPickerConfiguration alloc] init]; configuration.filter=[PHPickerFilter imagesFilter]; configuration.selectionLimit=1; PHPickerViewController *picker=[[PHPickerViewController alloc] initWithConfiguration:configuration]; picker.delegate=self; objc_setAssociatedObject(picker,&PTWallpaperPickerProfileKey,@NO,OBJC_ASSOCIATION_RETAIN_NONATOMIC); [self presentViewController:picker animated:YES completion:nil]; }
- (void)chooseProfileWallpaper { if (!PTIsTargetTikTokBuild()) return; PHPickerConfiguration *configuration=[[PHPickerConfiguration alloc] init]; configuration.filter=[PHPickerFilter imagesFilter]; configuration.selectionLimit=1; PHPickerViewController *picker=[[PHPickerViewController alloc] initWithConfiguration:configuration]; picker.delegate=self; objc_setAssociatedObject(picker,&PTWallpaperPickerProfileKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC); [self presentViewController:picker animated:YES completion:nil]; }
- (void)chooseCommentWallpaper { if (!PTIsTargetTikTokBuild()) return; PHPickerConfiguration *configuration=[[PHPickerConfiguration alloc] init]; configuration.filter=[PHPickerFilter imagesFilter]; configuration.selectionLimit=1; PHPickerViewController *picker=[[PHPickerViewController alloc] initWithConfiguration:configuration]; picker.delegate=self; objc_setAssociatedObject(picker,&PTWallpaperPickerProfileKey,@2,OBJC_ASSOCIATION_RETAIN_NONATOMIC); [self presentViewController:picker animated:YES completion:nil]; }
- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results { [picker dismissViewControllerAnimated:YES completion:nil]; NSInteger bannerTarget=[objc_getAssociatedObject(picker,&PTWallpaperPickerProfileKey) integerValue]; if (bannerTarget==3) { NSItemProvider *videoProvider=results.firstObject.itemProvider; if (!videoProvider || ![videoProvider hasItemConformingToTypeIdentifier:UTTypeMovie.identifier]) return; __weak typeof(self) weakSelf=self; [videoProvider loadFileRepresentationForTypeIdentifier:UTTypeMovie.identifier completionHandler:^(NSURL *tempURL,NSError *loadError){
        // PHPicker's URL is temporary and is valid only until this completion
        // handler returns. Copy it synchronously before dispatching to UIKit.
        NSURL *stagedURL=nil;
        NSError *stageError=loadError;
        if (!stageError && tempURL) {
            NSString *ext=tempURL.pathExtension.length ? tempURL.pathExtension : @"mp4";
            NSString *name=[NSString stringWithFormat:@"pt-banner-import-%@.%@",[[NSUUID UUID] UUIDString],ext];
            stagedURL=[NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:name]];
            if (![NSFileManager.defaultManager copyItemAtURL:tempURL toURL:stagedURL error:&stageError]) stagedURL=nil;
        }
        dispatch_async(dispatch_get_main_queue(),^{
            if (stageError || !stagedURL) {
                UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"Couldn't read selected video" message:stageError.localizedDescription ?: @"The selected video couldn't be copied from Photos." preferredStyle:UIAlertControllerStyleAlert];
                [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
                [weakSelf presentViewController:alert animated:YES completion:nil];
                return;
            }
            NSError *validationError=nil;
            if (!PTBannerValidateVideoFile(stagedURL,&validationError)) {
                [NSFileManager.defaultManager removeItemAtURL:stagedURL error:nil];
                UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"Video not accepted" message:validationError.localizedDescription ?: @"That clip is too large (max 25 MB / 30 s)." preferredStyle:UIAlertControllerStyleAlert];
                [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
                [weakSelf presentViewController:alert animated:YES completion:nil];
                return;
            }
            [weakSelf saveProfileVideoBannerFromURL:stagedURL];
            [NSFileManager.defaultManager removeItemAtURL:stagedURL error:nil];
        });
    }]; return; } NSItemProvider *provider=results.firstObject.itemProvider; if (!provider || ![provider canLoadObjectOfClass:UIImage.class]) return; __weak typeof(self) weakSelf=self; [provider loadObjectOfClass:UIImage.class completionHandler:^(UIImage *image,NSError *error){ dispatch_async(dispatch_get_main_queue(),^{ if (!image || error) return; NSData *data=UIImageJPEGRepresentation(image,.90); NSInteger target=[objc_getAssociatedObject(picker,&PTWallpaperPickerProfileKey) integerValue]; NSString *path=target==2 ? PTCommentWallpaperPath() : (target==1 ? PTProfileWallpaperPath() : PTInboxWallpaperPath()); NSError *writeError=nil; if (!data || !path.length || ![data writeToFile:path options:NSDataWritingAtomic error:&writeError]) { UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"Couldn't save wallpaper" message:writeError.localizedDescription ?: @"The selected image could not be saved on this device." preferredStyle:UIAlertControllerStyleAlert]; [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]]; [weakSelf presentViewController:alert animated:YES completion:nil]; return; } if (target!=2) PTInvalidateWallpaperRequests(target==1); [weakSelf.tableView reloadData]; if (target==2) PTRefreshCommentWallpaperViews(); else PTRefreshInboxWallpaperViews(); }); }]; }
- (void)removeInboxWallpaper { NSString *path=PTInboxWallpaperPath(); if (path.length) [NSFileManager.defaultManager removeItemAtPath:path error:nil]; [self.tableView reloadData]; PTRefreshInboxWallpaperViews(); }
- (void)removeProfileWallpaper { NSString *path=PTProfileWallpaperPath(); if (path.length) [NSFileManager.defaultManager removeItemAtPath:path error:nil]; [self.tableView reloadData]; PTRefreshInboxWallpaperViews(); }
- (void)wallpaperOpacityChanged:(UISlider *)sender { [NSUserDefaults.standardUserDefaults setDouble:sender.value forKey:PTInboxWallpaperOpacityKey]; PTRefreshInboxWallpaperViews(); }
- (void)profileWallpaperOpacityChanged:(UISlider *)sender { [NSUserDefaults.standardUserDefaults setDouble:sender.value forKey:PTProfileWallpaperOpacityKey]; PTRefreshInboxWallpaperViews(); }
- (void)removeCommentWallpaper { NSString *path=PTCommentWallpaperPath(); if (path.length) [NSFileManager.defaultManager removeItemAtPath:path error:nil]; [self.tableView reloadData]; PTRefreshCommentWallpaperViews(); }
- (void)commentWallpaperOpacityChanged:(UISlider *)sender { [NSUserDefaults.standardUserDefaults setDouble:sender.value forKey:PTCommentWallpaperOpacityKey]; PTRefreshCommentWallpaperViews(); }
- (void)gateChanged:(UISwitch *)sender { if (!PTIsTargetTikTokBuild() || !PTProfileBackgroundHooksInstalled()) { sender.on=NO; PTSetGateEnabled(NO); return; } PTSetGateEnabled(sender.on); }

- (void)chooseProfileMusic {
    PTProfileMusicPickerController *picker=[[PTProfileMusicPickerController alloc] init];
    UINavigationController *nav=[[UINavigationController alloc] initWithRootViewController:picker];
    nav.modalPresentationStyle=UIModalPresentationFormSheet;
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)removeProfileMusic {
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"Remove Profile Music"
                                                                 message:@"Clear your chosen profile music?"
                                                          preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Remove" style:UIAlertActionStyleDestructive handler:^(UIAlertAction * _Nonnull action) {
        [NSUserDefaults.standardUserDefaults removeObjectForKey:PTProfileMusicKey];
        NSString *path=PTProfileMusicPath();
        if (path.length && [NSFileManager.defaultManager fileExistsAtPath:path]) {
            [NSFileManager.defaultManager removeItemAtPath:path error:nil];
        }
        [[NSUserDefaults standardUserDefaults] synchronize];
        [self.tableView reloadData];
        PTApplyProfileMusicToHeader(PTTop());
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)profileVideoBannerNativeChanged:(UISwitch *)sender {
    PTSetProfileVideoBannerNativeEnabled(sender.on);
    // TikTok-native mode needs TikTok's own UI gates forced on.
    if (sender.on) { PTInstallProfileBackgroundGateHooks(); PTSetGateEnabled(YES); }
    [self.tableView reloadData];
}
- (void)profileVideoBannerEnabledChanged:(UISwitch *)sender {
    PTSetProfileVideoBannerLocalEnabled(sender.on);
    [self.tableView reloadData];
    PTRefreshInboxWallpaperViews();
}
- (void)chooseProfileVideoBanner {
    if (!PTIsTargetTikTokBuild()) return;
    UIAlertController *sheet=[UIAlertController alertControllerWithTitle:@"Profile Video Banner"
        message:@"Pick a clip (MP4/MOV, max 25 MB / 30 s). FireTok prepares a 6-second clip in Photos. It is NOT uploaded to TikTok yet: you must choose it in TikTok's own Edit profile > Background screen and tap Save. The optional FireTok fallback uses your configured server instead."
        preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf=self;
    [sheet addAction:[UIAlertAction actionWithTitle:@"Add Video Banner (TikTok Background)" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action){
        if (!PTIsTargetTikTokBuild()) return;
        // This Photos picker avoids TikTok's post composer. TikTok upload still
        // happens only after the user selects the prepared clip in Background
        // and confirms Save in TikTok.
        PHPickerConfiguration *configuration=[[PHPickerConfiguration alloc] init];
        configuration.filter=[PHPickerFilter videosFilter];
        configuration.selectionLimit=1;
        PHPickerViewController *picker=[[PHPickerViewController alloc] initWithConfiguration:configuration];
        picker.delegate=weakSelf;
        objc_setAssociatedObject(picker,&PTWallpaperPickerProfileKey,@3,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [weakSelf presentViewController:picker animated:YES completion:nil];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Paste Video URL" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action){
        UIAlertController *prompt=[UIAlertController alertControllerWithTitle:@"Video URL" message:@"Direct MP4/MOV link (downloaded on this device, then uploaded to your banner server)." preferredStyle:UIAlertControllerStyleAlert];
        [prompt addTextFieldWithConfigurationHandler:^(UITextField *field){ field.placeholder=@"https://…/clip.mp4"; field.keyboardType=UIKeyboardTypeURL; field.autocapitalizationType=UITextAutocapitalizationTypeNone; field.autocorrectionType=UITextAutocorrectionTypeNo; }];
        [prompt addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
        [prompt addAction:[UIAlertAction actionWithTitle:@"Download" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *downloadAction){
            NSString *raw=[prompt.textFields.firstObject.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
            NSURL *remote=[NSURL URLWithString:raw];
            if (!remote || !(remote.scheme.length)) {
                UIAlertController *bad=[UIAlertController alertControllerWithTitle:@"Invalid URL" message:@"Paste a full https:// link ending in .mp4 or .mov." preferredStyle:UIAlertControllerStyleAlert];
                [bad addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
                [weakSelf presentViewController:bad animated:YES completion:nil];
                return;
            }
            NSURLSessionTask *task=[[NSURLSession sharedSession] downloadTaskWithURL:remote completionHandler:^(NSURL *location,NSURLResponse *response,NSError *error){
                dispatch_async(dispatch_get_main_queue(),^{
                    if (error || !location) {
                        UIAlertController *fail=[UIAlertController alertControllerWithTitle:@"Couldn't download video" message:error.localizedDescription ?: @"The download failed." preferredStyle:UIAlertControllerStyleAlert];
                        [fail addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
                        [weakSelf presentViewController:fail animated:YES completion:nil];
                        return;
                    }
                    NSError *validationError=nil;
                    if (!PTBannerValidateVideoFile(location,&validationError)) {
                        UIAlertController *fail=[UIAlertController alertControllerWithTitle:@"Video not accepted" message:validationError.localizedDescription ?: @"That clip is too large." preferredStyle:UIAlertControllerStyleAlert];
                        [fail addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
                        [weakSelf presentViewController:fail animated:YES completion:nil];
                        return;
                    }
                    [weakSelf saveProfileVideoBannerFromURL:location];
                });
            }];
            [task resume];
        }]];
        [weakSelf presentViewController:prompt animated:YES completion:nil];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:sheet animated:YES completion:nil];
}
- (void)saveProfileVideoBannerFromURL:(NSURL *)sourceURL {
    NSString *ext=sourceURL.pathExtension.lowercaseString;
    NSString *filename=[ext isEqualToString:@"mov"] ? @"pt_profile_banner.mov" : PTProfileVideoBannerFilename;
    NSURL *directory=[NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject;
    NSURL *dest=directory ? [directory URLByAppendingPathComponent:filename] : nil;
    NSError *copyError=nil;
    if (!dest || !([NSFileManager.defaultManager removeItemAtURL:dest error:nil] || ![NSFileManager.defaultManager fileExistsAtPath:dest.path]) || ![NSFileManager.defaultManager copyItemAtURL:sourceURL toURL:dest error:&copyError]) {
        UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"Couldn't save banner" message:copyError.localizedDescription ?: @"The video could not be saved on this device." preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
        return;
    }
    __weak typeof(self) weakSelf=self;
    // Prepare both paths from the same pick: TikTok-native <=6s clip (preferred)
    // and the FireTok fallback banner.
    PTBannerExportNativeClip(dest,^(__unused NSURL *nativeURL,NSError *nativeError){
        PTBannerGeneratePoster(dest,PTProfileVideoBannerPosterPath(),^(__unused BOOL posterOK){
            BOOL nativeRequested=PTProfileVideoBannerNativeEnabled();
            if (nativeRequested) {
                PTInstallProfileBackgroundGateHooks();
                PTSetGateEnabled(YES);
            }
            NSString *username=PTBannerNormalizeUsername([NSUserDefaults.standardUserDefaults stringForKey:PTProfileVideoBannerUsernameKey]);
            username=username.length ? username : PTProfileVideoBannerUsernameForHeader(PTProfileHeaderHostView(PTTop()));
            if (username.length) [NSUserDefaults.standardUserDefaults setObject:username forKey:PTProfileVideoBannerUsernameKey];
            void (^fallback)(void)=^{
                if (!username.length) {
                    UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"Saved locally" message:@"Saved on this device. Open your profile once so FireTok can read your @username, then tap the banner again to upload the fallback for other FireTok users." preferredStyle:UIAlertControllerStyleAlert];
                    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
                    [weakSelf presentViewController:alert animated:YES completion:nil];
                    [weakSelf.tableView reloadData];
                    PTRefreshInboxWallpaperViews();
                    return;
                }
                PTBannerUploadLocalVideo(username,^(BOOL ok,NSError *error){
                    UIAlertController *alert=[UIAlertController alertControllerWithTitle:ok ? @"Fallback banner set" : @"Saved locally, fallback upload failed"
                        message:ok ? @"TikTok-native path was unavailable/unconfirmed, so FireTok users will see it looping in your header. No TikTok post was created." : (error.localizedDescription ?: @"Saved on this device only. Check Banner Server & Token.")
                        preferredStyle:UIAlertControllerStyleAlert];
                    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
                    [weakSelf presentViewController:alert animated:YES completion:nil];
                    if (ok) PTBannerUploadPoster(username);
                    [weakSelf.tableView reloadData];
                    PTRefreshInboxWallpaperViews();
                });
            };
            if (!nativeRequested) { fallback(); return; }
            if (nativeError || !nativeURL) {
                UIAlertController *failed=[UIAlertController alertControllerWithTitle:@"Couldn't prepare TikTok clip"
                    message:nativeError.localizedDescription ?: @"The clip was saved locally, but could not be prepared in Photos. No upload was made to TikTok or the FireTok server."
                    preferredStyle:UIAlertControllerStyleAlert];
                [failed addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
                [weakSelf presentViewController:failed animated:YES completion:nil];
                return;
            }
            // TikTok's own UI must complete the upload; this tweak has no verified
            // TikTok upload API/editor route. Never claim staging means upload.
            UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"Clip ready — TikTok has not received it"
                message:@"FireTok saved the trimmed clip to Photos. To send it to TikTok, open your TikTok profile, tap Edit profile > Background, choose the clip, and tap Save. TikTok's app must confirm that save. FireTok's separate fallback can still be uploaded to the server you configured."
                preferredStyle:UIAlertControllerStyleAlert];
            [alert addAction:[UIAlertAction actionWithTitle:@"Done" style:UIAlertActionStyleDefault handler:nil]];
            [alert addAction:[UIAlertAction actionWithTitle:@"Set FireTok fallback" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action){ fallback(); }]];
            [weakSelf presentViewController:alert animated:YES completion:nil];
            [weakSelf.tableView reloadData];
            PTRefreshInboxWallpaperViews();
        });
    });
}
- (void)removeProfileVideoBanner {
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"Remove Video Banner"
        message:@"Delete your local clips and fallback server banner? A TikTok-native banner must also be removed in TikTok's Edit profile > Background." 
        preferredStyle:UIAlertControllerStyleAlert];
    __weak typeof(self) weakSelf=self;
    [alert addAction:[UIAlertAction actionWithTitle:@"Remove" style:UIAlertActionStyleDestructive handler:^(__unused UIAlertAction *action){
        NSString *username=[NSUserDefaults.standardUserDefaults stringForKey:PTProfileVideoBannerUsernameKey];
        for (NSString *name in @[PTProfileVideoBannerFilename,@"pt_profile_banner.mov",PTProfileVideoBannerPosterFilename,PTProfileVideoBannerNativeClipFilename]) {
            NSString *path=PTBannerDocumentsPath(name);
            if (path.length) [NSFileManager.defaultManager removeItemAtPath:path error:nil];
        }
        PTBannerDeleteRemote(username,^(__unused BOOL ok){
            [weakSelf.tableView reloadData];
            PTRefreshInboxWallpaperViews();
        });
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)editBannerServerSettings {
    if (!PTIsTargetTikTokBuild()) return;
    UIAlertController *prompt=[UIAlertController alertControllerWithTitle:@"Banner Server & Token"
        message:@"Server base URL from server/server.py (e.g. https://your-host.example.com) and your upload token for this username. Token stays on this device."
        preferredStyle:UIAlertControllerStyleAlert];
    __weak typeof(self) weakSelf=self;
    [prompt addTextFieldWithConfigurationHandler:^(UITextField *field){
        field.placeholder=@"https://your-banner-host"; field.text=[NSUserDefaults.standardUserDefaults stringForKey:PTProfileVideoBannerBaseURLKey];
        field.keyboardType=UIKeyboardTypeURL; field.autocapitalizationType=UITextAutocapitalizationTypeNone; field.autocorrectionType=UITextAutocorrectionTypeNo;
    }];
    [prompt addTextFieldWithConfigurationHandler:^(UITextField *field){
        field.placeholder=@"Upload token (your BANNER_TOKENS secret)"; field.text=[NSUserDefaults.standardUserDefaults stringForKey:PTProfileVideoBannerTokenKey];
        field.autocapitalizationType=UITextAutocapitalizationTypeNone; field.autocorrectionType=UITextAutocorrectionTypeNo; field.secureTextEntry=YES;
    }];
    [prompt addTextFieldWithConfigurationHandler:^(UITextField *field){
        field.placeholder=@"Your @username"; field.text=[NSUserDefaults.standardUserDefaults stringForKey:PTProfileVideoBannerUsernameKey];
        field.autocapitalizationType=UITextAutocapitalizationTypeNone; field.autocorrectionType=UITextAutocorrectionTypeNo;
    }];
    [prompt addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [prompt addAction:[UIAlertAction actionWithTitle:@"Save" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *saveAction){
        NSString *urlText=[prompt.textFields[0].text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        NSString *tokenText=[prompt.textFields[1].text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        NSString *nameText=PTBannerNormalizeUsername(prompt.textFields[2].text);
        [NSUserDefaults.standardUserDefaults setObject:urlText forKey:PTProfileVideoBannerBaseURLKey];
        [NSUserDefaults.standardUserDefaults setObject:tokenText forKey:PTProfileVideoBannerTokenKey];
        if (nameText.length) [NSUserDefaults.standardUserDefaults setObject:nameText forKey:PTProfileVideoBannerUsernameKey];
        [[NSUserDefaults standardUserDefaults] synchronize];
        [weakSelf.tableView reloadData];
        PTRefreshInboxWallpaperViews();
    }]];
    [self presentViewController:prompt animated:YES completion:nil];
}
@end

@implementation PTProfileMusicPickerController

- (instancetype)init {
    self=[super initWithStyle:UITableViewStyleGrouped];
    if (self) {
        self.title=@"Profile Music";
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.tableView.backgroundColor=[UIColor systemGroupedBackgroundColor];
    UIBarButtonItem *done=[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(doneTapped:)];
    self.navigationItem.leftBarButtonItem=done;
    self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(addTapped:)];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 2;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section==0) return @"TikTok Music Library";
    return @"Local Sound";
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section==0) return 2;
    return 1;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell=[tableView dequeueReusableCellWithIdentifier:@"Cell"];
    if (!cell) cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:@"Cell"];
    cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator;
    if (indexPath.section==0) {
        if (indexPath.row==0) {
            cell.textLabel.text=@"Choose from music library";
            cell.detailTextLabel.text=@"Browse TikTok sounds";
        } else {
            cell.textLabel.text=@"Enter sound ID";
            cell.detailTextLabel.text=@"Manual TikTok sound ID";
        }
    } else {
        cell.textLabel.text=@"Upload sound file";
        cell.detailTextLabel.text=@"Pick audio from Files";
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section==0 && indexPath.row==0) {
        [self chooseFromLibrary];
    } else if (indexPath.section==0 && indexPath.row==1) {
        [self enterSoundId];
    } else if (indexPath.section==1 && indexPath.row==0) {
        [self uploadSoundFile];
    }
}

- (void)doneTapped:(UIBarButtonItem *)sender {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)addTapped:(UIBarButtonItem *)sender {
    [self uploadSoundFile];
}

- (void)chooseFromLibrary {
    Class pickerClass=NSClassFromString(@"TTKSoundPickerViewController");
    if (!pickerClass) pickerClass=NSClassFromString(@"TTKMusicPickerViewController");
    if (!pickerClass) pickerClass=NSClassFromString(@"AWESoundPickerViewController");
    if (pickerClass) {
        UIViewController *picker=[[pickerClass alloc] init];
        UINavigationController *nav=[[UINavigationController alloc] initWithRootViewController:picker];
        [self presentViewController:nav animated:YES completion:nil];
        return;
    }
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"TikTok Sound ID"
                                                                 message:@"Enter the sound/music ID from TikTok"
                                                          preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField * _Nonnull textField) {
        textField.placeholder=@"e.g. 7123456789012345678";
        textField.keyboardType=UIKeyboardTypeNumberPad;
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        UITextField *tf=alert.textFields.firstObject;
        if (tf.text && tf.text.length>0) {
            [self saveMusic:@{@"source":@"library", @"soundId":tf.text, @"title":@"TikTok Music", @"artist":@"Unknown"}];
        }
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)enterSoundId {
    [self chooseFromLibrary];
}

- (void)uploadSoundFile {
    UIDocumentPickerViewController *picker=[[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[UTTypeAudio] asCopy:YES];
    picker.delegate=self;
    picker.allowsMultipleSelection=NO;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)saveMusic:(NSDictionary *)info {
    NSMutableDictionary *mutableInfo=[info mutableCopy];
    if ([info[@"source"] isEqualToString:@"local"] && info[@"localPath"]) {
        NSString *src=info[@"localPath"];
        NSString *dst=PTProfileMusicPath();
        if (src.length && dst.length) {
            NSError *error=nil;
            if ([NSFileManager.defaultManager fileExistsAtPath:dst]) [NSFileManager.defaultManager removeItemAtPath:dst error:nil];
            [NSFileManager.defaultManager copyItemAtPath:src toPath:dst error:&error];
        }
    }
    [[NSUserDefaults standardUserDefaults] setObject:mutableInfo forKey:PTProfileMusicKey];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [self dismissViewControllerAnimated:YES completion:nil];
    PTApplyProfileMusicToHeader(PTTop());
}

#pragma mark - UIDocumentPickerDelegate

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    if (urls.count==0) return;
    NSURL *url=urls.firstObject;
    NSError *error=nil;
    NSData *data=[NSData dataWithContentsOfURL:url options:NSDataReadingMappedIfSafe error:&error];
    if (!data) {
        NSLog(@"TikTokTweak: failed to read audio file: %@", error.localizedDescription);
        return;
    }
    NSString *dst=PTProfileMusicPath();
    if (![data writeToFile:dst options:NSDataWritingAtomic error:&error]) {
        NSLog(@"TikTokTweak: failed to save audio: %@", error.localizedDescription);
        return;
    }
    NSString *displayName=url.lastPathComponent ? url.lastPathComponent : @"Local Sound";
    [self saveMusic:@{@"source":@"local", @"localPath":dst, @"title":displayName, @"artist":@"Unknown", @"soundId":@""}];
}

- (void)documentPickerWasCancelled:(UIDocumentPickerViewController *)controller {
    // user cancelled
}

@end

@implementation PTManager
+ (instancetype)shared { static PTManager *manager; static dispatch_once_t once; dispatch_once(&once,^{ manager=[PTManager new]; }); return manager; }
- (void)openSettings {
    if (!PTIsTargetTikTokBuild()) return;
    PTInstallProfileBackgroundGateHooks();
    PTInstallInboxWallpaperHooks();
    UIViewController *top=PTTop();
    if (![top isKindOfClass:NSClassFromString(@"TTKProfileHomeViewController")] || !top.isViewLoaded || !top.view.window || top.presentedViewController) return;
    PTProfileBackgroundSettingsController *controller=[[PTProfileBackgroundSettingsController alloc] initWithStyle:UITableViewStyleInsetGrouped];
    controller.navigationItem.largeTitleDisplayMode=UINavigationItemLargeTitleDisplayModeNever;
    UINavigationController *navigation=[[UINavigationController alloc] initWithRootViewController:controller];
    navigation.modalPresentationStyle=UIModalPresentationPageSheet;
    [top presentViewController:navigation animated:YES completion:nil];
}
- (void)profileMusicButtonTapped:(UIButton *)button {
    PTProfileMusicButtonTapped(button);
}
- (void)openProfileMusicPicker {
    PTProfileMusicPickerController *picker=[[PTProfileMusicPickerController alloc] init];
    UINavigationController *nav=[[UINavigationController alloc] initWithRootViewController:picker];
    nav.modalPresentationStyle=UIModalPresentationFormSheet;
    UIViewController *top=PTTop();
    if (top) [top presentViewController:nav animated:YES completion:nil];
}
@end

static void PTInstallProfileQuickControls(void) {
    if (!PTIsTargetTikTokBuild()) return;
    UIViewController *top=PTTop();
    if (![top isKindOfClass:NSClassFromString(@"TTKProfileHomeViewController")] || !top.isViewLoaded || !top.view.window) return;
    UIView *header=PTProfileHeaderHostView(top);
    if (!header || CGRectGetWidth(header.bounds)<180 || CGRectGetHeight(header.bounds)<80) return;
    UIButton *button=objc_getAssociatedObject(header,&PTProfileQuickControlsKey);
    if (!button) {
        button=[UIButton buttonWithType:UIButtonTypeSystem];
        button.accessibilityIdentifier=@"TikTokTweakProfileQuickControlsButton";
        button.accessibilityLabel=@"FireTok settings";
        button.accessibilityHint=@"Open the full local FireTok settings menu";
        button.layer.cornerCurve=kCACornerCurveContinuous;
        button.layer.cornerRadius=20;
        button.layer.borderWidth=1;
        button.layer.borderColor=[UIColor colorWithRed:1 green:.42 blue:.12 alpha:.85].CGColor;
        button.backgroundColor=[UIColor colorWithWhite:.04 alpha:.92];
        UIImage *image=[UIImage systemImageNamed:@"circle.hexagongrid.fill"] ?: [UIImage systemImageNamed:@"flame.circle.fill"];
        [button setImage:image forState:UIControlStateNormal];
        [button setTintColor:PTFireAccentColor()];
        button.imageView.contentMode=UIViewContentModeScaleAspectFit;
        button.accessibilityTraits=UIAccessibilityTraitButton;
        [button addTarget:PTManager.shared action:@selector(openSettings) forControlEvents:UIControlEventTouchUpInside];
        objc_setAssociatedObject(header,&PTProfileQuickControlsKey,button,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [header addSubview:button];
    }
    CGFloat inset=12;
    button.frame=CGRectMake(CGRectGetWidth(header.bounds)-52-inset,MAX(inset,CGRectGetHeight(header.bounds)-52-inset),40,40);
    [header bringSubviewToFront:button];
}

static UIWindow *PTWindow(void) {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (scene.activationState!=UISceneActivationStateForegroundActive || ![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows) if (window.isKeyWindow) return window;
    }
    return nil;
}
static UIView *PTInboxWallpaperHostView(UIViewController *controller) {
    if (!controller || !controller.isViewLoaded) return nil;
    return controller.view;
}
static UIView *PTProfileWallpaperHostView(UIViewController *controller) {
    if (!controller || !controller.isViewLoaded) return nil;
    return controller.view;
}
static UIView *PTProfileHeaderHostView(UIViewController *controller) {
    if (!controller || !controller.isViewLoaded) return nil;
    SEL selector=sel_registerName("headerTopContainerView");
    Class headerClass=objc_getClass("TTKProfileHeaderTopContainerView");
    if ([controller respondsToSelector:selector]) {
        UIView *header=((UIView *(*)(id,SEL))objc_msgSend)(controller,selector);
        if (header && [header isKindOfClass:UIView.class]) return header;
    }
    if (!headerClass) return nil;
    NSMutableArray<UIView *> *pending=[NSMutableArray arrayWithObject:controller.view];
    while (pending.count) {
        UIView *view=pending.lastObject;
        [pending removeLastObject];
        if ([view isKindOfClass:headerClass]) return view;
        [pending addObjectsFromArray:view.subviews];
    }
    return nil;
}
static BOOL PTProfileHeaderLayoutEnabled(void) {
    NSNumber *value=[NSUserDefaults.standardUserDefaults objectForKey:PTProfileHeaderLayoutKey];
    return value ? value.boolValue : YES;
}
static UIView *PTFindProfileViewOfClass(UIView *view, NSString *className) {
    if (!view || view.hidden || view.alpha<.05) return nil;
    if ([NSStringFromClass(view.class) isEqualToString:className]) return view;
    for (UIView *subview in view.subviews) {
        UIView *found=PTFindProfileViewOfClass(subview,className);
        if (found) return found;
    }
    return nil;
}
static BOOL PTProfileViewContainsClass(UIView *view, NSString *className) {
    return PTFindProfileViewOfClass(view,className)!=nil;
}
static UIView *PTFindProfileHeaderView(UIView *topContainer) {
    return PTFindProfileViewOfClass(topContainer,@"TTKProfileHeaderView");
}
static UIView *PTFindProfileAvatarSection(UIView *header) {
    UIView *avatarContainer=PTFindProfileViewOfClass(header,@"TTKProfileAvatarContainerView");
    if (!avatarContainer) return nil;
    if (!PTFindProfileViewOfClass(avatarContainer,@"TTKProfileAvatarSectionView")) return nil;
    return avatarContainer;
}
static UIView *PTFindProfileIdentityRow(UIView *header, UIView *avatarSection) {
    UIView *username=PTFindProfileViewOfClass(header,@"TTKProfileQRCodeUserNameLabel");
    if (!username || !avatarSection) return nil;
    UIView *row=nil;
    for (UIView *ancestor=username.superview; ancestor && ancestor!=header; ancestor=ancestor.superview) {
        if (PTProfileViewContainsClass(ancestor,NSStringFromClass(avatarSection.class))) {
            row=ancestor;
            break;
        }
    }
    if (!row) return nil;
    for (UIView *candidate in row.subviews) {
        if (candidate!=avatarSection && PTProfileViewContainsClass(candidate,@"TTKProfileQRCodeUserNameLabel")) {
            CGRect frame=[candidate convertRect:candidate.bounds toView:row];
            if (CGRectGetWidth(frame)>=120 && CGRectGetHeight(frame)>=40 && CGRectGetHeight(frame)<=CGRectGetHeight(row.bounds)) return candidate;
        }
    }
    return nil;
}
static BOOL PTIsProfileHeaderController(UIViewController *controller) {
    NSString *className=NSStringFromClass(controller.class);
    return [className isEqualToString:@"TTKProfileHomeViewController"] ||
        [className hasPrefix:@"TTKProfileHomeViewController_"] ||
        [className hasPrefix:@"AWEUserProfileSlidingViewController_"] ||
        [className hasPrefix:@"AWEPrivatePostWorkViewController_"];
}
static void PTApplyProfileHeaderLayout(UIViewController *controller) {
    if (!PTIsTargetTikTokBuild() || !PTProfileHeaderLayoutEnabled() || !PTIsProfileHeaderController(controller) || !controller.isViewLoaded || !controller.view.window) return;
    UIView *topContainer=PTProfileHeaderHostView(controller);
    if (!topContainer || ![NSStringFromClass(topContainer.class) isEqualToString:@"TTKProfileHeaderTopContainerView"]) return;
    UIView *header=PTFindProfileHeaderView(topContainer);
    UIView *avatar=PTFindProfileAvatarSection(header);
    UIView *identity=PTFindProfileIdentityRow(header,avatar);
    UIView *parent=avatar.superview;
    if (!header || !avatar || !identity || !parent || identity.superview!=parent || avatar==identity) return;
    CGRect avatarFrame=avatar.frame;
    CGRect identityFrame=identity.frame;
    if (CGRectGetWidth(parent.bounds)<CGRectGetWidth(avatarFrame)+48 || CGRectGetHeight(avatarFrame)<40 || CGRectGetHeight(identityFrame)<40) return;
    NSValue *savedAvatar=objc_getAssociatedObject(avatar,&PTProfileHeaderAvatarBaseKey);
    NSValue *savedIdentity=objc_getAssociatedObject(identity,&PTProfileHeaderIdentityBaseKey);
    if (!savedAvatar) {
        savedAvatar=[NSValue valueWithCGRect:avatarFrame];
        objc_setAssociatedObject(avatar,&PTProfileHeaderAvatarBaseKey,savedAvatar,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(avatar,&PTProfileHeaderAvatarTransformKey,[NSValue valueWithCGAffineTransform:avatar.transform],OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (!savedIdentity) {
        savedIdentity=[NSValue valueWithCGRect:identityFrame];
        objc_setAssociatedObject(identity,&PTProfileHeaderIdentityBaseKey,savedIdentity,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(identity,&PTProfileHeaderIdentityTransformKey,[NSValue valueWithCGAffineTransform:identity.transform],OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    avatarFrame=savedAvatar.CGRectValue;
    identityFrame=savedIdentity.CGRectValue;
    CGFloat gap=16;
    CGFloat left=16;
    CGFloat targetAvatarX=left;
    CGFloat targetIdentityX=targetAvatarX+CGRectGetWidth(avatarFrame)+gap;
    CGFloat rightInset=16;
    CGFloat maxIdentityWidth=CGRectGetWidth(parent.bounds)-targetIdentityX-rightInset;
    if (maxIdentityWidth<80) return;
    if (CGRectGetWidth(identityFrame)>maxIdentityWidth) return;
    CGFloat avatarDeltaX=targetAvatarX-CGRectGetMinX(avatarFrame);
    CGFloat identityDeltaX=targetIdentityX-CGRectGetMinX(identityFrame);
    CGAffineTransform avatarBase=[objc_getAssociatedObject(avatar,&PTProfileHeaderAvatarTransformKey) CGAffineTransformValue];
    CGAffineTransform identityBase=[objc_getAssociatedObject(identity,&PTProfileHeaderIdentityTransformKey) CGAffineTransformValue];
    avatar.transform=CGAffineTransformTranslate(avatarBase,avatarDeltaX,0);
    identity.transform=CGAffineTransformTranslate(identityBase,identityDeltaX,0);
}
#import "PTProfileVideoBanner.h"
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
static char PTFYPBaseCenterInRootKey;
static char PTFYPBaseParentIdentityKey;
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
static CGPoint PTFYPBaseCenterInRoot(UIView *view, UIView *root, char *centerKey, char *parentKey, char *transformKey) {
    UIView *parent=view.superview;
    uintptr_t parentIdentity=(uintptr_t)(__bridge void *)parent;
    NSNumber *storedParent=objc_getAssociatedObject(view,parentKey);
    if (!objc_getAssociatedObject(view,centerKey) || storedParent.unsignedLongLongValue!=(unsigned long long)parentIdentity) {
        CGPoint center=parent ? [parent convertPoint:view.center toView:root] : view.center;
        objc_setAssociatedObject(view,centerKey,[NSValue valueWithCGPoint:center],OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(view,parentKey,@((unsigned long long)parentIdentity),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(view,transformKey,[NSValue valueWithCGAffineTransform:view.transform],OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return [objc_getAssociatedObject(view,centerKey) CGPointValue];
}
static void PTSetFYPGroupCenterInRoot(UIView *view, UIView *root, CGPoint center, char *transformKey) {
    if (!view.superview) return;
    NSValue *base=objc_getAssociatedObject(view,transformKey);
    view.transform=base ? base.CGAffineTransformValue : CGAffineTransformIdentity;
    view.center=[view.superview convertPoint:center fromView:root];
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
        [identifier containsString:@"subtitle"] || [identifier containsString:@"subtitle_box"] ||
        [identifier containsString:@"caption"] ||
        [accessibilityLabel containsString:@"subtitle"] || [accessibilityLabel containsString:@"closed caption"];
    BOOL isDescription=[className rangeOfString:@"Description" options:NSCaseInsensitiveSearch].location!=NSNotFound ||
        [identifier containsString:@"description"] || [accessibilityLabel containsString:@"description"];
    if (isSubtitle && !isDescription) {
        view.hidden=YES;
        view.alpha=0;
        view.userInteractionEnabled=NO;
        view.isAccessibilityElement=NO;
        view.accessibilityElementsHidden=YES;
    }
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
        if (PTIsFYPInteractionStack(candidate)) {
            if (PTViewHasExactClass(candidate,@"TTKRightInteractionAreaBackgroundView")) actions=candidate;
            if (PTViewHasExactClass(candidate,@"AWEPlayInteractionAuthorView") && PTViewHasExactClass(candidate,@"AWEPlayInteractionDescriptionLabel")) creatorAndCaption=candidate;
        }
        [pending addObjectsFromArray:candidate.subviews];
    }
    if (!actions || !creatorAndCaption || actions==creatorAndCaption || !actions.superview || !creatorAndCaption.superview) return NO;
    UIView *searchLabel=PTFindFYPSearchLabel(interactionRoot);
    UIView *search=searchLabel ? PTFindFYPSearchContainer(searchLabel,interactionRoot) : nil;
    CGPoint actionBaseCenter=PTFYPBaseCenterInRoot(actions,interactionRoot,&PTFYPBaseCenterInRootKey,&PTFYPBaseParentIdentityKey,&PTFYPBaseTransformKey);
    (void)PTFYPBaseCenterInRoot(creatorAndCaption,interactionRoot,&PTFYPBaseCenterInRootKey,&PTFYPBaseParentIdentityKey,&PTFYPBaseTransformKey);
    NSValue *actionTransformValue=objc_getAssociatedObject(actions,&PTFYPBaseTransformKey);
    NSValue *captionTransformValue=objc_getAssociatedObject(creatorAndCaption,&PTFYPBaseTransformKey);
    CGAffineTransform actionTransform=actionTransformValue ? actionTransformValue.CGAffineTransformValue : CGAffineTransformIdentity;
    CGAffineTransform captionTransform=captionTransformValue ? captionTransformValue.CGAffineTransformValue : CGAffineTransformIdentity;
    CGRect rootBounds=interactionRoot.bounds;
    CGSize actionSize=actions.bounds.size;
    CGSize captionSize=creatorAndCaption.bounds.size;
    CGFloat actionWidth=CGRectGetWidth(CGRectApplyAffineTransform((CGRect){CGPointZero,actionSize},actionTransform));
    CGFloat actionHeight=CGRectGetHeight(CGRectApplyAffineTransform((CGRect){CGPointZero,actionSize},actionTransform));
    CGFloat captionWidth=CGRectGetWidth(CGRectApplyAffineTransform((CGRect){CGPointZero,captionSize},captionTransform));
    CGFloat captionHeight=CGRectGetHeight(CGRectApplyAffineTransform((CGRect){CGPointZero,captionSize},captionTransform));
    CGFloat leftCenterX=CGRectGetMinX(rootBounds)+12+actionWidth*.5;
    CGFloat maxActionCenterY=CGRectGetMaxY(rootBounds)-actionHeight*.5-12;
    CGFloat actionCenterY=MIN(MAX(actionBaseCenter.y,CGRectGetMinY(rootBounds)+150),maxActionCenterY);
    CGFloat rightCenterX=CGRectGetMaxX(rootBounds)-captionWidth*.5-12;
    CGFloat captionCenterY=CGRectGetMaxY(rootBounds)-captionHeight*.5-12;
    PTSetFYPGroupCenterInRoot(actions,interactionRoot,CGPointMake(leftCenterX,actionCenterY),&PTFYPBaseTransformKey);
    PTSetFYPGroupCenterInRoot(creatorAndCaption,interactionRoot,CGPointMake(rightCenterX,captionCenterY),&PTFYPBaseTransformKey);
    search.hidden=YES;
    PTHideFYPSubtitleViews(interactionRoot);
    if (interactionRoot.superview) PTHideFYPSubtitleViews(interactionRoot.superview);
    objc_setAssociatedObject(interactionRoot,&PTFYPLayoutRootKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return YES;
}
static void PTApplyFYPLayout(UIViewController *controller) {
    if (!PTIsTargetTikTokBuild() || !controller || !controller.isViewLoaded || !controller.view.window) return;
    // TikTok can host more than one verified feed root on profile/private-post pages.
    // Walk only exact TTKFeedInteractionRootView instances; do not reposition arbitrary profile views.
    PTHideFYPSubtitleViews(controller.view);
    Class rootClass=objc_getClass("TTKFeedInteractionRootView");
    if (!rootClass) return;
    NSMutableArray<UIView *> *roots=[NSMutableArray array];
    NSMutableArray<UIView *> *pending=[NSMutableArray arrayWithObject:controller.view];
    while (pending.count) {
        UIView *candidate=pending.lastObject;
        [pending removeLastObject];
        if ([candidate isKindOfClass:rootClass]) [roots addObject:candidate];
        [pending addObjectsFromArray:candidate.subviews];
    }
    for (UIView *root in roots) {
        PTHideFYPSubtitleViews(root);
        PTApplyFYPLayoutToInteractionRoot(root);
    }
}
static NSUInteger PTApplyFYPLayoutToVisibleRoots(void) {
    if (!PTIsTargetTikTokBuild() || !PTFYPLayoutEnabled()) return 0;
    NSUInteger applied=0;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class] || scene.activationState!=UISceneActivationStateForegroundActive) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows) {
            if (window.windowLevel!=UIWindowLevelNormal || window.hidden || window.alpha<=.01 || !window.rootViewController) continue;
            Class rootClass=objc_getClass("TTKFeedInteractionRootView");
            if (!rootClass) continue;
            NSMutableArray<UIView *> *pending=[NSMutableArray arrayWithObject:window];
            while (pending.count) {
                UIView *candidate=pending.lastObject;
                [pending removeLastObject];
                if ([candidate isKindOfClass:rootClass]) {
                    PTHideFYPSubtitleViews(candidate);
                    if (PTApplyFYPLayoutToInteractionRoot(candidate)) applied++;
                }
                [pending addObjectsFromArray:candidate.subviews];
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
            PTInstallLiquidGlassTabBarHook();
            for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
                if (![scene isKindOfClass:UIWindowScene.class]) continue;
                if (scene.activationState!=UISceneActivationStateForegroundActive) continue;
                NSHashTable *visited=[NSHashTable weakObjectsHashTable];
                for (UIWindow *window in ((UIWindowScene *)scene).windows)
                    if (window.windowLevel==UIWindowLevelNormal) {
                        PTApplyLiquidGlassTabBarsForController(window.rootViewController,visited);
                        // TikTok can dynamically subclass or reparent its custom
                        // bar after the controller walk. Search only for the
                        // verified TTKTabBar class in the live window.
                        PTApplyLiquidGlassTabBarInWindow(window);
                    }
            }
        }
        PTApplyFYPLayout(PTTop());
        PTInstallInboxWallpaperHooks();
        PTInstallProfileWallpaperHooks();
        PTInstallProfileQuickControls();
        PTRefreshInboxWallpaperViews();
        PTRefreshCommentWallpaperViews();
        PTShowWelcomeBanner();
    });
}
static IMP PTOriginalViewDidAppear=NULL;
static void PTViewDidAppearHook(UIViewController *self, SEL _cmd, BOOL animated) {
    if (PTOriginalViewDidAppear) ((void(*)(id,SEL,BOOL))PTOriginalViewDidAppear)(self,_cmd,animated);
    PTInstallProfileBackgroundGateHooks();
    PTInstallInboxWallpaperHooks();
    PTInstallProfileWallpaperHooks();
    PTInstallProfileQuickControls();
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
        PTInstallLiquidGlassTabBarHook();
        PTInstallInboxWallpaperHooks();
        PTInstallProfileWallpaperHooks();
        PTInstallCommentWallpaperHooks();
        PTInstallViewDidAppearHook();
        [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
            PTInstallProfileBackgroundGateHooks();
            PTInstallFYPLayoutHook();
            PTInstallLikeAnimationHook();
            PTInstallLiquidGlassTabBarHook();
            PTInstallInboxWallpaperHooks();
            PTInstallProfileWallpaperHooks();
            PTInstallCommentWallpaperHooks();
            PTInstallProfileQuickControls();
            PTRefresh();
        }];
        [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationWillResignActiveNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
            PTDeactivateProfileVideoBanners();
            PTDeactivateWallpaperControllers();
            PTPauseLiquidGlassTabBarAnimations();
        }];
        [[NSNotificationCenter defaultCenter] addObserverForName:UIAccessibilityReduceMotionStatusDidChangeNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
            PTRefresh();
        }];
        [[NSNotificationCenter defaultCenter] addObserverForName:UIAccessibilityReduceTransparencyStatusDidChangeNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
            PTRefresh();
        }];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(NSEC_PER_SEC)),dispatch_get_main_queue(),^{ PTInstallProfileBackgroundGateHooks(); PTInstallFYPLayoutHook(); PTInstallLiquidGlassTabBarHook(); PTInstallInboxWallpaperHooks(); PTInstallProfileWallpaperHooks(); PTInstallCommentWallpaperHooks(); PTInstallProfileQuickControls(); PTRefresh(); });
    }
}
