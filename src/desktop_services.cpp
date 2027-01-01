#include "desktop_services.h"

#include <QCoreApplication>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusMetaType>
#include <QDBusPendingCall>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QDateTime>
#include <QProcess>
#include <QSaveFile>
#include <QStandardPaths>
#include <QStorageInfo>
#include <QSysInfo>
#include <QUrl>
#include <QWaylandCompositor>
#include <QWaylandQuickItem>
#include <QWaylandSeat>
#include <QWaylandSurface>
#include <QWaylandView>

#include <cstring>
#include <wayland-server-core.h>
#include <wayland-server-protocol.h>

#include "icon_provider.h"

namespace {

QString expandHome(const QString &text)
{
    if (text == QLatin1String("~"))
        return QDir::homePath();
    if (text.startsWith(QLatin1String("~/")))
        return QDir::homePath() + text.mid(1);
    return text;
}

} // namespace

DesktopServices::DesktopServices(QObject *parent)
    : QObject(parent)
{
}

void DesktopServices::setX11Display(const QString &display)
{
    m_x11Display = display;
    announceEnvironment();
}

void DesktopServices::announceEnvironment()
{
    // Run inside somebody else's session, for a look, the bus is theirs
    // and their helpers belong on their display.
    if (qEnvironmentVariable("XDG_CURRENT_DESKTOP") != QLatin1String("Win31DE"))
        return;
    const QDBusConnection bus = QDBusConnection::sessionBus();
    if (!bus.isConnected())
        return;
    const QProcessEnvironment environment = clientEnvironment();
    QMap<QString, QString> values;
    QStringList assignments;
    for (const char *name : {"WAYLAND_DISPLAY", "DISPLAY", "XDG_CURRENT_DESKTOP", "XDG_SESSION_TYPE"}) {
        const QString key = QLatin1String(name);
        if (!environment.contains(key))
            continue;
        values.insert(key, environment.value(key));
        assignments.append(key + QLatin1Char('=') + environment.value(key));
    }
    qDBusRegisterMetaType<QMap<QString, QString>>();
    QDBusMessage update = QDBusMessage::createMethodCall(
        QStringLiteral("org.freedesktop.DBus"), QStringLiteral("/org/freedesktop/DBus"),
        QStringLiteral("org.freedesktop.DBus"), QStringLiteral("UpdateActivationEnvironment"));
    update << QVariant::fromValue(values);
    bus.asyncCall(update);
    // Where the user's systemd starts those helpers, it is the one to tell.
    QDBusMessage manager = QDBusMessage::createMethodCall(
        QStringLiteral("org.freedesktop.systemd1"), QStringLiteral("/org/freedesktop/systemd1"),
        QStringLiteral("org.freedesktop.systemd1.Manager"), QStringLiteral("SetEnvironment"));
    manager << assignments;
    bus.asyncCall(manager);
}

QString DesktopServices::stateFile() const
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
        + QStringLiteral("/win31de/progman.json");
}

QString DesktopServices::homePath() const
{
    return QDir::homePath();
}

bool DesktopServices::powerActions() const
{
    return QFileInfo::exists(QStringLiteral("/run/systemd/system"))
        && !QStandardPaths::findExecutable(QStringLiteral("systemctl")).isEmpty();
}

QVariantMap DesktopServices::loadState() const
{
    QFile file(stateFile());
    if (!file.open(QIODevice::ReadOnly))
        return {};
    return QJsonDocument::fromJson(file.readAll()).object().toVariantMap();
}

bool DesktopServices::saveState(const QVariantMap &state)
{
    const QString path = stateFile();
    if (!QDir().mkpath(QFileInfo(path).absolutePath()))
        return false;
    QSaveFile file(path);
    if (!file.open(QIODevice::WriteOnly))
        return false;
    file.write(QJsonDocument(QJsonObject::fromVariantMap(state)).toJson());
    return file.commit();
}

