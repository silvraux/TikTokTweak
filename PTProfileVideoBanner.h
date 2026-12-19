#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>
#import <Photos/Photos.h>
#import <objc/runtime.h>
#import <objc/message.h>

// Included from Tweak.xm before the settings controller but after
// PTProfileWallpaperControllers and the profile-header helpers exist.
// (This header is included once; the forward declarations in Tweak.xm
// above only exist so earlier hooks can call the entry points.)
//
// Profile Video Banner has two delivery modes:
// 1. TikTok-native (preferred): force TikTok's own profileBg gates on and
//    guide the user into TikTok's native Edit-profile > Background flow with
//    a <=6s clip. TikTok's servers then store/serve it, so EVERYONE sees it.
// 2. FireTok fallback: our server (see server/) serves a muted looping
//    banner in the profile header for tweak users only.
// No TikTok feed post is ever created. Included from Tweak.xm after the
// existing helpers it reuses (PTIsTargetTikTokBuild, PTProfileHeaderHostView,
// PTFindProfileViewOfClass, PTProfileHeaderHostView lookup). All entry points
// are exact-build and target-bundle gated like the other features.

static NSString * const PTProfileVideoBannerBaseURLKey = @"pt_banner_base_url";
static NSString * const PTProfileVideoBannerTokenKey = @"pt_banner_token";
static NSString * const PTProfileVideoBannerUsernameKey = @"pt_banner_username";
static NSString * const PTProfileVideoBannerLocalEnabledKey = @"pt_banner_local_enabled";
static NSString * const PTProfileVideoBannerNativeEnabledKey = @"pt_banner_native_enabled";
static NSString * const PTProfileVideoBannerNativeClipFilename = @"pt_profile_banner_tiktok.mp4";
static NSString * const PTProfileVideoBannerFilename = @"pt_profile_banner.mp4";
static NSString * const PTProfileVideoBannerPosterFilename = @"pt_profile_banner_poster.jpg";
static const uint64_t PTProfileVideoBannerMaxBytes = 25 * 1024 * 1024;
static const double PTProfileVideoBannerMaxSeconds = 30.0;
// TikTok's native profile-background video is a short looping clip
// (reported as up to ~6 seconds, silent). The native export trims to this.
static const double PTProfileVideoBannerNativeMaxSeconds = 6.0;

static char PTProfileVideoBannerLayerKey;
static char PTProfileVideoBannerPosterViewKey;
static char PTProfileVideoBannerUsernameKeyAssoc;
static char PTProfileVideoBannerPlayerKey;
static char PTProfileVideoBannerLoopObserverKey;
static char PTProfileVideoBannerResolveKeyAssoc;
static char PTProfileVideoBannerApplyingKey;

static NSMutableDictionary<NSString *, NSNumber *> *PTBannerResolvedUpdatedAt;
static NSSet<NSString *> *PTBannerResolveInflight;

