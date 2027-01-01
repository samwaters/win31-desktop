#include "seat_input.h"

#include <QByteArray>
#include <QFile>
#include <QGuiApplication>
#include <QQuickWindow>
#include <QSocketNotifier>
#include <QtGui/private/qguiapplication_p.h>
#include <QtGui/private/qinputdevicemanager_p.h>
#include <QtGui/private/qinputdevicemanager_p_p.h>
#include <QtGui/private/qtguiglobal_p.h>
#include <QtInputSupport/private/qlibinputkeyboard_p.h>
#include <QtInputSupport/private/qlibinputpointer_p.h>
#include <QtInputSupport/private/qlibinputtouch_p.h>
#include <qpa/qwindowsysteminterface.h>

#include <cerrno>
#include <cstdlib>
#include <cstring>
#include <dirent.h>
#include <fcntl.h>
#include <libinput.h>
#include <libudev.h>
#include <linux/input-event-codes.h>
#include <unistd.h>
#include <xf86drm.h>
#include <xf86drmMode.h>

// libseat.h has no C++ guard of its own.
extern "C" {
#include <libseat.h>
}

// One screen's settings, kept while another session has the display so they
// can be put back afterwards.
struct SeatInput::Crtc
{
    int fd = -1;
    quint32 id = 0;
    quint32 framebuffer = 0;
    quint32 x = 0;
    quint32 y = 0;
    drmModeModeInfo mode{};
    QVector<quint32> connectors;
};

namespace {

void onEnableSeat(libseat *, void *data)
{
    static_cast<SeatInput *>(data)->seatEnabled();
}

void onDisableSeat(libseat *, void *data)
{
    static_cast<SeatInput *>(data)->seatDisabled();
}

const libseat_seat_listener seatListener = {onEnableSeat, onDisableSeat};

int onOpenRestricted(const char *path, int, void *data)
{
    return static_cast<SeatInput *>(data)->openDevice(path);
}

void onCloseRestricted(int fd, void *data)
{
    static_cast<SeatInput *>(data)->closeDevice(fd);
}

const libinput_interface inputInterface = {onOpenRestricted, onCloseRestricted};

// 1 for F1 .. 12 for F12, otherwise 0.
int functionKeyNumber(quint32 key)
{
    if (key >= KEY_F1 && key <= KEY_F10)
        return int(key - KEY_F1) + 1;
    if (key == KEY_F11)
        return 11;
    if (key == KEY_F12)
        return 12;
    return 0;
}

// The virtual terminal on screen now, or 0 if that cannot be told.
int currentTerminal()
{
    QFile file(QStringLiteral("/sys/class/tty/tty0/active"));
    if (!file.open(QIODevice::ReadOnly))
        return 0;
    const QByteArray name = file.readAll().trimmed();
    return name.startsWith("tty") ? name.mid(3).toInt() : 0;
}

bool wantsSeat(int argc, char *argv[])
{
    const QByteArray choice = qgetenv("WIN31DE_SEAT_INPUT");
    if (!choice.isEmpty())
        return choice != "0";

    // Only the login session reads devices itself; nested in another desktop
    // the keyboard and mouse come from that desktop.
    QByteArray platform = qgetenv("QT_QPA_PLATFORM");
    for (int i = 1; i < argc; ++i) {
        if (!qstrcmp(argv[i], "-platform") && i + 1 < argc)
            platform = argv[i + 1];
    }
    return platform.startsWith("eglfs");
}

} // namespace

SeatInput *SeatInput::open(int argc, char *argv[])
{
    if (!wantsSeat(argc, argv))
        return nullptr;

    libseat_set_log_level(qEnvironmentVariableIsSet("WIN31DE_SEAT_DEBUG") ? LIBSEAT_LOG_LEVEL_DEBUG
                                                                         : LIBSEAT_LOG_LEVEL_ERROR);
    auto *self = new SeatInput(nullptr);
    self->m_seat = libseat_open_seat(&seatListener, self);
    if (!self->m_seat) {
        qWarning("Seat: could not join the login seat (%s). Falling back to opening input devices "
                 "directly, which only works for members of the \"input\" group. A logind session, "
                 "or a running seatd, is needed to avoid that.",
                 strerror(errno));
        delete self;
        return nullptr;
    }

    // The seat says when this session is in front; with seatd that arrives as
    // a message rather than straight away.
    for (int i = 0; i < 20 && !self->m_active; ++i) {
        if (libseat_dispatch(self->m_seat, 100) < 0)
            break;
    }
    if (!self->m_active)
        qWarning("Seat: this session is not in front yet; input starts when it is.");

    qputenv("QT_QPA_EGLFS_DISABLE_INPUT", "1");
    qInfo("Seat: input devices are opened through seat \"%s\".", libseat_seat_name(self->m_seat));
    return self;
}

