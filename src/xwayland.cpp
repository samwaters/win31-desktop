#include "xwayland.h"

#include "pointer_shape.h"

#include <QProcess>
#include <QProcessEnvironment>
#include <QSocketNotifier>
#include <QStandardPaths>
#include <QTimer>
#include <QWaylandClient>
#include <QWaylandCompositor>

#include <cstdlib>
#include <cstring>
#include <fcntl.h>
#include <sys/socket.h>
#include <unistd.h>
#include <utility>
#include <wayland-server-core.h>
#include <xcb/composite.h>
#include <xcb/xtest.h>

namespace {

const char *const atomNames[] = {
    "WL_SURFACE_ID",
    "WM_PROTOCOLS",
    "WM_DELETE_WINDOW",
    "WM_TAKE_FOCUS",
    "WM_STATE",
    "WM_CHANGE_STATE",
    "WM_S0",
    "UTF8_STRING",
    "_NET_WM_NAME",
    "_NET_WM_PID",
    "_NET_WM_STATE",
    "_NET_WM_STATE_FULLSCREEN",
    "_NET_WM_STATE_MAXIMIZED_VERT",
    "_NET_WM_STATE_MAXIMIZED_HORZ",
    "_NET_WM_WINDOW_TYPE",
    "_NET_WM_WINDOW_TYPE_DIALOG",
    "_NET_ACTIVE_WINDOW",
    "_NET_WM_MOVERESIZE",
    "_MOTIF_WM_HINTS",
    "_NET_SUPPORTED",
    "_NET_SUPPORTING_WM_CHECK",
};

// ICCCM values.
constexpr quint32 withdrawnState = 0;
constexpr quint32 normalState = 1;
constexpr quint32 iconicState = 3;
constexpr quint32 minimumSizeHint = 1 << 4;
constexpr quint32 maximumSizeHint = 1 << 5;
// Motif hints: the flag saying the decorations field is set.
constexpr quint32 motifDecorationsHint = 1 << 1;

void closeOnExec(int fd)
{
    fcntl(fd, F_SETFD, fcntl(fd, F_GETFD) | FD_CLOEXEC);
}

QList<quint32> toCardinals(const QByteArray &value)
{
    QList<quint32> list;
    const qsizetype count = value.size() / qsizetype(sizeof(quint32));
    list.reserve(count);
    for (qsizetype i = 0; i < count; ++i) {
        quint32 entry;
        memcpy(&entry, value.constData() + i * sizeof(quint32), sizeof(quint32));
        list.append(entry);
    }
    return list;
}

// The pointer shown over X11 windows that do not choose their own: the
// desktop's arrow, as a two-colour X cursor.
xcb_cursor_t createArrowCursor(xcb_connection_t *connection, xcb_window_t root)
{
    const PointerPicture &picture = PointerShape::picture(Qt::ArrowCursor);
    int width = 0;
    for (const QString &row : picture.rows)
        width = qMax(width, int(row.size()));
    const int height = int(picture.rows.size());

    // Bitmaps travel in the server's own bit and byte order.
    const xcb_setup_t *setup = xcb_get_setup(connection);
    const int unit = setup->bitmap_format_scanline_unit;
    const int pad = setup->bitmap_format_scanline_pad;
    const int stride = ((width + pad - 1) / pad) * (pad / 8);
    QByteArray shape(stride * height, '\0');
    QByteArray mask(stride * height, '\0');
    const auto setBit = [&](QByteArray &bits, int x, int y) {
        int bit = x % unit;
        if (setup->bitmap_format_bit_order == XCB_IMAGE_ORDER_MSB_FIRST)
            bit = unit - 1 - bit;
        int byte = bit / 8;
        if (setup->image_byte_order == XCB_IMAGE_ORDER_MSB_FIRST)
            byte = unit / 8 - 1 - byte;
        bits[y * stride + (x / unit) * (unit / 8) + byte] |= char(1 << (bit % 8));
    };
    for (int y = 0; y < height; ++y) {
        const QString &row = picture.rows.at(y);
        for (int x = 0; x < int(row.size()); ++x) {
            if (row.at(x) == QLatin1Char('#'))
                setBit(shape, x, y);
            if (row.at(x) == QLatin1Char('#') || row.at(x) == QLatin1Char('W'))
                setBit(mask, x, y);
        }
    }

    const xcb_pixmap_t shapePixmap = xcb_generate_id(connection);
    const xcb_pixmap_t maskPixmap = xcb_generate_id(connection);
    const xcb_gcontext_t context = xcb_generate_id(connection);
    xcb_create_pixmap(connection, 1, shapePixmap, root, quint16(width), quint16(height));
    xcb_create_pixmap(connection, 1, maskPixmap, root, quint16(width), quint16(height));
    xcb_create_gc(connection, context, shapePixmap, 0, nullptr);
    xcb_put_image(connection, XCB_IMAGE_FORMAT_XY_PIXMAP, shapePixmap, context, quint16(width), quint16(height),
                  0, 0, 0, 1, quint32(shape.size()), reinterpret_cast<const uint8_t *>(shape.constData()));
    xcb_put_image(connection, XCB_IMAGE_FORMAT_XY_PIXMAP, maskPixmap, context, quint16(width), quint16(height),
                  0, 0, 0, 1, quint32(mask.size()), reinterpret_cast<const uint8_t *>(mask.constData()));

    // Set bits are black, the rest of the mask white.
    const xcb_cursor_t cursor = xcb_generate_id(connection);
    xcb_create_cursor(connection, cursor, shapePixmap, maskPixmap, 0, 0, 0, 0xffff, 0xffff, 0xffff,
                      quint16(picture.hotX), quint16(picture.hotY));
    xcb_free_gc(connection, context);
    xcb_free_pixmap(connection, shapePixmap);
    xcb_free_pixmap(connection, maskPixmap);
    return cursor;
}

} // namespace

