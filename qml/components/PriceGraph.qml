import QtQuick 2.0
import Sailfish.Silica 1.0
import "../js/PriceUtils.js" as PF

Item {
    id: root

    property var prices: []
    property bool showNowLine: true
    property bool scrollEnabled: true
    property real barWidth: 0
    property real graphPadding: Theme.paddingMedium

    height: 200

    function totalForRecord(record) {
        if (!record || !priceModel.totalsValid)
            return 0
        return priceModel.totalForRecord(record)
    }

    function barColor(total) {
        var lvl = PF.totalPriceLevel(total)
        if (lvl === 0) return "#4caf50"
        if (lvl === 1) return "#8bc34a"
        if (lvl === 2) return "#ff9800"
        return "#f44336"
    }

    function priceRange() {
        var min = 0
        var max = 0
        for (var i = 0; i < prices.length; i++) {
            var total = totalForRecord(prices[i])
            if (total < min) min = total
            if (total > max) max = total
        }
        return { "min": min, "max": max }
    }

    function updateBarWidth() {
        var n = prices.length > 0 ? prices.length : 96
        var availableWidth = Math.max(1, root.width - 2 * graphPadding)
        barWidth = root.scrollEnabled ? Math.max(8, availableWidth / n) : availableWidth / n
        if (canvas)
            canvas.requestPaint()
    }

    function currentIndex() {
        if (prices.length === 0)
            return -1
        var firstDate = prices[0]["TimeDK"].substring(0, 10)
        var now = new Date()
        var today = now.getFullYear() + "-" + PF.pad(now.getMonth() + 1) + "-" + PF.pad(now.getDate())
        if (firstDate !== today)
            return -1
        var nowISO = now.getFullYear() + "-" + PF.pad(now.getMonth() + 1) + "-" + PF.pad(now.getDate()) +
                     "T" + PF.pad(now.getHours()) + ":" + PF.pad(now.getMinutes()) + ":00"
        return PF.currentPriceIndex(prices, nowISO)
    }

    Connections {
        target: priceModel
        onTariffsChanged: {
            if (canvas)
                canvas.requestPaint()
        }
        onTotalsValidChanged: {
            if (canvas)
                canvas.requestPaint()
        }
    }

    SilicaFlickable {
        id: flickable
        anchors.fill: parent
        contentWidth: root.scrollEnabled
            ? Math.max(root.width, prices.length * root.barWidth + 2 * root.graphPadding)
            : root.width
        flickableDirection: Flickable.HorizontalFlick
        interactive: root.scrollEnabled

        Canvas {
            id: canvas
            width: flickable.contentWidth
            height: root.height - 30
            anchors.top: parent.top

            onPaint: {
                var ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)

                if (!priceModel.totalsValid || prices.length === 0)
                    return

                var range = root.priceRange()
                var max = range.max
                var min = range.min
                var span = max - min
                if (span === 0)
                    span = 1
                var chartHeight = height - 10
                var chartTop = 5
                var zeroY = chartTop + (max / span) * chartHeight
                var n = prices.length
                var bw = root.barWidth
                var gap = 1
                var barW = Math.max(1, bw - gap)

                ctx.strokeStyle = Theme.secondaryColor
                ctx.lineWidth = 1
                ctx.beginPath()
                ctx.moveTo(0, zeroY)
                ctx.lineTo(width, zeroY)
                ctx.stroke()

                for (var i = 0; i < n; i++) {
                    var total = root.totalForRecord(prices[i])
                    var valueY = chartTop + ((max - total) / span) * chartHeight
                    var x = root.graphPadding + i * bw
                    var y = total >= 0 ? valueY : zeroY
                    var barH = Math.abs(zeroY - valueY)

                    ctx.fillStyle = root.barColor(total)
                    ctx.fillRect(x, y, barW, barH)

                    if (barH > 18) {
                        ctx.fillStyle = "white"
                        ctx.font = "10px sans-serif"
                        ctx.textAlign = "center"
                        ctx.fillText(PF.formatTotalKr(total), x + barW / 2,
                                     total >= 0 ? y + 12 : y + barH - 4)
                    }
                }

                if (root.showNowLine) {
                    var ci = root.currentIndex()
                    if (ci >= 0 && ci < n) {
                        var cx = root.graphPadding + ci * bw + barW / 2
                        ctx.strokeStyle = Theme.highlightColor
                        ctx.lineWidth = 2
                        ctx.beginPath()
                        ctx.moveTo(cx, 0)
                        ctx.lineTo(cx, height)
                        ctx.stroke()
                    }
                }
            }
        }

        Row {
            id: timeLabels
            y: canvas.height
            x: root.graphPadding
            spacing: 0
            height: 20

            Repeater {
                model: prices.length

                Label {
                    width: root.barWidth
                    font.pixelSize: Theme.fontSizeExtraSmall - 2
                    color: Theme.secondaryColor
                    horizontalAlignment: Text.AlignHCenter
                    text: {
                        if (index % 4 !== 0) return ""
                        var t = prices[index]["TimeDK"]
                        return t ? t.substring(11, 13) : ""
                    }
                }
            }
        }
    }

    Label {
        visible: prices.length === 0 || !priceModel.totalsValid
        anchors.centerIn: parent
        color: Theme.secondaryColor
        font.pixelSize: Theme.fontSizeSmall
        text: {
            if (!priceModel.totalsValid)
                return priceModel.hasError ? qsTr("Ingen gyldige totalpriser") : qsTr("Henter priser\u2026")
            return qsTr("Ingen data")
        }
    }

    onPricesChanged: updateBarWidth()
    onWidthChanged: updateBarWidth()
    onGraphPaddingChanged: updateBarWidth()
    onScrollEnabledChanged: updateBarWidth()
    Component.onCompleted: updateBarWidth()
}
