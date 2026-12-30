#include "icon_provider.h"

#include <QDir>
#include <QFileInfo>
#include <QIcon>
#include <QUrl>

IconProvider::IconProvider()
    : QQuickImageProvider(QQuickImageProvider::Pixmap)
{
}

void IconProvider::chooseTheme()
{
    const QString requested = qEnvironmentVariable("WIN31DE_ICON_THEME");
    if (!requested.isEmpty()) {
        QIcon::setThemeName(requested);
        return;
    }
    if (!QIcon::themeName().isEmpty() && QIcon::themeName() != QLatin1String("hicolor"))
        return;

    const QStringList candidates = {
        QStringLiteral("Adwaita"), QStringLiteral("breeze"), QStringLiteral("Papirus"),
        QStringLiteral("elementary"), QStringLiteral("Yaru"), QStringLiteral("oxygen"),
        QStringLiteral("gnome"), QStringLiteral("Tango"),
    };
    for (const QString &candidate : candidates) {
        for (const QString &directory : QIcon::themeSearchPaths()) {
            if (QFileInfo::exists(directory + QLatin1Char('/') + candidate + QStringLiteral("/index.theme"))) {
                QIcon::setThemeName(candidate);
                return;
            }
        }
    }
}

QPixmap IconProvider::load(const QString &name, int extent)
{
    if (name.isEmpty())
        return {};

    QPixmap pixmap;
    if (QFileInfo(name).isAbsolute()) {
        pixmap = QIcon(name).pixmap(extent, extent);
    } else {
        pixmap = QIcon::fromTheme(name).pixmap(extent, extent);
        // Applications without a themed icon often install one image here.
        static const QStringList suffixes = {
            QString(), QStringLiteral(".png"), QStringLiteral(".svg"), QStringLiteral(".xpm")};
        for (qsizetype i = 0; pixmap.isNull() && i < suffixes.size(); ++i) {
            const QString candidate = QStringLiteral("/usr/share/pixmaps/") + name + suffixes.at(i);
            if (QFileInfo(candidate).isFile())
                pixmap = QIcon(candidate).pixmap(extent, extent);
        }
    }
    if (pixmap.isNull())
        return {};
    if (pixmap.width() != extent || pixmap.height() != extent)
        pixmap = pixmap.scaled(extent, extent, Qt::KeepAspectRatio, Qt::SmoothTransformation);
    return pixmap;
}

QPixmap IconProvider::requestPixmap(const QString &id, QSize *size, const QSize &requestedSize)
{
    const int extent = requestedSize.width() > 0 ? requestedSize.width() : 32;
    const QPixmap pixmap = load(QUrl::fromPercentEncoding(id.toUtf8()), extent);
    if (size)
        *size = pixmap.size();
    return pixmap;
}
