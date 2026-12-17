#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <math.h>

// The implementation intentionally targets only large UIView subclasses whose runtime
// names identify both a comment surface and a container-like role. It never guesses
// from visible text and never modifies child controls or comment cells.
static char PTCommentWallpaperImageViewKey;
static char PTCommentWallpaperOriginalBackgroundKey;
static char PTCommentWallpaperOriginalOpaqueKey;
static char PTCommentWallpaperAppliedPathKey;
static NSMutableDictionary<NSString *, NSValue *> *PTCommentWallpaperOriginalIMPs;
static NSUInteger PTCommentWallpaperLastClassCount=0;

static BOOL PTCommentViewNameLooksLikeContainer(UIView *view) {
    NSString *name=NSStringFromClass(view.class).lowercaseString;
    if (![name containsString:@"comment"]) return NO;
    for (NSString *excluded in @[@"cell", @"row", @"item", @"avatar", @"button", @"label", @"badge", @"icon"]) {
        if ([name containsString:excluded]) return NO;
    }
    for (NSString *marker in @[@"panel", @"container", @"root", @"sheet", @"list", @"section", @"controller", @"contentview"]) {
        if ([name containsString:marker]) return YES;
    }
    return NO;
}

static BOOL PTCommentWallpaperIsVisibleHost(UIView *view) {
    if (!view || !view.window || view.hidden || view.alpha<.05 || !PTCommentViewNameLooksLikeContainer(view)) return NO;
    UIWindow *window=view.window;
    CGRect rect=[view convertRect:view.bounds toView:window];
    CGRect visible=CGRectIntersection(rect,window.bounds);
    if (CGRectIsNull(visible) || CGRectIsEmpty(visible)) return NO;
    CGFloat minimumWidth=MIN(260,CGRectGetWidth(window.bounds)*.55);
    CGFloat minimumHeight=MIN(180,CGRectGetHeight(window.bounds)*.22);
    return CGRectGetWidth(visible)>=minimumWidth && CGRectGetHeight(visible)>=minimumHeight;
}

static BOOL PTHasCommentWallpaperHostAncestor(UIView *view) {
    for (UIView *ancestor=view.superview; ancestor; ancestor=ancestor.superview) {
        if (PTCommentWallpaperIsVisibleHost(ancestor)) return YES;
    }
    return NO;
}

