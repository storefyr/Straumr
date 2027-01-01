import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = (ROOT / "src" / "pricemodel.cpp").read_text(encoding="utf-8")
HEADER = (ROOT / "src" / "pricemodel.h").read_text(encoding="utf-8")


class TariffCacheTests(unittest.TestCase):
    def test_daily_cache_precedes_network_fetch(self):
        spot_reply = SOURCE.split("void PriceModel::onSpotReply()", 1)[1].split("void PriceModel::fetchTariffs", 1)[0]
        self.assertIn("if (hasValidTariffCache())", spot_reply)
        self.assertIn("finishTariffs(generation, false)", spot_reply)
        self.assertLess(spot_reply.index("if (hasValidTariffCache())"), spot_reply.index("fetchTariffs(generation);"))
        self.assertIn("m_tariffCacheDate == QDate::currentDate()", SOURCE)

    def test_rate_limit_and_retry_after_are_handled(self):
        self.assertIn("QNetworkRequest::HttpStatusCodeAttribute", SOURCE)
        self.assertIn("status == 429", SOURCE)
        self.assertIn('rawHeader("Retry-After")', SOURCE)
        self.assertIn("deferTariffRetry(retrySeconds)", SOURCE)
        self.assertIn("m_tariffRetryAfter.isValid()", SOURCE)

    def test_cache_changes_only_after_valid_network_completion(self):
        self.assertIn("finishTariffs(generation, true)", SOURCE)
        self.assertIn("if (fromNetwork)\n        m_tariffCacheDate = QDate::currentDate();", SOURCE)
        self.assertIn("if (fromNetwork)\n            deferTariffRetry(60);", SOURCE)
        self.assertIn("m_tariffCacheDate = QDate();", SOURCE)

    def test_superseded_replies_are_aborted_and_untracked(self):
        self.assertIn("pendingReply->abort();", SOURCE)
        self.assertGreaterEqual(SOURCE.count("m_activeReplies.append(reply);"), 2)
        self.assertGreaterEqual(SOURCE.count("m_activeReplies.removeAll(reply);"), 2)
        self.assertIn("QList<QNetworkReply*> m_activeReplies;", HEADER)


if __name__ == "__main__":
    unittest.main()