qint64 DesktopServices::launch(const QString &commandLine, const QString &workingDirectory,
                               bool terminal)
{
    QStringList arguments = CommandLine::split(commandLine);
    if (arguments.isEmpty()) {
        emit launchFailed(QStringLiteral("No command line was given."));
        return 0;
    }
    for (QString &argument : arguments)
        argument = expandHome(argument);

    QString directory = expandHome(workingDirectory.trimmed());
    if (directory.isEmpty() || !QFileInfo(directory).isDir())
        directory = QDir::homePath();

    const QString program = arguments.takeFirst();
    QString resolved;
    if (QFileInfo(program).isAbsolute())
        resolved = program;
    else if (program.contains(QLatin1Char('/')))
        resolved = QDir(directory).absoluteFilePath(program);
    else
        resolved = QStandardPaths::findExecutable(program);

    const QFileInfo target(resolved);
    if (resolved.isEmpty() || !target.isFile() || !target.isExecutable()) {
        emit launchFailed(QStringLiteral("Cannot find file '%1' (or one of its components); "
                                         "check to ensure the path and filename are correct.")
                              .arg(program));
        return 0;
    }

    if (terminal) {
        const QString emulator = findTerminal();
        if (emulator.isEmpty()) {
            emit launchFailed(QStringLiteral("'%1' runs in a terminal, but no terminal emulator "
                                             "is installed.").arg(program));
            return 0;
        }
        arguments.prepend(resolved);
        arguments.prepend(QStringLiteral("-e"));
        resolved = emulator;
    }

    QProcess process;
    process.setProgram(resolved);
    process.setArguments(arguments);
    process.setWorkingDirectory(directory);
    process.setProcessEnvironment(clientEnvironment());
    qint64 processId = 0;
    if (!process.startDetached(&processId)) {
        emit launchFailed(QStringLiteral("'%1' could not be started.").arg(program));
        return 0;
    }
    return processId;
}

QProcessEnvironment DesktopServices::clientEnvironment() const
{
    // Children must connect to this compositor, not to whatever display the
    // compositor itself is running on when it is nested in another session.
    QProcessEnvironment environment = QProcessEnvironment::systemEnvironment();
    environment.insert(QStringLiteral("WAYLAND_DISPLAY"), m_socketName);
    environment.insert(QStringLiteral("XDG_SESSION_TYPE"), QStringLiteral("wayland"));
    environment.insert(QStringLiteral("XDG_CURRENT_DESKTOP"), QStringLiteral("Win31DE"));
    environment.insert(QStringLiteral("QT_QPA_PLATFORM"), QStringLiteral("wayland;xcb"));
    environment.insert(QStringLiteral("GDK_BACKEND"), QStringLiteral("wayland,x11"));
    environment.insert(QStringLiteral("SDL_VIDEODRIVER"), QStringLiteral("wayland,x11"));
    environment.insert(QStringLiteral("MOZ_ENABLE_WAYLAND"), QStringLiteral("1"));
    environment.remove(QStringLiteral("QT_QUICK_BACKEND"));
    environment.remove(QStringLiteral("QT_QPA_EGLFS_INTEGRATION"));
    environment.remove(QStringLiteral("QT_QPA_EGLFS_HIDECURSOR"));
    if (m_x11Display.isEmpty())
        environment.remove(QStringLiteral("DISPLAY"));
    else
        environment.insert(QStringLiteral("DISPLAY"), m_x11Display);
    return environment;
}

QString DesktopServices::findTerminal() const
{
    const QStringList candidates = {
        QStringLiteral("x-terminal-emulator"), QStringLiteral("foot"),
        QStringLiteral("konsole"),             QStringLiteral("kgx"),
        QStringLiteral("gnome-terminal"),      QStringLiteral("xfce4-terminal"),
        QStringLiteral("alacritty"),           QStringLiteral("xterm"),
    };
    for (const QString &candidate : candidates) {
        const QString path = QStandardPaths::findExecutable(candidate);
        if (!path.isEmpty())
            return path;
    }
    return {};
}

const QList<DesktopEntry> &DesktopServices::entries()
{
    if (!m_entriesLoaded) {
        m_entries = DesktopEntry::installed();
        m_entriesLoaded = true;
    }
    return m_entries;
}

void DesktopServices::rescanApplications()
{
    m_entriesLoaded = false;
}

QVariantList DesktopServices::applications()
{
    QVariantList list;
    for (const DesktopEntry &entry : entries()) {
        if (!entry.listed)
            continue;
        list.append(QVariantMap{
            {QStringLiteral("id"), entry.id},
            {QStringLiteral("name"), entry.name},
            {QStringLiteral("command"), CommandLine::join(entry.arguments)},
            {QStringLiteral("icon"), entry.icon},
            {QStringLiteral("terminal"), entry.terminal},
            {QStringLiteral("workingDir"), entry.workingDirectory},
            {QStringLiteral("categories"), entry.categories},
        });
    }
    return list;
}

