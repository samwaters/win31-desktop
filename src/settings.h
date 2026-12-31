#pragma once

#include <QColor>
#include <QObject>
#include <QQuickImageProvider>
#include <QSettings>
#include <QString>
#include <QStringList>
#include <QVariant>

// The desktop's settings file (win31de.ini), laid out like the original
// WIN.INI and CONTROL.INI: sections of "key=value" lines. Control Panel reads
// and writes it through this object; Theme and Config load from it at start.
class Settings final : public QObject
{
    Q_OBJECT

public:
    explicit Settings(QObject *parent = nullptr);

    Q_INVOKABLE QString text(const QString &section, const QString &key, const QString &fallback = {}) const;
    Q_INVOKABLE int number(const QString &section, const QString &key, int fallback) const;
    Q_INVOKABLE bool flag(const QString &section, const QString &key, bool fallback) const;
    Q_INVOKABLE void store(const QString &section, const QString &key, const QVariant &value);
    Q_INVOKABLE void remove(const QString &section, const QString &key);
    Q_INVOKABLE QStringList keys(const QString &section) const;

    // Colours are kept as "red green blue", as WIN.INI kept them.
    Q_INVOKABLE QColor color(const QString &key, const QString &fallback) const;
    Q_INVOKABLE void storeColor(const QString &key, const QColor &value);

    // Wallpapers: pictures in the wallpaper directory are offered by name;
    // any other picture is named by its path.
    Q_INVOKABLE QString wallpaperDirectory() const;
    Q_INVOKABLE QStringList wallpapers() const;
    // Image URL for a wallpaper name or path; empty if there is no such file.
    Q_INVOKABLE QString wallpaperUrl(const QString &name) const;

private:
    mutable QSettings m_file;
};

// Serves the desktop pattern to QML as
// image://pattern/<foreground>/<background>/<eight row values>, an 8x8 tile.
// Colours are given without the leading '#'. In each row value the highest
// bit is the leftmost pixel, and a set bit takes the foreground colour.
class PatternProvider final : public QQuickImageProvider
{
public:
    PatternProvider();
    QImage requestImage(const QString &id, QSize *size, const QSize &requestedSize) override;
};
