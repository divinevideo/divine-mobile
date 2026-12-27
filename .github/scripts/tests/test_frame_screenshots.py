import contextlib
import importlib.util
import io
import re
import tempfile
import unittest
from pathlib import Path
from unittest import mock


REPO_ROOT = Path(__file__).resolve().parents[3]
FASTLANE_DIR = REPO_ROOT / "mobile" / "ios" / "fastlane"
SCRIPT_PATH = FASTLANE_DIR / "frame_screenshots.py"
UITEST_PATH = (
    REPO_ROOT / "mobile" / "ios" / "DivineUITests" / "DivineScreenshots.swift"
)


def load_frame_screenshots_module():
    spec = importlib.util.spec_from_file_location(
        "frame_screenshots", SCRIPT_PATH
    )
    assert spec is not None and spec.loader is not None
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def write_strings(path: Path, entries: dict[str, str]) -> None:
    lines = [f'"{key}" = "{value}";\n' for key, value in entries.items()]
    path.write_text("".join(lines), encoding="utf-8")


class FrameScreenshotsValidationTest(unittest.TestCase):
    def setUp(self) -> None:
        self.module = load_frame_screenshots_module()
        self.temp_dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp_dir.cleanup)
        self.root = Path(self.temp_dir.name)
        self.locale_dir = self.root / "en-US"
        self.locale_dir.mkdir()

        keywords = {name: f"Headline {name}" for name, _ in self.module.SLIDES}
        titles = {
            name: f"Subhead {name}"
            for name, _ in self.module.SLIDES
            if name != "03_creator_post"
        }
        write_strings(self.locale_dir / "keyword.strings", keywords)
        write_strings(self.locale_dir / "title.strings", titles)

    def create_required_captures(self, device: str = "iPhone 16 Pro Max") -> None:
        for _, src in self.module.SLIDES:
            if src is not None:
                (self.locale_dir / f"{device}-{src}.png").write_bytes(b"fake")

    def run_main_stubbed(self) -> tuple[int, str, str, list[str]]:
        rendered: list[str] = []

        def fake_build_captured(shot_path, out_path, device, headline, subhead):
            rendered.append(Path(out_path).name)
            Path(out_path).write_bytes(b"framed")

        def fake_build_endcard(out_path, device, headline, subhead):
            rendered.append(Path(out_path).name)
            Path(out_path).write_bytes(b"framed")

        stdout = io.StringIO()
        stderr = io.StringIO()
        with (
            mock.patch.object(
                self.module, "build_captured", side_effect=fake_build_captured
            ),
            mock.patch.object(
                self.module, "build_endcard", side_effect=fake_build_endcard
            ),
            contextlib.redirect_stdout(stdout),
            contextlib.redirect_stderr(stderr),
        ):
            code = self.module.main(str(self.root))
        return code, stdout.getvalue(), stderr.getvalue(), rendered

    def test_rejects_unmapped_device_screenshot_before_rendering(self) -> None:
        self.create_required_captures()
        (
            self.locale_dir / "iPhone 16 Pro Max-10_new_screen.png"
        ).write_bytes(b"fake")

        code, _, stderr, rendered = self.run_main_stubbed()

        self.assertNotEqual(code, 0)
        self.assertIn(
            "Missing SLIDES entry for screenshot: 10_new_screen.png", stderr
        )
        self.assertEqual(rendered, [])
        self.assertEqual(list(self.locale_dir.glob("*_framed.png")), [])

    def test_rejects_unmapped_bare_numbered_screenshot_before_rendering(
        self,
    ) -> None:
        self.create_required_captures()
        (self.locale_dir / "09_endcard.png").write_bytes(b"fake")

        code, _, stderr, rendered = self.run_main_stubbed()

        self.assertNotEqual(code, 0)
        self.assertIn(
            "Missing SLIDES entry for screenshot: 09_endcard.png", stderr
        )
        self.assertEqual(rendered, [])

    def test_allows_explicitly_excluded_09_share_capture(self) -> None:
        self.create_required_captures()
        (self.locale_dir / "iPhone 16 Pro Max-09_share.png").write_bytes(
            b"fake"
        )

        code, _, stderr, rendered = self.run_main_stubbed()

        self.assertEqual(code, 0, stderr)
        self.assertEqual(len(rendered), len(self.module.SLIDES))
        self.assertNotIn("iPhone 16 Pro Max-09_share_framed.png", rendered)

    def test_ignores_existing_framed_outputs_on_rerun(self) -> None:
        self.create_required_captures()
        (
            self.locale_dir / "iPhone 16 Pro Max-01_classics_framed.png"
        ).write_bytes(b"old")
        (
            self.locale_dir / "iPhone 16 Pro Max-09_endcard_framed.png"
        ).write_bytes(b"old")

        code, _, stderr, rendered = self.run_main_stubbed()

        self.assertEqual(code, 0, stderr)
        self.assertEqual(len(rendered), len(self.module.SLIDES))

    def test_rejects_missing_required_capture_before_rendering(self) -> None:
        self.create_required_captures()
        (self.locale_dir / "iPhone 16 Pro Max-08_editor.png").unlink()

        code, _, stderr, rendered = self.run_main_stubbed()

        self.assertNotEqual(code, 0)
        self.assertIn("missing 08_editor.png", stderr)
        self.assertEqual(rendered, [])
        self.assertEqual(list(self.locale_dir.glob("*_framed.png")), [])

    def test_rejects_missing_headline_before_rendering(self) -> None:
        self.create_required_captures()
        keywords = {
            name: f"Headline {name}"
            for name, _ in self.module.SLIDES
            if name != "08_editor"
        }
        write_strings(self.locale_dir / "keyword.strings", keywords)

        code, _, stderr, rendered = self.run_main_stubbed()

        self.assertNotEqual(code, 0)
        self.assertIn("missing headline", stderr)
        self.assertEqual(rendered, [])
        self.assertEqual(list(self.locale_dir.glob("*_framed.png")), [])

    def test_rejects_unmapped_capture_in_later_locale_before_rendering_any(
        self,
    ) -> None:
        self.create_required_captures()
        fr_dir = self.root / "fr-FR"
        fr_dir.mkdir()
        keywords = {name: f"Titre {name}" for name, _ in self.module.SLIDES}
        write_strings(fr_dir / "keyword.strings", keywords)
        for _, src in self.module.SLIDES:
            if src is not None:
                (fr_dir / f"iPhone 16 Pro Max-{src}.png").write_bytes(b"fake")
        (fr_dir / "iPhone 16 Pro Max-10_extra.png").write_bytes(b"fake")

        code, _, stderr, rendered = self.run_main_stubbed()

        self.assertNotEqual(code, 0)
        self.assertIn(
            "fr-FR/iPhone 16 Pro Max-10_extra.png: "
            "Missing SLIDES entry for screenshot: 10_extra.png",
            stderr,
        )
        self.assertEqual(rendered, [])
        self.assertEqual(list(self.locale_dir.glob("*_framed.png")), [])

    def test_parses_hyphenated_device_names_cleanly(self) -> None:
        self.create_required_captures(device="iPad Pro 13-inch (M5)")

        code, _, stderr, rendered = self.run_main_stubbed()

        self.assertEqual(code, 0, stderr)
        self.assertIn("iPad Pro 13-inch (M5)-01_classics_framed.png", rendered)
        self.assertEqual(len(rendered), len(self.module.SLIDES))

    def test_slides_cover_every_snapshot_in_divine_screenshots_swift(
        self,
    ) -> None:
        swift_source = UITEST_PATH.read_text(encoding="utf-8")
        captured = set(re.findall(r'\bsnapshot\(\s*"([^"]+)"\s*\)', swift_source))
        self.assertTrue(captured, "Expected snapshot(...) calls in DivineScreenshots.swift")

        configured = {src for _, src in self.module.SLIDES if src is not None}
        excluded = set(getattr(self.module, "EXCLUDED_CAPTURES", ()))
        unmapped = sorted(captured - configured - excluded)
        self.assertEqual(
            unmapped,
            [],
            f"DivineScreenshots.swift captures missing from SLIDES: {unmapped}",
        )


if __name__ == "__main__":
    unittest.main()
