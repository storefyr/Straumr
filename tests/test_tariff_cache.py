import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = (ROOT / "src" / "pricemodel.cpp").read_text(encoding="utf-8")
HEADER = (ROOT / "src" / "pricemodel.h").read_text(encoding="utf-8")
COVER = (ROOT / "qml" / "cover" / "CoverPage.qml").read_text(encoding="utf-8")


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
        self.assertIn("retrySeconds = 300", SOURCE)
        self.assertIn("m_tariffRetryAfter.isValid()", SOURCE)

    def test_cache_changes_only_after_valid_network_completion(self):
        self.assertIn("finishTariffs(generation, true)", SOURCE)
        self.assertIn("if (fromNetwork)\n        m_tariffCacheDate = QDate::currentDate();", SOURCE)
        self.assertIn("m_tariffCacheDate = QDate();", SOURCE)

    def test_superseded_replies_are_aborted_and_untracked(self):
        self.assertIn("pendingReply->abort();", SOURCE)
        self.assertGreaterEqual(SOURCE.count("m_activeReplies.append(reply);"), 2)
        self.assertGreaterEqual(SOURCE.count("m_activeReplies.removeAll(reply);"), 2)
        self.assertIn("QList<QNetworkReply*> m_activeReplies;", HEADER)

    def test_single_combined_tariff_request(self):
        build = SOURCE.split("QString PriceModel::buildTariffUrl()", 1)[1].split("QVariantMap PriceModel::pickValidRecord", 1)[0]
        fetch = SOURCE.split("void PriceModel::fetchTariffs", 1)[1].split("bool PriceModel::hasCompleteTariffs", 1)[0]
        self.assertEqual(fetch.count("m_nam.get(tariffReq)"), 1)
        self.assertNotIn("for (int i = 0; i < 4; i++)", fetch)
        self.assertIn('filter[QStringLiteral("GLN_Number")] = QJsonArray{', build)
        self.assertIn('filter[QStringLiteral("ChargeType")] = QJsonArray{QStringLiteral("D03")}', build)
        self.assertIn('filter[QStringLiteral("ChargeTypeCode")] = QJsonArray{', build)
        self.assertIn("?end=now&endOffset=P1D", build)
        self.assertIn("&limit=0", build)
        self.assertNotIn('QStringLiteral("Note")', build)
        for code in ("41000", "40000", "EA-001", "DT_C_01"):
            self.assertIn(f'QStringLiteral("{code}")', build)

    def test_combined_reply_filters_exact_gln_and_charge_code(self):
        pick = SOURCE.split("QVariantMap PriceModel::pickValidRecord", 1)[1].split("qreal PriceModel::getNettarifForHour", 1)[0]
        reply = SOURCE.split("void PriceModel::onTariffReply", 1)[1].split("void PriceModel::finishTariffs", 1)[0]
        self.assertIn('obj[QStringLiteral("GLN_Number")].toString() != gln', pick)
        self.assertIn('obj[QStringLiteral("ChargeType")].toString() != QStringLiteral("D03")', pick)
        self.assertIn('obj[QStringLiteral("ChargeTypeCode")].toString() != chargeTypeCode', pick)
        self.assertIn('{"Systemtarif", ENERGINET_GLN, "41000"}', reply)
        self.assertIn('{"Transmissions nettarif", ENERGINET_GLN, "40000"}', reply)
        self.assertIn('{"Elafgift", ENERGINET_GLN, "EA-001"}', reply)
        self.assertIn('{"Nettarif C", GRID_GLN, "DT_C_01"}', reply)

    def test_cover_activation_does_not_start_parallel_refresh(self):
        activation = COVER.split("onStatusChanged", 1)[1].split("CoverActionList", 1)[0]
        implementation = SOURCE.split("void PriceModel::refreshIfIdle()", 1)[1].split("void PriceModel::onSpotReply", 1)[0]
        self.assertIn("priceModel.refreshIfIdle()", activation)
        self.assertNotIn("priceModel.refresh()", activation)
        self.assertIn("if (!m_loading)", implementation)
        self.assertIn("Q_INVOKABLE void refreshIfIdle();", HEADER)

    def test_active_retry_after_is_not_overwritten_by_default_delay(self):
        finish = SOURCE.split("void PriceModel::finishTariffs", 1)[1]
        errors = finish.split("if (!m_tariffErrors.isEmpty()) {", 1)[1].split("if (fromNetwork)\n        m_tariffCacheDate", 1)[0]
        self.assertIn("if (fromNetwork && (!m_tariffRetryAfter.isValid()", errors)
        self.assertIn("|| m_tariffRetryAfter <= QDateTime::currentDateTime()))", errors)
        self.assertNotIn("if (fromNetwork)\n            deferTariffRetry(60);", errors)


if __name__ == "__main__":
    unittest.main()
