TARGET = harbour-straumr
VERSION = 2.0.4
DEFINES += STRAUMR_VERSION=$$VERSION

CONFIG += sailfishapp

SOURCES += src/harbour-straumr.cpp \
    src/pricemodel.cpp

DISTFILES += qml/harbour-straumr.qml \
    qml/cover/CoverPage.qml \
    qml/pages/MainPage.qml \
    qml/js/PriceUtils.js \
    qml/components/PriceDisplay.qml \
    qml/components/PriceGraph.qml \
    qml/components/PriceGraphPager.qml \
    rpm/harbour-straumr.spec \
    harbour-straumr.desktop

SAILFISHAPP_ICONS = 86x86 108x108 128x128 172x172

HEADERS += src/pricemodel.h

OTHER_FILES += README.md \
    STATUS.md \
    DCONF-PLAN.md \
    cleanup-straumr-dconf.sh \
    validate-straumr-destination.sh \
    tests/test_cleanup_dconf.py \
    tests/test_price_utils.js \
    tests/test_version_display.py \
    tests/test_tariff_cache.py \
    tests/test_graph_pager.py \
    tests/test_destination_validation.py \
    rpm/harbour-straumr.spec \
    rpm/harbour-straumr.yaml \
    update-straumr.sh
