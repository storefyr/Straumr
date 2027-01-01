#include "pricemodel.h"

static const int REQUEST_TIMEOUT_MS = 20000;

static QString pad(int n) {
    return QStringLiteral("%1").arg(n, 2, 10, QChar('0'));
}

static QString startOfDayISO(const QDate &date) {
    return date.toString(QStringLiteral("yyyy-MM-dd"));
}

static QString endOfTomorrowISO(const QDate &date) {
    return date.addDays(2).toString(QStringLiteral("yyyy-MM-dd"));
}

static bool readNumericPrice(const QVariantMap &record, const QString &key, double *value) {
    QVariant raw = record.value(key);
    if (!raw.isValid() || raw.type() == QVariant::Bool)
        return false;
    bool ok = false;
    double parsed = raw.toDouble(&ok);
    if (!ok)
        return false;
    *value = parsed;
    return true;
}

static bool normalizeNettarif(const QVariantMap &record, QVariantMap *normalized) {
    for (int hour = 1; hour <= 24; hour++) {
        QString key = QStringLiteral("Price%1").arg(hour);
        double value = 0.0;
        if (!readNumericPrice(record, key, &value))
            return false;
        normalized->insert(key, value);
    }
    return true;
}

PriceModel::PriceModel(QObject *parent)
    : QObject(parent)
    , m_gridName(QString::fromUtf8(GRID_NAME))
    , m_priceArea(QString::fromUtf8(PRICE_AREA))
{
    m_autoRefresh.setInterval(15 * 60 * 1000);
    m_autoRefresh.setSingleShot(false);
    connect(&m_autoRefresh, &QTimer::timeout, this, &PriceModel::refresh);
    m_autoRefresh.start();

    QTimer::singleShot(0, this, &PriceModel::refresh);
}

void PriceModel::setLoading(bool v) { if (m_loading != v) { m_loading = v; emit loadingChanged(); } }
void PriceModel::setHasError(bool v) { if (m_hasError != v) { m_hasError = v; emit hasErrorChanged(); } }
void PriceModel::setErrorMessage(const QString &v) { if (m_errorMessage != v) { m_errorMessage = v; emit errorMessageChanged(); } }
void PriceModel::setPrices(const QVariantList &v) { m_prices = v; emit pricesChanged(); }
void PriceModel::setTariffs(const QVariantMap &v) { m_tariffs = v; emit tariffsChanged(); }
void PriceModel::setCurrentPrice(const QVariantMap &v) { m_currentPrice = v; emit currentPriceChanged(); }
void PriceModel::setCurrentTotalKwh(qreal v) { if (!qFuzzyCompare(m_currentTotalKwh, v)) { m_currentTotalKwh = v; emit currentTotalKwhChanged(); } }
void PriceModel::setTotalsValid(bool v) { if (m_totalsValid != v) { m_totalsValid = v; emit totalsValidChanged(); } }

void PriceModel::armTimeout(QNetworkReply *reply) {
    QTimer *timer = new QTimer(reply);
    timer->setSingleShot(true);
    connect(timer, &QTimer::timeout, reply, [reply]() {
        if (reply->isRunning()) {
            reply->setProperty("timedOut", true);
            reply->abort();
        }
    });
    timer->start(REQUEST_TIMEOUT_MS);
}

QString PriceModel::buildSpotUrl() const {
    QDate today = QDate::currentDate();
    QJsonObject filter;
    filter[QStringLiteral("PriceArea")] = QJsonArray{QString::fromUtf8(PRICE_AREA)};
    QString url = QString::fromUtf8(API_URL);
    url += QStringLiteral("?filter=") + QString::fromUtf8(QUrl::toPercentEncoding(QString::fromUtf8(QJsonDocument(filter).toJson(QJsonDocument::Compact))));
    url += QStringLiteral("&start=") + QString::fromUtf8(QUrl::toPercentEncoding(startOfDayISO(today)));
    url += QStringLiteral("&end=") + QString::fromUtf8(QUrl::toPercentEncoding(endOfTomorrowISO(today)));
    url += QStringLiteral("&sort=") + QString::fromUtf8(QUrl::toPercentEncoding(QStringLiteral("TimeUTC asc")));
    url += QStringLiteral("&limit=200");
    url += QStringLiteral("&columns=") + QString::fromUtf8(QUrl::toPercentEncoding(QStringLiteral("TimeUTC,TimeDK,PriceArea,DayAheadPriceDKK")));
    return url;
}

