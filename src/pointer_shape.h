#pragma once

#include <QImage>
#include <QList>
#include <QObject>
#include <QPointer>
#include <QString>
#include <QStringList>
#include <QWindow>

// One pointer picture: rows of characters ('#' black, 'W' white, anything
// else transparent), the hot spot, and the cursor-theme names it stands for.
struct PointerPicture
{
    Qt::CursorShape shape;
    int hotX;
    int hotY;
    QStringList rows;
    QStringList names;
};

// The desktop draws its own pointer, so that it looks the same on every
// graphics driver. This object says which picture to draw: it follows the
// cursor shape Qt Quick picks for the item under the pointer.
class PointerShape final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QStringList rows READ rows NOTIFY changed)
    Q_PROPERTY(int hotX READ hotX NOTIFY changed)
    Q_PROPERTY(int hotY READ hotY NOTIFY changed)
    // A Qt::CursorShape that replaces the tracked one, or -1.
    Q_PROPERTY(int forcedShape READ forcedShape WRITE setForcedShape NOTIFY forcedShapeChanged)
    // Whether a mouse button is held, wherever the pointer is.
    Q_PROPERTY(bool buttonDown READ buttonDown NOTIFY buttonDownChanged)

public:
    explicit PointerShape(QObject *parent = nullptr);

    QStringList rows() const { return picture(m_current).rows; }
    int hotX() const { return picture(m_current).hotX; }
    int hotY() const { return picture(m_current).hotY; }

    int forcedShape() const { return m_forced; }
    bool buttonDown() const { return m_buttonDown; }
    void setForcedShape(int shape);

    static const QList<PointerPicture> &pictures();
    static const PointerPicture &picture(Qt::CursorShape shape);
    // `canvas` is the side of the square the picture is placed in, at the
    // top left; 0 fits the image to the picture.
    static QImage image(const PointerPicture &picture, int scale, int canvas = 0);

    // Writes the pictures as an X cursor theme named `themeName` below
    // `iconsDirectory`, for applications to load.
    static bool writeTheme(const QString &iconsDirectory, const QString &themeName);

    bool eventFilter(QObject *watched, QEvent *event) override;

signals:
    void changed();
    void forcedShapeChanged();
    void buttonDownChanged();

private:
    void refresh();

    QPointer<QWindow> m_window;
    Qt::CursorShape m_tracked = Qt::ArrowCursor;
    Qt::CursorShape m_current = Qt::ArrowCursor;
    int m_forced = -1;
    bool m_refreshQueued = false;
    bool m_buttonDown = false;
};
