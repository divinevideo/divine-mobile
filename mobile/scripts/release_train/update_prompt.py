"""The marker in a GitHub release body that makes older apps ask to update.

Released apps read it from the Latest release: below `minimum_version` they show
a dialog that comes back daily but can be closed. release-notes/update-prompt.json
holds the version, so every automatic release carries the marker on.
"""
from __future__ import annotations

import json
import re
from pathlib import Path

CONFIG = Path(__file__).resolve().parents[3] / "release-notes" / "update-prompt.json"

_VERSION = re.compile(r"(?:0|[1-9][0-9]*)(?:\.(?:0|[1-9][0-9]*)){2}")
_MARKER = re.compile(r"\n*<!--[ \t]*minimum_version:[^\n]*?-->")


def _parts(version):
    return tuple(int(part) for part in version.split("."))


def minimum_version(path=CONFIG):
    """The version older apps should ask to leave, or None for no such prompt."""
    document = json.loads(path.read_text())
    if (not isinstance(document, dict) or document.get("schema_version") != 1
            or "minimum_version" not in document):
        raise ValueError(f"{path.name} is malformed")
    version = document["minimum_version"]
    if version is not None and not (isinstance(version, str) and _VERSION.fullmatch(version)):
        raise ValueError(f"{path.name} needs minimum_version as X.Y.Z or null")
    return version


def with_marker(body, release_version, minimum):
    """`body` with the marker, unless this release is itself below `minimum`."""
    if minimum is None or _parts(release_version) < _parts(minimum):
        return body
    return f"{body.rstrip()}\n\n<!-- minimum_version: {minimum} -->\n"


def same_notes(first, second):
    """Whether two bodies say the same to a reader.

    The marker is not part of that: it may change between an interrupted
    publication and its retry, or be added to a published release by hand.
    """
    def normalized(body):
        return _MARKER.sub("", body.replace("\r\n", "\n")).strip()

    return normalized(first) == normalized(second)
