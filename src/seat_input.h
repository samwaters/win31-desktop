#pragma once

#include <QHash>
#include <QObject>
#include <QPointF>
#include <QScopedPointer>
#include <QTimer>
#include <QVector>

struct libinput;
struct libinput_device;
struct libinput_event;
struct libseat;
struct udev;
class QLibInputKeyboard;
class QLibInputPointer;
class QLibInputTouch;
class QSocketNotifier;

// Keyboard, mouse and touch for the login session, read through the seat.
//
// Qt's own input code opens /dev/input/event* itself, which only works for a
// user who may read every input device on the machine (the "input" group).
// Here the login seat (logind, or seatd where there is no systemd) opens the
// devices for whichever session is in front and takes them away again when
// the user switches to another one, so no extra permission is needed.
class SeatInput : public QObject
{
    Q_OBJECT

public:
    // Decides from the command line and environment whether this run reads
    // input itself, and if so opens the seat. Call before QGuiApplication is
    // made: on success Qt's own device handling is switched off.
    static SeatInput *open(int argc, char *argv[]);
    ~SeatInput() override;

    // Starts reading devices. Call once QGuiApplication exists.
    bool start();

    // Pointer acceleration, -1 (slowest) to 1 (fastest), 0 being each
    // device's own; and whether the left and right buttons change places.
    // Both are applied to every mouse now present and to any that appears.
    void setPointerSpeed(double speed);
    void setLeftHanded(bool leftHanded);
    // Whether a tap on a touch pad counts as a click: one finger for the
    // left button, two for the right, three for the middle.
    void setTapToClick(bool tap);
    // Whether any device present can be tapped.
    bool hasTouchPad() const { return m_touchPads > 0; }

    // Only to be called by the seat and libinput callbacks.
    void seatEnabled();
    void seatDisabled();
    int openDevice(const char *path);
    void closeDevice(int fd);

signals:
    // The user asked for another virtual terminal; sent before the keys held
    // for that are let go, so the desktop can ignore the Alt among them.
    void leavingSession();
    void touchPadsChanged();

private:
    explicit SeatInput(libseat *seat);
    void dispatchSeat();
    void readEvents();
    void processEvent(libinput_event *event);
    void processScroll(libinput_event *event);
    bool switchKey(libinput_event *event);
    void countDevice(int type, int change);
    void configurePointer(libinput_device *device);
    bool openDevices();
    void findDisplayDevices();
    void releaseDisplay();
    void reclaimDisplay();

    struct Crtc;

    libseat *m_seat = nullptr;
    udev *m_udev = nullptr;
    libinput *m_input = nullptr;
    bool m_active = false;
    bool m_started = false;
    bool m_assigned = false;        // libinput has been told which seat to watch
    bool m_displayReleased = false;
    QScopedPointer<QSocketNotifier> m_seatNotifier;
    QScopedPointer<QSocketNotifier> m_inputNotifier;
    QScopedPointer<QLibInputKeyboard> m_keyboard;
    QScopedPointer<QLibInputPointer> m_pointer;
    QScopedPointer<QLibInputTouch> m_touch;
    QHash<int, int> m_deviceIds;   // file descriptor -> seat device id
    QHash<int, int> m_deviceCount; // QInputDeviceManager::DeviceType -> devices
    QVector<int> m_displayFds;
    QVector<Crtc> m_crtcs;
    QTimer m_reclaimTimer;
    int m_ctrlDown = 0;
    int m_altDown = 0;
    quint32 m_swallowedKey = 0;
    QPointF m_scrollRemainder;   // part of a wheel notch not yet passed on
    QVector<libinput_device *> m_pointers;
    double m_pointerSpeed = 0;
    bool m_leftHanded = false;
    bool m_tapToClick = false;
    int m_touchPads = 0;
};