QString PriceModel::buildTariffUrl() const {
    QJsonObject filter;
    filter[QStringLiteral("GLN_Number")] = QJsonArray{
        QString::fromUtf8(ENERGINET_GLN),
        QString::fromUtf8(GRID_GLN)
    };
    filter[QStringLiteral("ChargeType")] = QJsonArray{QStringLiteral("D03")};
    filter[QStringLiteral("ChargeTypeCode")] = QJsonArray{
        QStringLiteral("41000"),
        QStringLiteral("40000"),
        QStringLiteral("EA-001"),
        QStringLiteral("DT_C_01")
    };
    QStringList columns{
        QStringLiteral("GLN_Number"),
        QStringLiteral("ChargeType"),
        QStringLiteral("ChargeTypeCode"),
        QStringLiteral("ValidFrom"),
        QStringLiteral("ValidTo")
    };
    for (int hour = 1; hour <= 24; hour++)
        columns.append(QStringLiteral("Price%1").arg(hour));

    QString url = QString::fromUtf8(PRICELIST_URL);
    url += QStringLiteral("?end=now&endOffset=P1D");
    url += QStringLiteral("&filter=") + QString::fromUtf8(QUrl::toPercentEncoding(QString::fromUtf8(QJsonDocument(filter).toJson(QJsonDocument::Compact))));
    url += QStringLiteral("&sort=") + QString::fromUtf8(QUrl::toPercentEncoding(QStringLiteral("ValidFrom desc")));
    url += QStringLiteral("&columns=") + QString::fromUtf8(QUrl::toPercentEncoding(columns.join(QStringLiteral(","))));
    url += QStringLiteral("&limit=0");
    return url;
}

QVariantMap PriceModel::pickValidRecord(const QJsonArray &records, const QString &gln, const QString &chargeTypeCode, const QDate &date) const {
    QString target = date.toString(QStringLiteral("yyyy-MM-dd"));
    for (const auto &val : records) {
        QJsonObject obj = val.toObject();
        if (obj[QStringLiteral("GLN_Number")].toString() != gln
                || obj[QStringLiteral("ChargeType")].toString() != QStringLiteral("D03")
                || obj[QStringLiteral("ChargeTypeCode")].toString() != chargeTypeCode)
            continue;
        QString from = obj[QStringLiteral("ValidFrom")].toString().left(10);
        QString to = obj[QStringLiteral("ValidTo")].toString().left(10);
        if (from.isEmpty()) from = QStringLiteral("0000-00-00");
        if (to.isEmpty()) to = QStringLiteral("9999-99-99");
        if (target >= from && target < to)
            return obj.toVariantMap();
    }
    return QVariantMap();
}

qreal PriceModel::getNettarifForHour(const QVariantMap &nettarifC, int hour) const {
    if (nettarifC.isEmpty())
        return 0.0;
    QString key = QStringLiteral("Price%1").arg(hour + 1);
    return nettarifC.value(key).toDouble();
}

qreal PriceModel::calculateTotalPriceKwh(double spotDkkMwh, int hour) const {
    double spot = spotDkkMwh / 1000.0;
    double nettarif = getNettarifForHour(m_tariffs.value(QStringLiteral("nettarifC")).toMap(), hour);
    double system = m_tariffs.value(QStringLiteral("systemtarif")).toDouble();
    double transmission = m_tariffs.value(QStringLiteral("transmission")).toDouble();
    double elafgift = m_tariffs.value(QStringLiteral("elafgift")).toDouble();
    double exclVat = spot + nettarif + system + transmission + elafgift;
    return exclVat * (1.0 + VAT_RATE);
}

void PriceModel::refresh() {
    qDebug() << "[Straumr] PriceModel::refresh()";
    quint64 generation = ++m_refreshGeneration;
    const QList<QNetworkReply*> pendingReplies = m_activeReplies;
    m_activeReplies.clear();
    for (QNetworkReply *pendingReply : pendingReplies)
        pendingReply->abort();
    setLoading(true);
    setTotalsValid(false);
    setHasError(false);
    setErrorMessage(QString());

    QUrl spotUrl(buildSpotUrl());
    QNetworkRequest spotReq(spotUrl);
    spotReq.setRawHeader("Accept", "application/json");
    QNetworkReply *reply = m_nam.get(spotReq);
    m_activeReplies.append(reply);
    reply->setProperty("refreshGeneration", QVariant::fromValue<qulonglong>(generation));
    armTimeout(reply);
    connect(reply, &QNetworkReply::finished, this, &PriceModel::onSpotReply);
}