SeatInput::SeatInput(libseat *seat)
    : m_seat(seat)
{
}

SeatInput::~SeatInput()
{
    m_inputNotifier.reset();
    m_seatNotifier.reset();
    m_touch.reset();
    m_pointer.reset();
    m_keyboard.reset();
    if (m_input)
        libinput_unref(m_input);
    if (m_udev)
        udev_unref(m_udev);
    if (m_seat)
        libseat_close_seat(m_seat);
}

bool SeatInput::start()
{
    m_udev = udev_new();
    m_input = m_udev ? libinput_udev_create_context(&inputInterface, this, m_udev) : nullptr;
    if (!m_input) {
        qWarning("Seat: could not start libinput; there will be no keyboard or mouse.");
        return false;
    }

    m_keyboard.reset(new QLibInputKeyboard);
    m_pointer.reset(new QLibInputPointer);
    m_touch.reset(new QLibInputTouch);
    connect(QGuiApplicationPrivate::inputDeviceManager(), &QInputDeviceManager::cursorPositionChangeRequested,
            this, [this](const QPoint &pos) { m_pointer->setPos(pos); });

    m_seatNotifier.reset(new QSocketNotifier(libseat_get_fd(m_seat), QSocketNotifier::Read));
    connect(m_seatNotifier.data(), &QSocketNotifier::activated, this, &SeatInput::dispatchSeat);
    m_inputNotifier.reset(new QSocketNotifier(libinput_get_fd(m_input), QSocketNotifier::Read));
    connect(m_inputNotifier.data(), &QSocketNotifier::activated, this, &SeatInput::readEvents);

    // If the screen was given up for a switch that then never happened,
    // take it back rather than leave the desktop frozen.
    m_reclaimTimer.setSingleShot(true);
    m_reclaimTimer.setInterval(2000);
    connect(&m_reclaimTimer, &QTimer::timeout, this, [this] {
        if (m_active)
            reclaimDisplay();
    });

    findDisplayDevices();
    m_started = true;

    // Devices cannot be opened while another session is in front, so then
    // the first look for them waits until this one is.
    if (!m_active)
        return true;
    if (!openDevices())
        return false;
    readEvents();
    return true;
}

bool SeatInput::openDevices()
{
    if (m_assigned) {
        if (libinput_resume(m_input) == 0)
            return true;
        qWarning("Seat: could not reopen the input devices.");
        return false;
    }
    m_assigned = libinput_udev_assign_seat(m_input, libseat_seat_name(m_seat)) == 0;
    if (!m_assigned)
        qWarning("Seat: libinput could not look for devices on seat \"%s\".", libseat_seat_name(m_seat));
    return m_assigned;
}

void SeatInput::dispatchSeat()
{
    if (libseat_dispatch(m_seat, 0) < 0)
        qWarning("Seat: lost the connection to the seat (%s).", strerror(errno));
}

void SeatInput::seatEnabled()
{
    const bool was = m_active;
    m_active = true;
    if (!m_started || was)
        return;

    reclaimDisplay();
    if (openDevices())
        readEvents();

    const auto windows = QGuiApplication::allWindows();
    for (QWindow *window : windows) {
        if (auto *quick = qobject_cast<QQuickWindow *>(window))
            quick->update();
    }
}

void SeatInput::seatDisabled()
{
    m_active = false;
    if (m_started) {
        // Closing the devices makes libinput report every held key as let go,
        // so nothing is left stuck down when the session comes back.
        if (m_assigned) {
            libinput_suspend(m_input);
            readEvents();
        }
        m_ctrlDown = m_altDown = 0;
        m_swallowedKey = 0;
        m_reclaimTimer.stop();
        releaseDisplay();
    }
    libseat_disable_seat(m_seat);
}

