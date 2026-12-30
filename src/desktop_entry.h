#pragma once

#include <QList>
#include <QString>
#include <QStringList>

// One application described by a freedesktop.org desktop entry file.
struct DesktopEntry
{
    QString id;                // desktop file ID, e.g. "org.kde.konsole.desktop"
    QString path;
    QString name;
    QString icon;
    QString workingDirectory;
    QString startupWmClass;
    QStringList categories;
    QStringList arguments;     // Exec with its field codes expanded; program first
    bool terminal = false;
    bool listed = true;        // false for NoDisplay entries and other desktops' entries

    // Reads an Application entry. Returns false for anything that cannot be
    // launched: other entry types, Hidden entries, a failed TryExec, no Exec.
    static bool parse(const QString &path, const QString &id, DesktopEntry *entry);

    // Every launchable entry in the XDG data directories, sorted by name. An
    // entry in an earlier directory replaces one with the same ID later on.
    static QList<DesktopEntry> installed();
};

// Command lines as the Run dialog and program items store them: words
// separated by spaces, with quotes or backslashes protecting special
// characters.
namespace CommandLine {
QStringList split(const QString &commandLine);
QString join(const QStringList &arguments);
}
