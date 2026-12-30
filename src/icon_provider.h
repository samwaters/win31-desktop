#pragma once

#include <QPixmap>
#include <QQuickImageProvider>

// Serves application icons to QML as image://icon/<name>, where <name> is an
// icon-theme name or the path of an image file.
class IconProvider final : public QQuickImageProvider
{
public:
    IconProvider();

    QPixmap requestPixmap(const QString &id, QSize *size, const QSize &requestedSize) override;

    // Selects an icon theme when the platform did not provide one.
    static void chooseTheme();
    static QPixmap load(const QString &name, int extent);
};
