#pragma once

#include <QObject>

#include <wayland-server-core.h>

class QWaylandSeat;
class QWaylandSurface;

// Gives the keyboard to every keyboard object of the program that has it.
//
// A program may ask the seat for its keyboard more than once: Firefox does,
// once itself and once through its toolkit. Qt's compositor tells only one of
// those objects about focus, keys and modifiers, so whichever part of the
// program holds the other never sees a key. Here everything Qt sends to one
// keyboard object is repeated to the program's others.
class ClientKeyboards final : public QObject
{
    Q_OBJECT

public:
    explicit ClientKeyboards(QObject *parent = nullptr);
    ~ClientKeyboards() override;

    Q_INVOKABLE void start(QObject *compositor);

private:
    static void watch(void *data, wl_protocol_logger_type direction, const wl_protocol_logger_message *message);
    static void clientGone(wl_listener *listener, void *data);
    void sent(const wl_protocol_logger_message *message);
    void repeat(wl_resource *source, quint32 opcode, const wl_argument *arguments, int count);
    void focusMoved(QWaylandSurface *newFocus);
    void forget();

    // clientGone is handed the listener, and finds the object from it.
    struct Listener {
        wl_listener listener;
        ClientKeyboards *owner;
    } m_clientListener;
    wl_protocol_logger *m_logger = nullptr;
    wl_client *m_client = nullptr;      // the program that has the keyboard
    wl_resource *m_surface = nullptr;   // and the surface of it that does
    bool m_repeating = false;
};