XWindow::XWindow(XWayland *owner, xcb_window_t id, const QRect &geometry, bool overrideRedirect)
    : QObject(owner)
    , m_owner(owner)
    , m_id(id)
    , m_geometry(geometry)
    , m_overrideRedirect(overrideRedirect)
{
}

void XWindow::move(int x, int y)
{
    if (!m_owner->m_connection || (x == m_geometry.x() && y == m_geometry.y()))
        return;
    const quint32 values[] = {quint32(x), quint32(y)};
    xcb_configure_window(m_owner->m_connection, m_id, XCB_CONFIG_WINDOW_X | XCB_CONFIG_WINDOW_Y, values);
    m_owner->flush();
}

void XWindow::resize(int width, int height)
{
    if (!m_owner->m_connection || width < 1 || height < 1
        || (width == m_geometry.width() && height == m_geometry.height()))
        return;
    const quint32 values[] = {quint32(width), quint32(height)};
    xcb_configure_window(m_owner->m_connection, m_id,
                         XCB_CONFIG_WINDOW_WIDTH | XCB_CONFIG_WINDOW_HEIGHT, values);
    m_owner->flush();
}

void XWindow::activate()
{
    xcb_connection_t *connection = m_owner->m_connection;
    if (!connection || !m_mapped)
        return;
    const quint32 above = XCB_STACK_MODE_ABOVE;
    xcb_configure_window(connection, m_id, XCB_CONFIG_WINDOW_STACK_MODE, &above);
    xcb_set_input_focus(connection, XCB_INPUT_FOCUS_POINTER_ROOT, m_id, XCB_CURRENT_TIME);
    if (m_protocols.contains(m_owner->m_atoms[XWayland::WmTakeFocus]))
        sendProtocol(m_owner->m_atoms[XWayland::WmTakeFocus]);
    xcb_change_property(connection, XCB_PROP_MODE_REPLACE, m_owner->m_root,
                        m_owner->m_atoms[XWayland::NetActiveWindow], XCB_ATOM_WINDOW, 32, 1, &m_id);
    m_owner->m_focus = m_id;
    m_owner->flush();
}

void XWindow::deactivate()
{
    xcb_connection_t *connection = m_owner->m_connection;
    if (!connection || m_owner->m_focus != m_id)
        return;
    const xcb_window_t none = XCB_NONE;
    xcb_set_input_focus(connection, XCB_INPUT_FOCUS_POINTER_ROOT, XCB_NONE, XCB_CURRENT_TIME);
    xcb_change_property(connection, XCB_PROP_MODE_REPLACE, m_owner->m_root,
                        m_owner->m_atoms[XWayland::NetActiveWindow], XCB_ATOM_WINDOW, 32, 1, &none);
    m_owner->m_focus = XCB_NONE;
    m_owner->flush();
}

