#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Nothing writes a tag of the registry but the two scripts that never replace one, and `:latest`."""

import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ALLOWED = {"scripts/push-image.sh", "scripts/join-images.sh"}
WRITES = re.compile(r"docker (image )?push\b|imagetools create\b|--push\b|type=registry|\bpush: *true\b|\b(crane|skopeo|oras) (push|copy|cp|tag)\b")
LATEST = re.compile(r'imagetools create --tag "\$\{IMAGE\}:latest" "\$\{IMAGE\}@\$\{digest\}"$')


def writes(path):
    """The commands of a file that write to a registry, each on one line, without comments."""
    text = path.read_text().replace("\\\n", " ")
    lines = (" ".join(line.split()) for line in text.splitlines())
    return [line for line in lines if not line.startswith("#") and WRITES.search(line) and not LATEST.search(line)]


class PublishedTags(unittest.TestCase):
    def test_only_the_scripts_write(self):
        files = [p for pattern in (".github/**/*.yml", ".github/**/*.yaml", "**/Makefile", "**/*.sh", "**/*.mk") for p in ROOT.glob(pattern)]
        names = {p.relative_to(ROOT).as_posix() for p in files}
        self.assertLessEqual(ALLOWED | {"Makefile", ".github/workflows/release.yml"}, names)
        self.assertTrue(any(n.startswith(".github/workflows/own-") for n in names))
        for path in files:
            name = path.relative_to(ROOT).as_posix()
            with self.subTest(name):
                if name in ALLOWED:
                    self.assertTrue(writes(path), "the check does not see what this script does")
                else:
                    self.assertEqual(writes(path), [])


if __name__ == "__main__":
    unittest.main()
