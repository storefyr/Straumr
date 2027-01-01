import QtQuick 2.0
import Sailfish.Silica 1.0
import "../components"

Page {
    id: page

    SilicaFlickable {
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            bottom: footer.top
        }
        contentHeight: column.height

        Column {
            id: column
            width: parent.width
            spacing: Theme.paddingLarge

            PageHeader {
                title: qsTr("Straumr")
            }

            PriceDisplay {
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width - 2 * Theme.horizontalPageMargin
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
                    return qsTr("Aktuel pris") + " \u00b7 " + t.substring(11, 16)
                }
            }

            SectionHeader {
                text: qsTr("I dag (") + priceModel.priceArea + qsTr(")")
            }

            PriceGraph {
                width: parent.width
                height: 180
                prices: priceModel.todayPrices
                showNowLine: true
            }

            SectionHeader {
                text: qsTr("I morgen (") + priceModel.priceArea + qsTr(")")
                visible: priceModel.tomorrowPrices.length > 0
            }

            PriceGraph {
                width: parent.width
                height: 180
                prices: priceModel.tomorrowPrices
                showNowLine: false
                visible: priceModel.tomorrowPrices.length > 0
            }

            Label {
                visible: !priceModel.loading && priceModel.prices.length === 0
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
                color: Theme.secondaryColor
                text: priceModel.errorMessage !== ""
                    ? qsTr("Ingen prisdata: ") + priceModel.errorMessage
                    : qsTr("Ingen prisdata. Internetforbindelsen skal kontrolleres.")
            }

            Label {
                visible: !priceModel.loading && priceModel.tomorrowPrices.length === 0 && priceModel.prices.length > 0
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * Theme.horizontalPageMargin
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
                font.pixelSize: Theme.fontSizeSmall
                text: qsTr("Priser for i morgen offentligg\u00f8res typisk efter kl. 13")
            }
        }

        PullDownMenu {
            MenuItem {
                text: qsTr("Opdater")
                onClicked: priceModel.refresh()
            }
        }
    }

    Label {
        id: footer
        anchors {
            bottom: parent.bottom
            left: parent.left
            right: parent.right
            margins: Theme.paddingSmall
        }
        horizontalAlignment: Text.AlignHCenter
        color: Theme.secondaryColor
        font.pixelSize: Theme.fontSizeExtraSmall
        wrapMode: Text.WordWrap
        text: qsTr("Straumr ") + straumrVersion + qsTr(" \u00b7 Spotpriser fra Energinet \u00b7 Tariffer fra DatahubPricelist \u00b7 Netselskab: ") + priceModel.gridName + qsTr(" \u00b7 ekskl. elselskabstill\u00e6g")
    }
}
