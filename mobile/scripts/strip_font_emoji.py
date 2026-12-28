#!/usr/bin/env python3
# /// script
# requires-python = ">=3.10"
# dependencies = ["fonttools==4.69.1"]
# ///
"""Remove emoji from bundled fonts, so the phone's emoji font draws them.

Inter has its own one-color glyphs for some emoji, such as the red heart. The
text engine asks the emoji font only for characters the text font lacks, so
those emoji took the text color: a red heart was white in dark mode.

Only the character map changes; glyphs, metrics and every other table stay as
they are. Run from mobile/ after updating a font:

    uv run scripts/strip_font_emoji.py assets/fonts/Inter-*.ttf

test/assets/font_asset_integrity_test.dart fails while a font has emoji.
"""

import sys

from fontTools.ttLib import TTFont

# The emoji Inter 4.001 draws itself. It keeps the arrows and the small square,
# which people also type as text ("A ↔ B"): without a glyph in the font, those
# would turn into colored boxes too.
EMOJI = frozenset("‼⁉⏏Ⓜ▶◀☀♥⚠❤⬆⬜")


def strip(path: str) -> int:
    font = TTFont(path, recalcBBoxes=False, recalcTimestamp=False)
    removed = set()
    for table in font["cmap"].tables:
        for character in EMOJI:
            if table.cmap.pop(ord(character), None) is not None:
                removed.add(character)
    if removed:
        font.save(path, reorderTables=None)
    return len(removed)


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(f"usage: {sys.argv[0]} FONT...")
    for font_path in sys.argv[1:]:
        print(f"{font_path}: removed {strip(font_path)} emoji")