int SeatInput::openDevice(const char *path)
{
    int fd = -1;
    const int id = libseat_open_device(m_seat, path, &fd);
    if (id < 0) {
        const int error = errno;
        qWarning("Seat: could not open %s (%s).", path, strerror(error));
        return -error;
    }
    m_deviceIds.insert(fd, id);
    return fd;
}

void SeatInput::closeDevice(int fd)
{
    const auto it = m_deviceIds.constFind(fd);
    if (it != m_deviceIds.constEnd()) {
        libseat_close_device(m_seat, it.value());
        m_deviceIds.erase(it);
    }
    ::close(fd);
}

void SeatInput::readEvents()
{
    if (libinput_dispatch(m_input) != 0) {
        qWarning("Seat: reading input failed (%s).", strerror(errno));
        return;
    }
    while (libinput_event *event = libinput_get_event(m_input)) {
        processEvent(event);
        libinput_event_destroy(event);
    }
}

void SeatInput::countDevice(int type, int change)
{
    int &count = m_deviceCount[type];
    count += change;
    QInputDeviceManagerPrivate::get(QGuiApplicationPrivate::inputDeviceManager())
        ->setDeviceCount(QInputDeviceManager::DeviceType(type), count);
}

void SeatInput::setPointerSpeed(double speed)
{
    m_pointerSpeed = qBound(-1.0, speed, 1.0);
    for (libinput_device *device : std::as_const(m_pointers))
        configurePointer(device);
}

void SeatInput::setLeftHanded(bool leftHanded)
{
    m_leftHanded = leftHanded;
    for (libinput_device *device : std::as_const(m_pointers))
        configurePointer(device);
}

void SeatInput::setTapToClick(bool tap)
{
    m_tapToClick = tap;
    for (libinput_device *device : std::as_const(m_pointers))
        configurePointer(device);
}

void SeatInput::configurePointer(libinput_device *device)
{
    if (libinput_device_config_tap_get_finger_count(device) > 0)
        libinput_device_config_tap_set_enabled(device, m_tapToClick ? LIBINPUT_CONFIG_TAP_ENABLED
                                                                     : LIBINPUT_CONFIG_TAP_DISABLED);
    if (libinput_device_config_accel_is_available(device))
        libinput_device_config_accel_set_speed(device, m_pointerSpeed);
    if (libinput_device_config_left_handed_is_available(device))
        libinput_device_config_left_handed_set(device, m_leftHanded ? 1 : 0);
}

