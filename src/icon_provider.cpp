#include "icon_provider.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QHash>
#include <QImage>
#include <QPainter>
#include <QSet>
#include <QSettings>
#include <QStandardPaths>
#include <QSvgRenderer>
#include <QUrl>

#include <algorithm>

// Icons are looked up here rather than through QIcon::fromTheme. Qt reads one
// theme and what it inherits, and can only draw SVG files when its SVG plugin
// happens to be installed; most themes now ship little else. Here every
// installed theme is a fallback for the chosen one, and SVG files are drawn
// with Qt's SVG library directly.
namespace {

struct ThemeDirectory
{
    QString path;       // below the theme's own directory, e.g. "48x48/apps"
    int size = 0;
    bool scalable = false;
};

struct Theme
{
    QStringList roots;  // every place this theme has files, most local first
    QList<ThemeDirectory> directories;
    QStringList inherits;
};

const QStringList &extensions()
{
    static const QStringList list = {QStringLiteral(".png"), QStringLiteral(".svg"),
                                     QStringLiteral(".svgz"), QStringLiteral(".xpm")};
    return list;
}

// Where themes are installed, most local first.
const QStringList &baseDirectories()
{
    static const QStringList list = [] {
        QStringList found;
        const auto add = [&found](const QString &path) {
            if (!found.contains(path) && QFileInfo(path).isDir())
                found.append(path);
        };
        add(QDir::homePath() + QStringLiteral("/.icons"));
        for (const QString &data : QStandardPaths::standardLocations(QStandardPaths::GenericDataLocation))
            add(data + QStringLiteral("/icons"));
        add(QStringLiteral("/usr/share/icons"));
        return found;
    }();
    return list;
}

// Directories of single images that belong to no theme.
const QStringList &looseDirectories()
{
    static const QStringList list = [] {
        QStringList found = baseDirectories();
        for (const QString &data : QStandardPaths::standardLocations(QStandardPaths::GenericDataLocation)) {
            const QString pixmaps = data + QStringLiteral("/pixmaps");
            if (!found.contains(pixmaps) && QFileInfo(pixmaps).isDir())
                found.append(pixmaps);
        }
        if (!found.contains(QStringLiteral("/usr/share/pixmaps")))
            found.append(QStringLiteral("/usr/share/pixmaps"));
        return found;
    }();
    return list;
}

Theme readTheme(const QString &name)
{
    Theme theme;
    QString index;
    for (const QString &base : baseDirectories()) {
        const QString root = base + QLatin1Char('/') + name;
        if (!QFileInfo(root).isDir())
            continue;
        theme.roots.append(root);
        if (index.isEmpty() && QFileInfo::exists(root + QStringLiteral("/index.theme")))
            index = root + QStringLiteral("/index.theme");
    }
    if (index.isEmpty())
        return theme;

    QSettings file(index, QSettings::IniFormat);
    file.beginGroup(QStringLiteral("Icon Theme"));
    theme.inherits = file.value(QStringLiteral("Inherits")).toStringList();
    QStringList directories = file.value(QStringLiteral("Directories")).toStringList();
    directories += file.value(QStringLiteral("ScaledDirectories")).toStringList();
    file.endGroup();

    for (const QString &directory : std::as_const(directories)) {
        if (directory.isEmpty())
            continue;
        file.beginGroup(directory);
        ThemeDirectory entry;
        entry.path = directory;
        entry.size = file.value(QStringLiteral("Size")).toInt();
        entry.scalable = file.value(QStringLiteral("Type")).toString() == QLatin1String("Scalable");
        const int scale = file.value(QStringLiteral("Scale"), 1).toInt();
        file.endGroup();
        // Double-density copies show the same picture, and symbolic icons
        // are one-colour outlines meant for buttons.
        if (scale > 1 || entry.size <= 0 || directory.contains(QLatin1String("symbolic")))
            continue;
        theme.directories.append(entry);
    }
    return theme;
}

const Theme &theme(const QString &name)
{
    static QHash<QString, Theme> themes;
    auto it = themes.find(name);
    if (it == themes.end())
        it = themes.insert(name, readTheme(name));
    return it.value();
}

// The icon theme the user picked in another desktop, if any can be found.
QString configuredTheme()
{
    const QString config = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation);
    for (const char *gtk : {"/gtk-4.0/settings.ini", "/gtk-3.0/settings.ini"}) {
        QSettings file(config + QLatin1String(gtk), QSettings::IniFormat);
        const QString name = file.value(QStringLiteral("Settings/gtk-icon-theme-name")).toString();
        if (!name.isEmpty())
            return name;
    }
    QFile xfce(config + QStringLiteral("/xfce4/xfconf/xfce-perchannel-xml/xsettings.xml"));
    if (xfce.open(QIODevice::ReadOnly)) {
        const QString text = QString::fromUtf8(xfce.readAll());
        const qsizetype at = text.indexOf(QLatin1String("name=\"IconThemeName\""));
        const qsizetype value = at < 0 ? -1 : text.indexOf(QLatin1String("value=\""), at);
        const qsizetype end = value < 0 ? -1 : text.indexOf(QLatin1Char('"'), value + 7);
        if (end > value + 7 && end < text.indexOf(QLatin1Char('>'), at))
            return text.mid(value + 7, end - value - 7);
    }
    QSettings kde(config + QStringLiteral("/kdeglobals"), QSettings::IniFormat);
    return kde.value(QStringLiteral("Icons/Theme")).toString();
}