QString DesktopServices::iconUrl(const QString &icon)
{
    if (icon.isEmpty())
        return {};
    const auto cached = m_iconUrls.constFind(icon);
    if (cached != m_iconUrls.constEnd())
        return cached.value();

    const QString url = IconProvider::load(icon, 32).isNull()
        ? QString()
        : QStringLiteral("image://icon/") + QString::fromLatin1(QUrl::toPercentEncoding(icon));
    m_iconUrls.insert(icon, url);
    return url;
}

QString DesktopServices::iconForApp(const QString &appId)
{
    if (appId.isEmpty())
        return {};
    // An application ID is normally the desktop file's name; older clients
    // report a window class instead, or only the last part of the name.
    const QString file = appId + QStringLiteral(".desktop");
    const DesktopEntry *match = nullptr;
    for (const DesktopEntry &entry : entries()) {
        if (entry.id.compare(file, Qt::CaseInsensitive) == 0) {
            match = &entry;
            break;
        }
        const bool loose = entry.startupWmClass.compare(appId, Qt::CaseInsensitive) == 0
            || entry.id.endsWith(QLatin1Char('.') + file, Qt::CaseInsensitive)
            || QFileInfo(entry.arguments.first()).fileName().compare(appId, Qt::CaseInsensitive) == 0;
        if (loose && !match)
            match = &entry;
    }
    return match ? iconUrl(match->icon) : QString();
}

QVariantMap DesktopServices::listDirectory(const QString &path, bool programsOnly) const
{
    QDir directory(expandHome(path.trimmed()));
    if (!directory.exists())
        directory.setPath(QDir::homePath());
    directory.setPath(directory.canonicalPath());

    QDir::Filters fileFilter = QDir::Files | QDir::Readable;
    if (programsOnly)
        fileFilter |= QDir::Executable;
    QDir parent = directory;
    return {
        {QStringLiteral("path"), directory.path()},
        {QStringLiteral("parent"), parent.cdUp() ? parent.path() : QString()},
        {QStringLiteral("directories"),
         directory.entryList(QDir::Dirs | QDir::NoDotAndDotDot | QDir::Readable,
                             QDir::Name | QDir::IgnoreCase)},
        {QStringLiteral("files"), directory.entryList(fileFilter, QDir::Name | QDir::IgnoreCase)},
    };
}

bool DesktopServices::isDirectory(const QString &path) const
{
    return QFileInfo(expandHome(path.trimmed())).isDir();
}

QStringList DesktopServices::volumes() const
{
    QStringList roots{QStringLiteral("/"), QDir::homePath()};
    for (const QStorageInfo &volume : QStorageInfo::mountedVolumes()) {
        const QString root = volume.rootPath();
        // Removable and user-mounted file systems, not the kernel's own.
        const bool userVisible = root.startsWith(QLatin1String("/media/"))
            || root.startsWith(QLatin1String("/mnt/")) || root.startsWith(QLatin1String("/run/media/"));
        if (volume.isValid() && volume.isReady() && userVisible && !roots.contains(root))
            roots.append(root);
    }
    return roots;
}

QString DesktopServices::demoClientCommand() const
{
    const QString path = QDir(QCoreApplication::applicationDirPath())
                             .filePath(QStringLiteral("win31de-demo-client"));
    return QFileInfo(path).isExecutable() ? CommandLine::join({path}) : QString();
}

QVariantMap DesktopServices::systemInfo() const
{
    qlonglong freeKilobytes = 0;
    QFile meminfo(QStringLiteral("/proc/meminfo"));
    if (meminfo.open(QIODevice::ReadOnly)) {
        const QList<QByteArray> lines = meminfo.readAll().split('\n');
        for (const QByteArray &line : lines) {
            if (line.startsWith("MemAvailable:"))
                freeKilobytes = line.mid(13).simplified().split(' ').value(0).toLongLong();
        }
    }
    return {
        {QStringLiteral("version"), QCoreApplication::applicationVersion()},
        {QStringLiteral("system"), QSysInfo::prettyProductName()},
        {QStringLiteral("kernel"), QSysInfo::kernelType() + QLatin1Char(' ') + QSysInfo::kernelVersion()},
        {QStringLiteral("freeKilobytes"), freeKilobytes},
    };
}

void DesktopServices::releaseKeyboard(QObject *seat)
{
    if (auto *waylandSeat = qobject_cast<QWaylandSeat *>(seat))
        waylandSeat->setKeyboardFocus(nullptr);
}