// Follows what Qt's own QLibInputHandler does with each event.
void SeatInput::processEvent(libinput_event *event)
{
    libinput_device *device = libinput_event_get_device(event);

    switch (libinput_event_get_type(event)) {
    case LIBINPUT_EVENT_DEVICE_ADDED:
    case LIBINPUT_EVENT_DEVICE_REMOVED: {
        const bool added = libinput_event_get_type(event) == LIBINPUT_EVENT_DEVICE_ADDED;
        const int change = added ? 1 : -1;
        if (libinput_device_has_capability(device, LIBINPUT_DEVICE_CAP_TOUCH)) {
            if (added)
                m_touch->registerDevice(device);
            else
                m_touch->unregisterDevice(device);
            countDevice(QInputDeviceManager::DeviceTypeTouch, change);
        }
        if (libinput_device_has_capability(device, LIBINPUT_DEVICE_CAP_POINTER)) {
            countDevice(QInputDeviceManager::DeviceTypePointer, change);
            if (added) {
                m_pointers.append(device);
                configurePointer(device);
            } else {
                m_pointers.removeAll(device);
            }
            if (libinput_device_config_tap_get_finger_count(device) > 0) {
                m_touchPads += change;
                emit touchPadsChanged();
            }
        }
        if (libinput_device_has_capability(device, LIBINPUT_DEVICE_CAP_KEYBOARD))
            countDevice(QInputDeviceManager::DeviceTypeKeyboard, change);
        break;
    }
    case LIBINPUT_EVENT_POINTER_BUTTON:
        m_pointer->processButton(libinput_event_get_pointer_event(event));
        break;
    case LIBINPUT_EVENT_POINTER_MOTION:
        m_pointer->processMotion(libinput_event_get_pointer_event(event));
        break;
    case LIBINPUT_EVENT_POINTER_MOTION_ABSOLUTE:
        m_pointer->processAbsMotion(libinput_event_get_pointer_event(event));
        break;
    // Qt's own handler only passes on a mouse wheel; two fingers on a
    // touch pad, and scrolling with a button held, are dealt with here too.
    case LIBINPUT_EVENT_POINTER_SCROLL_WHEEL:
    case LIBINPUT_EVENT_POINTER_SCROLL_FINGER:
    case LIBINPUT_EVENT_POINTER_SCROLL_CONTINUOUS:
        processScroll(event);
        break;
    case LIBINPUT_EVENT_KEYBOARD_KEY:
        if (!switchKey(event))
            m_keyboard->processKey(libinput_event_get_keyboard_event(event));
        break;
    case LIBINPUT_EVENT_TOUCH_DOWN:
        m_touch->processTouchDown(libinput_event_get_touch_event(event));
        break;
    case LIBINPUT_EVENT_TOUCH_MOTION:
        m_touch->processTouchMotion(libinput_event_get_touch_event(event));
        break;
    case LIBINPUT_EVENT_TOUCH_UP:
        m_touch->processTouchUp(libinput_event_get_touch_event(event));
        break;
    case LIBINPUT_EVENT_TOUCH_CANCEL:
        m_touch->processTouchCancel(libinput_event_get_touch_event(event));
        break;
    case LIBINPUT_EVENT_TOUCH_FRAME:
        m_touch->processTouchFrame(libinput_event_get_touch_event(event));
        break;
    default:
        break;
    }
}

// Turns a scroll into the wheel event Qt expects: 120 for one notch of a
// wheel, positive away from the user or to the left.
void SeatInput::processScroll(libinput_event *event)
{
    libinput_event_pointer *scroll = libinput_event_get_pointer_event(event);
    const bool wheel = libinput_event_get_type(event) == LIBINPUT_EVENT_POINTER_SCROLL_WHEEL;
    const auto amount = [scroll, wheel](libinput_pointer_axis axis) {
        if (!libinput_event_pointer_has_axis(scroll, axis))
            return 0.0;
        // A wheel reports 120 a notch. Fingers report a distance, which
        // applications expect as it is: they take ten as one notch.
        return wheel ? libinput_event_pointer_get_scroll_value_v120(scroll, axis)
                     : libinput_event_pointer_get_scroll_value(scroll, axis) * 12.0;
    };
    m_scrollRemainder -= QPointF(amount(LIBINPUT_POINTER_AXIS_SCROLL_HORIZONTAL),
                                 amount(LIBINPUT_POINTER_AXIS_SCROLL_VERTICAL));
    const QPoint whole(int(m_scrollRemainder.x()), int(m_scrollRemainder.y()));
    if (whole.isNull())
        return;
    m_scrollRemainder -= whole;

    const QPointF position = QGuiApplicationPrivate::lastCursorPosition;
    QWindowSystemInterface::handleWheelEvent(nullptr, ulong(libinput_event_pointer_get_time_usec(scroll) / 1000),
                                             position, position, QPoint(), whole,
                                             QGuiApplicationPrivate::inputDeviceManager()->keyboardModifiers());
}

