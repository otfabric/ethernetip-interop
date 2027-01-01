#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Nothing writes a tag of the registry but the two scripts that never replace one, and `:latest`."""

import re
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ALLOWED = {"scripts/push-image.sh", "scripts/join-images.sh"}
WRITES = re.compile(r"\bdocker\b[^;|&]* push(?= |$|;)|imagetools create\b|--push\b|type=registry|\bpush\b *[:=] *[\"']?true\b|\b(crane|skopeo|oras|regctl|podman)\b.*\b(push|copy|cp|tag)\b")
LATEST = 'scripts/retry.sh docker buildx imagetools create --tag "${IMAGE}:latest" "${IMAGE}@${digest}"'  # the whole command


def writes(path):
    """The commands of a file that write to a registry, each on one line, without comments."""
    text = path.read_text().replace("\\\n", " ")
    lines = (" ".join(line.split()) for line in text.splitlines())
    return [line for line in lines if not line.startswith("#") and WRITES.search(line) and line != LATEST]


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

    def test_what_it_sees(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "x.sh"
            for line in ("docker push r/x:v1", "docker image push r/x:v1", "docker manifest push r/x:v1", "docker compose push", "docker buildx build --push .",
                         "docker buildx build --output=type=image,name=r/x:v1,push=true .", "push: true", 'push: "true"', "docker buildx imagetools create \\\n  --tag r/x:v1 r/x:b1",
                         "docker push r/x:v1; " + LATEST, LATEST + "; docker push r/x:v1", "crane --insecure push a r/x:v1"):
                with self.subTest(line):
                    path.write_text(line + "\n")
                    self.assertEqual(len(writes(path)), 1)
            for line in ("# docker push r/x:v1", "  " + LATEST, "docker pull r/x:v1", "git push origin main"):
                with self.subTest(line):
                    path.write_text(line + "\n")
                    self.assertEqual(writes(path), [])


if __name__ == "__main__":
    unittest.main()
