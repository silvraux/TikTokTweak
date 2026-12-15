"""Fast repository checks for invariants that should hold before a Theos build."""
from pathlib import Path
import re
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
        for expected in ("PTFYPLayoutEnabledKey", "PTInboxWallpaperOpacityKey", "PTProfileWallpaperOpacityKey", "PTWelcomeShownKey"):
            self.assertIn(expected, export)
        self.assertNotIn("PTInboxWallpaperFilename", export)
        self.assertNotIn("PTProfileWallpaperFilename", export)
        self.assertNotIn("PTProfileMusicFilename", export)
        self.assertNotIn("username", export.lower())
        self.assertNotIn("password", export.lower())

    def test_ci_runs_contract_tests(self):
        workflow = (ROOT / ".github/workflows/build.yml").read_text()
        self.assertIn("python3 -m unittest discover -s tests -v", workflow)


if __name__ == "__main__":
    unittest.main()