// Ctrl+Alt+F1..F12 moves to another virtual terminal. Once the seat looks
// after the terminal the kernel no longer does this itself. Returns true when
// the key was used up here and must not reach the desktop.
bool SeatInput::switchKey(libinput_event *event)
{
    libinput_event_keyboard *keyEvent = libinput_event_get_keyboard_event(event);
    const quint32 key = libinput_event_keyboard_get_key(keyEvent);
    const bool pressed = libinput_event_keyboard_get_key_state(keyEvent) == LIBINPUT_KEY_STATE_PRESSED;

    if (key == KEY_LEFTCTRL || key == KEY_RIGHTCTRL)
        m_ctrlDown = qMax(0, m_ctrlDown + (pressed ? 1 : -1));
    else if (key == KEY_LEFTALT || key == KEY_RIGHTALT)
        m_altDown = qMax(0, m_altDown + (pressed ? 1 : -1));

    if (!pressed) {
        if (key != m_swallowedKey || key == 0)
            return false;
        m_swallowedKey = 0;
        return true;
    }

    const int terminal = functionKeyNumber(key);
    if (terminal == 0 || m_ctrlDown == 0 || m_altDown == 0)
        return false;
    m_swallowedKey = key;
    if (terminal == currentTerminal())
        return true;
    emit leavingSession();
    // The screen is given up before asking, not when the seat reports the
    // switch: a text console only appears if nobody holds the display at the
    // moment the kernel changes terminal.
    releaseDisplay();
    if (libseat_switch_session(m_seat, terminal) != 0) {
        qWarning("Seat: could not switch to terminal %d (%s).", terminal, strerror(errno));
        reclaimDisplay();
    } else {
        m_reclaimTimer.start();
    }
    return true;
}

// Qt opens the graphics card itself, so the seat cannot hand it over when
// the user switches away. The descriptors are found here so that this
// process can let go of the display and take it back at the right moments.
void SeatInput::findDisplayDevices()
{
    DIR *directory = opendir("/proc/self/fd");
    if (!directory)
        return;
    while (const dirent *entry = readdir(directory)) {
        char target[64] = {};
        const QByteArray link = QByteArray("/proc/self/fd/") + entry->d_name;
        if (readlink(link.constData(), target, sizeof(target) - 1) > 0 && !strncmp(target, "/dev/dri/card", 13))
            m_displayFds.append(atoi(entry->d_name));
    }
    closedir(directory);
}

void SeatInput::releaseDisplay()
{
    if (m_displayReleased)
        return;
    m_displayReleased = true;
    m_crtcs.clear();
    for (const int fd : std::as_const(m_displayFds)) {
        if (drmModeRes *resources = drmModeGetResources(fd)) {
            for (int i = 0; i < resources->count_crtcs; ++i) {
                drmModeCrtc *crtc = drmModeGetCrtc(fd, resources->crtcs[i]);
                if (!crtc)
                    continue;
                if (crtc->mode_valid && crtc->buffer_id != 0) {
                    Crtc saved;
                    saved.fd = fd;
                    saved.id = crtc->crtc_id;
                    saved.framebuffer = crtc->buffer_id;
                    saved.x = crtc->x;
                    saved.y = crtc->y;
                    saved.mode = crtc->mode;
                    for (int c = 0; c < resources->count_connectors; ++c) {
                        drmModeConnector *connector = drmModeGetConnectorCurrent(fd, resources->connectors[c]);
                        if (!connector)
                            continue;
                        if (drmModeEncoder *encoder = drmModeGetEncoder(fd, connector->encoder_id)) {
                            if (encoder->crtc_id == crtc->crtc_id)
                                saved.connectors.append(connector->connector_id);
                            drmModeFreeEncoder(encoder);
                        }
                        drmModeFreeConnector(connector);
                    }
                    if (!saved.connectors.isEmpty())
                        m_crtcs.append(saved);
                }
                drmModeFreeCrtc(crtc);
            }
            drmModeFreeResources(resources);
        }
        if (drmDropMaster(fd) != 0)
            qWarning("Seat: could not let go of the display (%s).", strerror(errno));
    }
}

void SeatInput::reclaimDisplay()
{
    m_reclaimTimer.stop();
    if (!m_displayReleased)
        return;
    m_displayReleased = false;
    for (const int fd : std::as_const(m_displayFds)) {
        if (drmSetMaster(fd) != 0)
            qWarning("Seat: could not take the display back (%s).", strerror(errno));
    }
    for (Crtc &crtc : m_crtcs) {
        if (drmModeSetCrtc(crtc.fd, crtc.id, crtc.framebuffer, crtc.x, crtc.y, crtc.connectors.data(),
                           int(crtc.connectors.size()), &crtc.mode)
            != 0) {
            qWarning("Seat: could not restore a screen after switching back (%s).", strerror(errno));
        }
    }
    m_crtcs.clear();
}
