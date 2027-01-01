import QtQuick 2.0
import Sailfish.Silica 1.0
import "../js/PriceUtils.js" as PF

Item {
    id: root

    property real priceDkkMwh: 0
    property real totalPriceKwh: 0
    property bool showTotal: false
    property bool hasPrice: false
    property string timeLabel: ""
    property bool loading: false
    property bool hasError: false
    property string errorText: ""
    property int fontSize: Theme.fontSizeExtraLarge

    readonly property bool showTotalPrice: root.showTotal && root.hasPrice && root.totalPriceKwh > 0
    readonly property int displayLevel: root.showTotalPrice
        ? PF.totalPriceLevel(root.totalPriceKwh)
        : PF.priceLevel(root.priceDkkMwh)
    readonly property color levelColor: {
        switch (root.displayLevel) {
        case 0: return "#4caf50"
        case 1: return "#8bc34a"
        case 2: return "#ff9800"
        default: return "#f44336"
        }
    }
    readonly property string levelText: {
        switch (root.displayLevel) {
        case 0: return qsTr("Billig")
        case 1: return qsTr("Normal")
        case 2: return qsTr("Dyr")
        default: return qsTr("Meget dyr")
        }
    }

    height: column.height

    Column {
        id: column
        width: parent.width
        spacing: Theme.paddingSmall

        Label {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            color: root.hasError ? Theme.errorColor
                : root.loading ? Theme.secondaryColor
                : Theme.highlightColor
            font.pixelSize: root.fontSize
            text: {
                if (root.loading)
                    return qsTr("Henter priser\u2026")
                if (root.hasError)
                    return qsTr("Kunne ikke hente priser")
                if (!root.hasPrice)
                    return qsTr("Ingen aktuel pris")
                if (root.showTotalPrice)
                    return PF.formatTotalKr(root.totalPriceKwh) + " kr/kWh"
                return PF.formatOre(root.priceDkkMwh) + " \u00f8re/kWh"
            }
        }

        Label {
            visible: root.showTotalPrice && !root.loading && !root.hasError
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            color: Theme.secondaryHighlightColor
            font.pixelSize: Theme.fontSizeSmall
            text: qsTr("inkl. tariffer og moms \u00b7 spot: ") + PF.formatKr(root.priceDkkMwh) + " kr"
        }

        Label {
            visible: root.hasError && root.errorText !== ""
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            color: Theme.secondaryColor
            font.pixelSize: Theme.fontSizeSmall
            wrapMode: Text.WordWrap
            text: root.errorText
        }

        Label {
            visible: !root.loading && !root.hasError && root.hasPrice && root.timeLabel !== ""
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            color: Theme.secondaryHighlightColor
            font.pixelSize: Theme.fontSizeSmall
            text: root.timeLabel
        }

        Rectangle {
            visible: !root.loading && !root.hasError && root.hasPrice
            width: Theme.itemSizeSmall
            height: Theme.paddingMedium
            anchors.horizontalCenter: parent.horizontalCenter
            radius: height / 2
            color: root.levelColor
        }

        Label {
            visible: !root.loading && !root.hasError && root.hasPrice
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            color: root.levelColor
            font.pixelSize: Theme.fontSizeSmall
            text: root.levelText
        }
    }
}
