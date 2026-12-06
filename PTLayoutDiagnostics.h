#pragma once
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#include <stdarg.h>
#include <stdio.h>
#include <errno.h>

// Include only after PTIsTargetTikTokBuild(). No hooks, dispatch, or layout changes.
static const NSUInteger PTDiagnosticByteLimit=1024*1024, PTDiagnosticViewLimit=2500, PTDiagnosticDepthLimit=40;
struct PTDiagnosticState {
    NSMutableData *output;
    NSMutableArray<UIView *> *views;
    NSMapTable<UIView *,NSString *> *paths;
    NSHashTable<UIViewController *> *controllers;
    NSUInteger viewTotal, controllerTotal;
    __unsafe_unretained UIWindow *window;
    BOOL full, depthCut;
};
static NSString *PTDiagnosticClass(id object) {
    if (!object) return @"none";
    NSString *name=NSStringFromClass(object_isClass(object) ? (Class)object : object_getClass(object));
    return name.length>192 ? [[name substringToIndex:192] stringByAppendingString:@"..."] : name;
}
static BOOL PTDiagnosticFail(NSError **error, NSInteger code, NSString *message, NSError *cause) {
    if (cause) message=[message stringByAppendingFormat:@" (%@ code %ld)",cause.domain,(long)cause.code];
    if (error) *error=[NSError errorWithDomain:@"TikTokTweak.LocalLayoutDiagnostics" code:code
                                     userInfo:@{NSLocalizedDescriptionKey:message}];
    return NO;
}
static void PTDiagnosticAppend(PTDiagnosticState *s, NSString *format, ...) NS_FORMAT_FUNCTION(2,3);
static void PTDiagnosticAppend(PTDiagnosticState *s, NSString *format, ...) {
    if (s->full) return;
    va_list args; va_start(args,format);
    NSString *line=[[NSString alloc] initWithFormat:format arguments:args]; va_end(args);
    NSData *bytes=[line dataUsingEncoding:NSUTF8StringEncoding];
    if (s->output.length+bytes.length>PTDiagnosticByteLimit-128) {
        [s->output appendData:[@"\nTRUNCATED: output byte limit reached.\n" dataUsingEncoding:NSUTF8StringEncoding]];
        s->full=YES; return;
    }
    [s->output appendData:bytes];
}
static void PTDiagnosticCollect(PTDiagnosticState *s, UIView *view, NSString *path, NSUInteger depth) {
    if (!view || s->viewTotal>=PTDiagnosticViewLimit || [s->paths objectForKey:view]) return;
    [s->views addObject:view]; [s->paths setObject:path forKey:view]; s->viewTotal++;
    NSArray<UIView *> *children=view.subviews;
    if (depth>=PTDiagnosticDepthLimit) { if (children.count) s->depthCut=YES; return; }
    for (NSUInteger i=0;i<children.count && s->viewTotal<PTDiagnosticViewLimit;i++)
        PTDiagnosticCollect(s,children[i],[path stringByAppendingFormat:@"/subviews[%lu]",(unsigned long)i],depth+1);
}
static NSString *PTDiagnosticItem(PTDiagnosticState *s, id item) {
    UIView *view=[item isKindOfClass:UIView.class] ? item :
        ([item isKindOfClass:UILayoutGuide.class] ? ((UILayoutGuide *)item).owningView : nil);
    NSString *path=view ? [s->paths objectForKey:view] : nil;
    return [NSString stringWithFormat:@"%@:%@",PTDiagnosticClass(item),path ?: @"unindexed"];
}
static void PTDiagnosticAppearance(PTDiagnosticState *s, NSString *kind, UITabBarAppearance *a) {
    PTDiagnosticAppend(s,@"  appearance %@ class=%@ effect=%@ backgroundColorPresent=%d shadowColorPresent=%d backgroundImagePresent=%d shadowImagePresent=%d layouts=%@,%@,%@\n",
        kind,PTDiagnosticClass(a),PTDiagnosticClass(a.backgroundEffect),a.backgroundColor!=nil,a.shadowColor!=nil,
        a.backgroundImage!=nil,a.shadowImage!=nil,PTDiagnosticClass(a.stackedLayoutAppearance),
        PTDiagnosticClass(a.inlineLayoutAppearance),PTDiagnosticClass(a.compactInlineLayoutAppearance));
}
static void PTDiagnosticControl(PTDiagnosticState *s, UIControl *control) {
    NSSet *targets=control.allTargets; NSUInteger targetCount=0, actionCount=0;
    UIControlEvents events=control.allControlEvents;
    PTDiagnosticAppend(s,@"  control enabled=%d selected=%d highlighted=%d eventMask=%lu targetCount=%lu\n",
        control.enabled,control.selected,control.highlighted,(unsigned long)events,(unsigned long)targets.count);
    for (id target in targets) {
        if (targetCount++>=16 || actionCount>=32 || s->full) break;
        BOOL responderChain=(target==NSNull.null);
        PTDiagnosticAppend(s,@"  target class=%@\n",responderChain ? @"nil/responder-chain" : PTDiagnosticClass(target));
        for (NSUInteger bit=0;bit<32 && actionCount<32 && !s->full;bit++) {
            UIControlEvents event=((UIControlEvents)1)<<bit;
            if (!(events & event)) continue;
            for (NSString *action in [control actionsForTarget:responderChain ? nil : target forControlEvent:event]) {
                if (actionCount++>=32 || s->full) break;
                NSString *selector=action.length>192 ? [[action substringToIndex:192] stringByAppendingString:@"..."] : action;
                PTDiagnosticAppend(s,@"    eventMask=%lu selector=%@\n",(unsigned long)event,selector);
            }
        }
    }
    if (targets.count>16 || actionCount>=32) PTDiagnosticAppend(s,@"  target/action enumeration capped (16 targets, 32 actions)\n");
}
static void PTDiagnosticView(PTDiagnosticState *s, UIView *view, UIWindow *window) {
    CGRect frameWindow=view.superview ? [view.superview convertRect:view.frame toView:window] : window.bounds;
    CGRect boundsWindow=[view convertRect:view.bounds toView:window];
    UIResponder *owner=view.nextResponder; NSUInteger hops=0;
    while (owner && ![owner isKindOfClass:UIViewController.class] && hops++<48) owner=owner.nextResponder;
    if (![owner isKindOfClass:UIViewController.class]) owner=nil;
    PTDiagnosticAppend(s,@"VIEW %@ class=%@ frameParent=%@ boundsLocal=%@ frameWindow=%@ boundsWindow=%@ safeAreaInsets=%@ safeAreaWindow=%@ hidden=%d alpha=%.4g opaque=%d clips=%d subviews=%lu nextResponder=%@ ownerController=%@\n",
        [s->paths objectForKey:view],PTDiagnosticClass(view),NSStringFromCGRect(view.frame),NSStringFromCGRect(view.bounds),
        NSStringFromCGRect(frameWindow),NSStringFromCGRect(boundsWindow),NSStringFromUIEdgeInsets(view.safeAreaInsets),
        NSStringFromCGRect([view convertRect:UIEdgeInsetsInsetRect(view.bounds,view.safeAreaInsets) toView:window]),
        view.hidden,view.alpha,view.opaque,view.clipsToBounds,(unsigned long)view.subviews.count,
        PTDiagnosticClass(view.nextResponder),PTDiagnosticClass(owner));
    CGAffineTransform t=view.transform; CATransform3D m=view.layer.transform;
    PTDiagnosticAppend(s,@"  affine=[%.5g %.5g %.5g %.5g %.5g %.5g] layerTransform=[%.5g %.5g %.5g %.5g; %.5g %.5g %.5g %.5g; %.5g %.5g %.5g %.5g; %.5g %.5g %.5g %.5g] autoresizingMask=%lu translatesAutoresizingMask=%d\n",
        t.a,t.b,t.c,t.d,t.tx,t.ty,m.m11,m.m12,m.m13,m.m14,m.m21,m.m22,m.m23,m.m24,
        m.m31,m.m32,m.m33,m.m34,m.m41,m.m42,m.m43,m.m44,(unsigned long)view.autoresizingMask,view.translatesAutoresizingMaskIntoConstraints);
    NSArray<NSLayoutConstraint *> *constraints=view.constraints;
    PTDiagnosticAppend(s,@"  installedConstraintCount=%lu\n",(unsigned long)constraints.count);
    for (NSUInteger i=0;i<MIN(constraints.count,(NSUInteger)16) && !s->full;i++) {
        NSLayoutConstraint *c=constraints[i];
        PTDiagnosticAppend(s,@"  constraint[%lu] class=%@ first=%@ attr=%ld relation=%ld second=%@ attr=%ld multiplier=%.5g constant=%.5g priority=%.5g active=%d\n",
            (unsigned long)i,PTDiagnosticClass(c),PTDiagnosticItem(s,c.firstItem),(long)c.firstAttribute,(long)c.relation,
            PTDiagnosticItem(s,c.secondItem),(long)c.secondAttribute,c.multiplier,c.constant,(double)c.priority,c.active);
    }
    if (constraints.count>16) PTDiagnosticAppend(s,@"  constraints omitted=%lu\n",(unsigned long)(constraints.count-16));
    if ([view isKindOfClass:UIControl.class]) PTDiagnosticControl(s,(UIControl *)view);
    if ([view isKindOfClass:UITabBar.class]) {
        UITabBar *bar=(UITabBar *)view;
        NSUInteger index=bar.selectedItem ? [bar.items indexOfObjectIdenticalTo:bar.selectedItem] : NSNotFound;
        PTDiagnosticAppend(s,@"  TABBAR nativeFrameParent=%@ nativeBoundsWindow=%@ itemCount=%lu selectedIndex=%ld style=%ld translucent=%d positioning=%ld itemWidth=%.5g itemSpacing=%.5g tintPresent=%d barTintPresent=%d\n",
            NSStringFromCGRect(bar.frame),NSStringFromCGRect([bar convertRect:bar.bounds toView:window]),(unsigned long)bar.items.count,
            index==NSNotFound || !bar.selectedItem ? (long)-1 : (long)index,(long)bar.barStyle,bar.translucent,
            (long)bar.itemPositioning,bar.itemWidth,bar.itemSpacing,bar.tintColor!=nil,bar.barTintColor!=nil);
        PTDiagnosticAppearance(s,@"standard",bar.standardAppearance);
        if (@available(iOS 15.0,*)) PTDiagnosticAppearance(s,@"scrollEdge",bar.scrollEdgeAppearance);
    }
}
static void PTDiagnosticController(PTDiagnosticState *s, UIViewController *controller, NSString *path, NSUInteger depth) {
    if (!controller || s->full || [s->controllers containsObject:controller]) return;
    if (s->controllerTotal>=256 || depth>32) { PTDiagnosticAppend(s,@"CONTROLLER TRUNCATED at %@\n",path); return; }
    [s->controllers addObject:controller]; s->controllerTotal++; UIView *view=controller.viewIfLoaded;
    NSString *viewPath=view ? [s->paths objectForKey:view] : nil;
    PTDiagnosticAppend(s,@"CONTROLLER %@ class=%@ loaded=%d view=%@ viewPath=%@ inCapturedWindow=%d children=%lu beingPresented=%d beingDismissed=%d\n",
        path,PTDiagnosticClass(controller),view!=nil,PTDiagnosticClass(view),viewPath ?: @"unindexed",
        view && view.window==s->window,(unsigned long)controller.childViewControllers.count,controller.isBeingPresented,controller.isBeingDismissed);
    if ([controller isKindOfClass:UITabBarController.class]) {
        UITabBarController *tab=(UITabBarController *)controller;
        PTDiagnosticAppend(s,@"  TABCONTROLLER selectedIndex=%lu controllerCount=%lu selectedClass=%@\n",
            (unsigned long)tab.selectedIndex,(unsigned long)tab.viewControllers.count,PTDiagnosticClass(tab.selectedViewController));
    }
    if ([controller isKindOfClass:UINavigationController.class])
        PTDiagnosticAppend(s,@"  NAVCONTROLLER visibleClass=%@ topClass=%@\n",PTDiagnosticClass(((UINavigationController *)controller).visibleViewController),PTDiagnosticClass(((UINavigationController *)controller).topViewController));
    PTDiagnosticController(s,controller.presentedViewController,[path stringByAppendingString:@"/presented"],depth+1);
    NSArray<UIViewController *> *children=controller.childViewControllers;
    for (NSUInteger i=0;i<children.count && s->controllerTotal<256 && !s->full;i++)
        PTDiagnosticController(s,children[i],[path stringByAppendingFormat:@"/children[%lu]",(unsigned long)i],depth+1);
}
static UIView *PTDiagnosticFindGlassView(UIView *view) {
    if (!view) return nil;
    if ([view.accessibilityIdentifier isEqualToString:@"TikTokTweakLiquidGlassTabBar"]) return view;
    for (UIView *child in view.subviews) {
        UIView *found=PTDiagnosticFindGlassView(child);
        if (found) return found;
    }
    return nil;
}
static void PTDiagnosticTabBarSummary(PTDiagnosticState *s, UIWindow *window) {
    Class ttkClass=objc_getClass("TTKTabBar");
    UIView *bar=PTFindTTKTabBar(window);
    NSMutableArray<UIView *> *controls=[NSMutableArray array];
    if (bar) PTCollectNativeTabControls(bar,controls,nil);
    UIView *glass=PTDiagnosticFindGlassView(window);
    PTDiagnosticAppend(s,@"\nTAB BAR RUNTIME SUMMARY\n");
    PTDiagnosticAppend(s,@"  targetBuildGate=%d bundle=%@ shortVersion=%@ build=%@ ttkClassLoaded=%d\n",
        PTIsTargetTikTokBuild(),NSBundle.mainBundle.bundleIdentifier ?: @"none",
        NSBundle.mainBundle.infoDictionary[@"CFBundleShortVersionString"] ?: @"none",
        NSBundle.mainBundle.infoDictionary[@"CFBundleVersion"] ?: @"none",ttkClass!=Nil);
    PTDiagnosticAppend(s,@"  discoveredBar=%d runtimeClass=%@ superClass=%@ attachedWindow=%d frameWindow=%@ bounds=%@ hidden=%d alpha=%.4g opaque=%d directSubviews=%lu visibleUIControls=%lu\n",
        bar!=nil,PTDiagnosticClass(bar),bar ? PTDiagnosticClass(bar.superclass) : @"none",bar.window==window,
        bar ? NSStringFromCGRect([bar convertRect:bar.bounds toView:window]) : @"zero",
        bar ? NSStringFromCGRect(bar.bounds) : @"zero",bar.hidden,bar.alpha,bar.opaque,(unsigned long)bar.subviews.count,(unsigned long)controls.count);
    PTDiagnosticAppend(s,@"  backdropFound=%d backdropClass=%@ backdropSuperviewIsBar=%d backdropFrameWindow=%@\n",
        glass!=nil,PTDiagnosticClass(glass),glass && glass.superview==bar,
        glass ? NSStringFromCGRect([glass convertRect:glass.bounds toView:window]) : @"zero");
    if (bar) for (NSUInteger i=0;i<bar.subviews.count && i<32;i++) {
        UIView *subview=bar.subviews[i];
        PTDiagnosticAppend(s,@"  directSubview[%lu] class=%@ frame=%@ hidden=%d alpha=%.4g opaque=%d identifier=%@ controls=%d\n",
            (unsigned long)i,PTDiagnosticClass(subview),NSStringFromCGRect(subview.frame),subview.hidden,subview.alpha,subview.opaque,
            subview.accessibilityIdentifier ?: @"none",PTContainsNativeTabControl(subview,glass));
    }
}
static NSString *PTLocalLayoutDiagnosticsPath(void) {
    NSURL *cache=[NSFileManager.defaultManager URLsForDirectory:NSCachesDirectory inDomains:NSUserDomainMask].firstObject;
    return [[cache URLByAppendingPathComponent:@"TikTokTweak" isDirectory:YES] URLByAppendingPathComponent:@"layout-hierarchy.txt"].path;
}
static BOOL PTCaptureLocalLayoutDiagnostics(NSError **error) {
    if (error) *error=nil;
    if (!NSThread.isMainThread) return PTDiagnosticFail(error,1,@"Capture must be explicitly requested on the main thread.",nil);
    if (!PTIsTargetTikTokBuild()) return PTDiagnosticFail(error,2,@"Capture requires TikTok com.zhiliaoapp.musically 47.6.0 (476038).",nil);
    @try {
        NSMutableArray<UIWindow *> *windows=[NSMutableArray array];
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if (![scene isKindOfClass:UIWindowScene.class] || scene.activationState!=UISceneActivationStateForegroundActive) continue;
            for (UIWindow *window in ((UIWindowScene *)scene).windows) {
                if (window.hidden || window.alpha<=.01 || CGRectIsEmpty(window.bounds) || !window.rootViewController) continue;
                // The opt-in Capture now button lives in its own window and is not part of the inspected UI.
                if ([window.accessibilityIdentifier isEqualToString:@"TikTokTweakDiagnosticsCapture"]) continue;
                [windows addObject:window];
            }
        }
        [windows sortUsingComparator:^NSComparisonResult(UIWindow *a, UIWindow *b) {
            if (a.isKeyWindow!=b.isKeyWindow) return a.isKeyWindow ? NSOrderedAscending : NSOrderedDescending;
            if (a.windowLevel!=b.windowLevel) return a.windowLevel>b.windowLevel ? NSOrderedAscending : NSOrderedDescending;
            CGFloat areaA=a.bounds.size.width*a.bounds.size.height, areaB=b.bounds.size.width*b.bounds.size.height;
            if (areaA!=areaB) return areaA>areaB ? NSOrderedAscending : NSOrderedDescending;
            return NSOrderedSame;
        }];
        if (!windows.count) return PTDiagnosticFail(error,3,@"No visible window with a root controller in a foreground-active UIWindowScene. Bring the desired page onscreen and retry.",nil);
        PTDiagnosticState s={}; s.output=[NSMutableData data];
        PTDiagnosticAppend(&s,@"TikTokTweak local layout diagnostics v2\nTarget: com.zhiliaoapp.musically 47.6.0 (476038)\nStructural snapshot only; roles are NOT verified class mappings.\nLimits: bytes=%lu views=%lu viewDepth=%lu controllers=256 controllerDepth=32 constraintsPerView=16 targetsPerControl=16 actionsPerControl=32\nWindow selection: every visible window in foreground-active scenes, any window level; the opt-in Capture now overlay is excluded. Order: key window first, then higher window level, then larger bounds. Windows=%lu\n",
            (unsigned long)PTDiagnosticByteLimit,(unsigned long)PTDiagnosticViewLimit,(unsigned long)PTDiagnosticDepthLimit,(unsigned long)windows.count);
        UIWindow *tabWindow=nil;
        for (UIWindow *window in windows) { if (PTFindTTKTabBar(window)) { tabWindow=window; break; } }
        NSUInteger captured=0;
        for (UIWindow *window in windows) {
            if (s.full) break;
            s.views=[NSMutableArray array];
            s.paths=[NSMapTable mapTableWithKeyOptions:NSPointerFunctionsStrongMemory|NSPointerFunctionsObjectPointerPersonality valueOptions:NSPointerFunctionsStrongMemory];
            s.controllers=[NSHashTable hashTableWithOptions:NSPointerFunctionsStrongMemory|NSPointerFunctionsObjectPointerPersonality];
            s.window=window;
            PTDiagnosticAppend(&s,@"\n=== WINDOW %lu class=%@ level=%.5g key=%d alpha=%.4g hidden=%d bounds=%@ root=%@ scene=%@ ===\n",
                (unsigned long)(captured+1),PTDiagnosticClass(window),window.windowLevel,window.isKeyWindow,window.alpha,window.hidden,
                NSStringFromCGRect(window.bounds),PTDiagnosticClass(window.rootViewController),PTDiagnosticClass(window.windowScene));
            PTDiagnosticCollect(&s,window,@"window",0);
            PTDiagnosticController(&s,window.rootViewController,@"root",0);
            PTDiagnosticAppend(&s,@"\nVIEW HIERARCHY (window %lu; preorder; includes hidden descendants)\n",(unsigned long)(captured+1));
            for (UIView *view in s.views) { if (s.full) break; PTDiagnosticView(&s,view,window); }
            captured++;
        }
        PTDiagnosticTabBarSummary(&s,tabWindow ?: windows.firstObject);
        PTDiagnosticAppend(&s,@"\nEND windows=%lu windowsCaptured=%lu indexedViews=%lu controllers=%lu viewNodeLimitReached=%d viewDepthOmitted=%d controllerNodeLimitReached=%d\n",
            (unsigned long)windows.count,(unsigned long)captured,(unsigned long)s.viewTotal,(unsigned long)s.controllerTotal,
            s.viewTotal>=PTDiagnosticViewLimit,s.depthCut,s.controllerTotal>=256);
        NSString *path=PTLocalLayoutDiagnosticsPath();
        if (!path.length) return PTDiagnosticFail(error,4,@"The app's Library/Caches directory is unavailable.",nil);
        NSFileManager *fm=NSFileManager.defaultManager; NSError *cause=nil;
        NSURL *destination=[NSURL fileURLWithPath:path], *directory=[destination URLByDeletingLastPathComponent];
        // The capture must remain usable even when iOS rejects optional cache metadata.
        // Create the directory first; protection and backup exclusion are best-effort.
        if (![fm createDirectoryAtURL:directory withIntermediateDirectories:YES attributes:nil error:&cause])
            return PTDiagnosticFail(error,5,@"Could not create the diagnostics cache directory.",cause);
        NSDictionary *attributes=@{NSFileProtectionKey:NSFileProtectionCompleteUntilFirstUserAuthentication};
        [fm setAttributes:attributes ofItemAtPath:directory.path error:NULL];
        [directory setResourceValue:@YES forKey:NSURLIsExcludedFromBackupKey error:NULL];
        NSURL *staging=[directory URLByAppendingPathComponent:[NSString stringWithFormat:@".layout-hierarchy-%@.tmp",NSUUID.UUID.UUIDString]];
        if (![s.output writeToURL:staging options:NSDataWritingAtomic error:&cause]) {
            [fm removeItemAtURL:staging error:NULL];
            return PTDiagnosticFail(error,6,@"Could not write the local hierarchy capture; the previous capture was not replaced.",cause);
        }
        [staging setResourceValue:@YES forKey:NSURLIsExcludedFromBackupKey error:NULL];
        [fm setAttributes:attributes ofItemAtPath:staging.path error:NULL];
        // Same-directory rename publishes the successfully written capture atomically.
        if (rename(staging.path.fileSystemRepresentation,path.fileSystemRepresentation)!=0) {
            int savedErrno=errno; [fm removeItemAtURL:staging error:NULL];
            return PTDiagnosticFail(error,7,@"Could not atomically replace the capture; the previous capture was not replaced.",
                [NSError errorWithDomain:NSPOSIXErrorDomain code:savedErrno userInfo:nil]);
        }
        return YES;
    } @catch (__unused NSException *exception) {
        // Exception names/reasons/descriptions can contain user data or object addresses.
        return PTDiagnosticFail(error,8,@"UIKit or filesystem inspection raised an exception; no exception content was recorded. Retry after the page settles.",nil);
    }
}