void XWindow::close()
{
    if (!m_owner->m_connection)
        return;
    if (m_protocols.contains(m_owner->m_atoms[XWayland::WmDeleteWindow])) {
        sendProtocol(m_owner->m_atoms[XWayland::WmDeleteWindow]);
        m_owner->flush();
    } else {
        kill();
    }
}

void XWindow::kill()
{
    if (!m_owner->m_connection)
        return;
    xcb_kill_client(m_owner->m_connection, m_id);
    m_owner->flush();
}

void XWindow::setState(bool maximized, bool fullScreen)
{
    m_maximized = maximized;
    m_fullScreen = fullScreen;
    xcb_connection_t *connection = m_owner->m_connection;
    if (!connection)
        return;
    xcb_atom_t states[3];
    quint32 count = 0;
    if (maximized) {
        states[count++] = m_owner->m_atoms[XWayland::NetWmStateMaximizedVert];
        states[count++] = m_owner->m_atoms[XWayland::NetWmStateMaximizedHorz];
    }
    if (fullScreen)
        states[count++] = m_owner->m_atoms[XWayland::NetWmStateFullscreen];
    xcb_change_property(connection, XCB_PROP_MODE_REPLACE, m_id, m_owner->m_atoms[XWayland::NetWmState],
                        XCB_ATOM_ATOM, 32, count, states);
    m_owner->flush();
}

void XWindow::setSurface(QWaylandSurface *surface)
{
    if (m_surface == surface)
        return;
    m_surface = surface;
    if (surface) {
        connect(surface, &QWaylandSurface::surfaceDestroyed, this, [this, surface] {
            if (m_surface == surface) {
                m_surface = nullptr;
                emit surfaceChanged();
            }
        });
    }
    emit surfaceChanged();
}

void XWindow::readTitle()
{
    QByteArray name = m_owner->property(m_id, m_owner->m_atoms[XWayland::NetWmName]);
    if (name.isEmpty())
        name = m_owner->property(m_id, XCB_ATOM_WM_NAME);
    const QString title = QString::fromUtf8(name);
    if (title != m_title) {
        m_title = title;
        emit titleChanged();
    }
}

void XWindow::readClass()
{
    // WM_CLASS holds the instance name and then the class name.
    const QList<QByteArray> parts = m_owner->property(m_id, XCB_ATOM_WM_CLASS).split('\0');
    QString appId;
    if (parts.size() > 1 && !parts.at(1).isEmpty())
        appId = QString::fromLatin1(parts.at(1));
    else if (!parts.isEmpty())
        appId = QString::fromLatin1(parts.at(0));
    if (appId != m_appId) {
        m_appId = appId;
        emit appIdChanged();
    }
}

void XWindow::readHints()
{
    const QList<quint32> size = toCardinals(m_owner->property(m_id, XCB_ATOM_WM_NORMAL_HINTS));
    m_minimumSize = QSize();
    m_resizable = true;
    if (size.size() >= 9) {
        const quint32 flags = size.at(0);
        if (flags & minimumSizeHint)
            m_minimumSize = QSize(int(size.at(5)), int(size.at(6)));
        if ((flags & minimumSizeHint) && (flags & maximumSizeHint)
            && size.at(5) == size.at(7) && size.at(6) == size.at(8))
            m_resizable = false;
    }
    const QList<quint32> owner = toCardinals(m_owner->property(m_id, XCB_ATOM_WM_TRANSIENT_FOR));
    const QList<quint32> types = toCardinals(m_owner->property(m_id, m_owner->m_atoms[XWayland::NetWmWindowType]));
    m_dialog = (!owner.isEmpty() && owner.first() != XCB_NONE)
        || types.contains(m_owner->m_atoms[XWayland::NetWmWindowTypeDialog]);
    // Programs that draw their own title bar say so with the Motif hints.
    const QList<quint32> motif = toCardinals(m_owner->property(m_id, m_owner->m_atoms[XWayland::MotifWmHints]));
    m_decorated = !(motif.size() >= 3 && (motif.at(0) & motifDecorationsHint) && motif.at(2) == 0);
    const QList<quint32> pid = toCardinals(m_owner->property(m_id, m_owner->m_atoms[XWayland::NetWmPid]));
    m_processId = pid.isEmpty() ? 0 : pid.first();
    emit hintsChanged();
}

void XWindow::readProtocols()
{
    m_protocols = toCardinals(m_owner->property(m_id, m_owner->m_atoms[XWayland::WmProtocols]));
}

