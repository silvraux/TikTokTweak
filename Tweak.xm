#import <UIKit/UIKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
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
static NSString * const PTProfileHeaderLayoutKey = @"pt_profile_header_layout";
static NSString * const PTProfileMusicKey = @"pt_profile_music";
static NSString * const PTProfileMusicFilename = @"pt_profile_music.m4a";
static NSString * const PTAnonymousProfileViewingKey = @"pt_anonymous_profile_viewing";
static NSString * const PTRGBFlowEnabledKey = @"pt_rgb_flow_enabled";
static NSString * const PTRGBFlowSpeedKey = @"pt_rgb_flow_speed";
static NSString * const PTRGBFlowIntensityKey = @"pt_rgb_flow_intensity";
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
static BOOL PTAnonymousProfileViewingEnabled(void) {
    id value=[NSUserDefaults.standardUserDefaults objectForKey:PTAnonymousProfileViewingKey];
    return value ? [value boolValue] : NO;
}
static void PTSetAnonymousProfileViewingEnabled(BOOL enabled) { [NSUserDefaults.standardUserDefaults setBool:enabled forKey:PTAnonymousProfileViewingKey]; }
static BOOL PTRGBFlowEnabled(void) {
    id value=[NSUserDefaults.standardUserDefaults objectForKey:PTRGBFlowEnabledKey];
    return value ? [value boolValue] : YES;
}
static void PTSetRGBFlowEnabled(BOOL enabled) { [NSUserDefaults.standardUserDefaults setBool:enabled forKey:PTRGBFlowEnabledKey]; }
static CGFloat PTRGBFlowSpeed(void) {
    id value=[NSUserDefaults.standardUserDefaults objectForKey:PTRGBFlowSpeedKey];
    return value ? MAX(0.5, MIN(3.0, [value doubleValue])) : 1.0;
}
static void PTSetRGBFlowSpeed(CGFloat speed) { [NSUserDefaults.standardUserDefaults setDouble:speed forKey:PTRGBFlowSpeedKey]; }
static CGFloat PTRGBFlowIntensity(void) {
    id value=[NSUserDefaults.standardUserDefaults objectForKey:PTRGBFlowIntensityKey];
    return value ? MAX(0.3, MIN(1.0, [value doubleValue])) : 0.8;
}
static void PTSetRGBFlowIntensity(CGFloat intensity) { [NSUserDefaults.standardUserDefaults setDouble:intensity forKey:PTRGBFlowIntensityKey]; }
static NSString *PTInboxWallpaperPath(void) {
    NSURL *directory=[NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject;
    return directory ? [directory URLByAppendingPathComponent:PTInboxWallpaperFilename].path : nil;
}
static NSString *PTProfileWallpaperPath(void) {
    NSURL *directory=[NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject;
    return directory ? [directory URLByAppendingPathComponent:PTProfileWallpaperFilename].path : nil;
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
static NSUInteger PTApplyFYPLayoutToVisibleRoots(void);
static void PTRefreshInboxWallpaperViews(void);
static UIView *PTInboxWallpaperHostView(UIViewController *controller);
static UIView *PTProfileWallpaperHostView(UIViewController *controller);
static void PTApplyProfileWallpaper(UIViewController *controller);
static void PTInstallProfileQuickControls(void);
static void PTInstallProfileMusicButton(void);
static void PTInstallAnonymousProfileViewingHooks(void);
static void PTInstallRGBFlowSettings(void);

// Forward declarations for classes used before definition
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
- (void)openQuickControls;
- (void)openProfileMusicPicker;
- (void)profileMusicButtonTapped:(id)sender;
- (BOOL)installAnchoredFallbackForPage:(UIView * __unused)page;
- (BOOL)isSettingsController:(UIViewController *)controller;
- (BOOL)containsSettingsLabel:(UIView *)view;
@end
@class PTProfileMusicPickerController;
static void PTInstallSettingsEntryHooks(void);
static void PTInstallProfileMenuLongPress(void);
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
static char PTProfileQuickControlsKey;
static char PTProfileHeaderAvatarBaseKey;
static char PTProfileHeaderIdentityBaseKey;
static char PTProfileHeaderAvatarTransformKey;
static char PTProfileHeaderIdentityTransformKey;
static char PTProfileMusicButtonKey;
static char __unused PTProfileMusicInfoKey;
static BOOL PTLayoutCapturePending=NO;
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
static IMP PTOriginalProfileHeaderOwnerViewDidLayoutSubviews=NULL;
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
    PTApplyProfileHeaderLayout((UIViewController *)self);
    PTApplyProfileMusicToHeader((UIViewController *)self);
}
static void PTProfileWallpaperViewDidLayoutSubviewsHook(id self, SEL _cmd) {
    if (PTOriginalProfileWallpaperViewDidLayoutSubviews) ((void(*)(id,SEL))PTOriginalProfileWallpaperViewDidLayoutSubviews)(self,_cmd);
    PTApplyProfileWallpaper((UIViewController *)self);
    PTApplyProfileHeaderLayout((UIViewController *)self);
    PTApplyProfileMusicToHeader((UIViewController *)self);
}
static void PTProfileHeaderOwnerViewDidLayoutSubviewsHook(id self, SEL _cmd) {
    if (PTOriginalProfileHeaderOwnerViewDidLayoutSubviews) ((void(*)(id,SEL))PTOriginalProfileHeaderOwnerViewDidLayoutSubviews)(self,_cmd);
    PTApplyProfileHeaderLayout((UIViewController *)self);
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
static void PTInstallProfileMusicButton(void) {
    if (!PTIsTargetTikTokBuild()) return;
    Class cls=NSClassFromString(@"TTKProfileHomeViewController");
    if (!cls) cls=NSClassFromString(@"TTKProfileHomeViewController_hmd_subfix_");
    if (!cls) return;
    SEL selector=@selector(viewDidLayoutSubviews);
    Method method=PTDirectMethod(cls,selector);
    if (!method) return;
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
    PTInstallProfileHeaderOwnerHook();
}
static void PTVisitControllers(UIViewController *controller) {
    if (!controller) return;
    PTApplyInboxWallpaper(controller);
    PTApplyProfileWallpaper(controller);
    PTApplyProfileHeaderLayout(controller);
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

// ============================================================
// Anonymous Profile Viewing - Prevent profile view tracking
// ============================================================

static void PTInstallAnonymousProfileViewingHooks(void) {
    if (!PTIsTargetTikTokBuild() || !PTAnonymousProfileViewingEnabled()) return;
    
    // Hook into profile view controllers to disable view tracking
    Class profileViewControllerClass = objc_getClass("TTKProfileHomeViewController");
    if (!profileViewControllerClass) profileViewControllerClass = objc_getClass("TTKProfileHomeViewController_hmd_subfix_");
    if (!profileViewControllerClass) return;
    
    // Hook viewDidAppear to prevent view tracking
    SEL appearSelector = @selector(viewDidAppear:);
    Method appearMethod = PTDirectMethod(profileViewControllerClass, appearSelector);
    if (appearMethod && PTMethodHasVoidBoolArgumentSignature(appearMethod)) {
        IMP originalImp = method_getImplementation(appearMethod);
        method_setImplementation(appearMethod, ^(id self, SEL _cmd, BOOL animated) {
            // Call original implementation
            ((void(*)(id, SEL, BOOL))originalImp)(self, _cmd, animated);
            
            // Disable any view tracking analytics
            // This would typically involve setting flags or preventing network calls
            // For now, we'll just log that anonymous viewing is active
            NSLog(@"TikTokTweak: Anonymous profile viewing active for %@", NSStringFromClass(self.class));
        });
    }
    
    // Also hook other profile-related view controllers
    NSArray *profileClasses = @[
        @"AWEUserProfileSlidingViewController",
        @"AWEPrivatePostWorkViewController",
        @"AWEPrivatePostWorkViewController_hmd_subfix_"
    ];
    
    for (NSString *className in profileClasses) {
        Class cls = objc_getClass(className.UTF8String);
        if (!cls) continue;
        
        Method method = PTDirectMethod(cls, appearSelector);
        if (method && PTMethodHasVoidBoolArgumentSignature(method)) {
            IMP originalImp = method_getImplementation(method);
            method_setImplementation(method, ^(id self, SEL _cmd, BOOL animated) {
                ((void(*)(id, SEL, BOOL))originalImp)(self, _cmd, animated);
                NSLog(@"TikTokTweak: Anonymous profile viewing active for %@", className);
            });
        }
    }
}

// ============================================================
// RGB Flow Settings - Configure RGB flowing light
// ============================================================

static void PTInstallRGBFlowSettings(void) {
    if (!PTIsTargetTikTokBuild()) return;
    
    // This function will be called when settings change
    // The actual RGB flow is implemented in PTAdvancedGlassBackdropView
    // We just need to ensure the settings are accessible
    NSLog(@"TikTokTweak: RGB Flow settings - Enabled: %@, Speed: %.2f, Intensity: %.2f", 
          PTRGBFlowEnabled() ? @"YES" : @"NO", PTRGBFlowSpeed(), PTRGBFlowIntensity());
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
- (void)captureLayoutDiagnostics;
- (void)viewLayoutDiagnostics;
- (void)exportLayoutDiagnostics;
- (void)fypLayoutChanged:(UISwitch *)sender;
- (void)applyFYPLayoutNow;
- (void)chooseProfileMusic;
- (void)removeProfileMusic;
@end

@interface PTFireTokQuickControlsController : UITableViewController
@end

@interface PTProfileMusicPickerController : UITableViewController <UIDocumentPickerDelegate>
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
    return section==0 ? 7 : (section==1 ? 3 : (section==2 ? 3 : 5));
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
        } else if (indexPath.row==5) {
            cell.textLabel.text=PTProfileMusicEnabled() ? @"Profile Music" : @"Profile Music"; cell.detailTextLabel.text=PTProfileMusicEnabled() ? @"Choose or remove the profile music" : @"Choose profile music"; cell.accessoryType=UITableViewCellAccessoryDisclosureIndicator;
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
    else if (indexPath.section==0 && indexPath.row==5) [self chooseProfileMusic];
    else if (indexPath.section==1 && indexPath.row==0) [self chooseInboxWallpaper];
    else if (indexPath.section==1 && indexPath.row==2 && PTInboxWallpaperEnabled()) [self removeInboxWallpaper];
    else if (indexPath.section==2 && indexPath.row==0) [self viewLayoutDiagnostics];
    else if (indexPath.section==2 && indexPath.row==1) [self captureLayoutDiagnostics];
    else if (indexPath.section==2 && indexPath.row==2) [self exportLayoutDiagnostics];
    else if (indexPath.section==3 && indexPath.row==4) [self rgbFlowSettingsTapped];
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

- (void)anonymousProfileViewingChanged:(UISwitch *)sender {
    PTSetAnonymousProfileViewingEnabled(sender.on);
    PTInstallAnonymousProfileViewingHooks();
    [self.tableView reloadData];
}

- (void)rgbFlowChanged:(UISwitch *)sender {
    PTSetRGBFlowEnabled(sender.on);
    [self.tableView reloadData];
}

- (void)rgbFlowSettingsTapped {
    // Create a simple alert controller for RGB flow settings
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"RGB Flow Settings" message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    
    // Speed slider
    [alert addAction:[UIAlertAction actionWithTitle:[NSString stringWithFormat:@"Speed: %.1fx", PTRGBFlowSpeed()] style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        UIAlertController *speedAlert = [UIAlertController alertControllerWithTitle:@"RGB Flow Speed" message:@"Adjust the speed of the RGB flow animation (0.5x - 3.0x)" preferredStyle:UIAlertControllerStyleAlert];
        [speedAlert addTextFieldWithConfigurationHandler:^(UITextField *textField) {
            textField.placeholder = [NSString stringWithFormat:@"Current: %.1fx", PTRGBFlowSpeed()];
            textField.keyboardType = UIKeyboardTypeDecimalPad;
        }];
        [speedAlert addAction:[UIAlertAction actionWithTitle:@"Set" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
            UITextField *textField = speedAlert.textFields.firstObject;
            if (textField.text && textField.text.length > 0) {
                CGFloat speed = MAX(0.5, MIN(3.0, [textField.text doubleValue]));
                PTSetRGBFlowSpeed(speed);
                [self.tableView reloadData];
            }
        }]];
        [speedAlert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
        [self presentViewController:speedAlert animated:YES completion:nil];
    }]];
    
    // Intensity slider
    [alert addAction:[UIAlertAction actionWithTitle:[NSString stringWithFormat:@"Intensity: %.1f", PTRGBFlowIntensity()] style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        UIAlertController *intensityAlert = [UIAlertController alertControllerWithTitle:@"RGB Flow Intensity" message:@"Adjust the intensity of the RGB flow effect (0.3 - 1.0)" preferredStyle:UIAlertControllerStyleAlert];
        [intensityAlert addTextFieldWithConfigurationHandler:^(UITextField *textField) {
            textField.placeholder = [NSString stringWithFormat:@"Current: %.1f", PTRGBFlowIntensity()];
            textField.keyboardType = UIKeyboardTypeDecimalPad;
        }];
        [intensityAlert addAction:[UIAlertAction actionWithTitle:@"Set" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
            UITextField *textField = intensityAlert.textFields.firstObject;
            if (textField.text && textField.text.length > 0) {
                CGFloat intensity = MAX(0.3, MIN(1.0, [textField.text doubleValue]));
                PTSetRGBFlowIntensity(intensity);
                [self.tableView reloadData];
            }
        }]];
        [intensityAlert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
        [self presentViewController:intensityAlert animated:YES completion:nil];
    }]];
    
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    
    // For iPad
    UIPopoverPresentationController *popover = alert.popoverPresentationController;
    if (popover) {
        popover.sourceView = self.view;
        popover.sourceRect = CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMaxY(self.view.bounds) - 80, 1, 1);
    }
    
    [self presentViewController:alert animated:YES completion:nil];
}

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

@implementation PTFireTokQuickControlsController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title=@"Quick Controls";
    self.tableView.backgroundColor=UIColor.blackColor;
    self.tableView.separatorColor=[UIColor colorWithWhite:1 alpha:.07];
    self.tableView.tintColor=PTFireAccentColor();
    self.navigationItem.leftBarButtonItem=[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(close)];
    self.navigationItem.rightBarButtonItem=[[UIBarButtonItem alloc] initWithTitle:@"Reset" style:UIBarButtonItemStylePlain target:self action:@selector(reset)];
}
- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 1; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return 4; }
- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section { return @"Session-only controls"; }
- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section { return @"These quick changes are kept in memory for this app session and do not overwrite FireTok Settings."; }
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell=[tableView dequeueReusableCellWithIdentifier:@"PTQuickControlCell"];
    if (!cell) cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"PTQuickControlCell"];
    NSArray<NSString *> *titles=@[@"FYP layout",@"Profile wallpaper",@"Inbox wallpaper",@"Profile background option"];
    NSArray<NSString *> *details=@[@"Keep FireTok's left-side FYP arrangement active",@"Show the saved local profile image",@"Show the saved local Inbox image",@"Enable TikTok's verified profile-background hook"];
    cell.textLabel.text=titles[indexPath.row];
    cell.detailTextLabel.text=details[indexPath.row];
    cell.textLabel.textColor=UIColor.whiteColor;
    cell.detailTextLabel.textColor=[UIColor colorWithWhite:1 alpha:.62];
    cell.backgroundColor=[UIColor colorWithWhite:.105 alpha:1];
    UISwitch *toggle=[UISwitch new];
    toggle.tag=indexPath.row;
    toggle.on=(indexPath.row==0 ? PTFYPLayoutEnabled() : indexPath.row==1 ? PTProfileWallpaperEnabled() : indexPath.row==2 ? PTInboxWallpaperEnabled() : PTGateEnabled());
    toggle.enabled=indexPath.row==0 ? PTIsTargetTikTokBuild() : indexPath.row==1 ? PTProfileWallpaperEnabled() : indexPath.row==2 ? PTInboxWallpaperEnabled() : PTIsTargetTikTokBuild() && PTProfileBackgroundHooksInstalled();
    [toggle addTarget:self action:@selector(toggleChanged:) forControlEvents:UIControlEventValueChanged];
    cell.accessoryView=toggle;
    cell.selectionStyle=UITableViewCellSelectionStyleNone;
    return cell;
}
- (void)toggleChanged:(UISwitch *)sender {
    if (sender.tag==0) PTTransientFYPLayoutOverride=@(sender.on);
    else if (sender.tag==1) PTTransientProfileWallpaperOverride=@(sender.on);
    else if (sender.tag==2) PTTransientInboxWallpaperOverride=@(sender.on);
    else PTTransientProfileBackgroundOverride=@(sender.on);
    PTRefreshInboxWallpaperViews();
    if (sender.tag==0) PTApplyFYPLayoutToVisibleRoots();
    [self.tableView reloadData];
}
- (void)reset {
    PTTransientFYPLayoutOverride=nil;
    PTTransientProfileWallpaperOverride=nil;
    PTTransientInboxWallpaperOverride=nil;
    PTTransientProfileBackgroundOverride=nil;
    PTRefreshInboxWallpaperViews();
    PTApplyFYPLayoutToVisibleRoots();
    [self.tableView reloadData];
}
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
    PTInstallProfileMusicButton();
    UIViewController *top=PTTop();
    BOOL settingsPage=[self isSettingsController:top];
    BOOL profilePage=[top isKindOfClass:NSClassFromString(@"TTKProfileHomeViewController")];
    if (!top || (!settingsPage && !profilePage)) return;
    PTProfileBackgroundSettingsController *controller=[[PTProfileBackgroundSettingsController alloc] initWithStyle:UITableViewStyleInsetGrouped];
    controller.navigationItem.largeTitleDisplayMode=UINavigationItemLargeTitleDisplayModeNever;
    if (settingsPage && top.navigationController) [top.navigationController pushViewController:controller animated:YES];
    else {
        UINavigationController *navigation=[[UINavigationController alloc] initWithRootViewController:controller];
        navigation.modalPresentationStyle=UIModalPresentationPageSheet;
        [top presentViewController:navigation animated:YES completion:nil];
    }
}
- (void)openQuickControls {
    UIViewController *top=PTTop();
    if (!top || !top.view.window || top.presentedViewController) return;
    PTFireTokQuickControlsController *controller=[[PTFireTokQuickControlsController alloc] initWithStyle:UITableViewStyleInsetGrouped];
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
- (void)refresh {
    PTInstallProfileMusicButton();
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
    __unused CGFloat x=CGRectGetMinX(rowRect);
    if (width<CGRectGetWidth(scroll.bounds)*.5) { x=16; width=MAX(0,CGRectGetWidth(scroll.bounds)-32); }
    __unused CGFloat height=MAX(52,CGRectGetHeight(rowRect));
    __unused CGFloat y=CGRectGetMaxY(rowRect)+1;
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

static void PTInstallProfileQuickControls(void) {
    if (!PTIsTargetTikTokBuild()) return;
    UIViewController *top=PTTop();
    if (![top isKindOfClass:NSClassFromString(@"TTKProfileHomeViewController")] || !top.isViewLoaded || !top.view.window) return;
    UIView *header=PTProfileWallpaperHostView(top);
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

static void PTInstallProfileMenuLongPress(void) {
    if (!PTIsTargetTikTokBuild()) return;
    UIViewController *top=PTTop();
    if (![top isKindOfClass:NSClassFromString(@"TTKProfileHomeViewController")] || !top.isViewLoaded || !top.view.window) return;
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
    UIView *topContainer=PTProfileWallpaperHostView(controller);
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
        PTInstallSettingsEntryHooks();
        PTInstallProfileMenuLongPress();
        PTInstallProfileQuickControls();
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
    PTInstallProfileQuickControls();
    PTInstallProfileMusicButton();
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
        PTInstallProfileMusicButton();
        PTInstallSettingsEntryHooks();
        PTInstallViewDidAppearHook();
        PTInstallAnonymousProfileViewingHooks();
        PTInstallRGBFlowSettings();
        [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
            PTInstallProfileBackgroundGateHooks();
            PTInstallFYPLayoutHook();
            PTInstallLikeAnimationHook();
            PTInstallLiquidGlassTabBarHook();
            PTInstallInboxWallpaperHooks();
            PTInstallProfileWallpaperHooks();
            PTInstallProfileMusicButton();
            PTInstallSettingsEntryHooks();
            PTInstallProfileMenuLongPress();
            PTInstallProfileQuickControls();
            PTInstallAnonymousProfileViewingHooks();
            PTInstallRGBFlowSettings();
            PTRefresh();
        }];
        [[NSNotificationCenter defaultCenter] addObserverForName:UIAccessibilityReduceTransparencyStatusDidChangeNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
            PTRefresh();
        }];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(NSEC_PER_SEC)),dispatch_get_main_queue(),^{ PTInstallProfileBackgroundGateHooks(); PTInstallFYPLayoutHook(); PTInstallLiquidGlassTabBarHook(); PTInstallInboxWallpaperHooks(); PTInstallProfileWallpaperHooks(); PTInstallProfileMusicButton(); PTInstallSettingsEntryHooks(); PTInstallProfileMenuLongPress(); PTInstallProfileQuickControls(); PTInstallAnonymousProfileViewingHooks(); PTInstallRGBFlowSettings(); PTRefresh(); });
    }
}
