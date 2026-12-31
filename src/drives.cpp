#include "drives.h"

#include <QDBusArgument>
#include <QDBusError>
#include <QDBusMessage>
#include <QDBusMetaType>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDBusServiceWatcher>
#include <QHash>
#include <QSet>
#include <QStorageInfo>

#include <algorithm>

namespace {

const QString service = QStringLiteral("org.freedesktop.UDisks2");
const QString managerPath = QStringLiteral("/org/freedesktop/UDisks2");
const QString blockInterface = QStringLiteral("org.freedesktop.UDisks2.Block");
const QString driveInterface = QStringLiteral("org.freedesktop.UDisks2.Drive");
const QString fileSystemInterface = QStringLiteral("org.freedesktop.UDisks2.Filesystem");
const QString partitionInterface = QStringLiteral("org.freedesktop.UDisks2.Partition");
const QString tableInterface = QStringLiteral("org.freedesktop.UDisks2.PartitionTable");

// The system bus, where the disk service lives. WIN31DE_UDISKS_BUS names
// another bus, for trying the window against a stand-in service.
QDBusConnection openBus()
{
    const QString address = qEnvironmentVariable("WIN31DE_UDISKS_BUS");
    if (address.isEmpty())
        return QDBusConnection::systemBus();
    return QDBusConnection::connectToBus(address, QStringLiteral("win31de-drives"));
}

QString objectPath(const QVariant &value)
{
    const QString path = qvariant_cast<QDBusObjectPath>(value).path();
    return path == QLatin1String("/") ? QString() : path;
}

// File names travel as bytes with a zero at the end.
QString fileName(const QByteArray &bytes)
{
    return QString::fromLocal8Bit(bytes.constData());
}

QString firstMountPoint(const QVariant &value)
{
    const QByteArrayList points = qdbus_cast<QByteArrayList>(value);
    return points.isEmpty() ? QString() : fileName(points.first());
}

// The message of a failed request, without the service's prefix.
QString explain(const QDBusError &error, bool mounting)
{
    const QString name = error.name();
    if (name.endsWith(QLatin1String("NotAuthorized")) || name.endsWith(QLatin1String("NotAuthorizedCanObtain"))
        || name.endsWith(QLatin1String("NotAuthorizedDismissed"))) {
        return mounting ? QStringLiteral("You are not allowed to mount this drive.")
                        : QStringLiteral("You are not allowed to unmount this drive.");
    }
    if (name.endsWith(QLatin1String("DeviceBusy"))) {
        return QStringLiteral("The drive is in use. Close the files and programs that are using it, "
                              "then try again.");
    }
    if (error.type() == QDBusError::ServiceUnknown)
        return QStringLiteral("The disk service (UDisks2) is not running.");
    if (error.type() == QDBusError::NoReply || error.type() == QDBusError::Timeout)
        return QStringLiteral("The disk service did not answer.");

    QString message = error.message();
    const qsizetype prefix = message.indexOf(QLatin1String("Error."));
    const qsizetype colon = prefix < 0 ? -1 : message.indexOf(QLatin1String(": "), prefix);
    if (colon >= 0)
        message = message.mid(colon + 2);
    return message.isEmpty() ? QStringLiteral("The disk service refused the request.") : message;
}

} // namespace

Drives::Drives(QObject *parent)
    : QObject(parent)
    , m_bus(openBus())
{
    qDBusRegisterMetaType<DriveInterfaces>();
    qDBusRegisterMetaType<DriveObjects>();

    // The service reports a new drive in several steps; one look after the
    // last of them is enough.
    m_settle.setSingleShot(true);
    m_settle.setInterval(300);
    connect(&m_settle, &QTimer::timeout, this, &Drives::refresh);

    if (!m_bus.isConnected())
        return;
    const QString objectManager = QStringLiteral("org.freedesktop.DBus.ObjectManager");
    m_bus.connect(service, managerPath, objectManager, QStringLiteral("InterfacesAdded"), this, SLOT(noteChange()));
    m_bus.connect(service, managerPath, objectManager, QStringLiteral("InterfacesRemoved"), this, SLOT(noteChange()));
    // From any of its objects: this is how a mount made elsewhere shows up.
    m_bus.connect(service, QString(), QStringLiteral("org.freedesktop.DBus.Properties"),
                  QStringLiteral("PropertiesChanged"), this, SLOT(noteChange()));
    auto *watcher = new QDBusServiceWatcher(service, m_bus, QDBusServiceWatcher::WatchForOwnerChange, this);
    connect(watcher, &QDBusServiceWatcher::serviceOwnerChanged, this, &Drives::noteChange);
}

