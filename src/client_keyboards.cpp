#include "client_keyboards.h"

#include <QWaylandCompositor>
#include <QWaylandSeat>
#include <QWaylandSurface>

#include <cstring>
#include <wayland-server-protocol.h>

namespace {
// wl_keyboard events, as the protocol numbers them.
enum : quint32 { Enter = 1, Leave = 2, Key = 3, Modifiers = 4 };

bool isKeyboard(wl_resource *resource)
{
    return std::strcmp(wl_resource_get_class(resource), wl_keyboard_interface.name) == 0;
}

struct Repeat {
    wl_resource *source;
    quint32 opcode;
    const wl_argument *arguments;
    int count;
};

wl_iterator_result repeatTo(wl_resource *resource, void *data)
{
    const auto *repeat = static_cast<const Repeat *>(data);
    if (resource != repeat->source && isKeyboard(resource)) {
        // Passed on as they were given; copied only because the call does
        // not take them as constant.
        wl_argument arguments[5] = {};
        std::memcpy(arguments, repeat->arguments, sizeof(wl_argument) * size_t(qMin(repeat->count, 5)));
        wl_resource_post_event_array(resource, repeat->opcode, arguments);
    }
    return WL_ITERATOR_CONTINUE;
}
}

ClientKeyboards::ClientKeyboards(QObject *parent)
    : QObject(parent)
{
    m_clientListener.listener.notify = clientGone;
    m_clientListener.owner = this;
    wl_list_init(&m_clientListener.listener.link);
}

ClientKeyboards::~ClientKeyboards()
{
    forget();
    if (m_logger)
        wl_protocol_logger_destroy(m_logger);
}

void ClientKeyboards::start(QObject *compositor)
{
    auto *waylandCompositor = qobject_cast<QWaylandCompositor *>(compositor);
    if (!waylandCompositor || m_logger)
        return;
    m_logger = wl_display_add_protocol_logger(waylandCompositor->display(), watch, this);
    const auto follow = [this](QWaylandSeat *seat) {
        if (seat)
            connect(seat, &QWaylandSeat::keyboardFocusChanged, this, &ClientKeyboards::focusMoved,
                    Qt::UniqueConnection);
    };
    connect(waylandCompositor, &QWaylandCompositor::defaultSeatChanged, this, follow);
    follow(waylandCompositor->defaultSeat());
}

void ClientKeyboards::watch(void *data, wl_protocol_logger_type direction, const wl_protocol_logger_message *message)
{
    auto *self = static_cast<ClientKeyboards *>(data);
    if (direction == WL_PROTOCOL_LOGGER_EVENT && !self->m_repeating && isKeyboard(message->resource))
        self->sent(message);
}

// Called for each event Qt sends to a keyboard object.
void ClientKeyboards::sent(const wl_protocol_logger_message *message)
{
    const quint32 opcode = quint32(message->message_opcode);
    wl_resource *source = message->resource;
    wl_client *client = wl_resource_get_client(source);

    switch (opcode) {
    case Enter: {
        if (message->arguments_count < 3)
            return;
        auto *surface = reinterpret_cast<wl_resource *>(message->arguments[1].o);
        // A keyboard object made while the program already has the keyboard
        // is told so by Qt; the others know.
        if (client == m_client && surface == m_surface)
            return;
        forget();
        m_client = client;
        m_surface = surface;
        wl_client_add_destroy_listener(client, &m_clientListener.listener);
        repeat(source, opcode, message->arguments, message->arguments_count);
        break;
    }
    case Leave:
        if (client != m_client)
            return;
        repeat(source, opcode, message->arguments, message->arguments_count);
        forget();
        break;
    case Key:
    case Modifiers:
        // Modifiers also come just ahead of the keyboard itself.
        repeat(source, opcode, message->arguments, message->arguments_count);
        break;
    default:
        break;      // the key map and repeat rate go to each object as it is made
    }
}

void ClientKeyboards::repeat(wl_resource *source, quint32 opcode, const wl_argument *arguments, int count)
{
    Repeat repeat{source, opcode, arguments, count};
    m_repeating = true;
    wl_client_for_each_resource(wl_resource_get_client(source), repeatTo, &repeat);
    m_repeating = false;
}

// Qt says nothing to a program losing the keyboard if the one keyboard object
// it was talking to has gone, so what is remembered here may be out of date.
void ClientKeyboards::focusMoved(QWaylandSurface *newFocus)
{
    if (m_client && !(newFocus && newFocus->resource() == m_surface))
        forget();
}

void ClientKeyboards::clientGone(wl_listener *listener, void *)
{
    auto *entry = reinterpret_cast<Listener *>(listener);
    wl_list_remove(&entry->listener.link);
    wl_list_init(&entry->listener.link);
    entry->owner->m_client = nullptr;
    entry->owner->m_surface = nullptr;
}

void ClientKeyboards::forget()
{
    wl_list_remove(&m_clientListener.listener.link);
    wl_list_init(&m_clientListener.listener.link);
    m_client = nullptr;
    m_surface = nullptr;
}
