#include "desktop_entry.h"

#include <QDir>
#include <QDirIterator>
#include <QFile>
#include <QFileInfo>
#include <QHash>
#include <QLocale>
#include <QSet>
#include <QStandardPaths>
#include <QTextStream>

#include <algorithm>

namespace {

// Undoes the escapes the specification defines for string values.
QString unescapeValue(const QString &raw)
{
    QString text;
    text.reserve(raw.size());
    for (qsizetype i = 0; i < raw.size(); ++i) {
        const QChar c = raw.at(i);
        if (c != QLatin1Char('\\') || i + 1 == raw.size()) {
            text.append(c);
            continue;
        }
        const QChar next = raw.at(++i);
        if (next == QLatin1Char('s'))
            text.append(QLatin1Char(' '));
        else if (next == QLatin1Char('n'))
            text.append(QLatin1Char('\n'));
        else if (next == QLatin1Char('t'))
            text.append(QLatin1Char('\t'));
        else if (next == QLatin1Char('r'))
            text.append(QLatin1Char('\r'));
        else if (next == QLatin1Char('\\'))
            text.append(QLatin1Char('\\'));
        else
            text.append(QLatin1Char('\\')).append(next);
    }
    return text;
}

QStringList splitList(const QString &raw)
{
    QStringList values;
    QString current;
    for (qsizetype i = 0; i < raw.size(); ++i) {
        const QChar c = raw.at(i);
        if (c == QLatin1Char('\\') && i + 1 < raw.size() && raw.at(i + 1) == QLatin1Char(';')) {
            current.append(QLatin1Char(';'));
            ++i;
        } else if (c == QLatin1Char(';')) {
            if (!current.isEmpty())
                values.append(unescapeValue(current));
            current.clear();
        } else {
            current.append(c);
        }
    }
    if (!current.isEmpty())
        values.append(unescapeValue(current));
    return values;
}

QHash<QString, QString> readMainGroup(const QString &path)
{
    QHash<QString, QString> keys;
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text))
        return keys;

    QTextStream stream(&file);
    bool inMainGroup = false;
    while (!stream.atEnd()) {
        const QString line = stream.readLine().trimmed();
        if (line.isEmpty() || line.startsWith(QLatin1Char('#')))
            continue;
        if (line.startsWith(QLatin1Char('['))) {
            if (inMainGroup)
                break;                      // the main group is always first
            inMainGroup = line == QLatin1String("[Desktop Entry]");
            continue;
        }
        const qsizetype equals = line.indexOf(QLatin1Char('='));
        if (!inMainGroup || equals <= 0)
            continue;
        keys.insert(line.left(equals).trimmed(), line.mid(equals + 1).trimmed());
    }
    return keys;
}

// Picks the best translation of a key for the current locale.
QString localized(const QHash<QString, QString> &keys, const QString &key)
{
    const QString locale = QLocale::system().name();          // "de_DE"
    const QString language = locale.section(QLatin1Char('_'), 0, 0);
    for (const QString &suffix : {locale, language}) {
        const auto found = keys.constFind(key + QLatin1Char('[') + suffix + QLatin1Char(']'));
        if (found != keys.constEnd())
            return unescapeValue(found.value());
    }
    return unescapeValue(keys.value(key));
}

bool isTrue(const QHash<QString, QString> &keys, const QString &key)
{
    return keys.value(key).compare(QLatin1String("true"), Qt::CaseInsensitive) == 0;
}

QStringList currentDesktops()
{
    return qEnvironmentVariable("XDG_CURRENT_DESKTOP", QStringLiteral("Win31DE"))
        .split(QLatin1Char(':'), Qt::SkipEmptyParts);
}

bool shownOnThisDesktop(const QHash<QString, QString> &keys)
{
    const QStringList desktops = currentDesktops();
    const auto mentions = [&desktops](const QStringList &names) {
        return std::any_of(names.begin(), names.end(),
                           [&desktops](const QString &name) { return desktops.contains(name); });
    };
    if (keys.contains(QStringLiteral("OnlyShowIn")))
        return mentions(splitList(keys.value(QStringLiteral("OnlyShowIn"))));
    return !mentions(splitList(keys.value(QStringLiteral("NotShowIn"))));
}

// Splits an Exec value into arguments. Quoted arguments may escape the
// characters the specification lists; field codes are only recognised
// outside quotes.
struct ExecWord
{
    QString text;
    bool quoted = false;
};

QList<ExecWord> splitExec(const QString &exec)
{
    QList<ExecWord> words;
    ExecWord current;
    bool inWord = false;
    bool inQuotes = false;
    for (qsizetype i = 0; i < exec.size(); ++i) {
        const QChar c = exec.at(i);
        if (inQuotes) {
            if (c == QLatin1Char('\\') && i + 1 < exec.size())
                current.text.append(exec.at(++i));
            else if (c == QLatin1Char('"'))
                inQuotes = false;
            else
                current.text.append(c);
        } else if (c == QLatin1Char('"')) {
            inQuotes = true;
            inWord = true;
            current.quoted = true;
        } else if (c.isSpace()) {
            if (inWord)
                words.append(current);
            current = {};
            inWord = false;
        } else {
            current.text.append(c);
            inWord = true;
        }
    }
    if (inWord)
        words.append(current);
    return words;
}

