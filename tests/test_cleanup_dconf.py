import os
import stat
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "cleanup-straumr-dconf.sh"
WEATHER = "/usr/share/lipstick-jolla-home-qt5/eventsview/weather/WeatherLoader.qml"
CALENDAR = "/usr/share/lipstick-jolla-home-qt5/eventsview/calendar/CalendarWidgetLoader.qml"
KNOWN_HARBOUR = "/usr/share/harbour-straumr/eventsview/PriceWidget.qml"
KNOWN_LIBSTICK = "/usr/share/lipstick-jolla-home-qt5/eventsview/PriceWidget.qml"


def gvariant(paths):
    return "[" + ", ".join(f"'{path}'" for path in paths) + "]"


class CleanupDconfTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.root = Path(self.temporary.name)
        self.home = self.root / "home"
        self.bin = self.root / "bin"
        self.home.mkdir()
        self.bin.mkdir()
        self.state = self.root / "state"
        self.dconf_log = self.root / "dconf.log"
        self.systemctl_log = self.root / "systemctl.log"
        self.write_marker = self.root / "written"
        self.verify_done = self.root / "verify-done"
        self.write_count = self.root / "write-count"
        self.write_mock(
            "dconf",
            r'''#!/usr/bin/env python3
import os
import sys
from pathlib import Path

state = Path(os.environ["MOCK_DCONF_STATE"])
log = Path(os.environ["MOCK_DCONF_LOG"])
args = sys.argv[1:]
with log.open("a", encoding="utf-8") as handle:
    handle.write(" ".join(args) + "\n")
if not args:
    sys.exit(2)
command = args[0]
if command == "read":
    if os.environ.get("MOCK_DCONF_FAIL_READ"):
        sys.exit(1)
    marker = Path(os.environ["MOCK_DCONF_WRITE_MARKER"])
    verify_done = Path(os.environ["MOCK_DCONF_VERIFY_DONE"])
    if marker.exists() and os.environ.get("MOCK_DCONF_VERIFY_VALUE") and not verify_done.exists():
        verify_done.write_text("1", encoding="utf-8")
        print(os.environ["MOCK_DCONF_VERIFY_VALUE"])
    elif state.exists():
        print(state.read_text(encoding="utf-8"))
    sys.exit(0)
if command == "write":
    count_file = Path(os.environ["MOCK_DCONF_WRITE_COUNT"])
    count = int(count_file.read_text(encoding="utf-8")) + 1 if count_file.exists() else 1
    count_file.write_text(str(count), encoding="utf-8")
    if os.environ.get("MOCK_DCONF_FAIL_WRITE"):
        sys.exit(1)
    if os.environ.get("MOCK_DCONF_FAIL_SECOND_WRITE") and count == 2:
        sys.exit(1)
    state.write_text(args[2], encoding="utf-8")
    Path(os.environ["MOCK_DCONF_WRITE_MARKER"]).write_text("1", encoding="utf-8")
    sys.exit(0)
if command == "dump":
    if os.environ.get("MOCK_DCONF_FAIL_DUMP"):
        sys.exit(1)
    if state.exists():
        print(state.read_text(encoding="utf-8"))
    sys.exit(0)
sys.exit(2)
''',
        )
        self.write_mock(
            "systemctl",
            r'''#!/usr/bin/env python3
import os
import sys
from pathlib import Path

with Path(os.environ["MOCK_SYSTEMCTL_LOG"]).open("a", encoding="utf-8") as handle:
    handle.write(" ".join(sys.argv[1:]) + "\n")
if os.environ.get("MOCK_REQUIRE_RESULT_LOG"):
    if not list(Path(os.environ["HOME"]).glob("straumr-dconf-result-*.log")):
        sys.exit(1)
sys.exit(1 if os.environ.get("MOCK_SYSTEMCTL_FAIL") else 0)
''',
        )

    def tearDown(self):
        self.temporary.cleanup()

    def write_mock(self, name, content):
        path = self.bin / name
        path.write_text(content, encoding="utf-8")
        path.chmod(0o755)

    def run_cleanup(self, value=None, args=(), overrides=None):
        if value is not None:
            self.state.write_text(value, encoding="utf-8")
        env = {key: item for key, item in os.environ.items() if not key.startswith("MOCK_")}
        env.update(
            {
                "PATH": str(self.bin) + os.pathsep + env["PATH"],
                "HOME": str(self.home),
                "MOCK_DCONF_STATE": str(self.state),
                "MOCK_DCONF_LOG": str(self.dconf_log),
                "MOCK_DCONF_WRITE_MARKER": str(self.write_marker),
                "MOCK_DCONF_VERIFY_DONE": str(self.verify_done),
                "MOCK_DCONF_WRITE_COUNT": str(self.write_count),
                "MOCK_SYSTEMCTL_LOG": str(self.systemctl_log),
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

    def writes(self):
        if not self.dconf_log.exists():
            return []
        return [line for line in self.dconf_log.read_text(encoding="utf-8").splitlines() if line.startswith("write ")]

    def restarts(self):
        if not self.systemctl_log.exists():
            return []
        return self.systemctl_log.read_text(encoding="utf-8").splitlines()

    def backups(self):
        return list(self.home.glob("straumr-dconf-backup-*.ini"))

    def result_logs(self):
        return list(self.home.glob("straumr-dconf-result-*.log"))

    def assert_no_changes(self, result):
        self.assertEqual(self.writes(), [])
        self.assertEqual(self.restarts(), [])
        self.assertEqual(self.backups(), [])
        self.assertEqual(self.result_logs(), [])

    def test_missing_key_is_noop(self):
        result = self.run_cleanup()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Ingen kendte Straumr-poster", result.stdout)
        self.assert_no_changes(result)

    def test_empty_list_is_noop(self):
        for value in ("[]", "@as []"):
            with self.subTest(value=value):
                result = self.run_cleanup(value)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assert_no_changes(result)

    def test_system_widgets_are_untouched(self):
        value = gvariant([WEATHER, CALENDAR])
        result = self.run_cleanup(value)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.state.read_text(encoding="utf-8"), value)
        self.assert_no_changes(result)

    def test_known_harbour_entry_is_removed_with_backup(self):
        result = self.run_cleanup(gvariant([WEATHER, CALENDAR, KNOWN_HARBOUR]))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.state.read_text(encoding="utf-8"), gvariant([WEATHER, CALENDAR]))
        self.assertEqual(len(self.writes()), 1)
        self.assertEqual(len(self.backups()), 1)
        self.assertEqual(stat.S_IMODE(self.backups()[0].stat().st_mode), 0o600)
        self.assertEqual(self.restarts(), [])
        self.assertIn("Fjernede poster: 1", result.stdout)
        self.assertEqual(len(self.result_logs()), 1)
        result_log = self.result_logs()[0]
        self.assertEqual(stat.S_IMODE(result_log.stat().st_mode), 0o600)
        log_text = result_log.read_text(encoding="utf-8")
        self.assertIn("Resultat: dconf opdateret og verificeret", log_text)
        self.assertIn("Fjernede poster: 1", log_text)
        self.assertIn(str(self.backups()[0]), log_text)

    def test_only_known_entry_produces_empty_list(self):
        result = self.run_cleanup(gvariant([KNOWN_HARBOUR]))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.state.read_text(encoding="utf-8"), "[]")

    def test_known_libstick_entry_is_removed(self):
        result = self.run_cleanup(gvariant([KNOWN_LIBSTICK, WEATHER]))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.state.read_text(encoding="utf-8"), gvariant([WEATHER]))

    def test_duplicate_known_entries_are_all_removed(self):
        result = self.run_cleanup(gvariant([KNOWN_HARBOUR, WEATHER, KNOWN_HARBOUR, KNOWN_LIBSTICK, CALENDAR]))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.state.read_text(encoding="utf-8"), gvariant([WEATHER, CALENDAR]))
        self.assertIn("Fjernede poster: 3", result.stdout)

    def test_custom_paths_and_spaces_are_preserved(self):
        custom = "/usr/share/My Widget/Widget.qml"
        result = self.run_cleanup(gvariant([custom, KNOWN_HARBOUR, WEATHER]))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.state.read_text(encoding="utf-8"), gvariant([custom, WEATHER]))

    def test_surrounding_whitespace_is_accepted(self):
        value = "[ '" + WEATHER + "', '" + KNOWN_HARBOUR + "', '" + CALENDAR + "' ]"
        result = self.run_cleanup(value)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.state.read_text(encoding="utf-8"), gvariant([WEATHER, CALENDAR]))

    def test_unknown_straumr_path_aborts(self):
        value = gvariant([WEATHER, "/usr/share/other-straumr/Widget.qml", KNOWN_HARBOUR])
        result = self.run_cleanup(value)
        self.assertEqual(result.returncode, 1)
        self.assertEqual(self.state.read_text(encoding="utf-8"), value)
        self.assertIn("Ukendte Straumr-stier", result.stderr)
        self.assert_no_changes(result)

    def test_unknown_straumr_without_known_match_aborts(self):
        value = gvariant(["/usr/share/STRAUMR/Widget.qml"])
        result = self.run_cleanup(value)
        self.assertEqual(result.returncode, 1)
        self.assertEqual(self.state.read_text(encoding="utf-8"), value)
        self.assert_no_changes(result)

    def test_invalid_syntax_aborts(self):
        value = "['" + WEATHER + "',]"
        result = self.run_cleanup(value)
        self.assertEqual(result.returncode, 1)
        self.assertEqual(self.state.read_text(encoding="utf-8"), value)
        self.assert_no_changes(result)

    def test_relative_path_aborts(self):
        result = self.run_cleanup("['relative/path']")
        self.assertEqual(result.returncode, 1)
        self.assert_no_changes(result)

    def test_escape_sequence_aborts(self):
        value = "['/usr/share/bad\\\\path']"
        result = self.run_cleanup(value)
        self.assertEqual(result.returncode, 1)
        self.assertEqual(self.state.read_text(encoding="utf-8"), value)
        self.assert_no_changes(result)

    def test_multiline_value_aborts(self):
        value = "[]\n['" + WEATHER + "']"
        result = self.run_cleanup(value)
        self.assertEqual(result.returncode, 1)
        self.assertEqual(self.state.read_text(encoding="utf-8"), value)
        self.assert_no_changes(result)

    def test_write_failure_preserves_state_and_prevents_restart(self):
        value = gvariant([KNOWN_HARBOUR, WEATHER])
        result = self.run_cleanup(value, ("--genstart",), {"MOCK_DCONF_FAIL_WRITE": "1"})
        self.assertEqual(result.returncode, 1)
        self.assertEqual(self.state.read_text(encoding="utf-8"), value)
        self.assertEqual(len(self.backups()), 1)
        self.assertEqual(self.restarts(), [])

    def test_dump_failure_prevents_write(self):
        value = gvariant([KNOWN_HARBOUR, WEATHER])
        result = self.run_cleanup(value, ("--genstart",), {"MOCK_DCONF_FAIL_DUMP": "1"})
        self.assertEqual(result.returncode, 1)
        self.assertEqual(self.state.read_text(encoding="utf-8"), value)
        self.assertEqual(self.writes(), [])
        self.assertEqual(self.restarts(), [])

    def test_verification_mismatch_rolls_back_and_prevents_restart(self):
        value = gvariant([KNOWN_HARBOUR, WEATHER])
        result = self.run_cleanup(
            value,
            ("--genstart",),
            {"MOCK_DCONF_VERIFY_VALUE": gvariant([WEATHER, "/usr/share/unexpected/Widget.qml"])},
        )
        self.assertEqual(result.returncode, 1)
        self.assertIn("Verifikationen", result.stderr)
        self.assertIn("gendannet og verificeret", result.stderr)
        self.assertEqual(self.state.read_text(encoding="utf-8"), value)
        self.assertEqual(len(self.writes()), 2)
        self.assertEqual(self.restarts(), [])
        self.assertEqual(len(self.backups()), 1)
        self.assertEqual(self.result_logs(), [])

    def test_verification_parse_failure_rolls_back(self):
        value = gvariant([KNOWN_HARBOUR, WEATHER])
        result = self.run_cleanup(
            value,
            ("--genstart",),
            {"MOCK_DCONF_VERIFY_VALUE": "ikke-en-liste"},
        )
        self.assertEqual(result.returncode, 1)
        self.assertIn("fortolkes efter skrivning", result.stderr)
        self.assertEqual(self.state.read_text(encoding="utf-8"), value)
        self.assertEqual(self.restarts(), [])

    def test_rollback_failure_is_reported_with_backup(self):
        value = gvariant([KNOWN_HARBOUR, WEATHER])
        result = self.run_cleanup(
            value,
            ("--genstart",),
            {
                "MOCK_DCONF_VERIFY_VALUE": gvariant([WEATHER, "/usr/share/unexpected/Widget.qml"]),
                "MOCK_DCONF_FAIL_SECOND_WRITE": "1",
            },
        )
        self.assertEqual(result.returncode, 1)
        self.assertIn("Rollback kunne ikke verificeres", result.stderr)
        self.assertIn(str(self.backups()[0]), result.stderr)
        self.assertEqual(self.state.read_text(encoding="utf-8"), gvariant([WEATHER]))
        self.assertEqual(self.restarts(), [])
        self.assertEqual(self.result_logs(), [])

    def test_restart_success(self):
        result = self.run_cleanup(
            gvariant([WEATHER, KNOWN_HARBOUR, CALENDAR]),
            ("--genstart",),
            {"MOCK_REQUIRE_RESULT_LOG": "1"},
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(self.state.read_text(encoding="utf-8"), gvariant([WEATHER, CALENDAR]))
        self.assertEqual(self.restarts(), ["--user restart lipstick"])
        self.assertIn("Lipstick er genstartet", result.stdout)
        self.assertEqual(len(self.result_logs()), 1)

    def test_restart_failure_is_reported(self):
        result = self.run_cleanup(
            gvariant([KNOWN_HARBOUR, WEATHER]),
            ("--genstart",),
            {"MOCK_SYSTEMCTL_FAIL": "1"},
        )
        self.assertEqual(result.returncode, 1)
        self.assertEqual(self.state.read_text(encoding="utf-8"), gvariant([WEATHER]))
        self.assertEqual(self.restarts(), ["--user restart lipstick"])
        self.assertIn("dconf er ændret", result.stderr)

    def test_invalid_argument(self):
        result = self.run_cleanup(gvariant([KNOWN_HARBOUR]), ("--unknown",))
        self.assertEqual(result.returncode, 2)
        self.assert_no_changes(result)

    def test_read_failure(self):
        result = self.run_cleanup(gvariant([KNOWN_HARBOUR]), overrides={"MOCK_DCONF_FAIL_READ": "1"})
        self.assertEqual(result.returncode, 1)
        self.assert_no_changes(result)


if __name__ == "__main__":
    unittest.main()
