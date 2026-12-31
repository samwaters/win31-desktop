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

    // Works out which icon themes to look in, and in what order: the one
    // named by WIN31DE_ICON_THEME or picked in another desktop's settings
    // comes first, and every other installed theme is a fallback.
    static void chooseTheme();
    // The file that holds an icon, given its theme name or a path; empty if
    // there is none.
    static QString locate(const QString &name, int extent);
    static QPixmap load(const QString &name, int extent);
};