void Drives::setWatching(bool watching)
{
    if (watching == m_watching)
        return;
    m_watching = watching;
    emit watchingChanged();
    if (m_watching && m_stale)
        refresh();
}

void Drives::noteChange()
{
    m_stale = true;
    if (m_watching)
        m_settle.start();
}

void Drives::refresh()
{
    if (m_reading) {
        m_readAgain = true;
        return;
    }
    if (!m_bus.isConnected()) {
        fail(QStringLiteral("The system message bus is not available."));
        return;
    }
    m_reading = true;
    m_stale = false;
    const QDBusMessage request = QDBusMessage::createMethodCall(
        service, managerPath, QStringLiteral("org.freedesktop.DBus.ObjectManager"),
        QStringLiteral("GetManagedObjects"));
    auto *watcher = new QDBusPendingCallWatcher(m_bus.asyncCall(request, 15000), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, watcher] {
        const QDBusPendingReply<DriveObjects> reply = *watcher;
        watcher->deleteLater();
        m_reading = false;
        if (reply.isError()) {
            const QDBusError error = reply.error();
            fail(error.type() == QDBusError::ServiceUnknown
                     ? QStringLiteral("The disk service (UDisks2) is not installed.")
                     : explain(error, true));
        } else {
            read(reply.value());
        }
        if (m_readAgain) {
            m_readAgain = false;
            refresh();
        }
    });
}

void Drives::fail(const QString &problem)
{
    if (!m_available && m_problem == problem && m_volumes.isEmpty())
        return;
    m_available = false;
    m_problem = problem;
    m_volumes.clear();
    emit changed();
}

void Drives::read(const DriveObjects &objects)
{
    QHash<QString, QVariantMap> drives;
    QHash<QString, QString> driveOfBlock;
    QSet<QString> unlocked;     // encrypted devices that are open as another device
    for (auto it = objects.constBegin(); it != objects.constEnd(); ++it) {
        const QString path = it.key().path();
        if (it.value().contains(driveInterface))
            drives.insert(path, it.value().value(driveInterface));
        if (it.value().contains(blockInterface)) {
            const QVariantMap block = it.value().value(blockInterface);
            driveOfBlock.insert(path, objectPath(block.value(QStringLiteral("Drive"))));
            const QString backing = objectPath(block.value(QStringLiteral("CryptoBackingDevice")));
            if (!backing.isEmpty())
                unlocked.insert(backing);
        }
    }

    QVariantList volumes;
    for (auto it = objects.constBegin(); it != objects.constEnd(); ++it) {
        const DriveInterfaces &interfaces = it.value();
        if (!interfaces.contains(blockInterface))
            continue;
        const QString path = it.key().path();
        const QVariantMap block = interfaces.value(blockInterface);

        // An opened encrypted device belongs to the drive it is stored on.
        QString drivePath = driveOfBlock.value(path);
        if (drivePath.isEmpty())
            drivePath = driveOfBlock.value(objectPath(block.value(QStringLiteral("CryptoBackingDevice"))));
        if (!drives.contains(drivePath))
            continue;
        const QVariantMap drive = drives.value(drivePath);
        const QString bus = drive.value(QStringLiteral("ConnectionBus")).toString();
        const bool removable = drive.value(QStringLiteral("Removable")).toBool()
            || drive.value(QStringLiteral("MediaRemovable")).toBool() || bus == QLatin1String("usb")
            || bus == QLatin1String("sdio") || bus == QLatin1String("ieee1394");
        const qulonglong size = block.value(QStringLiteral("Size")).toULongLong();
        if (!removable || size == 0 || block.value(QStringLiteral("HintIgnore")).toBool())
            continue;

        const QString usage = block.value(QStringLiteral("IdUsage")).toString();
        QString state;
        QString mountPoint;
        if (interfaces.contains(fileSystemInterface)) {
            mountPoint = firstMountPoint(interfaces.value(fileSystemInterface).value(QStringLiteral("MountPoints")));
            state = mountPoint.isEmpty() ? QStringLiteral("unmounted") : QStringLiteral("mounted");
        } else if (usage == QLatin1String("crypto")) {
            if (unlocked.contains(path))
                continue;
            state = QStringLiteral("encrypted");
        } else if (usage.isEmpty() && !interfaces.contains(tableInterface)
                   && !interfaces.value(partitionInterface).value(QStringLiteral("IsContainer")).toBool()) {
            state = QStringLiteral("unformatted");
        } else {
            continue;       // a partition table, swap space, part of an array
        }

        const QString device = fileName(block.value(QStringLiteral("Device")).toByteArray());
        const QString driveName = (drive.value(QStringLiteral("Vendor")).toString() + QLatin1Char(' ')
                                   + drive.value(QStringLiteral("Model")).toString())
                                      .simplified();
        const QString label = block.value(QStringLiteral("IdLabel")).toString();
        const QString kind = drive.value(QStringLiteral("Optical")).toBool() ? QStringLiteral("CD/DVD")
            : bus == QLatin1String("usb") ? QStringLiteral("USB")
            : bus == QLatin1String("sdio") ? QStringLiteral("SD card")
            : QString();

        QVariantMap volume{
            {QStringLiteral("path"), path},
            {QStringLiteral("device"), device},
            {QStringLiteral("name"), !label.isEmpty() ? label
                                     : !driveName.isEmpty() ? driveName
                                     : device.section(QLatin1Char('/'), -1)},
            {QStringLiteral("driveName"), driveName},
            {QStringLiteral("kind"), kind},
            {QStringLiteral("fileSystem"), block.value(QStringLiteral("IdType")).toString()},
            {QStringLiteral("size"), double(size)},
            {QStringLiteral("state"), state},
            {QStringLiteral("mountPoint"), mountPoint},
            {QStringLiteral("readOnly"), block.value(QStringLiteral("ReadOnly")).toBool()},
            {QStringLiteral("total"), -1.0},
            {QStringLiteral("used"), -1.0},
            {QStringLiteral("free"), -1.0},
        };
        if (!mountPoint.isEmpty()) {
            const QStorageInfo storage(mountPoint);
            if (storage.isValid() && storage.isReady() && storage.bytesTotal() > 0) {
                volume.insert(QStringLiteral("total"), double(storage.bytesTotal()));
                volume.insert(QStringLiteral("used"), double(storage.bytesTotal() - storage.bytesFree()));
                volume.insert(QStringLiteral("free"), double(storage.bytesAvailable()));
            }
        }
        volumes.append(volume);
    }
    std::sort(volumes.begin(), volumes.end(), [](const QVariant &a, const QVariant &b) {
        return a.toMap().value(QStringLiteral("device")).toString()
            < b.toMap().value(QStringLiteral("device")).toString();
    });

    if (m_available && m_problem.isEmpty() && volumes == m_volumes)
        return;
    m_available = true;
    m_problem.clear();
    m_volumes = volumes;
    emit changed();
}

