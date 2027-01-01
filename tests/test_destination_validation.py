import os
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "validate-straumr-destination.sh"
PAGER_PATH = "/usr/share/harbour-straumr/qml/components/PriceGraphPager.qml"


class DestinationValidationTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.root = Path(self.temporary.name)
        self.bin = self.root / "bin"
        self.home = self.root / "home"
        self.bin.mkdir()
        self.home.mkdir()
        self.rpm_source = self.root / "source.rpm"
        self.rpm_source.write_bytes(b"test rpm")
        self.remote_copy = self.root / "remote.rpm"
        self.install_marker = self.root / "installed"
        self.gh_log = self.root / "gh.log"
        self.scp_log = self.root / "scp.log"
        self.ssh_log = self.root / "ssh.log"
        self.write_mock(
            "gh",
            r'''#!/usr/bin/env python3
import os
import shutil
import sys
from pathlib import Path

args = sys.argv[1:]
with Path(os.environ["MOCK_GH_LOG"]).open("a", encoding="utf-8") as handle:
    handle.write(" ".join(args) + "\n")
if args[:2] == ["auth", "status"]:
    sys.exit(1 if os.environ.get("MOCK_GH_AUTH_FAIL") else 0)
if args[:2] == ["pr", "view"]:
    print(os.environ.get("MOCK_BRANCH", "vibe/grafstrygning-f7f3fd"))
    sys.exit(0)
if args[:2] == ["run", "list"]:
    if not os.environ.get("MOCK_NO_SUCCESSFUL_RUN"):
        print(os.environ.get("MOCK_RESOLVED_RUN_ID", "53171304725"))
    sys.exit(0)
if args[:2] == ["run", "download"]:
    if os.environ.get("MOCK_GH_DOWNLOAD_FAIL"):
        sys.exit(1)
    directory = Path(args[args.index("--dir") + 1])
    directory.mkdir(parents=True, exist_ok=True)
    target = directory / "harbour-straumr-2.0.4-1.aarch64.rpm"
    shutil.copyfile(os.environ["MOCK_RPM_SOURCE"], target)
    if os.environ.get("MOCK_TWO_RPMS"):
        shutil.copyfile(os.environ["MOCK_RPM_SOURCE"], directory / "second.rpm")
    sys.exit(0)
sys.exit(2)
''',
        )
        self.write_mock(
            "scp",
            r'''#!/usr/bin/env python3
import os
import shutil
import sys
from pathlib import Path

args = sys.argv[1:]
with Path(os.environ["MOCK_SCP_LOG"]).open("a", encoding="utf-8") as handle:
    handle.write(" ".join(args) + "\n")
if os.environ.get("MOCK_SCP_FAIL"):
    sys.exit(1)
shutil.copyfile(args[-2], os.environ["MOCK_REMOTE_COPY"])
''',
        )
        self.write_mock(
            "ssh",
            r'''#!/usr/bin/env python3
import hashlib
import os
import sys
from pathlib import Path

args = sys.argv[1:]
if args and args[0] == "-t":
    args = args[1:]
destination = args[0]
command = args[1]
with Path(os.environ["MOCK_SSH_LOG"]).open("a", encoding="utf-8") as handle:
    handle.write(destination + " " + command + "\n")
if command.startswith("command -v rpm"):
    sys.exit(1 if os.environ.get("MOCK_SSH_PREREQ_FAIL") else 0)
if command.startswith("mktemp "):
    print("/tmp/straumr-destination-1234")
    sys.exit(0)
if command.startswith("sha256sum "):
    if os.environ.get("MOCK_REMOTE_SHA_MISMATCH"):
        print("0" * 64)
    else:
        print(hashlib.sha256(Path(os.environ["MOCK_REMOTE_COPY"]).read_bytes()).hexdigest())
    sys.exit(0)
if command.startswith("rpm -qp --qf '%{ARCH}'"):
    print(os.environ.get("MOCK_CANDIDATE_ARCH", "aarch64"))
    sys.exit(0)
if command.startswith("rpm -qpl "):
    if not os.environ.get("MOCK_OMIT_PAGER"):
        print("/usr/share/harbour-straumr/qml/components/PriceGraphPager.qml")
    sys.exit(0)
if command.startswith("rpm -qp --qf '%{VERSION}-%{RELEASE}'"):
    print(os.environ.get("MOCK_CANDIDATE_VERSION", "2.0.4-1"))
    sys.exit(0)
if command.startswith("devel-su "):
    if os.environ.get("MOCK_INSTALL_FAIL"):
        sys.exit(1)
    Path(os.environ["MOCK_INSTALL_MARKER"]).write_text("installed", encoding="utf-8")
    sys.exit(0)
if command.startswith("rpm -q --qf '%{ARCH}'"):
    print(os.environ.get("MOCK_INSTALLED_ARCH", os.environ.get("MOCK_CANDIDATE_ARCH", "aarch64")))
    sys.exit(0)
if command.startswith("rpm -q --qf '%{VERSION}-%{RELEASE}'"):
    print(os.environ.get("MOCK_INSTALLED_VERSION", os.environ.get("MOCK_CANDIDATE_VERSION", "2.0.4-1")))
    sys.exit(0)
if command.startswith("rpm -ql "):
    if Path(os.environ["MOCK_INSTALL_MARKER"]).exists() and not os.environ.get("MOCK_OMIT_PAGER"):
        print("/usr/share/harbour-straumr/qml/components/PriceGraphPager.qml")
        sys.exit(0)
    sys.exit(1)
if command.startswith("rm -f "):
    sys.exit(0)
print("Ukendt ssh-kommando: " + command, file=sys.stderr)
sys.exit(2)
''',
        )

    def tearDown(self):
        self.temporary.cleanup()

    def write_mock(self, name, content):
        path = self.bin / name
        path.write_text(content, encoding="utf-8")
        path.chmod(0o755)

    def run_script(self, args=(), overrides=None):
        env = {
            key: value
            for key, value in os.environ.items()
            if not key.startswith("MOCK_") and not key.startswith("STRAUMR_")
        }
        env.update(
            {
                "PATH": str(self.bin) + os.pathsep + env["PATH"],
                "HOME": str(self.home),
                "MOCK_RPM_SOURCE": str(self.rpm_source),
                "MOCK_REMOTE_COPY": str(self.remote_copy),
                "MOCK_INSTALL_MARKER": str(self.install_marker),
                "MOCK_GH_LOG": str(self.gh_log),
                "MOCK_SCP_LOG": str(self.scp_log),
                "MOCK_SSH_LOG": str(self.ssh_log),
            }
        )
        if overrides:
            env.update(overrides)
        return subprocess.run(
            ["sh", str(SCRIPT), *args],
            capture_output=True,
            encoding="utf-8",
            env=env,
            timeout=10,
            check=False,
        )

    def read_log(self, path):
        return path.read_text(encoding="utf-8") if path.exists() else ""

    def test_default_download_transfer_install_and_verify(self):
        result = self.run_script()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue(self.install_marker.exists())
        self.assertIn("Installation og pakkeverifikation er bestået", result.stdout)
        self.assertIn("Den fysiske validering", result.stdout)
        self.assertIn("run download 53171304725", self.read_log(self.gh_log))
        self.assertIn("--name rpms-aarch64", self.read_log(self.gh_log))
        self.assertIn("defaultuser@JollaPhone2026.local", self.read_log(self.scp_log))
        self.assertIn("devel-su rpm -Uvh --replacepkgs", self.read_log(self.ssh_log))
        self.assertIn("rm -f '/tmp/straumr-destination-1234'", self.read_log(self.ssh_log))

    def test_missing_successful_run_aborts_before_download(self):
        result = self.run_script(overrides={"MOCK_NO_SUCCESSFUL_RUN": "1"})
        self.assertEqual(result.returncode, 1)
        self.assertIn("Intet gyldigt CI-run-id", result.stderr)
        self.assertNotIn("run download", self.read_log(self.gh_log))
        self.assertEqual(self.read_log(self.scp_log), "")

    def test_custom_destination_and_run_id(self):
        result = self.run_script(("defaultuser@example.test", "12345"))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("run download 12345", self.read_log(self.gh_log))
        self.assertIn("defaultuser@example.test", self.read_log(self.scp_log))
        self.assertIn("CI-run: 12345", result.stdout)

    def test_wrong_candidate_architecture_aborts_before_install(self):
        result = self.run_script(overrides={"MOCK_CANDIDATE_ARCH": "armv7hl"})
        self.assertEqual(result.returncode, 1)
        self.assertIn("Forkert arkitektur", result.stderr)
        self.assertFalse(self.install_marker.exists())

    def test_checksum_mismatch_aborts_before_install(self):
        result = self.run_script(overrides={"MOCK_REMOTE_SHA_MISMATCH": "1"})
        self.assertEqual(result.returncode, 1)
        self.assertIn("SHA-256", result.stderr)
        self.assertFalse(self.install_marker.exists())

    def test_missing_pager_aborts_before_install(self):
        result = self.run_script(overrides={"MOCK_OMIT_PAGER": "1"})
        self.assertEqual(result.returncode, 1)
        self.assertIn("PriceGraphPager.qml", result.stderr)
        self.assertFalse(self.install_marker.exists())

    def test_install_failure_is_reported(self):
        result = self.run_script(overrides={"MOCK_INSTALL_FAIL": "1"})
        self.assertEqual(result.returncode, 1)
        self.assertIn("Installationen mislykkedes", result.stderr)
        self.assertNotIn("Installation og pakkeverifikation er bestået", result.stdout)

    def test_multiple_rpms_abort_before_transfer(self):
        result = self.run_script(overrides={"MOCK_TWO_RPMS": "1"})
        self.assertEqual(result.returncode, 1)
        self.assertIn("Forventede ét RPM", result.stderr)
        self.assertEqual(self.read_log(self.scp_log), "")

    def test_ssh_prerequisites_are_checked_before_transfer(self):
        result = self.run_script(overrides={"MOCK_SSH_PREREQ_FAIL": "1"})
        self.assertEqual(result.returncode, 1)
        self.assertIn("Developer Mode", result.stderr)
        self.assertEqual(self.read_log(self.scp_log), "")

    def test_github_authentication_is_required(self):
        result = self.run_script(overrides={"MOCK_GH_AUTH_FAIL": "1"})
        self.assertEqual(result.returncode, 1)
        self.assertIn("gh auth login", result.stderr)
        self.assertEqual(self.read_log(self.scp_log), "")

    def test_installed_version_mismatch_is_reported(self):
        result = self.run_script(overrides={"MOCK_INSTALLED_VERSION": "2.0.3-1"})
        self.assertEqual(result.returncode, 1)
        self.assertIn("Versionskontrol afviger", result.stderr)
        self.assertTrue(self.install_marker.exists())


if __name__ == "__main__":
    unittest.main()
