import os
import stat
import subprocess
import tempfile
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "scripts/package-stage.sh"


def release_binary(directory: Path) -> None:
    directory.mkdir(parents=True)
    binary = directory / "skwd-wall"
    binary.write_text("#!/bin/sh\nexit 0\n", encoding="utf-8")
    binary.chmod(0o755)


class PackageStageTests(unittest.TestCase):
    def test_stage_includes_launcher_metadata_and_licenses(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            binaries = root / "release"
            destination = root / "stage"
            release_binary(binaries)
            environment = {**os.environ, "SKWD_WALL_BIN_DIR": str(binaries)}

            subprocess.run(
                ["sh", str(SCRIPT), str(destination)],
                cwd=root,
                env=environment,
                check=True,
                capture_output=True,
                text=True,
            )

            binary = destination / "usr/bin/skwd-wall-v2"
            self.assertEqual(stat.S_IMODE(binary.stat().st_mode), 0o755)
            self.assertTrue(
                (destination / "usr/share/applications/skwd-wall-v2.desktop").is_file()
            )
            self.assertTrue(
                (
                    destination
                    / "usr/share/metainfo/org.skwd.wall.v2.metainfo.xml"
                ).is_file()
            )
            for license in (ROOT / "LICENSES").glob("*.txt"):
                installed = (
                    destination
                    / "usr/share/licenses/skwd-wall-v2/third-party"
                    / license.name
                )
                self.assertEqual(installed.read_bytes(), license.read_bytes())

    def test_missing_binary_fails_before_creating_destination(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            binaries = root / "release"
            binaries.mkdir()
            destination = root / "stage"
            environment = {**os.environ, "SKWD_WALL_BIN_DIR": str(binaries)}

            result = subprocess.run(
                ["sh", str(SCRIPT), str(destination)],
                cwd=root,
                env=environment,
                check=False,
                capture_output=True,
                text=True,
            )

            self.assertNotEqual(result.returncode, 0)
            self.assertIn("skwd-wall", result.stderr)
            self.assertFalse(destination.exists())


if __name__ == "__main__":
    unittest.main()