QStringList &themeOrder()
{
    static QStringList order;
    return order;
}

// The chosen theme, then what it inherits, then the theme applications
// install their own icons into, then everything else that is installed.
void buildThemeOrder(const QString &chosen)
{
    QStringList order;
    QStringList queue;
    if (!chosen.isEmpty())
        queue.append(chosen);
    while (!queue.isEmpty()) {
        const QString name = queue.takeFirst();
        if (order.contains(name) || name == QLatin1String("hicolor") || theme(name).roots.isEmpty())
            continue;
        order.append(name);
        queue += theme(name).inherits;
    }
    order.append(QStringLiteral("hicolor"));

    static const QStringList preferred = {
        QStringLiteral("Adwaita"),    QStringLiteral("AdwaitaLegacy"), QStringLiteral("breeze"),
        QStringLiteral("Papirus"),    QStringLiteral("elementary"),    QStringLiteral("elementary-xfce"),
        QStringLiteral("Yaru"),       QStringLiteral("oxygen"),        QStringLiteral("gnome"),
        QStringLiteral("Tango"),      QStringLiteral("mate"),          QStringLiteral("Humanity"),
    };
    QStringList others;
    for (const QString &base : baseDirectories()) {
        const QStringList names = QDir(base).entryList(QDir::Dirs | QDir::NoDotAndDotDot, QDir::Name);
        for (const QString &name : names) {
            if (!others.contains(name) && QFileInfo::exists(base + QLatin1Char('/') + name + QStringLiteral("/index.theme")))
                others.append(name);
        }
    }
    std::stable_sort(others.begin(), others.end(), [](const QString &a, const QString &b) {
        const auto rank = [](const QString &name) {
            const qsizetype at = preferred.indexOf(name);
            return at < 0 ? preferred.size() : at;
        };
        return rank(a) < rank(b);
    });
    for (const QString &name : std::as_const(others)) {
        if (!order.contains(name) && !theme(name).directories.isEmpty())
            order.append(name);
    }
    themeOrder() = order;
}

// The best file a theme has for an icon of this size; empty if it has none.
QString findInTheme(const Theme &theme, const QString &name, int extent)
{
    QString best;
    int bestCost = -1;
    for (const ThemeDirectory &directory : theme.directories) {
        // The exact size first, then a drawing that scales, then the nearest
        // larger picture, and only then a smaller one to enlarge.
        const int cost = directory.scalable ? 1
            : directory.size == extent ? 0
            : directory.size > extent ? 2 + directory.size - extent
            : 2000 + extent - directory.size;
        if (bestCost >= 0 && cost >= bestCost)
            continue;
        for (const QString &root : theme.roots) {
            bool found = false;
            for (const QString &extension : extensions()) {
                const QString path = root + QLatin1Char('/') + directory.path + QLatin1Char('/') + name + extension;
                if (QFileInfo(path).isFile()) {
                    best = path;
                    bestCost = cost;
                    found = true;
                    break;
                }
            }
            if (found)
                break;
        }
    }
    return best;
}