void Drives::mount(const QString &path)
{
    act(path, QStringLiteral("Mount"));
}

void Drives::unmount(const QString &path)
{
    act(path, QStringLiteral("Unmount"));
}

void Drives::act(const QString &path, const QString &method)
{
    if (m_busy || !m_bus.isConnected())
        return;
    setBusy(true);
    QDBusMessage request = QDBusMessage::createMethodCall(service, path, fileSystemInterface, method);
    // Nobody here could answer a password prompt, so a request that needs
    // one is refused straight away instead of waiting for it.
    request << QVariantMap{{QStringLiteral("auth.no_user_interaction"), true}};
    const bool mounting = method == QLatin1String("Mount");
    auto *watcher = new QDBusPendingCallWatcher(m_bus.asyncCall(request, 120000), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, watcher, mounting] {
        const QDBusPendingReply<> reply = *watcher;
        watcher->deleteLater();
        setBusy(false);
        if (reply.isError())
            emit actionFinished(false, explain(reply.error(), mounting));
        else
            emit actionFinished(true, QString());
        refresh();
    });
}

void Drives::setBusy(bool busy)
{
    if (busy == m_busy)
        return;
    m_busy = busy;
    emit busyChanged();
}

QString Drives::sizeText(double bytes)
{
    if (bytes < 0)
        return {};
    static const char *const units[] = {"bytes", "KB", "MB", "GB", "TB"};
    int unit = 0;
    while (bytes >= 1024 && unit < 4) {
        bytes /= 1024;
        ++unit;
    }
    if (unit == 0)
        return QString::number(qRound64(bytes)) + QStringLiteral(" bytes");
    return QString::number(bytes, 'f', bytes < 10 ? 1 : 0) + QLatin1Char(' ') + QLatin1String(units[unit]);
}
