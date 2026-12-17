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

    def test_fyp_layout_uses_stable_root_coordinates_and_noninteractive_glass(self):
        source = (ROOT / "Tweak.xm").read_text()
        layout = source.split("static BOOL PTApplyFYPLayoutToInteractionRoot(", 1)[1].split("static void PTApplyFYPLayout(", 1)[0]
        self.assertIn("PTFYPBaseCenterInRoot", layout)
        self.assertIn("PTSetFYPGroupCenterInRoot", layout)
        self.assertNotIn("CGAffineTransformTranslate", layout)
        glass = source.split("static UIVisualEffectView *PTFYPGlassBackdrop", 1)[1].split("static UIView *PTFindFYPSearchLabel", 1)[0]
        self.assertIn("TikTokTweakFYPActionGlass", glass)
        self.assertIn("glass.userInteractionEnabled=NO", glass)
        self.assertIn("glass.accessibilityElementsHidden=YES", glass)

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


if __name__ == "__main__":
    unittest.main()
