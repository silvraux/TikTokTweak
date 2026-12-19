"""Fast repository checks for invariants that should hold before a Theos build."""
from pathlib import Path
import re
import shutil
import subprocess
import unittest

ROOT = Path(__file__).resolve().parents[1]


class ProjectContracts(unittest.TestCase):
    def test_tweak_is_scoped_to_tiktok_bundle(self):
        plist = (ROOT / "TikTokTweak.plist").read_text()
        self.assertIn("com.zhiliaoapp.musically", plist)

    def test_runtime_gate_is_exact_build_only(self):
        source = (ROOT / "Tweak.xm").read_text()
        self.assertIn('isEqualToString:@"com.zhiliaoapp.musically"', source)
        self.assertIn('isEqualToString:@"47.6.0"', source)
        self.assertIn('isEqualToString:@"476038"', source)

    def test_theos_declared_sources_and_headers_exist(self):
        makefile = (ROOT / "Makefile").read_text()
        for source in re.findall(r"TikTokTweak_FILES\s*=\s*(.+)", makefile):
            for item in source.split():
                self.assertTrue((ROOT / item).is_file(), item)
        for header in re.findall(r'#import "([^"]+\.h)"', (ROOT / "Tweak.xm").read_text()):
            self.assertTrue((ROOT / header).is_file(), header)

    def test_local_preference_export_omits_media_and_account_data(self):
        source = (ROOT / "Tweak.xm").read_text()
        export = source.split("- (void)exportLocalPreferences {", 1)[1].split("- (void)fypLayoutChanged:", 1)[0]
        for expected in ("PTFYPLayoutEnabledKey", "PTInboxWallpaperOpacityKey", "PTProfileWallpaperOpacityKey", "PTCommentWallpaperOpacityKey", "PTWelcomeShownKey"):
            self.assertIn(expected, export)
        self.assertNotIn("PTInboxWallpaperFilename", export)
        self.assertNotIn("PTProfileWallpaperFilename", export)
        self.assertNotIn("PTProfileMusicFilename", export)
        self.assertNotIn("username", export.lower())
        self.assertNotIn("password", export.lower())

    def test_export_timestamp_expression_compiles_as_objective_cpp(self):
        compiler = shutil.which("clang")
        if not compiler:
            self.skipTest("clang is required to validate the Objective-C expression")

        source = (ROOT / "Tweak.xm").read_text()
        match = re.search(r'@"exportedAt":\s*(.*?),\s*$', source, re.MULTILINE)
        self.assertIsNotNone(match, "exportLocalPreferences must provide an exportedAt expression")
        translation_unit = """
@interface NSObject @end
@interface NSDate : NSObject
+ (instancetype)date;
@end
@interface NSISO8601DateFormatter : NSObject
+ (instancetype)new;
- (id)stringFromDate:(NSDate *)date;
@end
void validate_timestamp(void) {
    id exportedAt = %s;
}
""" % match.group(1)
        result = subprocess.run(
            [compiler, "-x", "objective-c++", "-fsyntax-only", "-"],
            input=translation_unit,
            text=True,
            capture_output=True,
            check=False,
        )
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_comment_wallpaper_pointer_bridges_compile_as_objective_cpp(self):
        compiler = shutil.which("clang")
        if not compiler:
            self.skipTest("clang is required to validate the Objective-C++ pointer bridges")

        module = (ROOT / "PTCommentWallpaper.h").read_text()
        original_lookup = re.search(
            r"static IMP PTCommentWallpaperOriginalForClass\(Class cls\) \{.*?\n\}",
            module,
            re.DOTALL,
        )
        class_allocation = re.search(
            r"^\s*Class \*classes=(?:\(Class \*\))?calloc\([^;]+;", module, re.MULTILINE
        )
        original_storage = re.search(
            r"PTCommentWallpaperOriginalIMPs\[NSStringFromClass\(cls\)\]\s*=\s*[^;]+;",
            module,
        )
        self.assertIsNotNone(original_lookup)
        self.assertIsNotNone(class_allocation)
        self.assertIsNotNone(original_storage)

        translation_unit = """
#include <stdlib.h>
typedef struct objc_class *Class;
typedef void (*IMP)(void);
@interface NSObject @end
@interface NSString : NSObject @end
@interface NSValue : NSObject
- (void *)pointerValue;
- (void)getValue:(void *)buffer size:(unsigned long)size;
+ (instancetype)valueWithPointer:(const void *)pointer;
+ (instancetype)valueWithBytes:(const void *)value objCType:(const char *)type;
@end
@interface NSMutableDictionary : NSObject
- (id)objectForKeyedSubscript:(id)key;
- (void)setObject:(id)object forKeyedSubscript:(id)key;
@end
static NSString *NSStringFromClass(Class cls);
static NSMutableDictionary *PTCommentWallpaperOriginalIMPs;
%s
static void validate_bridges(Class cls, IMP original) {
    int capacity = 1;
    %s
    if (original) %s
}
        """ % (original_lookup.group(0), class_allocation.group(0).strip(), original_storage.group(0))
        result = subprocess.run(
            [compiler, "-fobjc-runtime=macosx", "-x", "objective-c++", "-fsyntax-only", "-"],
            input=translation_unit,
            text=True,
            capture_output=True,
            check=False,
        )
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_fyp_layout_positions_buttons_without_inserting_glass_underlay(self):
        source = (ROOT / "Tweak.xm").read_text()
        layout = source.split("static BOOL PTApplyFYPLayoutToInteractionRoot(", 1)[1].split("static void PTApplyFYPLayout(", 1)[0]
        self.assertIn("PTFYPBaseCenterInRoot", layout)
        self.assertIn("PTSetFYPGroupCenterInRoot", layout)
        self.assertNotIn("CGAffineTransformTranslate", layout)
        self.assertNotIn("PTFYPGlassBackdrop", source)
        self.assertNotIn("TikTokTweakFYPActionGlass", source)

    def test_comment_wallpaper_is_guarded_local_and_noninteractive(self):
        source = (ROOT / "Tweak.xm").read_text()
        module = (ROOT / "PTCommentWallpaper.h").read_text()
        self.assertIn('#import "PTCommentWallpaper.h"', source)
        self.assertIn('com.zhiliaoapp.musically', source)
        self.assertIn('47.6.0', source)
        self.assertIn('476038', source)
        self.assertIn("PTCommentWallpaperPath", module)
        self.assertIn("PTCommentWallpaperEnabled", module)
        self.assertIn("imageView.userInteractionEnabled=NO", module)
        self.assertIn("imageView.accessibilityElementsHidden=YES", module)
        self.assertIn("PTMethodHasSimpleSignature(method,'v')", module)
        self.assertIn("@\"cell\"", module)
        self.assertIn("PTCommentWallpaperLastClassCount", module)
        self.assertIn("PTRestoreCommentWallpaperHost(host)", module)
        self.assertIn("section==4 && indexPath.row==0", source)
        for forbidden in ("NSURLSession", "NSURLConnection", "uploadTask", "TikTok comment text"):
            self.assertNotIn(forbidden, module)
        self.assertTrue((ROOT / "docs/COMMENT_WALLPAPER_TESTS.md").is_file())
        self.assertTrue((ROOT / "features/comment-wallpaper/README.md").is_file())

    def test_ci_runs_contract_tests(self):
        workflow = (ROOT / ".github/workflows/build.yml").read_text()
        self.assertIn("python3 -m unittest discover -s tests -v", workflow)

    def test_profile_circle_is_target_guarded_and_opens_only_from_profile(self):
        source = (ROOT / "Tweak.xm").read_text()
        installer = source.split("static void PTInstallProfileQuickControls(void) {", 1)[1].split(
            "static UIWindow *PTWindow(void)", 1
        )[0]
        self.assertIn("PTIsTargetTikTokBuild()", installer)
        self.assertIn('TTKProfileHomeViewController', installer)
        self.assertIn('TikTokTweakProfileQuickControlsButton', installer)
        self.assertIn("@selector(openSettings)", installer)
        manager = source.split("- (void)openSettings {", 1)[1].split(
            "- (void)openProfileMusicPicker {", 1
        )[0]
        self.assertIn('TTKProfileHomeViewController', manager)
        self.assertNotIn("settingsPage", manager)
        self.assertNotIn("isSettingsController", manager)
        self.assertIn("UIModalPresentationPageSheet", manager)

    def test_profile_circle_button_is_installed_once(self):
        source = (ROOT / "Tweak.xm").read_text()
        installer = source.split("static void PTInstallProfileQuickControls(void) {", 1)[1].split(
            "static UIWindow *PTWindow(void)", 1
        )[0]
        self.assertIn("objc_getAssociatedObject(header,&PTProfileQuickControlsKey)", installer)
        self.assertRegex(installer, r"if\s*\(!button\)\s*\{")
        self.assertIn("objc_setAssociatedObject(header,&PTProfileQuickControlsKey,button", installer)
        self.assertIn("[header bringSubviewToFront:button]", installer)

    def test_profile_circle_is_the_only_firetok_entry(self):
        source = (ROOT / "Tweak.xm").read_text()
        tab = (ROOT / "PTLiquidGlassTabBar.h").read_text()
        for forbidden in (
            "PTFindProfileMenuControl",
            "PTInstallProfileMenuLongPress",
            "profileMenuLongPressed:",
            "PTProfileMenuLongPressKey",
            "isSettingsController:",
            "containsSettingsLabel:",
            "TikTokTweakFireTokTabTapped",
            "openQuickControls",
            "PTFireTokQuickControlsController",
        ):
            self.assertNotIn(forbidden, source)
        for forbidden in ("PTFireTokTabButton", "TikTokTweakFireTokTabTapped"):
            self.assertNotIn(forbidden, tab)
        self.assertIn("TikTokTweakProfileQuickControlsButton", source)
        self.assertIn("@selector(openSettings)", source)

    def test_firetok_entry_cleanup_preserves_native_tabs_and_glass(self):
        tab = (ROOT / "PTLiquidGlassTabBar.h").read_text()
        self.assertIn("@interface PTGlassBackdropView", tab)
        self.assertIn("static void PTApplyLiquidGlassTabBar(UIView *bar)", tab)
        self.assertIn("static void PTRestoreLiquidGlassTabBar(UIView *bar)", tab)
        self.assertIn("PTIsVerifiedFiveItemTabHost(bar)", tab)
        self.assertIn("PTCollectNativeTabControls", tab)
        self.assertIn("PTContainsNativeTabControl(subview,state.backdrop)", tab)
        self.assertNotIn("PTFireTokTabButton", tab)
        self.assertNotIn("TikTokTweakFireTokTabTapped", tab)

    def test_profile_circle_opens_grouped_native_style_settings(self):
        source = (ROOT / "Tweak.xm").read_text()
        manager = source.split("- (void)openSettings {", 1)[1].split(
            "- (void)openProfileMusicPicker {", 1
        )[0]
        self.assertIn('TTKProfileHomeViewController', manager)
        self.assertIn("UITableViewStyleInsetGrouped", manager)
        self.assertIn("UIModalPresentationPageSheet", manager)
        self.assertIn("PTProfileBackgroundSettingsController", manager)
        settings = source.split("@implementation PTProfileBackgroundSettingsController", 1)[1].split(
            "@end", 1
        )[0]
        self.assertIn("UISwitch", settings)
        self.assertIn("titleForHeaderInSection", settings)
        self.assertIn("cellForRowAtIndexPath", settings)

    def test_firetok_settings_use_system_controls_and_preserve_actions(self):
        source = (ROOT / "Tweak.xm").read_text()
        settings = source.split("@implementation PTProfileBackgroundSettingsController", 1)[1].split(
            "@end", 1
        )[0]
        setup = settings.split("- (void)viewDidLoad {", 1)[1].split(
            "- (UIView *)fireTokHeaderViewWithWidth:", 1
        )[0]
        self.assertNotIn("self.tableView.tintColor=PTFireAccentColor()", setup)
        cells = settings.split("- (UITableViewCell *)tableView", 1)[1].split(
            "- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:", 1
        )[0]
        for custom_style in (
            "toggle.onTintColor=PTFireAccentColor()",
            "minimumTrackTintColor=PTFireAccentColor()",
            "cell.tintColor=PTFireAccentColor()",
            "selectedBackgroundView",
            "cell.backgroundColor=UIColor.secondarySystemGroupedBackgroundColor",
        ):
            self.assertNotIn(custom_style, cells)
        self.assertIn("UITableViewCellSelectionStyleDefault", cells)
        self.assertIn("UIFontTextStyleBody", cells)
        self.assertIn("adjustsFontForContentSizeCategory=YES", cells)
        self.assertIn("numberOfLines=0", cells)
        for action in (
            "@selector(fypLayoutChanged:)",
            "@selector(profileWallpaperOpacityChanged:)",
            "@selector(wallpaperOpacityChanged:)",
            "@selector(commentWallpaperOpacityChanged:)",
            "@selector(gateChanged:)",
        ):
            self.assertIn(action, cells)
        for preserved_action in (
            "chooseProfileWallpaper",
            "chooseInboxWallpaper",
            "chooseCommentWallpaper",
            "captureLayoutDiagnostics",
            "exportLocalPreferences",
        ):
            self.assertIn(preserved_action, settings)

    def test_firetok_settings_header_and_accessories_support_accessibility(self):
        source = (ROOT / "Tweak.xm").read_text()
        settings = source.split("@implementation PTProfileBackgroundSettingsController", 1)[1].split(
            "@end", 1
        )[0]
        header = settings.split("- (UIView *)fireTokHeaderViewWithWidth:", 1)[1].split(
            "- (void)viewDidLayoutSubviews", 1
        )[0]
        self.assertIn("preferredFontForTextStyle:UIFontTextStyleTitle2", header)
        self.assertIn("preferredFontForTextStyle:UIFontTextStyleFootnote", header)
        self.assertIn("UIContentSizeCategoryDidChangeNotification", settings)
        self.assertIn("boundingRectWithSize", header)
        cells = settings.split("- (UITableViewCell *)tableView", 1)[1].split(
            "- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:", 1
        )[0]
        self.assertGreaterEqual(cells.count("accessibilityLabel=cell.textLabel.text"), 5)
        self.assertGreaterEqual(cells.count("accessibilityHint=cell.detailTextLabel.text"), 5)

    def test_ineligible_glass_host_restores_native_tab_styling(self):
        source = (ROOT / "PTLiquidGlassTabBar.h").read_text()
        apply = source.split("static void PTApplyLiquidGlassTabBar(UIView *bar)", 1)[1].split(
            "static void PTSetLiquidGlassTabBarFlowInView", 1
        )[0]
        self.assertIn("if (!PTIsVerifiedFiveItemTabHost(bar))", apply)
        guard = apply.split("if (!PTIsVerifiedFiveItemTabHost(bar))", 1)[1].split("}", 1)[0]
        self.assertIn("PTRestoreLiquidGlassTabBar(bar)", guard)
        self.assertIn("if (!bar.window || bar.hidden || bar.alpha<.01)", apply)
        self.assertIn("setWhiteFlowEnabled:NO", apply)

    def test_profile_and_inbox_wallpapers_use_full_controller_root(self):
        source = (ROOT / "Tweak.xm").read_text()
        inbox_host = source.split("static UIView *PTInboxWallpaperHostView(UIViewController *controller) {", 1)[1].split(
            "static UIView *PTProfileWallpaperHostView", 1
        )[0]
        profile_host = source.split("static UIView *PTProfileWallpaperHostView(UIViewController *controller) {", 1)[1].split(
            "static UIView *PTProfileHeaderHostView", 1
        )[0]
        self.assertIn("return controller.view;", inbox_host)
        self.assertIn("return controller.view;", profile_host)
        self.assertNotIn("PTWindow()", inbox_host)
        self.assertNotIn("headerTopContainerView", profile_host)
        self.assertNotIn("PTProfileHeaderTopContainerView", profile_host)

        inbox_apply = source.split("static void PTApplyInboxWallpaper(UIViewController *controller) {", 1)[1].split(
            "static void PTApplyProfileWallpaper", 1
        )[0]
        profile_apply = source.split("static void PTApplyProfileWallpaper(UIViewController *controller) {", 1)[1].split(
            "static IMP PTOriginalInboxViewDidLoad", 1
        )[0]
        for apply in (inbox_apply, profile_apply):
            self.assertIn("wallpaper.frame=host.bounds", apply)
            self.assertIn("UIViewContentModeScaleAspectFill", apply)
            self.assertIn("wallpaper.userInteractionEnabled=NO", apply)
            self.assertIn("wallpaper.accessibilityElementsHidden=YES", apply)
        self.assertNotIn("frame.size.height=MIN", profile_apply)

    def test_wallpaper_images_use_cached_background_imageio_downsampling(self):
        source = (ROOT / "Tweak.xm").read_text()
        makefile = (ROOT / "Makefile").read_text()
        self.assertIn("#import <ImageIO/ImageIO.h>", source)
        self.assertRegex(makefile, r"TikTokTweak_FRAMEWORKS\s*=.*\bImageIO\b")
        cache_key = source.split("static NSString *PTWallpaperCacheKeyForPath", 1)[1].split(
            "static UIImage *PTCreateWallpaperThumbnail", 1
        )[0]
        thumbnail = source.split("static UIImage *PTCreateWallpaperThumbnail", 1)[1].split(
            "static void PTRequestWallpaperImage", 1
        )[0]
        request = source.split("static void PTRequestWallpaperImage", 1)[1].split(
            "static void PTApplyInboxWallpaper", 1
        )[0]
        for identity in ("NSFileSize", "NSFileModificationDate", "NSFileSystemFileNumber", "pixelSize.width", "pixelSize.height"):
            self.assertIn(identity, cache_key)
        self.assertIn("NSCache<NSString *,UIImage *> *", source)
        self.assertIn("CGImageSourceCreateWithURL", thumbnail)
        self.assertIn("kCGImageSourceCreateThumbnailFromImageAlways", thumbnail)
        self.assertIn("kCGImageSourceThumbnailMaxPixelSize", thumbnail)
        self.assertIn("dispatch_async(PTWallpaperDecodeQueue()", request)
        self.assertIn("dispatch_async(dispatch_get_main_queue()", request)
        self.assertIn("requestGeneration", request)
        self.assertIn("PTWallpaperCacheKeyForPath", request)

    def test_wallpaper_layout_and_opacity_refresh_avoid_repeated_tree_scans(self):
        source = (ROOT / "Tweak.xm").read_text()
        profile_apply = source.split("static void PTApplyProfileWallpaper(UIViewController *controller) {", 1)[1].split(
            "static IMP PTOriginalInboxViewDidLoad", 1
        )[0]
        self.assertIn("PTPrepareProfileWallpaperHost(host)", profile_apply)
        self.assertNotIn("PTSetScrollSurfaces(host,YES)", profile_apply)
        cell_hooks = source.split("static void PTTableCellLayoutHook(id self, SEL _cmd) {", 1)[1].split(
            "static void PTInstallInboxWallpaperHooks", 1
        )[0]
        self.assertIn("PTWallpaperCellPreparedKey", cell_hooks)
        self.assertIn("PTSetScrollSurfaces((UIView *)self,YES)", cell_hooks)
        self.assertIn("PTViewIsInsideActiveWallpaperHost", cell_hooks)
        refresh = source.split("static void PTRefreshInboxWallpaperViews(void) {", 1)[1].split(
            "static void PTLiquidGlassTabBarLayoutHook", 1
        )[0]
        self.assertIn("PTInboxWallpaperControllers.allObjects", refresh)
        self.assertIn("PTProfileWallpaperControllers.allObjects", refresh)
        self.assertNotIn("PTVisitControllers(window.rootViewController)", refresh)

    def test_wallpaper_async_completion_rejects_stale_host_path_and_generation(self):
        source = (ROOT / "Tweak.xm").read_text()
        request = source.split("static void PTRequestWallpaperImage", 1)[1].split(
            "static void PTApplyInboxWallpaper", 1
        )[0]
        self.assertIn("dispatch_async(PTWallpaperDecodeQueue()", request)
        self.assertIn("dispatch_async(dispatch_get_main_queue()", request)
        for current_state in (
            "currentGeneration!=requestGeneration",
            "currentRequest isEqualToString:cacheKey",
            "objc_getAssociatedObject(strongController,hostKey)!=strongHost",
            "!strongController.view.window",
            "currentPath isEqualToString:path",
            "currentCacheKey isEqualToString:cacheKey",
        ):
            self.assertIn(current_state, request)

    def test_wallpaper_missing_or_invalid_file_clears_stale_image_state(self):
        source = (ROOT / "Tweak.xm").read_text()
        request = source.split("static void PTRequestWallpaperImage", 1)[1].split(
            "static void PTApplyInboxWallpaper", 1
        )[0]
        missing_file = request.split("if (!cacheKey)", 1)[1].split("UIImage *cached", 1)[0]
        self.assertIn("wallpaper.image=nil", missing_file)
        self.assertIn("PTWallpaperRequestKeyKey,nil", missing_file)
        self.assertIn("PTWallpaperLoadedCacheKey,nil", missing_file)
        for controller in ("PTApplyInboxWallpaper", "PTApplyProfileWallpaper"):
            apply = source.split(f"static void {controller}(UIViewController *controller) {{", 1)[1].split(
                "static void PTApplyProfileWallpaper" if controller == "PTApplyInboxWallpaper" else "static void PTDeactivateWallpaperForController",
                1,
            )[0]
            self.assertIn("if (!wallpaper.image)", apply)
            self.assertIn("PTReset", apply)

    def test_wallpaper_deactivation_restores_surfaces_and_preserves_native_interaction(self):
        source = (ROOT / "Tweak.xm").read_text()
        deactivate = source.split("static void PTDeactivateWallpaperForController", 1)[1].split(
            "static void PTDeactivateWallpaperControllers", 1
        )[0]
        self.assertIn("wallpaper.hidden=YES", deactivate)
        self.assertIn("PTInvalidateWallpaperImageRequest(wallpaper)", deactivate)
        self.assertIn("PTResetProfileWallpaperHost(host)", deactivate)
        self.assertIn("PTResetInboxHost(host)", deactivate)
        self.assertIn("PTDeactivateWallpaperForController((UIViewController *)self,NO)", source)
        self.assertIn("PTDeactivateWallpaperForController((UIViewController *)self,YES)", source)
        resign = source.split("UIApplicationWillResignActiveNotification", 1)[1].split("}];", 1)[0]
        self.assertIn("PTDeactivateWallpaperControllers()", resign)
        for controller in ("PTApplyInboxWallpaper", "PTApplyProfileWallpaper"):
            apply = source.split(f"static void {controller}(UIViewController *controller) {{", 1)[1].split(
                "static void PTApplyProfileWallpaper" if controller == "PTApplyInboxWallpaper" else "static void PTDeactivateWallpaperForController",
                1,
            )[0]
            self.assertIn("wallpaper.userInteractionEnabled=NO", apply)
            self.assertIn("wallpaper.accessibilityElementsHidden=YES", apply)
            self.assertIn("insertSubview:wallpaper atIndex:0", apply)

    def test_wallpaper_docs_distinguish_implementation_from_device_verification(self):
        readme = (ROOT / "README.md").read_text().lower()
        plan = (ROOT / "docs/superpowers/plans/2026-12-16-profile-inbox-wallpaper-rendering.md").read_text().lower()
        design = (ROOT / "docs/superpowers/specs/2026-12-16-profile-inbox-wallpaper-rendering-design.md").read_text().lower()
        for document in (readme, plan, design):
            self.assertIn("controller", document)
            self.assertIn("unverified", document)
            self.assertIn("device", document)
        self.assertIn("imageio", readme)
        self.assertIn("exact-device visual and performance validation remain outstanding", design)
        self.assertNotIn("does not change wallpaper roots or transparency", readme)

    def test_profile_wallpaper_root_keeps_header_feature_host_separate(self):
        source = (ROOT / "Tweak.xm").read_text()
        self.assertTrue("static UIView *PTProfileHeaderHostView" in source, "Profile header features need a dedicated header container host")
        self.assertIn("static UIView *PTProfileWallpaperHostView", source)
        header_helper = source.split("static UIView *PTProfileHeaderHostView", 1)[1].split(
            "static BOOL PTProfileHeaderLayoutEnabled", 1
        )[0]
        self.assertIn('sel_registerName("headerTopContainerView")', header_helper)
        self.assertIn('TTKProfileHeaderTopContainerView', header_helper)
        quick_controls = source.split("static void PTInstallProfileQuickControls(void) {", 1)[1].split(
            "static UIWindow *PTWindow(void)", 1
        )[0]
        header_layout = source.split("static void PTApplyProfileHeaderLayout(UIViewController *controller) {", 1)[1].split(
            "static UIViewController *PTTop(void)", 1
        )[0]
        self.assertIn("PTProfileHeaderHostView(top)", quick_controls)
        self.assertIn("PTProfileHeaderHostView(controller)", header_layout)
        wallpaper_host = source.split("static UIView *PTProfileWallpaperHostView(UIViewController *controller) {", 1)[1].split(
            "static UIView *PTProfileHeaderHostView", 1
        )[0]
        self.assertIn("return controller.view;", wallpaper_host)

    def test_wallpaper_refresh_rechecks_same_path_file_identity(self):
        source = (ROOT / "Tweak.xm").read_text()
        refresh = source.split("static void PTRefreshInboxWallpaperViews(void) {", 1)[1].split(
            "static void PTLiquidGlassTabBarLayoutHook", 1
        )[0]
        for invalidate_call in ("PTInvalidateWallpaperRequests(NO)", "PTInvalidateWallpaperRequests(YES)"):
            self.assertIn(invalidate_call, refresh)
        self.assertLess(refresh.index("PTInvalidateWallpaperRequests(NO)"), refresh.index("PTInboxWallpaperControllers.allObjects"))
        self.assertLess(refresh.index("PTInvalidateWallpaperRequests(YES)"), refresh.index("PTProfileWallpaperControllers.allObjects"))

    def test_wallpaper_controller_registry_helper_compiles_with_arc(self):
        compiler = shutil.which("clang")
        if not compiler:
            self.skipTest("clang is required to validate ARC ownership in the controller registry")

        source = (ROOT / "Tweak.xm").read_text()
        registration = re.search(
            r"static void PTRegisterWallpaperController\(UIViewController \*controller, BOOL profile\) \{.*?\n\}",
            source,
            re.DOTALL,
        )
        self.assertIsNotNone(registration, "Expected the wallpaper controller registration helper")
        translation_unit = """
typedef signed char BOOL;
@interface NSObject @end
@interface UIViewController : NSObject @end
@interface NSThread : NSObject
+ (BOOL)isMainThread;
@end
@interface NSHashTable<__covariant ObjectType> : NSObject
+ (instancetype)weakObjectsHashTable;
- (void)addObject:(ObjectType)object;
@end
static NSHashTable<UIViewController *> *PTInboxWallpaperControllers;
static NSHashTable<UIViewController *> *PTProfileWallpaperControllers;
%s
""" % registration.group(0)
        result = subprocess.run(
            [compiler, "-fobjc-runtime=macosx", "-fobjc-arc", "-x", "objective-c++", "-fsyntax-only", "-"],
            input=translation_unit,
            text=True,
            capture_output=True,
            check=False,
        )
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_profile_video_banner_is_guarded_noninteractive_and_not_a_feed_post(self):
        banner = (ROOT / "PTProfileVideoBanner.h").read_text()
        source = (ROOT / "Tweak.xm").read_text()
        # Exact-build gated, muted looping AVPlayer in header host, noninteractive.
        self.assertIn("PTIsTargetTikTokBuild()", banner)
        self.assertIn("PTProfileHeaderHostView(controller)", banner)
        self.assertIn("AVPlayerLayer", banner)
        self.assertIn("AVPlayerItemDidPlayToEndTimeNotification", banner)
        self.assertIn("player.volume=0", banner)
        self.assertIn("userInteractionEnabled=NO", banner)
        self.assertIn("accessibilityElementsHidden=YES", banner)
        self.assertIn("UIAccessibilityIsReduceMotionEnabled()", banner)
        # No TikTok publishing/feed APIs anywhere in the feature.
        for forbidden in ("publish", "FeedPost", "uploadVideo", "TTKUpload", "postVideo"):
            self.assertNotIn(forbidden, banner)
            self.assertNotIn(forbidden, source.split("PTProfile Video Banner")[1].split("PTProfileMusicPickerController")[0] if "PTProfile Video Banner" in source else "")
        # Wired into profile appear/layout + settings.
        self.assertIn("PTApplyProfileVideoBanner((UIViewController *)self)", source)
        self.assertIn('@"Profile Video Banner"', source)
        self.assertIn("chooseProfileVideoBanner", source)
        self.assertIn("PTBannerUploadLocalVideo", source)
        self.assertIn('#import "PTProfileVideoBanner.h"', source)
        # Server exists with token auth + limits.
        server = (ROOT / "server" / "server.py").read_text()
        self.assertIn("X-FireTok-Token", server)
        self.assertIn("BANNER_TOKENS", server)
        self.assertIn("MAX_BYTES", server)
        self.assertIn("/v1/banners/", server)

    def test_profile_video_banner_native_tiktok_mode_with_fallback(self):
        banner = (ROOT / "PTProfileVideoBanner.h").read_text()
        source = (ROOT / "Tweak.xm").read_text()
        # TikTok-native (preferred) mode: gates forced, <=6s silent MP4 export,
        # saved to Photos for TikTok's own picker, native editor discovery.
        self.assertIn("PTProfileVideoBannerNativeMaxSeconds = 6.0", banner)
        self.assertIn("PTBannerExportNativeClip", banner)
        self.assertIn("CMTimeMakeWithSeconds(PTProfileVideoBannerNativeMaxSeconds,600)", banner)
        self.assertIn("AVFileTypeMPEG4", banner)
        self.assertIn("creationRequestForAssetFromVideoAtFileURL", banner)
        self.assertIn("PTBannerOpenNativeProfileBackground", banner)
        self.assertIn("PTProfileVideoBannerNativeEnabled", banner)
        self.assertIn("PTProfileVideoBannerNativeReady", banner)
        # Settings: TikTok-servers toggle forces the existing native gates on,
        # and the save flow prepares the native clip before any fallback.
        self.assertIn('@"Use TikTok Servers for Banner"', source)
        self.assertIn("profileVideoBannerNativeChanged", source)
        self.assertIn("PTInstallProfileBackgroundGateHooks(); PTSetGateEnabled(YES)", source.replace("\n                ", " ").replace("\n    ", " ") if False else source)
        self.assertIn("PTBannerExportNativeClip(dest", source)
        self.assertIn("PTBannerOpenNativeProfileBackground(presenter", source)
        self.assertIn("section==0 ? 11", source)
        # Removing a banner also removes the prepared TikTok-native clip.
        self.assertIn("PTProfileVideoBannerNativeClipFilename", source)
        # README documents the TikTok-server path and its limits honestly.
        readme = (ROOT / "README.md").read_text()
        self.assertIn("TikTok's own", readme)
        self.assertIn("everyone", readme.lower())

    def test_documentation_describes_only_profile_circle_access_and_white_edge(self):
        readme = (ROOT / "README.md").read_text().lower()
        diagnostics = (ROOT / "docs/LOCAL_LAYOUT_DIAGNOSTICS.md").read_text().lower()
        self.assertIn("circular profile button", readme)
        self.assertNotIn("profile menu long press", readme)
        self.assertNotIn("firetok tab button", readme)
        self.assertIn("white flowing light", readme)
        self.assertNotIn("rgb light flows", readme)
        self.assertIn("profile circle", diagnostics)
        self.assertNotIn("tiktoktweak settings", diagnostics)

    def test_white_edge_flow_uses_single_white_capsule_perimeter_segment(self):
        source = (ROOT / "PTLiquidGlassTabBar.h").read_text()
        glass = source.split("@interface PTGlassBackdropView", 1)[1].split(
            "@interface PTTabBarGlassState", 1
        )[0]
        for old_layer in ("ledRim", "ledChase", "rgbFlow", "rgbMask"):
            self.assertNotIn(old_layer, glass)
        self.assertIn("whiteContour", glass)
        self.assertIn("whiteFlow", glass)
        self.assertIn("lineDashPhase", glass)
        self.assertIn("kCAMediaTimingFunctionLinear", glass)
        self.assertIn("repeatCount=HUGE_VALF", glass)
        self.assertIn("lineDashPattern", glass)
        self.assertIn("self.clipsToBounds=YES", glass)
        self.assertIn("self.userInteractionEnabled=NO", glass)
        self.assertIn("self.accessibilityElementsHidden=YES", glass)

    def test_white_edge_flow_recomputes_path_and_dash_for_bounds(self):
        source = (ROOT / "PTLiquidGlassTabBar.h").read_text()
        layout = source.split("- (void)layoutSubviews {", 1)[1].split("@end", 1)[0]
        self.assertIn("whiteContour.path", layout)
        self.assertIn("whiteFlow.path", layout)
        self.assertIn("lineDashPattern", layout)
        self.assertIn("perimeter", layout)

    def test_reduce_motion_shows_contour_without_white_flow_animation(self):
        source = (ROOT / "PTLiquidGlassTabBar.h").read_text()
        glass = source.split("@interface PTGlassBackdropView", 1)[1].split(
            "@interface PTTabBarGlassState", 1
        )[0]
        self.assertIn("UIAccessibilityIsReduceMotionEnabled()", glass)
        self.assertIn("whiteContour", glass)
        self.assertIn("removeAnimationForKey", glass)
        tweak = (ROOT / "Tweak.xm").read_text()
        self.assertIn("UIAccessibilityReduceMotionStatusDidChangeNotification", tweak)

    def test_inactive_liquid_glass_bar_stops_flow_and_resumes_on_refresh(self):
        source = (ROOT / "PTLiquidGlassTabBar.h").read_text()
        self.assertIn("setWhiteFlowEnabled:NO", source)
        self.assertIn("setWhiteFlowEnabled:YES", source)
        self.assertIn("didMoveToWindow", source)
        self.assertIn("!bar.window", source)
        tweak = (ROOT / "Tweak.xm").read_text()
        self.assertIn("UIApplicationWillResignActiveNotification", tweak)
        self.assertIn("PTPauseLiquidGlassTabBarAnimations", tweak)

    def test_create_led_is_absent_from_liquid_glass_apply_and_restore(self):
        source = (ROOT / "PTLiquidGlassTabBar.h").read_text()
        for removed in ("PTUpdateCreateLED", "createLED", "TikTokTweakCreateButtonLED"):
            self.assertNotIn(removed, source)
        self.assertIn("static void PTRestoreLiquidGlassTabBar(UIView *bar)", source)

    def test_white_edge_preserves_transparency_restore_and_native_control_guards(self):
        source = (ROOT / "PTLiquidGlassTabBar.h").read_text()
        apply = source.split("static void PTApplyLiquidGlassTabBar(UIView *bar)", 1)[1].split(
            "static void PTApplyLiquidGlassTabBarsForController", 1
        )[0]
        self.assertIn("PTIsTargetTikTokBuild()", apply)
        self.assertIn("PTIsVerifiedFiveItemTabHost(bar)", apply)
        self.assertIn("PTRestoreLiquidGlassTabBar(bar)", apply)
        glass = source.split("@interface PTGlassBackdropView", 1)[1].split(
            "@interface PTTabBarGlassState", 1
        )[0]
        self.assertIn("self.userInteractionEnabled=NO", glass)
        self.assertIn("self.accessibilityElementsHidden=YES", glass)


if __name__ == "__main__":
    unittest.main()