void DesktopServices::pointerEntered(QQuickItem *item, const QPointF &position)
{
    auto *surfaceItem = qobject_cast<QWaylandQuickItem *>(item);
    if (!surfaceItem || !surfaceItem->view() || !surfaceItem->compositor())
        return;
    QWaylandSeat *seat = surfaceItem->compositor()->defaultSeat();
    // Only for the window that really has the pointer: not one whose
    // transparent edge it is over, and not while a menu holds it.
    if (!seat || seat->mouseFocus() != surfaceItem->view())
        return;
    seat->sendMouseMoveEvent(surfaceItem->view(), surfaceItem->mapToSurface(position),
                             surfaceItem->mapToScene(position));
}

void DesktopServices::endSession(const QString &action)
{
    if (action == QLatin1String("shutdown") || action == QLatin1String("restart")) {
        const QString verb = action == QLatin1String("shutdown") ? QStringLiteral("poweroff")
                                                                 : QStringLiteral("reboot");
        if (QProcess::execute(QStringLiteral("systemctl"), {verb}) != 0) {
            emit launchFailed(QStringLiteral("The computer could not be %1.")
                                  .arg(action == QLatin1String("shutdown")
                                           ? QStringLiteral("shut down") : QStringLiteral("restarted")));
            return;
        }
    }
    QCoreApplication::quit();
}

void DesktopServices::adjustClock(qint64 milliseconds)
{
    QString program = qEnvironmentVariable("WIN31DE_TIMEDATECTL");
    if (program.isEmpty())
        program = QStringLiteral("timedatectl");

    auto *process = new QProcess(this);
    connect(process, &QProcess::errorOccurred, this, [this, process, program](QProcess::ProcessError error) {
        if (error != QProcess::FailedToStart)
            return;
        emit clockFailed(QStringLiteral("The '%1' program is not installed.").arg(program));
        process->deleteLater();
    });
    connect(process, &QProcess::finished, this, [this, process](int code, QProcess::ExitStatus status) {
        if (status != QProcess::NormalExit || code != 0) {
            QString reason = QString::fromLocal8Bit(process->readAllStandardError()).trimmed();
            if (reason.isEmpty())
                reason = QStringLiteral("The system's time service refused the change.");
            emit clockFailed(reason);
        }
        process->deleteLater();
    });
    // The time is worked out as late as possible, so that it is still right
    // when the service acts on it.
    const QDateTime target = QDateTime::currentDateTime().addMSecs(milliseconds);
    process->start(program, {QStringLiteral("--no-ask-password"), QStringLiteral("set-time"),
                             target.toString(QStringLiteral("yyyy-MM-dd HH:mm:ss"))});
}

namespace {
struct AxisEvent {
    quint32 time;
    wl_fixed_t horizontal;
    wl_fixed_t vertical;
    bool frame;
};

wl_iterator_result sendAxis(wl_resource *resource, void *data)
{
    const auto *event = static_cast<const AxisEvent *>(data);
    if (std::strcmp(wl_resource_get_class(resource), "wl_pointer") != 0)
        return WL_ITERATOR_CONTINUE;
    if (event->horizontal != 0)
        wl_pointer_send_axis(resource, event->time, WL_POINTER_AXIS_HORIZONTAL_SCROLL, event->horizontal);
    if (event->vertical != 0)
        wl_pointer_send_axis(resource, event->time, WL_POINTER_AXIS_VERTICAL_SCROLL, event->vertical);
    if (event->frame)
        wl_pointer_send_frame(resource);
    return WL_ITERATOR_CONTINUE;
}
}

void DesktopServices::scroll(QQuickItem *item, qreal horizontal, qreal vertical, bool frame)
{
    auto *surfaceItem = qobject_cast<QWaylandQuickItem *>(item);
    if (!surfaceItem || !surfaceItem->surface() || !surfaceItem->compositor())
        return;
    QWaylandSeat *seat = surfaceItem->compositor()->defaultSeat();
    QWaylandView *focus = seat ? seat->mouseFocus() : nullptr;
    // The program's own sub-surfaces count as the program.
    if (!focus || !focus->surface() || focus->surface()->client() != surfaceItem->surface()->client())
        return;
    // One notch is ten of the protocol's units, towards the user being positive.
    AxisEvent event{surfaceItem->compositor()->currentTimeMsecs(), wl_fixed_from_double(-horizontal / 12.0),
                    wl_fixed_from_double(-vertical / 12.0), frame};
    if (event.horizontal == 0 && event.vertical == 0)
        return;
    wl_client_for_each_resource(focus->surface()->waylandClient(), sendAxis, &event);
}
