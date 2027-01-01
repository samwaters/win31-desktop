#pragma once

#include <QHash>
#include <QList>
#include <QObject>
#include <QPoint>
#include <QPointer>
#include <QRect>
#include <QSize>
#include <QString>
#include <QWaylandClient>
#include <QWaylandSurface>

#include <xcb/xcb.h>

class QProcess;
class QSocketNotifier;
class QWaylandCompositor;
class XWayland;

// One X11 top-level window shown through XWayland.
class XWindow final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QWaylandSurface *surface READ surface NOTIFY surfaceChanged)
    Q_PROPERTY(QString title READ title NOTIFY titleChanged)
    Q_PROPERTY(QString appId READ appId NOTIFY appIdChanged)
    Q_PROPERTY(int x READ x NOTIFY geometryChanged)
    Q_PROPERTY(int y READ y NOTIFY geometryChanged)
    Q_PROPERTY(int width READ width NOTIFY geometryChanged)
    Q_PROPERTY(int height READ height NOTIFY geometryChanged)
    Q_PROPERTY(QSize minimumSize READ minimumSize NOTIFY hintsChanged)
    Q_PROPERTY(bool resizable READ resizable NOTIFY hintsChanged)
    Q_PROPERTY(bool dialog READ dialog NOTIFY hintsChanged)
    Q_PROPERTY(bool decorated READ decorated NOTIFY hintsChanged)
    Q_PROPERTY(qint64 processId READ processId NOTIFY hintsChanged)

public:
    XWindow(XWayland *owner, xcb_window_t id, const QRect &geometry, bool overrideRedirect);

    QWaylandSurface *surface() const { return m_surface; }
    QString title() const { return m_title; }
    QString appId() const { return m_appId; }
    int x() const { return m_geometry.x(); }
    int y() const { return m_geometry.y(); }
    int width() const { return m_geometry.width(); }
    int height() const { return m_geometry.height(); }
    QSize minimumSize() const { return m_minimumSize; }
    bool resizable() const { return m_resizable; }
    bool dialog() const { return m_dialog; }
    // False for a program that draws its own title bar and asks the window
    // manager to add none.
    bool decorated() const { return m_decorated; }
    qint64 processId() const { return m_processId; }

    // Where the window's contents are on the screen. X11 programs place
    // their menus from this, so it has to follow the frame.
    Q_INVOKABLE void move(int x, int y);
    Q_INVOKABLE void resize(int width, int height);
    Q_INVOKABLE void activate();
    Q_INVOKABLE void deactivate();
    Q_INVOKABLE void close();
    Q_INVOKABLE void kill();
    // Records the state for the program; a maximized or full-screen window
    // keeps the size it was given.
    Q_INVOKABLE void setState(bool maximized, bool fullScreen);

signals:
    void surfaceChanged();
    void titleChanged();
    void appIdChanged();
    void geometryChanged();
    void hintsChanged();
    void maximizeRequested(bool enable);
    void fullScreenRequested(bool enable);
    void minimizeRequested();
    void activateRequested();
    // The program asks the desktop to move (8) or size (0 to 7, clockwise
    // from the top-left corner) its window with the mouse button that is
    // down; any other value ends that.
    void moveResizeRequested(int direction);

private:
    friend class XWayland;

    void setSurface(QWaylandSurface *surface);
    void readTitle();
    void readClass();
    void readHints();
    void readProtocols();
    void sendProtocol(xcb_atom_t protocol);

    XWayland *m_owner;
    xcb_window_t m_id;
    QRect m_geometry;
    bool m_overrideRedirect;
    bool m_mapped = false;
    bool m_announced = false;
    bool m_maximized = false;
    bool m_fullScreen = false;
    quint32 m_surfaceId = 0;
    QPointer<QWaylandSurface> m_surface;
    QString m_title;
    QString m_appId;
    QSize m_minimumSize;
    bool m_resizable = true;
    bool m_dialog = false;
    bool m_decorated = true;
    qint64 m_processId = 0;
    QList<xcb_atom_t> m_protocols;
};