void XWindow::sendProtocol(xcb_atom_t protocol)
{
    xcb_client_message_event_t message = {};
    message.response_type = XCB_CLIENT_MESSAGE;
    message.format = 32;
    message.window = m_id;
    message.type = m_owner->m_atoms[XWayland::WmProtocols];
    message.data.data32[0] = protocol;
    message.data.data32[1] = XCB_CURRENT_TIME;
    xcb_send_event(m_owner->m_connection, 0, m_id, XCB_EVENT_MASK_NO_EVENT,
                   reinterpret_cast<const char *>(&message));
}

XWayland::XWayland(QObject *parent)
    : QObject(parent)
{
}

XWayland::~XWayland()
{
    if (m_process) {
        m_process->disconnect(this);
        m_process->terminate();
        if (!m_process->waitForFinished(2000))
            m_process->kill();
    }
    if (m_connection)
        xcb_disconnect(m_connection);
    else if (m_wmSocket >= 0)
        ::close(m_wmSocket);
    if (m_displayPipe >= 0)
        ::close(m_displayPipe);
}

void XWayland::setStarting(bool starting)
{
    if (m_starting == starting)
        return;
    m_starting = starting;
    emit startingChanged();
}

void XWayland::start(QObject *compositorObject)
{
    auto *compositor = qobject_cast<QWaylandCompositor *>(compositorObject);
    if (!compositor || m_process)
        return;
    const QString program = QStandardPaths::findExecutable(QStringLiteral("Xwayland"));
    if (program.isEmpty()) {
        qInfo("Xwayland is not installed; X11 programs will not run.");
        return;
    }

    // Three channels to the server: its Wayland connection, the window
    // manager's X11 connection, and a pipe on which it reports its display.
    int wayland[2];
    int manager[2];
    int display[2];
    if (socketpair(AF_UNIX, SOCK_STREAM, 0, wayland) != 0)
        return;
    if (socketpair(AF_UNIX, SOCK_STREAM, 0, manager) != 0) {
        ::close(wayland[0]);
        ::close(wayland[1]);
        return;
    }
    if (pipe(display) != 0) {
        ::close(wayland[0]);
        ::close(wayland[1]);
        ::close(manager[0]);
        ::close(manager[1]);
        return;
    }
    closeOnExec(wayland[0]);
    closeOnExec(manager[0]);
    closeOnExec(display[0]);

    m_client = QWaylandClient::fromWlClient(compositor, wl_client_create(compositor->display(), wayland[0]));
    m_wmSocket = manager[0];
    m_displayPipe = display[0];

    QProcessEnvironment environment = QProcessEnvironment::systemEnvironment();
    environment.insert(QStringLiteral("WAYLAND_SOCKET"), QString::number(wayland[1]));
    environment.remove(QStringLiteral("DISPLAY"));

    m_process = new QProcess(this);
    m_process->setProcessEnvironment(environment);
    m_process->setProcessChannelMode(QProcess::ForwardedErrorChannel);
    m_process->setStandardInputFile(QProcess::nullDevice());
    m_process->setStandardOutputFile(QProcess::nullDevice());
    connect(m_process, &QProcess::finished, this, &XWayland::stop);
    connect(m_process, &QProcess::errorOccurred, this, [this](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart)
            stop();
    });
    connect(compositor, &QWaylandCompositor::surfaceCreated, this, &XWayland::surfaceCreated);

    setStarting(true);
    // Nothing waits for a server that never becomes ready.
    QTimer::singleShot(10000, this, [this] { setStarting(false); });
    m_process->start(program, {QStringLiteral("-rootless"),
                               QStringLiteral("-displayfd"), QString::number(display[1]),
                               QStringLiteral("-wm"), QString::number(manager[1])});
    m_process->waitForStarted(5000);
    ::close(wayland[1]);
    ::close(manager[1]);
    ::close(display[1]);
    if (!m_process)
        return;

    m_displayNotifier = new QSocketNotifier(m_displayPipe, QSocketNotifier::Read, this);
    connect(m_displayNotifier, &QSocketNotifier::activated, this, &XWayland::readDisplayNumber);
}

