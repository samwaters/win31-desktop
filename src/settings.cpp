#include "settings.h"

#include <QDir>
#include <QFileInfo>
#include <QStandardPaths>
#include <QUrl>

#include "display_scale.h"

namespace {

QString path(const QString &section, const QString &key)
{
    return section + QLatin1Char('/') + key;
}

const QStringList pictureFilters{QStringLiteral("*.bmp"), QStringLiteral("*.png"), QStringLiteral("*.jpg"),
                                 QStringLiteral("*.jpeg"), QStringLiteral("*.gif")};

} // namespace

Settings::Settings(QObject *parent)
    : QObject(parent)
    , m_file(DisplayScale::settingsFile(), QSettings::IniFormat)
{
}

QString Settings::text(const QString &section, const QString &key, const QString &fallback) const
{
    const QVariant value = m_file.value(path(section, key));
    if (!value.isValid())
        return fallback;
    // An unquoted comma in the file makes a list of the value.
    if (value.typeId() == QMetaType::QStringList)
        return value.toStringList().join(QLatin1Char(','));
    return value.toString();
}

int Settings::number(const QString &section, const QString &key, int fallback) const
{
    bool ok = false;
    const int value = text(section, key).trimmed().toInt(&ok);
    return ok ? value : fallback;
}

bool Settings::flag(const QString &section, const QString &key, bool fallback) const
{
    const QString value = text(section, key).trimmed().toLower();
    if (value.isEmpty())
        return fallback;
    return value == QLatin1String("1") || value == QLatin1String("yes") || value == QLatin1String("true");
}

void Settings::store(const QString &section, const QString &key, const QVariant &value)
{
    if (value.typeId() == QMetaType::Bool)
        m_file.setValue(path(section, key), value.toBool() ? 1 : 0);
    else
        m_file.setValue(path(section, key), value);
}

void Settings::remove(const QString &section, const QString &key)
{
    m_file.remove(path(section, key));
}

QStringList Settings::keys(const QString &section) const
{
    m_file.beginGroup(section);
    const QStringList list = m_file.childKeys();
    m_file.endGroup();
    return list;
}

QColor Settings::color(const QString &key, const QString &fallbackName) const
{
    const QColor fallback(fallbackName);
    const QStringList parts = text(QStringLiteral("Colors"), key).split(QLatin1Char(' '), Qt::SkipEmptyParts);
    if (parts.size() != 3)
        return fallback;
    bool redOk = false, greenOk = false, blueOk = false;
    const int red = parts.at(0).toInt(&redOk);
    const int green = parts.at(1).toInt(&greenOk);
    const int blue = parts.at(2).toInt(&blueOk);
    if (!redOk || !greenOk || !blueOk || red < 0 || red > 255 || green < 0 || green > 255 || blue < 0 || blue > 255)
        return fallback;
    return QColor(red, green, blue);
}

void Settings::storeColor(const QString &key, const QColor &value)
{
    store(QStringLiteral("Colors"), key,
          QStringLiteral("%1 %2 %3").arg(value.red()).arg(value.green()).arg(value.blue()));
}

QString Settings::wallpaperDirectory() const
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation)
        + QStringLiteral("/win31de/wallpapers");
}

QStringList Settings::wallpapers() const
{
    return QDir(wallpaperDirectory()).entryList(pictureFilters, QDir::Files | QDir::Readable, QDir::Name);
}

QString Settings::wallpaperUrl(const QString &name) const
{
    QString file = name.trimmed();
    if (file.isEmpty())
        return {};
    if (file.startsWith(QLatin1String("~/")))
        file = QDir::homePath() + file.mid(1);
    if (QDir::isRelativePath(file))
        file = wallpaperDirectory() + QLatin1Char('/') + file;
    const QFileInfo info(file);
    if (!info.isFile() || !info.isReadable())
        return {};
    return QUrl::fromLocalFile(info.absoluteFilePath()).toString();
}

PatternProvider::PatternProvider()
    : QQuickImageProvider(QQuickImageProvider::Image)
{
}

QImage PatternProvider::requestImage(const QString &id, QSize *size, const QSize &)
{
    const QStringList parts = id.split(QLatin1Char('/'));
    const QColor foreground(QLatin1Char('#') + parts.value(0));
    const QColor background(QLatin1Char('#') + parts.value(1));
    const QStringList rows = parts.value(2).split(QLatin1Char(' '), Qt::SkipEmptyParts);

    QImage image(8, 8, QImage::Format_RGB32);
    image.fill(background.isValid() ? background : QColor(Qt::white));
    for (int y = 0; y < 8 && y < rows.size(); ++y) {
        const int bits = rows.at(y).toInt();
        for (int x = 0; x < 8; ++x) {
            if (bits & (0x80 >> x))
                image.setPixelColor(x, y, foreground.isValid() ? foreground : QColor(Qt::black));
        }
    }
    if (size)
        *size = image.size();
    return image;
}
