#pragma once

#include <QHash>
#include <QObject>

#include "qwayland-server-server-decoration.h"

class QWaylandSurface;

// Settles who draws a window's title bar with programs that ask through the
// KDE server-decoration protocol, which is the one GTK uses. Programs are
// told that the desktop draws it, so ordinary windows leave theirs out. A
// program that still asks to draw its own (one with a header bar, say) is
// allowed to, and the answer is kept so that its window can be shown without
// a second title bar around it.
class Decorations final : public QObject, public QtWaylandServer::org_kde_kwin_server_decoration_manager
{
    Q_OBJECT

public:
    enum Mode { Unstated = 0, ClientSide = 1, ServerSide = 2 };
    Q_ENUM(Mode)

    explicit Decorations(QObject *parent = nullptr);

    Q_INVOKABLE void start(QObject *compositor);
    // What the program asked for on this surface, as a Mode.
    Q_INVOKABLE int mode(QObject *surface) const;

signals:
    void modeChanged(QObject *surface);

protected:
    void org_kde_kwin_server_decoration_manager_bind_resource(Resource *resource) override;
    void org_kde_kwin_server_decoration_manager_create(Resource *resource, uint32_t id,
                                                       struct ::wl_resource *surface) override;

private:
    friend class SurfaceDecoration;

    void setMode(QWaylandSurface *surface, Mode mode);

    QHash<QObject *, Mode> m_modes;
};
