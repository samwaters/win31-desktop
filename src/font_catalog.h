#pragma once

#include <QObject>
#include <QProcess>
#include <QString>
#include <QStringList>
#include <QVariantList>
#include <QVariantMap>

class Settings;

// The fonts Control Panel's Fonts item lists, adds and removes. Fonts are
// found through fontconfig's own tools. A font is added by placing it in the
// user's font directory, and removed by deleting it there or, for a font the
// user does not own, by a "reject" rule in the user's fontconfig settings.
// The TrueType options are rules in that same file. Nothing here needs more
// than the user's own files.
//
// A font is described to QML as a map: name (as listed), family, style,
// files, scalable, format, sizes (pixel sizes of a bitmap font) and
// kilobytes (size on disk).
class FontCatalog final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool trueTypeEnabled READ trueTypeEnabled NOTIFY trueTypeChanged)
    Q_PROPERTY(bool trueTypeOnly READ trueTypeOnly NOTIFY trueTypeChanged)

public:
    explicit FontCatalog(Settings *settings, QObject *parent = nullptr);

    Q_INVOKABLE QVariantList installed() const;

    // Reads the names of the fonts in a directory, a few files at a time.
    // scanProgress reports how far it is; scanned delivers the list.
    Q_INVOKABLE void scan(const QString &directory);
    Q_INVOKABLE void cancelScan();

    // Returns "" when the font was added, "installed" when a font of that
    // name is already there, "copy" when a file could not be copied and
    // "invalid" when fontconfig does not list the font afterwards.
    Q_INVOKABLE QString add(const QVariantMap &font, bool copy);
    // Returns 0 when nothing could be done, 1 when the font was removed and
    // 2 when it was removed but its file could not be deleted as asked.
    Q_INVOKABLE int remove(const QVariantMap &font, bool deleteFile);

    bool trueTypeEnabled() const;
    bool trueTypeOnly() const;
    Q_INVOKABLE void setTrueType(bool enabled, bool only);

    Q_INVOKABLE QString fontDirectory() const;

signals:
    void scanProgress(int percent);
    void scanned(const QString &directory, const QVariantList &fonts);
    void trueTypeChanged();

private:
    QVariantList describe(const QByteArray &listing) const;
    QString rulesFile() const;
    QStringList rejected() const;
    bool writeRules(const QStringList &rejectedFiles) const;
    void refreshCache() const;
    void scanNext();

    Settings *m_settings = nullptr;
    QProcess m_scanner;
    QString m_scanDirectory;
    QStringList m_scanFiles;
    qsizetype m_scanTotal = 0;
    QByteArray m_scanOutput;
};
