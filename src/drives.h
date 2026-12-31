#pragma once

#include <QDBusConnection>
#include <QDBusObjectPath>
#include <QMap>
#include <QObject>
#include <QString>
#include <QTimer>
#include <QVariantList>
#include <QVariantMap>

using DriveInterfaces = QMap<QString, QVariantMap>;
using DriveObjects = QMap<QDBusObjectPath, DriveInterfaces>;

// What the Drives window shows and does: the removable drives that are
// plugged in, and mounting and unmounting them. The system's disk service,
// UDisks2, does the work over the message bus, and decides through polkit
// what the person at the screen may do. The desktop needs no extra rights
// for it and runs nothing as root.
//
// Nothing here reacts to a drive being plugged in beyond bringing the list
// up to date: nothing is mounted without being asked, and nothing pops up.
class Drives final : public QObject
{
    Q_OBJECT
    // False when the disk service cannot be reached; `problem` says why.
    Q_PROPERTY(bool available READ available NOTIFY changed)
    Q_PROPERTY(QString problem READ problem NOTIFY changed)
    // One entry for each file system on a removable drive: path (the
    // service's name for it), device, name, driveName, kind ("USB", "SD
    // card", "CD/DVD" or ""), fileSystem, size, state ("mounted",
    // "unmounted", "encrypted" or "unformatted"), mountPoint, readOnly, and
    // for a mounted one total, used and free, in bytes.
    Q_PROPERTY(QVariantList volumes READ volumes NOTIFY changed)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    // Set while the window is open. The list is only kept up to date while
    // somebody can see it.
    Q_PROPERTY(bool watching READ watching WRITE setWatching NOTIFY watchingChanged)

public:
    explicit Drives(QObject *parent = nullptr);

    bool available() const { return m_available; }
    QString problem() const { return m_problem; }
    QVariantList volumes() const { return m_volumes; }
    bool busy() const { return m_busy; }
    bool watching() const { return m_watching; }
    void setWatching(bool watching);

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void mount(const QString &path);
    Q_INVOKABLE void unmount(const QString &path);
    // A number of bytes as the original wrote sizes: "1.4 MB", "512 KB".
    Q_INVOKABLE static QString sizeText(double bytes);

signals:
    void changed();
    void busyChanged();
    void watchingChanged();
    // `message` says what went wrong when `ok` is false.
    void actionFinished(bool ok, const QString &message);

private slots:
    // The disk service reported that something is different.
    void noteChange();

private:
    void read(const DriveObjects &objects);
    void fail(const QString &problem);
    void act(const QString &path, const QString &method);
    void setBusy(bool busy);

    QDBusConnection m_bus;
    QTimer m_settle;
    bool m_available = false;
    QString m_problem;
    QVariantList m_volumes;
    bool m_busy = false;
    bool m_watching = false;
    bool m_stale = true;
    bool m_reading = false;
    bool m_readAgain = false;
};
