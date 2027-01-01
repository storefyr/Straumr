import QtQuick 2.0
import Sailfish.Silica 1.0

Item {
    id: root

    readonly property int pageCount: priceModel.tomorrowPrices.length > 0 ? 2 : 1
    readonly property int indicatorHeight: pageCount > 1 ? 52 : 0

    height: 280

    function pageTitle(index) {
        if (index === 0)
            return qsTr("I dag (") + priceModel.priceArea + qsTr(")")
        return qsTr("I morgen (") + priceModel.priceArea + qsTr(")")
    }

    function pagePrices(index) {
        return index === 0 ? priceModel.todayPrices : priceModel.tomorrowPrices
    }

    ListView {
        id: pager

        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
        }
        height: root.height - root.indicatorHeight
        model: root.pageCount
        orientation: ListView.Horizontal
        flickableDirection: Flickable.HorizontalFlick
        snapMode: ListView.SnapOneItem
        highlightRangeMode: ListView.StrictlyEnforceRange
        preferredHighlightBegin: 0
        preferredHighlightEnd: 0
        boundsBehavior: Flickable.StopAtBounds
        interactive: count > 1
        clip: true

        delegate: Item {
            width: pager.width
            height: pager.height

            SectionHeader {
                id: header

                width: parent.width
                text: root.pageTitle(index)
            }

            PriceGraph {
                anchors {
                    top: header.bottom
                    left: parent.left
                    right: parent.right
                    bottom: parent.bottom
                }
                prices: root.pagePrices(index)
                showNowLine: index === 0
                scrollEnabled: false
            }
        }

        onMovementEnded: {
            if (width > 0 && count > 0)
                currentIndex = Math.max(0, Math.min(count - 1, Math.round(contentX / width)))
        }
    }

    Item {
        id: indicator

        anchors {
            top: pager.bottom
            left: parent.left
            right: parent.right
        }
        height: root.indicatorHeight
        visible: root.pageCount > 1

        Row {
            anchors {
                top: parent.top
                horizontalCenter: parent.horizontalCenter
            }
            spacing: Theme.paddingSmall

            Repeater {
                model: root.pageCount

                Rectangle {
                    width: Theme.paddingMedium
                    height: Theme.paddingMedium
                    radius: width / 2
                    color: index === pager.currentIndex ? Theme.highlightColor : Theme.secondaryColor
                    opacity: index === pager.currentIndex ? 1.0 : 0.4

                    MouseArea {
                        anchors.fill: parent
                        onClicked: pager.currentIndex = index
                    }
                }
            }
        }

        Label {
            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
                leftMargin: Theme.horizontalPageMargin
                rightMargin: Theme.horizontalPageMargin
            }
            horizontalAlignment: Text.AlignHCenter
            color: Theme.secondaryColor
            font.pixelSize: Theme.fontSizeExtraSmall
            text: qsTr("Stryg for at skifte graf") + " \u00b7 " + (pager.currentIndex + 1) + " / " + root.pageCount
        }
    }
}
