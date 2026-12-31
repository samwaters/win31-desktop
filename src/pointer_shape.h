#pragma once

#include <QHash>
#include <QImage>
#include <QList>
#include <QObject>
#include <QPointer>
#include <QString>
#include <QQuickImageProvider>
#include <QStringList>
#include <QVariantList>
#include <QWindow>

class Settings;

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

// A pointer picture read from a cursor file, which can stand in for one of
// the desktop's own.
struct PointerImage
{
    QImage image;
    int hotX = 0;
    int hotY = 0;
    QString file;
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
    // The image of a picture replaced in Control Panel (Cursors); empty for
    // one of the desktop's own, which is drawn from `rows`.
    Q_PROPERTY(QString source READ source NOTIFY changed)
    // A Qt::CursorShape that replaces the tracked one, or -1.
    Q_PROPERTY(int forcedShape READ forcedShape WRITE setForcedShape NOTIFY forcedShapeChanged)
    // Whether a mouse button is held, wherever the pointer is.
    Q_PROPERTY(bool buttonDown READ buttonDown NOTIFY buttonDownChanged)

public:
    explicit PointerShape(QObject *parent = nullptr);

    QStringList rows() const { return picture(m_current).rows; }
    int hotX() const;
    int hotY() const;
    QString source() const;

    int forcedShape() const { return m_forced; }
    bool buttonDown() const { return m_buttonDown; }
    void setForcedShape(int shape);

    static const QList<PointerPicture> &pictures();
    static const PointerPicture &picture(Qt::CursorShape shape);
    // `canvas` is the side of the square the picture is placed in, at the
    // top left; 0 fits the image to the picture.
    static QImage image(const PointerPicture &picture, int scale, int canvas = 0);

    // Writes the pictures as an X cursor theme named `themeName` below
    // `iconsDirectory`, for applications to load. It is written again when
    // a picture is replaced.
    bool writeTheme(const QString &iconsDirectory, const QString &themeName);

    // Control Panel's Cursors item. The shapes it lists, each a map of
    // shape (a Qt::CursorShape), name, key (as kept in the settings file)
    // and file (the cursor file that replaces it, if any).
    Q_INVOKABLE QVariantList shapes() const;
    // The image URL of a shape as drawn from `file`, or the desktop's own
    // picture when `file` is empty.
    Q_INVOKABLE QString pictureUrl(int shape, const QString &file) const;
    // Size and hot spot of a cursor file; `valid` is false if it is not one.
    Q_INVOKABLE QVariantMap inspect(const QString &file) const;
    // Replaces a shape's picture; an empty file puts the desktop's own back.
    Q_INVOKABLE bool replace(int shape, const QString &file);
    // Reads the replaced pictures named under [Cursors].
    void load(const Settings &settings);

    // Reads a Windows cursor (.cur) or an X cursor file. An image with
    // other than a null picture means it could be read.
    static PointerImage readCursorFile(const QString &path);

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
    QHash<int, PointerImage> m_replaced;
    QString m_themeIcons;
    QString m_themeName;
    int m_forced = -1;
    bool m_refreshQueued = false;
    bool m_buttonDown = false;
};

// Serves pointer pictures to QML as image://pointer/<shape>/<file>, where
// <file> is the path of a cursor file in hexadecimal, or nothing for the
// desktop's own picture of that shape.
class PointerImageProvider final : public QQuickImageProvider
{
public:
    PointerImageProvider();
    QImage requestImage(const QString &id, QSize *size, const QSize &requestedSize) override;
};
