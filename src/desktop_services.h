#pragma once

#include <QHash>
#include <QList>
#include <QObject>
#include <QPointF>
#include <QProcessEnvironment>
#include <QQuickItem>
#include <QString>
#include <QStringList>
#include <QVariantList>
#include <QVariantMap>

#include "desktop_entry.h"

// What the QML shell needs from the system: saved Program Manager state,
// starting programs, the installed applications and their icons, browsing
// the file system, and ending the session.
class DesktopServices final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString socketName READ socketName CONSTANT)
    Q_PROPERTY(QString stateFile READ stateFile CONSTANT)
    Q_PROPERTY(QString homePath READ homePath CONSTANT)
    Q_PROPERTY(bool powerActions READ powerActions CONSTANT)

public:
    explicit DesktopServices(QObject *parent = nullptr);

    // Name of the Wayland socket this compositor listens on.
    QString socketName() const { return m_socketName; }
    // The environment programs started by the desktop run in: it points
    // them at this desktop's display.
    QProcessEnvironment clientEnvironment() const;
    QString stateFile() const;
    QString homePath() const;
    // Whether this system can be shut down or restarted from here.
    bool powerActions() const;

    // X11 display served by XWayland, handed to programs once it is running.
    void setX11Display(const QString &display);
    // Tells the session bus where this desktop's display is, so that the
    // helpers the bus starts by itself (a password store's own prompt, for
    // one) open their windows here. Only done when this is the session.
    Q_INVOKABLE void announceEnvironment();

    Q_INVOKABLE QVariantMap loadState() const;
    Q_INVOKABLE bool saveState(const QVariantMap &state);

    // Starts a command line. Returns the new process id, or 0 after
    // reporting the problem through launchFailed.
    Q_INVOKABLE qint64 launch(const QString &commandLine, const QString &workingDirectory = {},
                              bool terminal = false);

    // Installed applications as { id, name, command, icon, terminal,
    // workingDir, categories }.
    Q_INVOKABLE QVariantList applications();
    Q_INVOKABLE void rescanApplications();
    // Image URL for an icon-theme name or image file; empty if neither.
    Q_INVOKABLE QString iconUrl(const QString &icon);
    // Image URL of the icon of the application a window belongs to.
    Q_INVOKABLE QString iconForApp(const QString &appId);

    // { path, parent, directories, files } for the Browse dialog.
    Q_INVOKABLE QVariantMap listDirectory(const QString &path, bool programsOnly) const;
    Q_INVOKABLE bool isDirectory(const QString &path) const;
    Q_INVOKABLE QStringList volumes() const;
    Q_INVOKABLE QString demoClientCommand() const;
    Q_INVOKABLE QVariantMap systemInfo() const;

    // "logout", "shutdown" or "restart".
    Q_INVOKABLE void endSession(const QString &action);

    // Tells the application holding the keyboard that it has lost it, when
    // one of the desktop's own windows becomes active. The seat offers no way
    // to do this from QML.
    Q_INVOKABLE void releaseKeyboard(QObject *seat);

    // Tells an application where the pointer is when it comes over one of
    // its windows (`item`, a surface item; `position` in the item's own
    // coordinates). Qt reports that moment in screen pixels where the
    // application expects its own units, so on a magnified desktop it would
    // believe the pointer to be somewhere else until the mouse next moved,
    // and a turn of the wheel would go to the wrong place.
    Q_INVOKABLE void pointerEntered(QQuickItem *item, const QPointF &position);

    // Passes a turn of the wheel, or fingers moved on a touch pad, to the
    // program under the pointer, in wheel units (120 a notch, positive away
    // from the user or to the left). Qt's own seat rounds each event down to
    // a tenth of a notch, which loses a slow scroll altogether and makes a
    // faster one jerky; here the exact amount is sent. `frame` ends the
    // event with the marker XWayland waits for before acting on it. Qt's
    // seat is too old a version to include that marker, so strictly it is
    // not XWayland's to receive, but XWayland acts on nothing without it.
    Q_INVOKABLE void scroll(QQuickItem *item, qreal horizontal, qreal vertical, bool frame = false);

    // Moves the computer's clock by this many milliseconds. The system's
    // time service does it, and may refuse; `clockFailed` then says why.
    Q_INVOKABLE void adjustClock(qint64 milliseconds);

signals:
    void launchFailed(const QString &message);
    void clockFailed(const QString &reason);

private:
    const QList<DesktopEntry> &entries();
    QString findTerminal() const;

    QString m_socketName = QStringLiteral("win31de-0");
    QString m_x11Display;
    QList<DesktopEntry> m_entries;
    bool m_entriesLoaded = false;
    QHash<QString, QString> m_iconUrls;
};
