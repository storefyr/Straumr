import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(relative):
    return (ROOT / relative).read_text(encoding="utf-8")


class VersionDisplayTests(unittest.TestCase):
    def test_version_sources_match(self):
        packaging = read("rpm/harbour-straumr.yaml")
        match = re.search(r"^Version:\s*(\S+)\s*$", packaging, re.M)
        self.assertIsNotNone(match)
        version = match.group(1)
        project = read("harbour-straumr.pro")
        self.assertRegex(project, rf"(?m)^VERSION\s*=\s*{re.escape(version)}\s*$")
        self.assertIn("DEFINES += STRAUMR_VERSION=$$VERSION", project)
        self.assertRegex(
            read("rpm/harbour-straumr.spec"),
            rf"(?m)^Version:\s+{re.escape(version)}\s*$",
        )
        self.assertIn(f'VERSION="${{1:-{version}}}"', read("update-straumr.sh"))

    def test_application_exposes_version(self):
        source = read("src/harbour-straumr.cpp")
        self.assertIn(
            "app->setApplicationVersion(QString::fromLatin1(STRAUMR_STRINGIFY(STRAUMR_VERSION)));",
            source,
        )
        self.assertIn(
            'view->rootContext()->setContextProperty("straumrVersion", app->applicationVersion());',
            source,
        )

    def test_footer_binds_version(self):
        for relative in ("qml/pages/MainPage.qml", "qml/cover/CoverPage.qml"):
            with self.subTest(relative=relative):
                source = read(relative)
                self.assertIn("id: footer", source)
                footer = source.split("id: footer", 1)[1]
                self.assertIn('qsTr("Straumr ") + straumrVersion', footer)

    def test_main_content_reserves_footer_space(self):
        source = read("qml/pages/MainPage.qml")
        self.assertIn("bottom: footer.top", source)


if __name__ == "__main__":
    unittest.main()