QString findFile(const QString &requested, int extent)
{
    if (QFileInfo(requested).isAbsolute())
        return QFileInfo(requested).isFile() ? requested : QString();

    // Some desktop files give the file name of the icon, not its name.
    QString name = requested;
    for (const QString &extension : extensions()) {
        if (name.endsWith(extension, Qt::CaseInsensitive)) {
            name.chop(extension.size());
            break;
        }
    }
    if (name.isEmpty() || name.contains(QLatin1Char('/')))
        return {};

    for (const QString &themeName : std::as_const(themeOrder())) {
        const QString path = findInTheme(theme(themeName), name, extent);
        if (!path.isEmpty())
            return path;
    }
    for (const QString &directory : looseDirectories()) {
        for (const QString &extension : extensions()) {
            const QString path = directory + QLatin1Char('/') + name + extension;
            if (QFileInfo(path).isFile())
                return path;
        }
        // Debian's menu pictures carry their size in the name.
        const QString sized = directory + QLatin1Char('/') + name + QStringLiteral("_%1x%1.xpm").arg(extent);
        if (QFileInfo(sized).isFile())
            return sized;
    }
    return {};
}

// The picture in a file, fitted into a square of this size.
QPixmap readFile(const QString &path, int extent)
{
    QImage canvas(extent, extent, QImage::Format_ARGB32_Premultiplied);
    canvas.fill(Qt::transparent);
    QPainter painter(&canvas);

    if (path.endsWith(QLatin1String(".svg"), Qt::CaseInsensitive)
        || path.endsWith(QLatin1String(".svgz"), Qt::CaseInsensitive)) {
        QSvgRenderer renderer(path);
        if (!renderer.isValid())
            return {};
        QSizeF size = renderer.defaultSize();
        if (size.isEmpty())
            size = QSizeF(extent, extent);
        size.scale(extent, extent, Qt::KeepAspectRatio);
        painter.setRenderHint(QPainter::Antialiasing);
        painter.setRenderHint(QPainter::SmoothPixmapTransform);
        renderer.render(&painter, QRectF((extent - size.width()) / 2, (extent - size.height()) / 2,
                                         size.width(), size.height()));
    } else {
        QImage image(path);
        if (image.isNull())
            return {};
        if (image.width() != extent || image.height() != extent)
            image = image.scaled(extent, extent, Qt::KeepAspectRatio, Qt::SmoothTransformation);
        painter.drawImage((extent - image.width()) / 2, (extent - image.height()) / 2, image);
    }
    painter.end();
    return QPixmap::fromImage(canvas);
}

} // namespace

IconProvider::IconProvider()
    : QQuickImageProvider(QQuickImageProvider::Pixmap)
{
}

void IconProvider::chooseTheme()
{
    QString chosen = qEnvironmentVariable("WIN31DE_ICON_THEME");
    if (chosen.isEmpty())
        chosen = configuredTheme();
    buildThemeOrder(chosen);
}

QString IconProvider::locate(const QString &name, int extent)
{
    if (themeOrder().isEmpty())
        chooseTheme();
    return name.isEmpty() ? QString() : findFile(name, extent);
}

QPixmap IconProvider::load(const QString &name, int extent)
{
    // Asked for twice or more for every icon: once to see whether there is
    // one, then each time it is drawn.
    static QHash<QString, QPixmap> cache;
    const QString key = name + QLatin1Char('@') + QString::number(extent);
    const auto cached = cache.constFind(key);
    if (cached != cache.constEnd())
        return cached.value();

    const QString path = locate(name, extent);
    const QPixmap pixmap = path.isEmpty() ? QPixmap() : readFile(path, extent);
    cache.insert(key, pixmap);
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
