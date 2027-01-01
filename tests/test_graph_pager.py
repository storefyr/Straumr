import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(relative):
    return (ROOT / relative).read_text(encoding="utf-8")


class GraphPagerTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.pager = read("qml/components/PriceGraphPager.qml")
        cls.graph = read("qml/components/PriceGraph.qml")
        cls.main = read("qml/pages/MainPage.qml")
        cls.cover = read("qml/cover/CoverPage.qml")

    def test_main_page_uses_one_graph_pager(self):
        self.assertEqual(self.main.count("PriceGraphPager {"), 1)
        self.assertNotIn("PriceGraph {", self.main)

    def test_pager_snaps_horizontally_to_full_width_pages(self):
        for source in (
            "orientation: ListView.Horizontal",
            "flickableDirection: Flickable.HorizontalFlick",
            "snapMode: ListView.SnapOneItem",
            "highlightRangeMode: ListView.StrictlyEnforceRange",
            "boundsBehavior: Flickable.StopAtBounds",
            "width: pager.width",
        ):
            with self.subTest(source=source):
                self.assertIn(source, self.pager)
        self.assertIn("Math.round(contentX / width)", self.pager)

    def test_inner_graph_scrolling_is_disabled_only_in_pager(self):
        self.assertIn("property bool scrollEnabled: true", self.graph)
        self.assertIn("interactive: root.scrollEnabled", self.graph)
        self.assertIn("onScrollEnabledChanged: updateBarWidth()", self.graph)
        self.assertIn("scrollEnabled: false", self.pager)
        self.assertIn("contentWidth: root.scrollEnabled", self.graph)
        self.assertEqual(self.cover.count("PriceGraph {"), 2)
        self.assertNotIn("PriceGraphPager", self.cover)

    def test_tomorrow_page_and_indicator_are_dynamic(self):
        self.assertIn("priceModel.tomorrowPrices.length > 0 ? 2 : 1", self.pager)
        self.assertIn("visible: root.pageCount > 1", self.pager)
        self.assertIn("interactive: count > 1", self.pager)
        self.assertIn("onClicked: pager.currentIndex = index", self.pager)

    def test_pager_is_included_in_project_files(self):
        project = read("harbour-straumr.pro")
        self.assertIn("qml/components/PriceGraphPager.qml", project)
        self.assertIn("tests/test_graph_pager.py", project)


if __name__ == "__main__":
    unittest.main()
