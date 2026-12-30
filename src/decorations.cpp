#include "decorations.h"

#include <QPointer>
#include <QWaylandCompositor>
#include <QWaylandSurface>

// One program's request for one of its surfaces.
class SurfaceDecoration final : public QtWaylandServer::org_kde_kwin_server_decoration
{
public:
    SurfaceDecoration(Decorations *owner, QWaylandSurface *surface, struct ::wl_client *client, uint32_t id)
        : QtWaylandServer::org_kde_kwin_server_decoration(client, id, 1)
        , m_owner(owner)
        , m_surface(surface)
    {
        send_mode(mode_Server);
    }

protected:
    void org_kde_kwin_server_decoration_request_mode(Resource *resource, uint32_t mode) override
    {
        Q_UNUSED(resource);
        // "None" also means the desktop is to add nothing of its own.
        const bool server = mode == mode_Server;
        if (m_owner && m_surface)
            m_owner->setMode(m_surface, server ? Decorations::ServerSide : Decorations::ClientSide);
        send_mode(mode);
    }
    void org_kde_kwin_server_decoration_release(Resource *resource) override
    {
        wl_resource_destroy(resource->handle);
    }
    void org_kde_kwin_server_decoration_destroy_resource(Resource *resource) override
    {
        Q_UNUSED(resource);
        delete this;
    }

private:
    QPointer<Decorations> m_owner;
    QPointer<QWaylandSurface> m_surface;
};

Decorations::Decorations(QObject *parent)
    : QObject(parent)
{
}

void Decorations::start(QObject *compositorObject)
{
    auto *compositor = qobject_cast<QWaylandCompositor *>(compositorObject);
    if (!compositor || isGlobal())
        return;
    init(compositor->display(), 1);
}

int Decorations::mode(QObject *surface) const
{
    return m_modes.value(surface, Unstated);
}

void Decorations::setMode(QWaylandSurface *surface, Mode mode)
{
    if (!m_modes.contains(surface)) {
        connect(surface, &QObject::destroyed, this, [this](QObject *gone) { m_modes.remove(gone); });
    } else if (m_modes.value(surface) == mode) {
        return;
    }
    m_modes.insert(surface, mode);
    emit modeChanged(surface);
}

void Decorations::org_kde_kwin_server_decoration_manager_bind_resource(Resource *resource)
{
    send_default_mode(resource->handle, mode_Server);
}

void Decorations::org_kde_kwin_server_decoration_manager_create(Resource *resource, uint32_t id,
                                                                struct ::wl_resource *surface)
{
    new SurfaceDecoration(this, QWaylandSurface::fromResource(surface), resource->client(), id);
}