void PriceModel::refreshIfIdle() {
    if (!m_loading)
        refresh();
}

void PriceModel::onSpotReply() {
    QNetworkReply *reply = qobject_cast<QNetworkReply*>(sender());
    if (!reply) return;
    m_activeReplies.removeAll(reply);
    reply->deleteLater();

    quint64 generation = reply->property("refreshGeneration").toULongLong();
    if (generation != m_refreshGeneration)
        return;

    if (reply->error() != QNetworkReply::NoError) {
        qWarning() << "[Straumr] Spot fetch fejl:" << reply->errorString();
        setLoading(false);
        setTotalsValid(false);
        setHasError(true);
        setErrorMessage(reply->property("timedOut").toBool()
            ? QStringLiteral("Tidsgrænsen for hentning af spotpriser blev overskredet")
            : QStringLiteral("Netværksfejl ved hentning af spotpriser"));
        setPrices(QVariantList());
        setTariffs(QVariantMap());
        setCurrentPrice(QVariantMap());
        setCurrentTotalKwh(0);
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(reply->readAll());
    QJsonArray records = doc.object()[QStringLiteral("records")].toArray();
    qDebug() << "[Straumr] Modtog" << records.size() << "pris-records";

    if (records.isEmpty()) {
        setLoading(false);
        setTotalsValid(false);
        setHasError(true);
        setErrorMessage(QStringLiteral("Ingen priser i svaret"));
        setPrices(QVariantList());
        setTariffs(QVariantMap());
        setCurrentPrice(QVariantMap());
        setCurrentTotalKwh(0);
        return;
    }

    QVariantList priceList;
    for (const auto &val : records) {
        QVariantMap record = val.toObject().toVariantMap();
        double spot = 0.0;
        bool hourOk = false;
        int hour = record.value(QStringLiteral("TimeDK")).toString().mid(11, 2).toInt(&hourOk);
        if (record.value(QStringLiteral("TimeDK")).toString().isEmpty()
                || !hourOk || hour < 0 || hour > 23
                || !readNumericPrice(record, QStringLiteral("DayAheadPriceDKK"), &spot)) {
            setLoading(false);
            setTotalsValid(false);
            setHasError(true);
            setErrorMessage(QStringLiteral("Svaret indeholder en ugyldig prispost"));
            setPrices(QVariantList());
            setTariffs(QVariantMap());
            setCurrentPrice(QVariantMap());
            setCurrentTotalKwh(0);
            return;
        }
        priceList.append(record);
    }
    setPrices(priceList);

    if (hasValidTariffCache()) {
        m_tariffErrors.clear();
        finishTariffs(generation, false);
        return;
    }

    if (m_tariffRetryAfter.isValid() && QDateTime::currentDateTime() < m_tariffRetryAfter) {
        int seconds = qMax(1, static_cast<int>(QDateTime::currentDateTime().secsTo(m_tariffRetryAfter)));
        m_tariffErrors.clear();
        addTariffError(QStringLiteral("Tariffer"), QStringLiteral("midlertidig pause; forsøg igen om %1 sekunder").arg(seconds));
        finishTariffs(generation, false);
        return;
    }

    fetchTariffs(generation);
}

void PriceModel::fetchTariffs(quint64 generation) {
    setTotalsValid(false);
    m_tariffCacheDate = QDate();
    m_tariffErrors.clear();
    m_tariffs.clear();

    qDebug() << "[Straumr] Henter fire tariffer med ét kombineret kald";
    QUrl tariffUrl(buildTariffUrl());
    QNetworkRequest tariffReq(tariffUrl);
    tariffReq.setRawHeader("Accept", "application/json");
    QNetworkReply *reply = m_nam.get(tariffReq);
    m_activeReplies.append(reply);
    reply->setProperty("refreshGeneration", QVariant::fromValue<qulonglong>(generation));
    armTimeout(reply);
    connect(reply, &QNetworkReply::finished, this, [this, generation]() { onTariffReply(generation); });
}

bool PriceModel::hasCompleteTariffs() const {
    return m_tariffs.contains(QStringLiteral("systemtarif"))
        && m_tariffs.contains(QStringLiteral("transmission"))
        && m_tariffs.contains(QStringLiteral("elafgift"))
        && m_tariffs.value(QStringLiteral("nettarifC")).toMap().size() == 24;
}

bool PriceModel::hasValidTariffCache() const {
    return m_tariffCacheDate == QDate::currentDate() && hasCompleteTariffs();
}

void PriceModel::deferTariffRetry(int seconds) {
    QDateTime candidate = QDateTime::currentDateTime().addSecs(qMax(1, seconds));
    if (!m_tariffRetryAfter.isValid() || candidate > m_tariffRetryAfter)
        m_tariffRetryAfter = candidate;
}

void PriceModel::addTariffError(const QString &name, const QString &reason) {
    m_tariffErrors.append(QStringLiteral("%1: %2").arg(name, reason));
}

void PriceModel::onTariffReply(quint64 generation) {
    QNetworkReply *reply = qobject_cast<QNetworkReply*>(sender());
    if (!reply) return;
    m_activeReplies.removeAll(reply);
    reply->deleteLater();

    if (generation != m_refreshGeneration)
        return;

    const QString requestName = QStringLiteral("Fælles tarifkald");
    if (reply->error() != QNetworkReply::NoError) {
        qWarning() << "[Straumr] Fælles tarifkald fejlede:" << reply->errorString();
        int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        if (reply->property("timedOut").toBool()) {
            addTariffError(requestName, QStringLiteral("tidsgrænsen blev overskredet"));
            deferTariffRetry(60);
        } else if (status == 429) {
            int retrySeconds = reply->rawHeader("Retry-After").toInt();
            if (retrySeconds <= 0)
                retrySeconds = 300;
            addTariffError(requestName, QStringLiteral("for mange kald (HTTP 429); forsøg igen om %1 sekunder").arg(retrySeconds));
            deferTariffRetry(retrySeconds);
        } else {
            addTariffError(requestName, status > 0
                ? QStringLiteral("HTTP %1").arg(status)
                : QStringLiteral("netværksfejl"));
            deferTariffRetry(60);
        }
        finishTariffs(generation, true);
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(reply->readAll());
    QJsonArray records = doc.object()[QStringLiteral("records")].toArray();
    qDebug() << "[Straumr] Modtog" << records.size() << "tarif-records";
    if (records.isEmpty()) {
        addTariffError(requestName, QStringLiteral("svaret indeholder ingen poster"));
        finishTariffs(generation, true);
        return;
    }

    struct TariffReq { const char *name; const char *gln; const char *code; };
    TariffReq reqs[] = {
        {"Systemtarif", ENERGINET_GLN, "41000"},
        {"Transmissions nettarif", ENERGINET_GLN, "40000"},
        {"Elafgift", ENERGINET_GLN, "EA-001"},
        {"Nettarif C", GRID_GLN, "DT_C_01"},
    };

    for (int i = 0; i < 4; i++) {
        const QString name = QString::fromUtf8(reqs[i].name);
        QVariantMap record = pickValidRecord(
            records,
            QString::fromUtf8(reqs[i].gln),
            QString::fromUtf8(reqs[i].code),
            QDate::currentDate());
        if (record.isEmpty()) {
            addTariffError(name, QStringLiteral("ingen tarifperiode er gyldig for den aktuelle dato"));
            continue;
        }

        if (i < 3) {
            double value = 0.0;
            if (!readNumericPrice(record, QStringLiteral("Price1"), &value)) {
                addTariffError(name, QStringLiteral("Price1 mangler eller er ikke numerisk"));
                continue;
            }
            if (i == 0)
                m_tariffs[QStringLiteral("systemtarif")] = value;
            else if (i == 1)
                m_tariffs[QStringLiteral("transmission")] = value;
            else
                m_tariffs[QStringLiteral("elafgift")] = value;
        } else {
            QVariantMap normalized;
            if (!normalizeNettarif(record, &normalized)) {
                addTariffError(name, QStringLiteral("Price1 til Price24 skal alle være numeriske"));
                continue;
            }
            m_tariffs[QStringLiteral("nettarifC")] = normalized;
        }
    }

    finishTariffs(generation, true);
}

void PriceModel::finishTariffs(quint64 generation, bool fromNetwork) {
    if (generation != m_refreshGeneration)
        return;

    if (m_tariffErrors.isEmpty() && !hasCompleteTariffs())
        addTariffError(QStringLiteral("Tariffer"), QStringLiteral("obligatoriske værdier mangler"));

    if (!m_tariffErrors.isEmpty()) {
        qWarning() << "[Straumr] Tariffejl:" << m_tariffErrors;
        if (fromNetwork && (!m_tariffRetryAfter.isValid()
                || m_tariffRetryAfter <= QDateTime::currentDateTime()))
            deferTariffRetry(60);
        m_tariffCacheDate = QDate();
        setTotalsValid(false);
        setPrices(QVariantList());
        setTariffs(QVariantMap());
        setCurrentPrice(QVariantMap());
        setCurrentTotalKwh(0);
        setHasError(true);
        setErrorMessage(QStringLiteral("Tariffejl: ") + m_tariffErrors.join(QStringLiteral("; ")));
        setLoading(false);
        emit refreshed();
        return;
    }

    if (fromNetwork)
        m_tariffCacheDate = QDate::currentDate();
    m_tariffRetryAfter = QDateTime();

    bool hasNettarifC = !m_tariffs.value(QStringLiteral("nettarifC")).toMap().isEmpty();
    qDebug() << "[Straumr] Tariffer klar: system=" << m_tariffs.value(QStringLiteral("systemtarif")).toDouble()
             << "transmission=" << m_tariffs.value(QStringLiteral("transmission")).toDouble()
             << "elafgift=" << m_tariffs.value(QStringLiteral("elafgift")).toDouble()
             << "nettarifC=" << (hasNettarifC ? "ja" : "nej");

    if (m_prices.isEmpty()) {
        setLoading(false);
        setTotalsValid(false);
        setHasError(true);
        setErrorMessage(QStringLiteral("Ingen priser at beregne"));
        return;
    }

    setTotalsValid(true);
    emit tariffsChanged();

    QDateTime now = QDateTime::currentDateTime();
    QString nowISO = now.toString(QStringLiteral("yyyy-MM-ddTHH:mm")) + QStringLiteral(":00");

    QVariantMap current;
    for (const auto &v : m_prices) {
        QVariantMap rec = v.toMap();
        QString timeDK = rec.value(QStringLiteral("TimeDK")).toString();
        if (timeDK <= nowISO)
            current = rec;
        else
            break;
    }

    if (current.isEmpty()) {
        setCurrentPrice(QVariantMap());
        setCurrentTotalKwh(0);
        setHasError(true);
        setErrorMessage(QStringLiteral("Ingen aktuel pris for det aktuelle tidspunkt"));
    } else {
        bool hourOk = false;
        int hour = current.value(QStringLiteral("TimeDK")).toString().mid(11, 2).toInt(&hourOk);
        double spot = 0.0;
        bool spotOk = readNumericPrice(current, QStringLiteral("DayAheadPriceDKK"), &spot);
        if (!hourOk || hour < 0 || hour > 23 || !spotOk) {
            setTotalsValid(false);
            setCurrentPrice(QVariantMap());
            setCurrentTotalKwh(0);
            setHasError(true);
            setErrorMessage(QStringLiteral("Den aktuelle pris er ugyldig"));
        } else {
            setCurrentPrice(current);
            setCurrentTotalKwh(calculateTotalPriceKwh(spot, hour));
        }
    }

    setLoading(false);
    emit refreshed();
}

QVariantList PriceModel::todayPrices() const {
    QDate today = QDate::currentDate();
    QString todayStr = today.toString(QStringLiteral("yyyy-MM-dd"));
    QVariantList result;
    for (const auto &v : m_prices) {
        QVariantMap rec = v.toMap();
        QString timeDK = rec.value(QStringLiteral("TimeDK")).toString();
        if (timeDK.left(10) == todayStr)
            result.append(v);
    }
    return result;
}

QVariantList PriceModel::tomorrowPrices() const {
    QDate tomorrow = QDate::currentDate().addDays(1);
    QString tomorrowStr = tomorrow.toString(QStringLiteral("yyyy-MM-dd"));
    QVariantList result;
    for (const auto &v : m_prices) {
        QVariantMap rec = v.toMap();
        QString timeDK = rec.value(QStringLiteral("TimeDK")).toString();
        if (timeDK.left(10) == tomorrowStr)
            result.append(v);
    }
    return result;
}

qreal PriceModel::totalForRecord(const QVariantMap &record) const {
    if (record.isEmpty() || !m_totalsValid)
        return 0.0;
    bool hourOk = false;
    int hour = record.value(QStringLiteral("TimeDK")).toString().mid(11, 2).toInt(&hourOk);
    double spot = 0.0;
    if (!hourOk || hour < 0 || hour > 23
            || !readNumericPrice(record, QStringLiteral("DayAheadPriceDKK"), &spot))
        return 0.0;
    return calculateTotalPriceKwh(spot, hour);
}
