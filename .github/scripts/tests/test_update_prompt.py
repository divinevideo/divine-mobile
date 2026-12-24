"""The marker that makes older apps ask to update survives every release."""
import json
import re
import tempfile
import unittest
from pathlib import Path

import release_train_fakes  # noqa: F401  (puts mobile/scripts on the path)
from release_train.update_prompt import CONFIG, minimum_version, same_notes, with_marker

ROOT = Path(__file__).resolve().parents[3]
APP_CONSTANTS = ROOT / "mobile/packages/app_version_client/lib/src/app_version_constants.dart"


class UpdatePromptTest(unittest.TestCase):
    def read(self, document):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "update-prompt.json"
            path.write_text(json.dumps(document))
            return minimum_version(path)

    def test_committed_file_is_readable(self):
        self.assertTrue(CONFIG.is_file())
        minimum_version()

    def test_reads_a_version_or_none(self):
        self.assertIsNone(self.read({"schema_version": 1, "minimum_version": None}))
        self.assertEqual(self.read({"schema_version": 1, "minimum_version": "1.0.45"}), "1.0.45")

    def test_refuses_a_typo(self):
        for document in ([], {"schema_version": 1}, {"schema_version": 2, "minimum_version": None},
                         {"schema_version": 1, "minimum_version": "v1.0.45"},
                         {"schema_version": 1, "minimum_version": "1.0"},
                         {"schema_version": 1, "minimum_version": 1}):
            with self.subTest(document=document), self.assertRaises(ValueError):
                self.read(document)

    def test_released_apps_find_the_version_in_the_marker(self):
        pattern = re.search(r"minimumVersionPattern = RegExp\(\s*r'([^']+)'",
                            APP_CONSTANTS.read_text()).group(1)
        body = with_marker("Notes\n", "1.0.45", "1.0.45")
        self.assertEqual(re.search(pattern, body).group(1), "1.0.45")

    def test_compares_versions_as_numbers(self):
        self.assertIn("minimum_version", with_marker("Notes", "1.0.100", "1.0.45"))
        self.assertEqual(with_marker("Notes", "1.0.9", "1.0.45"), "Notes")

    def test_only_the_marker_may_differ(self):
        body = "Notes\n\nBuild source: `abc`.\n"
        marked = "Notes\r\n\r\n<!-- minimum_version: 1.0.45 -->\r\n\r\nBuild source: `abc`."
        self.assertTrue(same_notes(body, marked))
        self.assertTrue(same_notes(marked.replace("1.0.45", "1.0.46"), marked))
        self.assertFalse(same_notes(body, marked.replace("Notes", "Other notes")))


if __name__ == "__main__":
    unittest.main()