// The server writes its display number and a newline once it accepts
// connections.
void XWayland::readDisplayNumber()
{
    char buffer[32];
    const ssize_t count = read(m_displayPipe, buffer, sizeof buffer);
    if (count > 0)
        m_displayText.append(buffer, count);
    if (count > 0 && !m_displayText.contains('\n'))
        return;

    delete m_displayNotifier;
    m_displayNotifier = nullptr;
    ::close(m_displayPipe);
    m_displayPipe = -1;

    bool ok = false;
    const int number = m_displayText.trimmed().toInt(&ok);
    if (!ok || !connectWindowManager()) {
        qWarning("Xwayland did not start; X11 programs will not run.");
        stop();
        return;
    }
    m_display = QStringLiteral(":%1").arg(number);
    emit displayChanged(m_display);
    setStarting(false);
}

bool XWayland::connectWindowManager()
{
    m_connection = xcb_connect_to_fd(m_wmSocket, nullptr);
    m_wmSocket = -1;                    // owned by the connection from here on
    if (xcb_connection_has_error(m_connection))
        return false;

    xcb_intern_atom_cookie_t cookies[AtomCount];
    for (int i = 0; i < AtomCount; ++i)
        cookies[i] = xcb_intern_atom(m_connection, 0, quint16(strlen(atomNames[i])), atomNames[i]);
    for (int i = 0; i < AtomCount; ++i) {
        xcb_intern_atom_reply_t *reply = xcb_intern_atom_reply(m_connection, cookies[i], nullptr);
        if (!reply)
            return false;
        m_atoms[i] = reply->atom;
        free(reply);
    }

    const xcb_screen_t *screen = xcb_setup_roots_iterator(xcb_get_setup(m_connection)).data;
    m_root = screen->root;

    const quint32 events = XCB_EVENT_MASK_SUBSTRUCTURE_NOTIFY | XCB_EVENT_MASK_SUBSTRUCTURE_REDIRECT
        | XCB_EVENT_MASK_PROPERTY_CHANGE;
    xcb_change_window_attributes(m_connection, m_root, XCB_CW_EVENT_MASK, &events);
    // Gives every top-level window its own Wayland surface.
    xcb_composite_redirect_subwindows(m_connection, m_root, XCB_COMPOSITE_REDIRECT_MANUAL);

    const xcb_query_extension_reply_t *test = xcb_get_extension_data(m_connection, &xcb_test_id);
    // Only on request: see wheelButtons.
    if (qgetenv("WIN31DE_X11_WHEEL") == "buttons") {
        m_wheelButtons = test && test->present;
        if (!m_wheelButtons)
            qWarning("Xwayland has no XTEST extension; WIN31DE_X11_WHEEL=buttons is ignored.");
    }

    const xcb_cursor_t cursor = createArrowCursor(m_connection, m_root);
    xcb_change_window_attributes(m_connection, m_root, XCB_CW_CURSOR, &cursor);

    // A window of our own identifies the window manager to programs.
    m_wmWindow = xcb_generate_id(m_connection);
    xcb_create_window(m_connection, XCB_COPY_FROM_PARENT, m_wmWindow, m_root, 0, 0, 10, 10, 0,
                      XCB_WINDOW_CLASS_INPUT_OUTPUT, screen->root_visual, 0, nullptr);
    static const char name[] = "Win31DE";
    xcb_change_property(m_connection, XCB_PROP_MODE_REPLACE, m_wmWindow, m_atoms[NetWmName],
                        m_atoms[Utf8String], 8, sizeof name - 1, name);
    xcb_change_property(m_connection, XCB_PROP_MODE_REPLACE, m_wmWindow, m_atoms[NetSupportingWmCheck],
                        XCB_ATOM_WINDOW, 32, 1, &m_wmWindow);
    xcb_change_property(m_connection, XCB_PROP_MODE_REPLACE, m_root, m_atoms[NetSupportingWmCheck],
                        XCB_ATOM_WINDOW, 32, 1, &m_wmWindow);
    const xcb_atom_t supported[] = {
        m_atoms[NetWmName], m_atoms[NetWmState], m_atoms[NetWmStateFullscreen],
        m_atoms[NetWmStateMaximizedVert], m_atoms[NetWmStateMaximizedHorz], m_atoms[NetActiveWindow],
        m_atoms[NetWmWindowType], m_atoms[NetWmWindowTypeDialog], m_atoms[NetWmMoveresize],
    };
    xcb_change_property(m_connection, XCB_PROP_MODE_REPLACE, m_root, m_atoms[NetSupported], XCB_ATOM_ATOM,
                        32, sizeof supported / sizeof supported[0], supported);
    xcb_set_selection_owner(m_connection, m_wmWindow, m_atoms[WmS0], XCB_CURRENT_TIME);
    xcb_flush(m_connection);

    m_eventNotifier = new QSocketNotifier(xcb_get_file_descriptor(m_connection), QSocketNotifier::Read, this);
    connect(m_eventNotifier, &QSocketNotifier::activated, this, &XWayland::processEvents);
    // The replies above may have brought events with them.
    QMetaObject::invokeMethod(this, &XWayland::processEvents, Qt::QueuedConnection);
    return true;
}