// Our backend does not exist until the user points the tweak at their host.
// Default placeholder keeps production builds inert until configured; the
// settings screen lets the owner set BANNER_BASE_URL (defaults key above).
static NSURL *PTProfileVideoBannerBaseURL(void) {
    NSString *value=[NSUserDefaults.standardUserDefaults stringForKey:PTProfileVideoBannerBaseURLKey];
    value=value.length ? value : @"https://REPLACE-WITH-YOUR-BANNER-HOST.example.com";
    value=[value stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    while ([value hasSuffix:@"/"]) value=[value substringToIndex:value.length-1];
    return value.length ? [NSURL URLWithString:value] : nil;
}
static BOOL PTProfileVideoBannerConfigured(void) {
    NSString *value=[NSUserDefaults.standardUserDefaults stringForKey:PTProfileVideoBannerBaseURLKey];
    return value.length>0 && [value containsString:@"://"] && ![value containsString:@"REPLACE-WITH"];
}
static BOOL PTProfileVideoBannerLocalEnabled(void) {
    NSNumber *value=[NSUserDefaults.standardUserDefaults objectForKey:PTProfileVideoBannerLocalEnabledKey];
    return value ? value.boolValue : YES;
}
static void PTSetProfileVideoBannerLocalEnabled(BOOL enabled) {
    [NSUserDefaults.standardUserDefaults setBool:enabled forKey:PTProfileVideoBannerLocalEnabledKey];
}
static BOOL PTProfileVideoBannerNativeEnabled(void) {
    NSNumber *value=[NSUserDefaults.standardUserDefaults objectForKey:PTProfileVideoBannerNativeEnabledKey];
    return value ? value.boolValue : YES;
}
static void PTSetProfileVideoBannerNativeEnabled(BOOL enabled) {
    [NSUserDefaults.standardUserDefaults setBool:enabled forKey:PTProfileVideoBannerNativeEnabledKey];
}
static BOOL PTProfileVideoBannerNativeReady(void) {
    NSString *path=PTBannerDocumentsPath(PTProfileVideoBannerNativeClipFilename);
    return path.length && [NSFileManager.defaultManager fileExistsAtPath:path];
}
static NSString *PTProfileVideoBannerToken(void) {
    NSString *value=[NSUserDefaults.standardUserDefaults stringForKey:PTProfileVideoBannerTokenKey];
    return value.length ? value : @"";
}
static NSString *PTBannerDocumentsPath(NSString *filename) {
    NSURL *directory=[NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask].firstObject;
    return directory ? [directory URLByAppendingPathComponent:filename].path : nil;
}
static NSString *PTProfileVideoBannerPath(void) { return PTBannerDocumentsPath(PTProfileVideoBannerFilename); }
static NSString *PTProfileVideoBannerPosterPath(void) { return PTBannerDocumentsPath(PTProfileVideoBannerPosterFilename); }
static BOOL PTProfileVideoBannerLocalReady(void) {
    NSString *mov=PTBannerDocumentsPath(@"pt_profile_banner.mov");
    NSString *mp4=PTProfileVideoBannerPath();
    return PTProfileVideoBannerLocalEnabled() && ((mov.length && [NSFileManager.defaultManager fileExistsAtPath:mov]) || (mp4.length && [NSFileManager.defaultManager fileExistsAtPath:mp4]));
}
static NSString *PTProfileVideoBannerLocalFilePath(void) {
    NSString *mov=PTBannerDocumentsPath(@"pt_profile_banner.mov");
    if (mov.length && [NSFileManager.defaultManager fileExistsAtPath:mov]) return mov;
    return PTProfileVideoBannerPath();
}
static NSString *PTBannerCacheDirectory(void) {
    NSURL *directory=[NSFileManager.defaultManager URLsForDirectory:NSCachesDirectory inDomains:NSUserDomainMask].firstObject;
    if (!directory) return nil;
    NSURL *cache=[directory URLByAppendingPathComponent:@"pt_banners" isDirectory:YES];
    [NSFileManager.defaultManager createDirectoryAtURL:cache withIntermediateDirectories:YES attributes:nil error:nil];
    return cache.path;
}
static NSString *PTBannerCachePath(NSString *username, NSString *suffix) {
    NSString *directory=PTBannerCacheDirectory();
    return directory ? [directory stringByAppendingPathComponent:[NSString stringWithFormat:@"%@.%@",username,suffix]] : nil;
}
static NSString *PTBannerNormalizeUsername(NSString *raw) {
    if (![raw isKindOfClass:NSString.class]) return nil;
    NSString *name=[raw stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    name=[name stringByReplacingOccurrencesOfString:@"@" withString:@""];
    name=[name stringByReplacingOccurrencesOfString:@" " withString:@""];
    if (!name.length || name.length>64) return nil;
    NSCharacterSet *allowed=[NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._"];
    if ([name rangeOfCharacterFromSet:[allowed invertedSet]].location!=NSNotFound) return nil;
    return name.lowercaseString;
}
static NSURL *PTBannerURL(NSString *username, NSString *tail) {
    NSURL *base=PTProfileVideoBannerBaseURL();
    if (!base || !username.length) return nil;
    NSString *path=[NSString stringWithFormat:@"/v1/banners/%@",[username stringByAddingPercentEncodingWithAllowedCharacters:NSCharacterSet.URLPathAllowedCharacterSet]];
    if (tail.length) path=[path stringByAppendingPathComponent:tail];
    return [NSURL URLWithString:path relativeToURL:base];
}
// The @username shown in the profile header. TikTok's label class is the same
// one PTFindProfileIdentityRow already relies on; text may carry decorations,
// so it is normalized. Returning nil simply means "no banner for this view".
static NSString *PTProfileVideoBannerUsernameForHeader(UIView *header) {
    UIView *label=PTFindProfileViewOfClass(header,@"TTKProfileQRCodeUserNameLabel");
    if (!label || ![label respondsToSelector:sel_registerName("text")]) return nil;
    id text=((id(*)(id,SEL))objc_msgSend)(label,sel_registerName("text"));
    return [text isKindOfClass:NSString.class] ? PTBannerNormalizeUsername(text) : nil;
}
static void PTPauseProfileVideoBanner(UIViewController *controller) {
    if (!controller) return;
    AVPlayer *player=objc_getAssociatedObject(controller,&PTProfileVideoBannerPlayerKey);
    [player pause];
}
static void PTDetachProfileVideoBanner(UIViewController *controller) {
    if (!controller) return;
    id observer=objc_getAssociatedObject(controller,&PTProfileVideoBannerLoopObserverKey);
    if (observer) {
        AVPlayer *player=objc_getAssociatedObject(controller,&PTProfileVideoBannerPlayerKey);
        [[NSNotificationCenter defaultCenter] removeObserver:observer];
        objc_setAssociatedObject(controller,&PTProfileVideoBannerLoopObserverKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [player pause];
    }
    objc_setAssociatedObject(controller,&PTProfileVideoBannerPlayerKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    UIView *layerView=objc_getAssociatedObject(controller,&PTProfileVideoBannerLayerKey);
    [layerView removeFromSuperview];
    objc_setAssociatedObject(controller,&PTProfileVideoBannerLayerKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    UIView *poster=objc_getAssociatedObject(controller,&PTProfileVideoBannerPosterViewKey);
    [poster removeFromSuperview];
    objc_setAssociatedObject(controller,&PTProfileVideoBannerPosterViewKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(controller,&PTProfileVideoBannerUsernameKeyAssoc,nil,OBJC_ASSOCIATION_COPY_NONATOMIC);
}
static void PTDeactivateProfileVideoBanners(void) {
    // Called on app resign / profile disappear paths that already walk the
    // weak profile registry; banner state lives on the controller itself.
    for (UIViewController *controller in PTProfileWallpaperControllers.allObjects) PTDetachProfileVideoBanner(controller);
}
static UIImage *PTBannerPosterImage(NSString *username, BOOL local) {
    NSString *path=local ? PTProfileVideoBannerPosterPath() : PTBannerCachePath(username,@"jpg");
    return path.length ? [UIImage imageWithContentsOfFile:path] : nil;
}
static void PTAttachProfileVideoBanner(UIViewController *controller, UIView *host, NSString *username, NSString *filePath, BOOL local) {
    if (!controller || !host || !filePath.length || !host.window) return;
    PTDetachProfileVideoBanner(controller);
    objc_setAssociatedObject(controller,&PTProfileVideoBannerUsernameKeyAssoc,username,OBJC_ASSOCIATION_COPY_NONATOMIC);

    // Poster first (also the final look under Reduce Motion / while loading).
    UIImageView *poster=[[UIImageView alloc] initWithFrame:host.bounds];
    poster.accessibilityIdentifier=@"TikTokTweakProfileVideoBannerPoster";
    poster.accessibilityElementsHidden=YES;
    poster.isAccessibilityElement=NO;
    poster.contentMode=UIViewContentModeScaleAspectFill;
    poster.clipsToBounds=YES;
    poster.userInteractionEnabled=NO;
    poster.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    poster.image=PTBannerPosterImage(username,local);
    objc_setAssociatedObject(controller,&PTProfileVideoBannerPosterViewKey,poster,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [host insertSubview:poster atIndex:0];

    if (UIAccessibilityIsReduceMotionEnabled()) return;
    AVURLAsset *asset=[AVURLAsset URLAssetWithURL:[NSURL fileURLWithPath:filePath] options:@{AVURLAssetPreferPreciseDurationAndTimingKey:@YES}];
    AVPlayerItem *item=[AVPlayerItem playerItemWithAsset:asset];
    AVPlayer *player=[AVPlayer playerWithItem:item];
    player.volume=0;
    player.actionAtItemEnd=AVPlayerActionAtItemEndNone;
    objc_setAssociatedObject(controller,&PTProfileVideoBannerPlayerKey,player,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSObject *observer=[[NSNotificationCenter defaultCenter] addObserverForName:AVPlayerItemDidPlayToEndTimeNotification object:item queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note){
        dispatch_async(dispatch_get_main_queue(),^{ [player seekToTime:kCMTimeZero]; [player play]; });
    }];
    objc_setAssociatedObject(controller,&PTProfileVideoBannerLoopObserverKey,observer,OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    UIView *layerView=[[UIView alloc] initWithFrame:host.bounds];
    layerView.accessibilityIdentifier=@"TikTokTweakProfileVideoBanner";
    layerView.accessibilityElementsHidden=YES;
    layerView.isAccessibilityElement=NO;
    layerView.userInteractionEnabled=NO;
    layerView.clipsToBounds=YES;
    layerView.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    AVPlayerLayer *layer=[AVPlayerLayer playerLayerWithPlayer:player];
    layer.videoGravity=AVLayerVideoGravityResizeAspectFill;
    layer.frame=layerView.bounds;
    layer.autoresizingMask=kCALayerWidthSizable|kCALayerHeightSizable;
    [layerView.layer addSublayer:layer];
    objc_setAssociatedObject(controller,&PTProfileVideoBannerLayerKey,layerView,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [host insertSubview:layerView aboveSubview:poster];
    [player play];
}
static void PTRefreshProfileVideoBanner(UIViewController *controller);
static void PTResolveProfileVideoBanner(UIViewController *controller, UIView *host, NSString *username) {
    if (!PTProfileVideoBannerConfigured()) {
        // Local-only mode: still useful on your own device while testing.
        if (PTProfileVideoBannerLocalReady()) PTAttachProfileVideoBanner(controller,host,username ?: @"local",PTProfileVideoBannerLocalFilePath(),YES);
        return;
    }
    if (!PTBannerResolvedUpdatedAt) PTBannerResolvedUpdatedAt=[NSMutableDictionary dictionary];
    if (!PTBannerResolveInflight) PTBannerResolveInflight=[NSSet set];
    if ([PTBannerResolveInflight containsObject:username]) return;
    PTBannerResolveInflight=[PTBannerResolveInflight setByAddingObject:username];
    NSURL *metaURL=PTBannerURL(username,nil);
    NSMutableURLRequest *request=[NSMutableURLRequest requestWithURL:metaURL cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:15];
    NSURLSessionTask *task=[[NSURLSession sharedSession] dataTaskWithRequest:request completionHandler:^(NSData *data,NSError *error){
        dispatch_async(dispatch_get_main_queue(),^{ PTBannerResolveInflight=[PTBannerResolveInflight setByRemovingObject:username]; });
        if (error || !data.length) return;
        NSDictionary *meta=[NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        if (![meta isKindOfClass:NSDictionary.class]) return;
        NSNumber *updatedAt=meta[@"updatedAt"];
        NSString *cached=[[NSFileManager defaultManager] fileExistsAtPath:PTBannerCachePath(username,@"mov")] ? PTBannerCachePath(username,@"mov") : PTBannerCachePath(username,@"mp4");
        BOOL cachedIsCurrent=updatedAt && [PTBannerResolvedUpdatedAt[username] isEqualToNumber:updatedAt] && [[NSFileManager defaultManager] fileExistsAtPath:cached];
        if (cachedIsCurrent) { dispatch_async(dispatch_get_main_queue(),^{ PTRefreshProfileVideoBanner(controller); }); return; }
        NSURL *fileURL=PTBannerURL(username,@"file");
        NSURLSessionTask *download=[[NSURLSession sharedSession] downloadTaskWithURL:fileURL completionHandler:^(NSURL *location,NSError *downloadError){
            if (downloadError || !location) { if (!cachedIsCurrent) return; }
            NSString *dest=PTBannerCachePath(username,@"mp4");
            if (!downloadError && location) {
                [NSFileManager.defaultManager createDirectoryAtPath:PTBannerCacheDirectory() withIntermediateDirectories:YES attributes:nil error:nil];
                [NSFileManager.defaultManager removeItemAtPath:dest error:nil];
                if (![NSFileManager.defaultManager copyItemAtURL:location toPath:dest error:nil]) return;
                dispatch_async(dispatch_get_main_queue(),^{ PTBannerResolvedUpdatedAt[username]=updatedAt; PTRefreshProfileVideoBanner(controller); });
            } else if (cachedIsCurrent) {
                dispatch_async(dispatch_get_main_queue(),^{ PTRefreshProfileVideoBanner(controller); });
            }
        }];
        [download resume];
    }];
    [task resume];
}
static BOOL PTProfileVideoBannerHostReady(UIViewController *controller, UIView **outHost) {
    if (!PTIsTargetTikTokBuild() || !controller.isViewLoaded || !controller.view.window) return NO;
    UIView *host=PTProfileHeaderHostView(controller);
    if (!host || CGRectGetWidth(host.bounds)<60 || CGRectGetHeight(host.bounds)<40) return NO;
    if (outHost) *outHost=host;
    return YES;
}
static void PTRefreshProfileVideoBanner(UIViewController *controller) {
    UIView *host=nil;
    if (!PTProfileVideoBannerHostReady(controller,&host)) return;
    NSString *username=PTProfileVideoBannerUsernameForHeader(host);
    if (!username.length) { PTDetachProfileVideoBanner(controller); return; }
    NSString *attached=objc_getAssociatedObject(controller,&PTProfileVideoBannerUsernameKeyAssoc);
    UIView *layerView=objc_getAssociatedObject(controller,&PTProfileVideoBannerLayerKey);
    // Already showing this user's banner: just keep its frame in sync.
    if ([attached isEqualToString:username] && layerView && layerView.superview==host) {
        if (!CGRectEqualToRect(layerView.frame,host.bounds)) layerView.frame=host.bounds;
        AVPlayer *player=objc_getAssociatedObject(controller,&PTProfileVideoBannerPlayerKey);
        if (player && player.rate==0 && !UIAccessibilityIsReduceMotionEnabled()) [player play];
        return;
    }
    PTDetachProfileVideoBanner(controller);
    NSString *cachedMov=PTBannerCachePath(username,@"mov");
    NSString *cachedMp4=PTBannerCachePath(username,@"mp4");
    NSString *cached=[[NSFileManager defaultManager] fileExistsAtPath:cachedMov] ? cachedMov : ([[NSFileManager defaultManager] fileExistsAtPath:cachedMp4] ? cachedMp4 : nil);
    if (cached) PTAttachProfileVideoBanner(controller,host,username,cached,NO);
    else if (PTProfileVideoBannerLocalReady() && [username isEqualToString:(PTBannerNormalizeUsername([NSUserDefaults.standardUserDefaults stringForKey:PTProfileVideoBannerUsernameKey]) ?: @"")]) PTAttachProfileVideoBanner(controller,host,username,PTProfileVideoBannerLocalFilePath(),YES);
    PTResolveProfileVideoBanner(controller,host,username);
}
static void PTApplyProfileVideoBanner(UIViewController *controller) {
    if (!PTIsProfileHeaderController(controller)) return;
    PTRefreshProfileVideoBanner(controller);
}
// Registration is piggybacked on the existing weak profile-controller registry
// (PTRegisterWallpaperController(controller, YES)); no second registry needed.
// Export a TikTok-native-ready clip: first PTProfileVideoBannerNativeMaxSeconds,
// silent, H.264 MP4. Stored in Documents; the user then saves it through
// TikTok's own Edit profile > Background flow (see PTBannerOpenNativeProfileBackground).
static void PTBannerExportNativeClip(NSURL *sourceURL, void (^completion)(NSURL *, NSError *)) {
    NSString *destPath=PTBannerDocumentsPath(PTProfileVideoBannerNativeClipFilename);
    if (!sourceURL || !destPath.length) {
        if (completion) completion(nil,[NSError errorWithDomain:@"PTProfileVideoBanner" code:-10 userInfo:@{NSLocalizedDescriptionKey:@"Couldn't prepare the TikTok clip."}]);
        return;
    }
    NSURL *destURL=[NSURL fileURLWithPath:destPath];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
        [NSFileManager.defaultManager removeItemAtURL:destURL error:nil];
        AVAsset *asset=[AVURLAsset URLAssetWithURL:sourceURL options:nil];
        AVAssetTrack *videoTrack=nil;
        for (AVAssetTrack *track in asset.tracks) if ([track.mediaType isEqualToString:AVMediaTypeVideo]) { videoTrack=track; break; }
        if (!videoTrack) {
            if (completion) dispatch_async(dispatch_get_main_queue(),^{ completion(nil,[NSError errorWithDomain:@"PTProfileVideoBanner" code:-11 userInfo:@{NSLocalizedDescriptionKey:@"That file has no video track."}]); });
            return;
        }
        AVMutableComposition *composition=[AVMutableComposition composition];
        CMTimeRange range=CMTimeRangeMake(kCMTimeZero,CMTimeMakeWithSeconds(PTProfileVideoBannerNativeMaxSeconds,600));
        if (CMTIME_IS_VALID(asset.duration) && CMTimeCompare(asset.duration,range.duration)==NSOrderedAscending) range=CMTimeRangeMake(kCMTimeZero,asset.duration);
        NSError *insertError=nil;
        AVMutableCompositionTrack *compositionVideo=[composition addMutableTrackWithMediaType:AVMediaTypeVideo preferredTrackID:kCMPersistentTrackID_Invalid];
        if (!compositionVideo || ![compositionVideo insertTimeRange:range ofTrack:videoTrack atTime:kCMTimeZero error:&insertError]) {
            if (completion) dispatch_async(dispatch_get_main_queue(),^{ completion(nil,insertError ?: [NSError errorWithDomain:@"PTProfileVideoBanner" code:-12 userInfo:@{NSLocalizedDescriptionKey:@"Couldn't trim that clip to 6 seconds."}]); });
            return;
        }
        compositionVideo.preferredTransform=videoTrack.preferredTransform;
        AVAssetExportSession *exportSession=[[AVAssetExportSession alloc] initWithAsset:composition presetName:AVAssetExportPresetHighestQuality];
        exportSession.outputURL=destURL;
        exportSession.outputFileType=AVFileTypeMPEG4;
        exportSession.shouldOptimizeForNetworkUse=YES;
        [exportSession exportAsynchronouslyWithCompletionHandler:^{
            NSURL *result=nil; NSError *exportError=exportSession.error;
            if (exportSession.status==AVAssetExportSessionStatusCompleted && [NSFileManager.defaultManager fileExistsAtPath:destPath]) result=destURL;
            else if (!exportError) exportError=[NSError errorWithDomain:@"PTProfileVideoBanner" code:-13 userInfo:@{NSLocalizedDescriptionKey:@"TikTok clip export didn't finish."}];
            if (!result) { if (completion) dispatch_async(dispatch_get_main_queue(),^{ completion(nil,exportError); }); return; }
            // Also save into Photos: TikTok's native background picker reads the
            // photo library, not TikTok's Documents dir, so the manual fallback
            // ("open Edit profile > Background and pick it there") needs this.
            [PHPhotoLibrary.sharedPhotoLibrary performChanges:^{ PHAssetChangeRequest *request=[PHAssetChangeRequest creationRequestForAssetFromVideoAtFileURL:result]; request.creationDate=[NSDate date]; } completionHandler:^(__unused BOOL success,__unused NSError *saveError){
                if (completion) dispatch_async(dispatch_get_main_queue(),^{ completion(result,nil); });
            }];
        }];
    });
}
static BOOL PTBannerValidateVideoFile(NSURL *url, NSError **error) {
    NSDictionary *attrs=url ? [NSFileManager.defaultManager attributesOfItemAtPath:url.path error:error] : nil;
    if (!attrs) { if (error && !*error) *error=[NSError errorWithDomain:@"PTProfileVideoBanner" code:-1 userInfo:@{NSLocalizedDescriptionKey:@"Couldn't read that video file."}]; return NO; }
    if ([attrs fileSize] > PTProfileVideoBannerMaxBytes) {
        if (error) *error=[NSError errorWithDomain:@"PTProfileVideoBanner" code:-2 userInfo:@{NSLocalizedDescriptionKey:[NSString stringWithFormat:@"That video is over %llu MB. Pick a shorter or smaller clip (max 30 seconds).",(unsigned long long)(PTProfileVideoBannerMaxBytes/1024/1024)]}];
        return NO;
    }
    AVAsset *asset=[AVURLAsset URLAssetWithURL:url options:nil];
    CMTime duration=asset.duration;
    if (CMTIME_IS_VALID(duration) && CMTimeGetSeconds(duration) > PTProfileVideoBannerMaxSeconds) {
        if (error) *error=[NSError errorWithDomain:@"PTProfileVideoBanner" code:-6 userInfo:@{NSLocalizedDescriptionKey:[NSString stringWithFormat:@"That clip is %.0f seconds. Pick a clip of 30 seconds or less.",CMTimeGetSeconds(duration)]}];
        return NO;
    }
    return YES;
}
static void PTBannerGeneratePoster(NSURL *videoURL, NSString *posterPath, void (^completion)(BOOL)) {
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
        AVAsset *asset=[AVURLAsset URLAssetWithURL:videoURL options:nil];
        AVAssetImageGenerator *generator=[[AVAssetImageGenerator alloc] initWithAsset:asset];
        generator.appliesPreferredTrackTransform=YES;
        generator.requestedTimeToleranceBefore=kCMTimeZero;
        generator.requestedTimeToleranceAfter=kCMTimeZero;
        NSError *error=nil;
        CGImageRef imageRef=[generator copyCGImageAtTime:CMTimeMakeWithSeconds(.5,600) actualTime:NULL error:&error];
        BOOL ok=NO;
        if (imageRef) {
            UIImage *image=[UIImage imageWithCGImage:imageRef];
            CGImageRelease(imageRef);
            NSData *data=UIImageJPEGRepresentation(image,.85);
            ok=data.length && posterPath.length && [data writeToFile:posterPath options:NSDataWritingAtomic error:nil];
        }
        if (completion) dispatch_async(dispatch_get_main_queue(),^{ completion(ok); });
    });
}
static void PTBannerUploadLocalVideo(NSString *username, void (^completion)(BOOL,NSError *)) {
    NSString *path=PTProfileVideoBannerLocalFilePath();
    NSURL *fileURL=path.length ? [NSURL fileURLWithPath:path] : nil;
    NSURL *url=PTBannerURL(username,nil);
    if (!fileURL || !url || ![NSFileManager.defaultManager fileExistsAtPath:path]) {
        if (completion) completion(NO,[NSError errorWithDomain:@"PTProfileVideoBanner" code:-3 userInfo:@{NSLocalizedDescriptionKey:@"Choose a video first, then set your banner."}]);
        return;
    }
    if (!PTProfileVideoBannerConfigured()) {
        if (completion) completion(YES,[NSError errorWithDomain:@"PTProfileVideoBanner" code:-4 userInfo:@{NSLocalizedDescriptionKey:@"Saved on this device only. Set your banner server URL in FireTok settings to share it with other FireTok users."}]);
        return;
    }
    NSMutableURLRequest *request=[NSMutableURLRequest requestWithURL:url cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:120];
    request.HTTPMethod=@"PUT";
    NSString *ext=fileURL.pathExtension.lowercaseString;
    NSString *contentType=[ext isEqualToString:@"mov"] ? @"video/quicktime" : @"video/mp4";
    [request setValue:contentType forHTTPHeaderField:@"Content-Type"];
    NSString *token=PTProfileVideoBannerToken();
    if (token.length) [request setValue:token forHTTPHeaderField:@"X-FireTok-Token"];
    [request setValue:[NSString stringWithFormat:@"%llu",(unsigned long long)[NSFileManager.defaultManager attributesOfItemAtPath:path error:nil].fileSize] forHTTPHeaderField:@"Content-Length"];
    NSURLSessionUploadTask *task=[[NSURLSession sharedSession] uploadTaskWithRequest:request fromFile:fileURL completionHandler:^(NSData *data,NSURLResponse *response,NSError *error){
        NSInteger status=((NSHTTPURLResponse *)response).statusCode;
        if (completion) dispatch_async(dispatch_get_main_queue(),^{
            if (!error && status>=200 && status<300) completion(YES,nil);
            else {
                NSString *detail=[NSString stringWithFormat:@"Upload failed (HTTP %ld). Check the server URL/token in FireTok settings.",(long)status];
                if (error) detail=error.localizedDescription ?: detail;
                completion(NO,[NSError errorWithDomain:@"PTProfileVideoBanner" code:status ? status : -5 userInfo:@{NSLocalizedDescriptionKey:detail}]);
            }
        });
    }];
    [task resume];
}
static void PTBannerUploadPoster(NSString *username) {
    NSString *path=PTProfileVideoBannerPosterPath();
    if (!PTProfileVideoBannerConfigured() || !path.length || ![NSFileManager.defaultManager fileExistsAtPath:path] || !PTProfileVideoBannerToken().length) return;
    NSURL *url=PTBannerURL(username,@"poster.jpg");
    NSMutableURLRequest *request=[NSMutableURLRequest requestWithURL:url cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:60];
    request.HTTPMethod=@"PUT";
    [request setValue:@"image/jpeg" forHTTPHeaderField:@"Content-Type"];
    [request setValue:PTProfileVideoBannerToken() forHTTPHeaderField:@"X-FireTok-Token"];
    NSURLSessionTask *task=[[NSURLSession sharedSession] uploadTaskWithRequest:request fromFile:[NSURL fileURLWithPath:path] completionHandler:^(__unused NSData *data,__unused NSURLResponse *response,__unused NSError *error){}];
    [task resume];
}
// Best-effort discovery of TikTok's native profile-background entry point.
// TikTok 47.6.0 ships the feature behind -profileBgInAllowList/-profileEnableBg
// (already forced by PTInstallProfileBackgroundGateHooks when the gate switch
// is on). The exact editor class/selector is NOT confirmed in this repo, so
// this only tries a small set of exact class names and common selector shapes,
// verifying each with respondsToSelector before calling. Returns NO (caller
// falls back to the FireTok server / manual instructions) if nothing matches.
static BOOL PTBannerOpenNativeProfileBackground(UIViewController * fromPresenter, void (^completion)(BOOL, NSString *)) {
    UIViewController *presenter=fromPresenter;
    if (!PTIsTargetTikTokBuild() || !presenter || !presenter.view.window) {
        if (completion) completion(NO,@"native-unavailable");
        return NO;
    }
    // Already inside TikTok's edit-profile flow? The gate hooks make its
    // Background row appear there; dismissing FireTok settings is enough for
    // the user to tap it. Detect a presented/navigation edit screen by class.
    UIViewController *top=presenter;
    while (top.presentedViewController) top=top.presentedViewController;
    NSString *topClass=NSStringFromClass(top.class);
    for (NSString *marker in @[@"EditProfile", @"ProfileEdit", @"UserProfileEdit"]) {
        if ([topClass containsString:marker]) {
            if (completion) completion(YES,@"edit-profile-open");
            return YES;
        }
    }
    // Try instantiating a native editor controller and presenting it.
    NSArray<NSString *> *candidateClasses=@[
        @"TTKProfileBackgroundViewController",
        @"TTKProfileEditBackgroundViewController",
        @"AWEUserProfileBackgroundViewController",
        @"TTKEditProfileBackgroundViewController",
        @"TTKProfileBgViewController"
    ];
    for (NSString *name in candidateClasses) {
        Class cls=objc_getClass(name.UTF8String);
        if (!cls) continue;
        if (![cls isSubclassOfClass:UIViewController.class]) continue;
        @try {
            UIViewController *editor=[[cls alloc] init];
            if (!editor) continue;
            UINavigationController *nav=[[UINavigationController alloc] initWithRootViewController:editor];
            [presenter presentViewController:nav animated:YES completion:^{ if (completion) completion(YES,name); }];
            return YES;
        } @catch (__unused NSException *exception) { continue; }
    }
    if (completion) completion(NO,@"native-unavailable");
    return NO;
}
static void PTBannerDeleteRemote(NSString *username, void (^completion)(BOOL)) {
    if (!PTProfileVideoBannerConfigured()) { if (completion) completion(YES); return; }
    NSURL *url=PTBannerURL(username,nil);
    NSMutableURLRequest *request=[NSMutableURLRequest requestWithURL:url cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:30];
    request.HTTPMethod=@"DELETE";
    if (PTProfileVideoBannerToken().length) [request setValue:PTProfileVideoBannerToken() forHTTPHeaderField:@"X-FireTok-Token"];
    NSURLSessionTask *task=[[NSURLSession sharedSession] dataTaskWithRequest:request completionHandler:^(__unused NSData *data,NSURLResponse *response,__unused NSError *error){
        if (completion) dispatch_async(dispatch_get_main_queue(),^{ completion(((NSHTTPURLResponse *)response).statusCode>=200 && ((NSHTTPURLResponse *)response).statusCode<300); });
    }];
    [task resume];
}
