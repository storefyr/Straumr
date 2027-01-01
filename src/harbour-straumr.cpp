#include <QtQuick>
#include <sailfishapp.h>
#include "pricemodel.h"

#define STRAUMR_STRINGIFY_IMPL(value) #value
#define STRAUMR_STRINGIFY(value) STRAUMR_STRINGIFY_IMPL(value)

int main(int argc, char *argv[])
{
    QScopedPointer<QGuiApplication> app(SailfishApp::application(argc, argv));
    app->setApplicationVersion(QString::fromLatin1(STRAUMR_STRINGIFY(STRAUMR_VERSION)));
    QScopedPointer<QQuickView> view(SailfishApp::createView());

    PriceModel priceModel;
    view->rootContext()->setContextProperty("priceModel", &priceModel);
    view->rootContext()->setContextProperty("straumrVersion", app->applicationVersion());

    view->setSource(SailfishApp::pathTo(QStringLiteral("qml/harbour-straumr.qml")));
    view->show();

    return app->exec();
}