void XWayland::stop()
{
    delete m_displayNotifier;
    m_displayNotifier = nullptr;
    delete m_eventNotifier;
    m_eventNotifier = nullptr;

    const QList<XWindow *> windows = m_windows.values();
    m_windows.clear();
    for (XWindow *window : windows) {
        withdraw(window);
        window->deleteLater();
    }
    if (m_connection) {
        xcb_disconnect(m_connection);
        m_connection = nullptr;
    }
    if (m_process) {
        m_process->disconnect(this);
        m_process->deleteLater();
        m_process = nullptr;
    }
    if (m_wmSocket >= 0) {
        ::close(m_wmSocket);
        m_wmSocket = -1;
    }
    if (m_displayPipe >= 0) {
        ::close(m_displayPipe);
        m_displayPipe = -1;
    }
    m_client = nullptr;
    m_focus = XCB_NONE;
    if (!m_display.isEmpty()) {
        m_display.clear();
        emit displayChanged(m_display);
    }
    setStarting(false);
}

void XWayland::scroll(int horizontal, int vertical)
{
    if (!m_connection || !m_wheelButtons)
        return;
    m_wheelRemainder += QPoint(horizontal, vertical);
    const auto turn = [this](int &amount, quint8 forwards, quint8 backwards) {
        while (qAbs(amount) >= 120) {
            const quint8 button = amount > 0 ? forwards : backwards;
            amount -= amount > 0 ? 120 : -120;
            xcb_test_fake_input(m_connection, XCB_BUTTON_PRESS, button, XCB_CURRENT_TIME, XCB_NONE, 0, 0, 0);
            xcb_test_fake_input(m_connection, XCB_BUTTON_RELEASE, button, XCB_CURRENT_TIME, XCB_NONE, 0, 0, 0);
        }
    };
    turn(m_wheelRemainder.ry(), 4, 5);
    turn(m_wheelRemainder.rx(), 6, 7);
    flush();
}

void XWayland::flush()
{
    if (m_connection)
        xcb_flush(m_connection);
}

QByteArray XWayland::property(xcb_window_t window, xcb_atom_t atom) const
{
    const xcb_get_property_cookie_t cookie
        = xcb_get_property(m_connection, 0, window, atom, XCB_GET_PROPERTY_TYPE_ANY, 0, 4096);
    xcb_get_property_reply_t *reply = xcb_get_property_reply(m_connection, cookie, nullptr);
    if (!reply)
        return {};
    const QByteArray value(static_cast<const char *>(xcb_get_property_value(reply)),
                           xcb_get_property_value_length(reply));
    free(reply);
    return value;
}

void XWayland::setWmState(xcb_window_t window, quint32 state)
{
    const quint32 values[] = {state, XCB_NONE};
    xcb_change_property(m_connection, XCB_PROP_MODE_REPLACE, window, m_atoms[WmState], m_atoms[WmState],
                        32, 2, values);
}

void XWayland::processEvents()
{
    if (!m_connection)
        return;
    while (xcb_generic_event_t *event = xcb_poll_for_event(m_connection)) {
        handleEvent(event);
        free(event);
        if (!m_connection)
            return;
    }
    if (xcb_connection_has_error(m_connection)) {
        stop();
        return;
    }
    xcb_flush(m_connection);
}

