"""Route EC2 Ubuntu mirrors through the official HTTPS archive for CI setup."""

import argparse
from pathlib import Path
import re


EC2_ARCHIVE_URI = re.compile(
    rb"(?<!\S)https?://[a-z0-9-]+\.ec2\.archive\.ubuntu\.com/ubuntu/?(?=\s|$)"
)
DIRECT_ARCHIVE_URI = re.compile(
    rb"(?<!\S)https?://(?:azure\.)?archive\.ubuntu\.com/ubuntu/?(?=\s|$)"
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sources", type=Path, nargs="+")
    parser.add_argument(
        "--mirror-list", type=Path,
        help="Route direct Ubuntu archives through this list and normalize its EC2 entries.",
    )
    args = parser.parse_args()
    if args.mirror_list:
        args.sources.append(args.mirror_list)
    for source in args.sources:
        original = source.read_bytes()
        updated = EC2_ARCHIVE_URI.sub(
            b"https://archive.ubuntu.com/ubuntu/", original
        )
        if args.mirror_list and source != args.mirror_list:
            # A direct URI bypasses the list, so changing it on retry would
            # leave apt downloading from the same archive.
            updated = DIRECT_ARCHIVE_URI.sub(
                b"mirror+file:" + bytes(args.mirror_list), updated
            )
        if updated != original:
            source.write_bytes(updated)


if __name__ == "__main__":
    main()