// Runs the XWayland server and acts as its window manager, so that X11
// programs get the same frames as Wayland ones.
class XWayland final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool starting READ starting NOTIFY startingChanged)
    Q_PROPERTY(QString display READ display NOTIFY displayChanged)
    // Whether the wheel reaches X11 programs as button presses (scroll()).
    // Normally it goes to XWayland as to any other program, in exact amounts
    // (DesktopServices.scroll), and XWayland hands it on in whichever form
    // each X11 program understands. WIN31DE_X11_WHEEL=buttons chooses the
    // presses instead, which only ever move a whole notch at a time.
    Q_PROPERTY(bool wheelButtons READ wheelButtons NOTIFY displayChanged)

public:
    explicit XWayland(QObject *parent = nullptr);
    ~XWayland() override;

    // True from start() until the server is ready or has failed.
    bool starting() const { return m_starting; }
    // The X11 display name, such as ":1"; empty while there is none.
    QString display() const { return m_display; }

    bool wheelButtons() const { return m_wheelButtons; }

    Q_INVOKABLE void start(QObject *compositor);
    // Turns the wheel for the X11 program under the pointer as presses of
    // buttons 4 to 7, when wheelButtons is set. The amounts are as Qt gives
    // them: 120 for a notch, positive away from the user or to the left.
    Q_INVOKABLE void scroll(int horizontal, int vertical);

signals:
    void startingChanged();
    void displayChanged(const QString &display);
    // A framed window, or a menu / tooltip that places itself.
    void windowAdded(QObject *window);
    void popupAdded(QObject *window);
    void windowRemoved(QObject *window);

private:
    friend class XWindow;

    enum Atom {
        WlSurfaceId,
        WmProtocols,
        WmDeleteWindow,
        WmTakeFocus,
        WmState,
        WmChangeState,
        WmS0,
        Utf8String,
        NetWmName,
        NetWmPid,
        NetWmState,
        NetWmStateFullscreen,
        NetWmStateMaximizedVert,
        NetWmStateMaximizedHorz,
        NetWmWindowType,
        NetWmWindowTypeDialog,
        NetActiveWindow,
        NetWmMoveresize,
        MotifWmHints,
        NetSupported,
        NetSupportingWmCheck,
        AtomCount
    };

    void readDisplayNumber();
    bool connectWindowManager();
    void processEvents();
    void handleEvent(xcb_generic_event_t *event);
    void handleClientMessage(xcb_client_message_event_t *event);
    void handleConfigureRequest(xcb_configure_request_event_t *event);
    void surfaceCreated(QWaylandSurface *surface);
    void resolveSurface(XWindow *window);
    void announce(XWindow *window);
    void withdraw(XWindow *window);
    void stop();
    void setStarting(bool starting);
    QByteArray property(xcb_window_t window, xcb_atom_t atom) const;
    void setWmState(xcb_window_t window, quint32 state);
    void flush();

    QProcess *m_process = nullptr;
    QSocketNotifier *m_displayNotifier = nullptr;
    QSocketNotifier *m_eventNotifier = nullptr;
    QPointer<QWaylandClient> m_client;
    xcb_connection_t *m_connection = nullptr;
    int m_wmSocket = -1;
    int m_displayPipe = -1;
    QByteArray m_displayText;
    QString m_display;
    bool m_starting = false;
    bool m_wheelButtons = false;
    QPoint m_wheelRemainder;
    xcb_window_t m_root = XCB_NONE;
    xcb_window_t m_wmWindow = XCB_NONE;
    xcb_window_t m_focus = XCB_NONE;
    xcb_atom_t m_atoms[AtomCount] = {};
    QHash<xcb_window_t, XWindow *> m_windows;
};