static void PTRestoreCommentWallpaperHost(UIView *host) {
    UIImageView *imageView=objc_getAssociatedObject(host,&PTCommentWallpaperImageViewKey);
    [imageView removeFromSuperview];
    objc_setAssociatedObject(host,&PTCommentWallpaperImageViewKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    UIColor *background=objc_getAssociatedObject(host,&PTCommentWallpaperOriginalBackgroundKey);
    if (background) host.backgroundColor=background;
    NSNumber *opaque=objc_getAssociatedObject(host,&PTCommentWallpaperOriginalOpaqueKey);
    if (opaque) host.opaque=opaque.boolValue;
    objc_setAssociatedObject(host,&PTCommentWallpaperOriginalBackgroundKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(host,&PTCommentWallpaperOriginalOpaqueKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(host,&PTCommentWallpaperAppliedPathKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void PTApplyCommentWallpaperToHost(UIView *host) {
    if (!PTIsTargetTikTokBuild()) return;
    if (!PTCommentWallpaperIsVisibleHost(host) || PTHasCommentWallpaperHostAncestor(host)) {
        if (objc_getAssociatedObject(host,&PTCommentWallpaperImageViewKey)) PTRestoreCommentWallpaperHost(host);
        return;
    }
    NSString *path=PTCommentWallpaperEnabled() ? PTCommentWallpaperPath() : nil;
    if (!path.length) {
        PTRestoreCommentWallpaperHost(host);
        return;
    }
    UIImageView *imageView=objc_getAssociatedObject(host,&PTCommentWallpaperImageViewKey);
    NSString *appliedPath=objc_getAssociatedObject(host,&PTCommentWallpaperAppliedPathKey);
    UIImage *image=[appliedPath isEqualToString:path] ? imageView.image : [UIImage imageWithContentsOfFile:path];
    if (!image) {
        PTRestoreCommentWallpaperHost(host);
        return;
    }
    if (!imageView) {
        objc_setAssociatedObject(host,&PTCommentWallpaperOriginalBackgroundKey,host.backgroundColor ?: UIColor.clearColor,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(host,&PTCommentWallpaperOriginalOpaqueKey,@(host.opaque),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        imageView=[[UIImageView alloc] initWithFrame:host.bounds];
        imageView.accessibilityIdentifier=@"TikTokTweakCommentWallpaper";
        imageView.userInteractionEnabled=NO;
        imageView.isAccessibilityElement=NO;
        imageView.accessibilityElementsHidden=YES;
        imageView.contentMode=UIViewContentModeScaleAspectFill;
        imageView.clipsToBounds=YES;
        imageView.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
        [host insertSubview:imageView atIndex:0];
        objc_setAssociatedObject(host,&PTCommentWallpaperImageViewKey,imageView,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        host.backgroundColor=UIColor.clearColor;
        host.opaque=NO;
    }
    if (![appliedPath isEqualToString:path]) {
        imageView.image=image;
        objc_setAssociatedObject(host,&PTCommentWallpaperAppliedPathKey,path,OBJC_ASSOCIATION_COPY_NONATOMIC);
    }
    imageView.frame=host.bounds;
    imageView.alpha=PTCommentWallpaperOpacity();
    if (imageView.superview!=host) [host insertSubview:imageView atIndex:0];
}

static IMP PTCommentWallpaperOriginalForClass(Class cls) {
    NSValue *value=PTCommentWallpaperOriginalIMPs[NSStringFromClass(cls)];
    IMP original=NULL;
    if (value) [value getValue:&original size:sizeof(original)];
    return original;
}

static void PTCommentWallpaperLayoutHook(id self, SEL _cmd) {
    IMP original=PTCommentWallpaperOriginalForClass(object_getClass(self));
    if (!original) original=PTCommentWallpaperOriginalForClass([self class]);
    if (original) ((void(*)(id,SEL))original)(self,_cmd);
    PTApplyCommentWallpaperToHost((UIView *)self);
}

static void PTInstallCommentWallpaperHooks(void) {
    if (!PTIsTargetTikTokBuild()) return;
    if (!PTCommentWallpaperOriginalIMPs) PTCommentWallpaperOriginalIMPs=[NSMutableDictionary dictionary];
    int count=objc_getClassList(NULL,0);
    if (count<=0 || (NSUInteger)count==PTCommentWallpaperLastClassCount) return;
    int capacity=count;
    Class *classes=(Class *)calloc((size_t)capacity,sizeof(Class));
    if (!classes) return;
    int discovered=objc_getClassList(classes,capacity);
    if (discovered>capacity) {
        // A class may load between the count and copy calls. Scan the captured
        // prefix safely now and retry on the next refresh with the larger count.
        PTCommentWallpaperLastClassCount=0;
        discovered=capacity;
    } else {
        PTCommentWallpaperLastClassCount=(NSUInteger)discovered;
    }
    SEL selector=@selector(layoutSubviews);
    for (int index=0; index<discovered; index++) {
        Class cls=classes[index];
        NSString *name=NSStringFromClass(cls).lowercaseString;
        if (![name containsString:@"comment"] || PTCommentWallpaperOriginalIMPs[NSStringFromClass(cls)]) continue;
        BOOL containerName=NO;
        for (NSString *marker in @[@"panel", @"container", @"root", @"sheet", @"list", @"section", @"contentview"]) {
            if ([name containsString:marker]) { containerName=YES; break; }
        }
        if (!containerName) continue;
        Class superClass=class_getSuperclass(cls);
        BOOL isView=NO;
        while (superClass) {
            if (superClass==UIView.class) { isView=YES; break; }
            superClass=class_getSuperclass(superClass);
        }
        if (!isView) continue;
        Method method=PTDirectMethod(cls,selector);
        if (!method || !PTMethodHasSimpleSignature(method,'v')) continue;
        IMP original=method_setImplementation(method,(IMP)PTCommentWallpaperLayoutHook);
        if (original) PTCommentWallpaperOriginalIMPs[NSStringFromClass(cls)]=
            [NSValue valueWithBytes:&original objCType:@encode(IMP)];
    }
    free(classes);
}

static void PTRefreshCommentWallpaperViews(void) {
    if (!PTIsTargetTikTokBuild()) return;
    PTInstallCommentWallpaperHooks();
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class] || scene.activationState!=UISceneActivationStateForegroundActive) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows) {
            if (window.hidden || window.alpha<.05 || window.windowLevel!=UIWindowLevelNormal) continue;
            NSMutableArray<UIView *> *pending=[NSMutableArray arrayWithObject:window];
            while (pending.count) {
                UIView *view=pending.lastObject;
                [pending removeLastObject];
                if (PTCommentWallpaperIsVisibleHost(view)) {
                    PTApplyCommentWallpaperToHost(view);
                    // Decorate only the outermost eligible comment panel; leave nested rows,
                    // scrolling content, controls and accessibility objects native.
                    continue;
                }
                [pending addObjectsFromArray:view.subviews];
            }
        }
    }
}