void XWayland::handleEvent(xcb_generic_event_t *event)
{
    switch (event->response_type & 0x7f) {
    case XCB_CREATE_NOTIFY: {
        auto *created = reinterpret_cast<xcb_create_notify_event_t *>(event);
        if (created->window == m_wmWindow || m_windows.contains(created->window))
            break;
        auto *window = new XWindow(this, created->window,
                                   QRect(created->x, created->y, created->width, created->height),
                                   created->override_redirect);
        m_windows.insert(created->window, window);
        const quint32 events = XCB_EVENT_MASK_PROPERTY_CHANGE;
        xcb_change_window_attributes(m_connection, created->window, XCB_CW_EVENT_MASK, &events);
        break;
    }
    case XCB_DESTROY_NOTIFY: {
        auto *destroyed = reinterpret_cast<xcb_destroy_notify_event_t *>(event);
        if (XWindow *window = m_windows.take(destroyed->window)) {
            withdraw(window);
            window->deleteLater();
        }
        break;
    }
    case XCB_MAP_REQUEST: {
        auto *request = reinterpret_cast<xcb_map_request_event_t *>(event);
        XWindow *window = m_windows.value(request->window);
        if (!window)
            break;
        window->readTitle();
        window->readClass();
        window->readHints();
        window->readProtocols();
        const quint32 border = 0;
        xcb_configure_window(m_connection, window->m_id, XCB_CONFIG_WINDOW_BORDER_WIDTH, &border);
        setWmState(window->m_id, normalState);
        xcb_map_window(m_connection, window->m_id);
        break;
    }
    case XCB_MAP_NOTIFY: {
        auto *mapped = reinterpret_cast<xcb_map_notify_event_t *>(event);
        XWindow *window = m_windows.value(mapped->window);
        if (!window)
            break;
        window->m_overrideRedirect = mapped->override_redirect;
        window->m_mapped = true;
        resolveSurface(window);
        announce(window);
        break;
    }
    case XCB_UNMAP_NOTIFY: {
        auto *unmapped = reinterpret_cast<xcb_unmap_notify_event_t *>(event);
        XWindow *window = m_windows.value(unmapped->window);
        if (!window)
            break;
        window->m_mapped = false;
        window->m_surfaceId = 0;
        withdraw(window);
        window->setSurface(nullptr);
        if (!window->m_overrideRedirect)
            setWmState(window->m_id, withdrawnState);
        break;
    }
    case XCB_CONFIGURE_REQUEST:
        handleConfigureRequest(reinterpret_cast<xcb_configure_request_event_t *>(event));
        break;
    case XCB_CONFIGURE_NOTIFY: {
        auto *configured = reinterpret_cast<xcb_configure_notify_event_t *>(event);
        XWindow *window = m_windows.value(configured->window);
        if (!window)
            break;
        const QRect geometry(configured->x, configured->y, configured->width, configured->height);
        if (geometry != window->m_geometry) {
            window->m_geometry = geometry;
            emit window->geometryChanged();
        }
        break;
    }
    case XCB_PROPERTY_NOTIFY: {
        auto *changed = reinterpret_cast<xcb_property_notify_event_t *>(event);
        XWindow *window = m_windows.value(changed->window);
        if (!window)
            break;
        if (changed->atom == XCB_ATOM_WM_NAME || changed->atom == m_atoms[NetWmName])
            window->readTitle();
        else if (changed->atom == XCB_ATOM_WM_CLASS)
            window->readClass();
        else if (changed->atom == XCB_ATOM_WM_NORMAL_HINTS || changed->atom == XCB_ATOM_WM_TRANSIENT_FOR
                 || changed->atom == m_atoms[NetWmWindowType] || changed->atom == m_atoms[NetWmPid]
                 || changed->atom == m_atoms[MotifWmHints])
            window->readHints();
        else if (changed->atom == m_atoms[WmProtocols])
            window->readProtocols();
        break;
    }
    case XCB_CLIENT_MESSAGE:
        handleClientMessage(reinterpret_cast<xcb_client_message_event_t *>(event));
        break;
    default:
        break;
    }
}