QStringList expandExec(const QString &exec, const DesktopEntry &entry)
{
    QStringList arguments;
    for (const ExecWord &word : splitExec(exec)) {
        if (word.quoted) {
            arguments.append(word.text);
            continue;
        }
        if (word.text == QLatin1String("%i")) {
            if (!entry.icon.isEmpty())
                arguments << QStringLiteral("--icon") << entry.icon;
            continue;
        }

        QString expanded;
        bool onlyFieldCodes = true;
        for (qsizetype i = 0; i < word.text.size(); ++i) {
            const QChar c = word.text.at(i);
            if (c != QLatin1Char('%') || i + 1 == word.text.size()) {
                expanded.append(c);
                onlyFieldCodes = false;
                continue;
            }
            const QChar code = word.text.at(++i);
            if (code == QLatin1Char('%')) {
                expanded.append(QLatin1Char('%'));
                onlyFieldCodes = false;
            } else if (code == QLatin1Char('c')) {
                expanded.append(entry.name);
                onlyFieldCodes = false;
            } else if (code == QLatin1Char('k')) {
                expanded.append(entry.path);
                onlyFieldCodes = false;
            }
            // %f %F %u %U stand for files to open, and there are none; the
            // remaining codes are deprecated. All of them expand to nothing.
        }
        if (!onlyFieldCodes || !expanded.isEmpty())
            arguments.append(expanded);
    }
    return arguments;
}

} // namespace

bool DesktopEntry::parse(const QString &path, const QString &id, DesktopEntry *entry)
{
    const QHash<QString, QString> keys = readMainGroup(path);
    if (keys.value(QStringLiteral("Type")) != QLatin1String("Application"))
        return false;
    if (isTrue(keys, QStringLiteral("Hidden")))
        return false;

    const QString tryExec = unescapeValue(keys.value(QStringLiteral("TryExec")));
    if (!tryExec.isEmpty()) {
        const bool found = QFileInfo(tryExec).isAbsolute()
            ? QFileInfo(tryExec).isExecutable()
            : !QStandardPaths::findExecutable(tryExec).isEmpty();
        if (!found)
            return false;
    }

    DesktopEntry result;
    result.id = id;
    result.path = path;
    result.name = localized(keys, QStringLiteral("Name"));
    result.icon = localized(keys, QStringLiteral("Icon"));
    result.workingDirectory = unescapeValue(keys.value(QStringLiteral("Path")));
    result.startupWmClass = unescapeValue(keys.value(QStringLiteral("StartupWMClass")));
    result.categories = splitList(keys.value(QStringLiteral("Categories")));
    result.terminal = isTrue(keys, QStringLiteral("Terminal"));
    result.listed = !isTrue(keys, QStringLiteral("NoDisplay")) && shownOnThisDesktop(keys);
    result.arguments = expandExec(unescapeValue(keys.value(QStringLiteral("Exec"))), result);
    if (result.name.isEmpty() || result.arguments.isEmpty())
        return false;

    *entry = result;
    return true;
}

QList<DesktopEntry> DesktopEntry::installed()
{
    QList<DesktopEntry> entries;
    QSet<QString> seen;
    const QStringList roots = QStandardPaths::standardLocations(QStandardPaths::GenericDataLocation);
    for (const QString &root : roots) {
        const QDir applications(root + QStringLiteral("/applications"));
        if (!applications.exists())
            continue;
        QDirIterator files(applications.path(), {QStringLiteral("*.desktop")}, QDir::Files,
                           QDirIterator::Subdirectories | QDirIterator::FollowSymlinks);
        while (files.hasNext()) {
            const QString path = files.next();
            QString id = applications.relativeFilePath(path);
            id.replace(QLatin1Char('/'), QLatin1Char('-'));
            if (seen.contains(id))
                continue;
            seen.insert(id);        // even when unusable: it masks later copies
            DesktopEntry entry;
            if (parse(path, id, &entry))
                entries.append(entry);
        }
    }
    std::sort(entries.begin(), entries.end(), [](const DesktopEntry &a, const DesktopEntry &b) {
        return a.name.compare(b.name, Qt::CaseInsensitive) < 0;
    });
    return entries;
}

QStringList CommandLine::split(const QString &commandLine)
{
    QStringList words;
    QString current;
    bool inWord = false;
    QChar quote;
    for (qsizetype i = 0; i < commandLine.size(); ++i) {
        const QChar c = commandLine.at(i);
        if (!quote.isNull()) {
            if (c == quote)
                quote = QChar();
            else if (c == QLatin1Char('\\') && quote == QLatin1Char('"') && i + 1 < commandLine.size())
                current.append(commandLine.at(++i));
            else
                current.append(c);
        } else if (c == QLatin1Char('"') || c == QLatin1Char('\'')) {
            quote = c;
            inWord = true;
        } else if (c == QLatin1Char('\\') && i + 1 < commandLine.size()) {
            current.append(commandLine.at(++i));
            inWord = true;
        } else if (c.isSpace()) {
            if (inWord)
                words.append(current);
            current.clear();
            inWord = false;
        } else {
            current.append(c);
            inWord = true;
        }
    }
    if (inWord)
        words.append(current);
    return words;
}

QString CommandLine::join(const QStringList &arguments)
{
    QStringList words;
    for (const QString &argument : arguments) {
        const bool plain = !argument.isEmpty()
            && std::none_of(argument.begin(), argument.end(), [](QChar c) {
                   return c.isSpace() || c == QLatin1Char('"') || c == QLatin1Char('\'')
                       || c == QLatin1Char('\\');
               });
        if (plain) {
            words.append(argument);
            continue;
        }
        QString quoted = argument;
        quoted.replace(QLatin1Char('\\'), QLatin1String("\\\\"));
        quoted.replace(QLatin1Char('"'), QLatin1String("\\\""));
        words.append(QLatin1Char('"') + quoted + QLatin1Char('"'));
    }
    return words.join(QLatin1Char(' '));
}
