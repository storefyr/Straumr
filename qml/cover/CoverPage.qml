import QtQuick 2.0
import Sailfish.Silica 1.0
import "../components"

CoverBackground {
    id: cover

    Column {
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            bottom: footer.top
            margins: Theme.paddingMedium
        }
        spacing: Theme.paddingSmall

        PriceDisplay {
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width
            loading: priceModel.loading
            hasError: priceModel.hasError
            errorText: priceModel.errorMessage
            hasPrice: priceModel.totalsValid && priceModel.currentPrice["TimeDK"] !== undefined
            priceDkkMwh: priceModel.currentPrice["DayAheadPriceDKK"] !== undefined ? priceModel.currentPrice["DayAheadPriceDKK"] : 0
            totalPriceKwh: priceModel.currentTotalKwh
            showTotal: true
            timeLabel: {
                if (!priceModel.currentPrice || priceModel.currentPrice["TimeDK"] === undefined)
                    return ""
                var t = priceModel.currentPrice["TimeDK"]
                return qsTr("Pris lige nu") + " (" + t.substring(11, 16) + ")"
            }
            fontSize: Theme.fontSizeExtraLarge
        }

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            color: Theme.secondaryColor
            font.pixelSize: Theme.fontSizeExtraSmall
            text: qsTr("I dag")
        }

        PriceGraph {
            width: parent.width
            height: cover.height * 0.25
            prices: priceModel.todayPrices
            showNowLine: true
        }

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            color: Theme.secondaryColor
            font.pixelSize: Theme.fontSizeExtraSmall
            text: qsTr("I morgen")
            visible: priceModel.tomorrowPrices.length > 0
        }

        PriceGraph {
            width: parent.width
            height: cover.height * 0.25
            prices: priceModel.tomorrowPrices
            showNowLine: false
            visible: priceModel.tomorrowPrices.length > 0
        }
    }

    Label {
        id: footer
        anchors {
            bottom: parent.bottom
            horizontalCenter: parent.horizontalCenter
            margins: Theme.paddingSmall
        }
        width: parent.width - 2 * Theme.paddingMedium
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        color: Theme.secondaryColor
        font.pixelSize: Theme.fontSizeExtraSmall
        text: qsTr("Straumr ") + straumrVersion + qsTr(" \u00b7 ") + priceModel.priceArea + qsTr(" \u00b7 ") + priceModel.gridName
    }

    onStatusChanged: {
        if (status === Cover.Activating)
            priceModel.refreshIfIdle()
    }

    CoverActionList {
        CoverAction {
            iconSource: "image://theme/icon-cover-refresh"
            onTriggered: priceModel.refresh()
        }
    }
}