void XWayland::handleConfigureRequest(xcb_configure_request_event_t *event)
{
    XWindow *window = m_windows.value(event->window);
    QRect geometry = window ? window->m_geometry : QRect(event->x, event->y, event->width, event->height);
    // A window that is on the screen is placed by its frame, and a maximized
    // one keeps its size; otherwise the program decides.
    const bool placed = window && window->m_mapped;
    const bool fixedSize = window && (window->m_maximized || window->m_fullScreen);
    if (!placed && (event->value_mask & XCB_CONFIG_WINDOW_X))
        geometry.moveLeft(event->x);
    if (!placed && (event->value_mask & XCB_CONFIG_WINDOW_Y))
        geometry.moveTop(event->y);
    if (!fixedSize && (event->value_mask & XCB_CONFIG_WINDOW_WIDTH))
        geometry.setWidth(event->width);
    if (!fixedSize && (event->value_mask & XCB_CONFIG_WINDOW_HEIGHT))
        geometry.setHeight(event->height);

    // Remembered at once: the next request may arrive before the server has
    // reported this one, and would otherwise be answered with the old size.
    if (window && geometry != window->m_geometry) {
        window->m_geometry = geometry;
        emit window->geometryChanged();
    }

    const quint32 values[] = {quint32(geometry.x()), quint32(geometry.y()),
                              quint32(geometry.width()), quint32(geometry.height()), 0};
    xcb_configure_window(m_connection, event->window,
                         XCB_CONFIG_WINDOW_X | XCB_CONFIG_WINDOW_Y | XCB_CONFIG_WINDOW_WIDTH
                             | XCB_CONFIG_WINDOW_HEIGHT | XCB_CONFIG_WINDOW_BORDER_WIDTH,
                         values);

    // The program expects an answer even when nothing changed.
    xcb_configure_notify_event_t notify = {};
    notify.response_type = XCB_CONFIGURE_NOTIFY;
    notify.event = event->window;
    notify.window = event->window;
    notify.above_sibling = XCB_NONE;
    notify.x = qint16(geometry.x());
    notify.y = qint16(geometry.y());
    notify.width = quint16(geometry.width());
    notify.height = quint16(geometry.height());
    notify.border_width = 0;
    notify.override_redirect = 0;
    xcb_send_event(m_connection, 0, event->window, XCB_EVENT_MASK_STRUCTURE_NOTIFY,
                   reinterpret_cast<const char *>(&notify));
}

void XWayland::handleClientMessage(xcb_client_message_event_t *event)
{
    XWindow *window = m_windows.value(event->window);
    if (!window)
        return;
    const quint32 *data = event->data.data32;
    if (event->type == m_atoms[WlSurfaceId]) {
        // The server names the Wayland surface that shows this window.
        window->m_surfaceId = data[0];
        resolveSurface(window);
        announce(window);
    } else if (event->type == m_atoms[NetWmState]) {
        const auto wanted = [&](bool current) { return data[0] == 2 ? !current : data[0] == 1; };
        for (int i = 1; i <= 2; ++i) {
            if (data[i] == m_atoms[NetWmStateFullscreen]) {
                emit window->fullScreenRequested(wanted(window->m_fullScreen));
            } else if (data[i] == m_atoms[NetWmStateMaximizedVert]
                       || data[i] == m_atoms[NetWmStateMaximizedHorz]) {
                emit window->maximizeRequested(wanted(window->m_maximized));
                break;
            }
        }
    } else if (event->type == m_atoms[WmChangeState]) {
        if (data[0] == iconicState)
            emit window->minimizeRequested();
    } else if (event->type == m_atoms[NetActiveWindow]) {
        emit window->activateRequested();
    } else if (event->type == m_atoms[NetWmMoveresize]) {
        emit window->moveResizeRequested(int(data[2]));
    }
}

void XWayland::resolveSurface(XWindow *window)
{
    if (!m_client || window->m_surfaceId == 0 || window->m_surface)
        return;
    wl_resource *resource = wl_client_get_object(m_client->client(), window->m_surfaceId);
    if (!resource || strcmp(wl_resource_get_class(resource), "wl_surface") != 0)
        return;
    if (QWaylandSurface *surface = QWaylandSurface::fromResource(resource))
        window->setSurface(surface);
}

// The surface may be created after the server has announced its number.
void XWayland::surfaceCreated(QWaylandSurface *surface)
{
    if (!m_client || surface->client() != m_client)
        return;
    const quint32 id = wl_resource_get_id(surface->resource());
    for (XWindow *window : std::as_const(m_windows)) {
        if (window->m_surfaceId == id && !window->m_surface) {
            window->setSurface(surface);
            announce(window);
            break;
        }
    }
}

void XWayland::announce(XWindow *window)
{
    if (window->m_announced || !window->m_mapped || !window->m_surface)
        return;
    window->m_announced = true;
    if (window->m_overrideRedirect)
        emit popupAdded(window);
    else
        emit windowAdded(window);
}

void XWayland::withdraw(XWindow *window)
{
    if (m_focus == window->m_id)
        m_focus = XCB_NONE;
    if (!window->m_announced)
        return;
    window->m_announced = false;
    emit windowRemoved(window);
}
