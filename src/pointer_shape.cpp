#include "pointer_shape.h"

#include <QBuffer>
#include <QDir>
#include <QEvent>
#include <QFile>
#include <QGuiApplication>
#include <QImageReader>
#include <QList>
#include <QMetaObject>
#include <QMouseEvent>
#include <QSaveFile>
#include <QtEndian>
#include <iterator>

#include "settings.h"

namespace {

QList<PointerPicture> buildPictures()
{
    return {
        {Qt::ArrowCursor, 0, 0,
         {
             "##",
             "#W#",
             "#WW#",
             "#WWW#",
             "#WWWW#",
             "#WWWWW#",
             "#WWWWWW#",
             "#WWWWWWW#",
             "#WWWWWWWW#",
             "#WWWWWWWWW#",
             "#WWWWWW#####",
             "#WWW#WW#",
             "#WW##WW#",
             "#W# ##WW#",
             "##   #WW#",
             "#     #WW#",
             "      #WW#",
             "       #WW#",
             "       #WW#",
             "        ##",
         },
         {"left_ptr", "default", "arrow", "top_left_arrow", "context-menu", "help", "question_arrow",
          "whats_this", "left_ptr_help"}},
        {Qt::IBeamCursor, 3, 9,
         {
             "### ###",
             "   #",
             "   #",
             "   #",
             "   #",
             "   #",
             "   #",
             "   #",
             "   #",
             "   #",
             "   #",
             "   #",
             "   #",
             "   #",
             "   #",
             "   #",
             "### ###",
         },
         {"xterm", "text", "ibeam", "vertical-text"}},
        {Qt::WaitCursor, 7, 13,
         {
             "###############",
             "###############",
             "##WWWWWWWWWWW##",
             " ############# ",
             " ##WWWWWWWWW## ",
             " ##WWWWWWWWW## ",
             " ##WWWWWW#WW## ",
             " ##W#W#W#W#W## ",
             " ##WW#W#W#WW## ",
             "  ##WW#W#WW##  ",
             "   ##WW#WW##   ",
             "    ##WWW##    ",
             "     ##W##     ",
             "     ##W##     ",
             "     ##W##     ",
             "    ##WWW##    ",
             "   ##WWWWW##   ",
             "  ##WWW#WWW##  ",
             " ##WWWWWWWWW## ",
             " ##WWWW#WWWW## ",
             " ##WWW#W#WWW## ",
             " ##WW#W#W#WW## ",
             " ##W#W#W#W#W## ",
             " ############# ",
             "##WWWWWWWWWWW##",
             "###############",
             "###############",
         },
         {"watch", "wait", "left_ptr_watch", "progress", "half-busy"}},
        {Qt::SizeAllCursor, 11, 12,
         {
             "           ##",
             "          #WW#",
             "         #WWWW#",
             "        #WWWWWW#",
             "       #WWWWWWWW#",
             "       ####WW####",
             "          #WW#",
             "    ##    #WW#    ##",
             "   #W#    #WW#    #W#",
             "  #WW#    #WW#    #WW#",
             " #WWW######WW######WWW#",
             "#WWWWWWWWWWWWWWWWWWWWWW#",
             "#WWWWWWWWWWWWWWWWWWWWWW#",
             " #WWW######WW######WWW#",
             "  #WW#    #WW#    #WW#",
             "   #W#    #WW#    #W#",
             "    ##    #WW#    ##",
             "          #WW#",
             "       ####WW####",
             "       #WWWWWWWW#",
             "        #WWWWWW#",
             "         #WWWW#",
             "          #WW#",
             "           ##",
         },
         {"fleur", "move", "size_all", "all-scroll", "grabbing", "closedhand", "dnd-move"}},
        {Qt::SizeFDiagCursor, 5, 5,
         {
             " #######",
             "#WWWWWW#",
             "#WWWWW#",
             "#WWWW#",
             "#WWWWW#   ##",
             "#WW#WWW# #W#",
             "#W# #WWW#WW#",
             "##   #WWWWW#",
             "      #WWWW#",
             "     #WWWWW#",
             "    #WWWWWW#",
             "    #######",
         },
         {"size_fdiag", "nwse-resize", "nw-resize", "se-resize", "top_left_corner", "bottom_right_corner",
          "bd_double_arrow"}},
        {Qt::SizeBDiagCursor, 5, 5,
         {
             "    #######",
             "    #WWWWWW#",
             "     #WWWWW#",
             "      #WWWW#",
             "##   #WWWWW#",
             "#W# #WWW#WW#",
             "#WW#WWW# #W#",
             "#WWWWW#   ##",
             "#WWWW#",
             "#WWWWW#",
             "#WWWWWW#",
             " #######",
         },
         {"size_bdiag", "nesw-resize", "ne-resize", "sw-resize", "top_right_corner", "bottom_left_corner",
          "fd_double_arrow"}},
        {Qt::SizeHorCursor, 7, 5,
         {
             "    ##    ##",
             "   #W#    #W#",
             "  #WW#    #WW#",
             " #WWW######WWW#",
             "#WWWWWWWWWWWWWW#",
             "#WWWWWWWWWWWWWW#",
             " #WWW######WWW#",
             "  #WW#    #WW#",
             "   #W#    #W#",
             "    ##    ##",
         },
         {"sb_h_double_arrow", "size_hor", "ew-resize", "e-resize", "w-resize", "col-resize", "left_side",
          "right_side", "h_double_arrow", "split_h"}},
        {Qt::SizeVerCursor, 5, 8,
         {
             "     ##",
             "    #WW#",
             "   #WWWW#",
             "  #WWWWWW#",
             " #WWWWWWWW#",
             "#WWWWWWWWWW#",
             "#####WW#####",
             "    #WW#",
             "    #WW#",
             "    #WW#",
             "    #WW#",
             "#####WW#####",
             "#WWWWWWWWWW#",
             " #WWWWWWWW#",
             "  #WWWWWW#",
             "   #WWWW#",
             "    #WW#",
             "     ##",
         },
         {"sb_v_double_arrow", "size_ver", "ns-resize", "n-resize", "s-resize", "row-resize", "top_side",
          "bottom_side", "v_double_arrow", "split_v"}},
        {Qt::CrossCursor, 9, 9,
         {
             "         #",
             "         #",
             "         #",
             "         #",
             "         #",
             "         #",
             "         #",
             "         #",
             "         #",
             "###################",
             "         #",
             "         #",
             "         #",
             "         #",
             "         #",
             "         #",
             "         #",
             "         #",
             "         #",
         },
         {"crosshair", "cross", "tcross", "cell"}},
        {Qt::UpArrowCursor, 6, 0,
         {
             "      ##",
             "      ##",
             "     ####",
             "     ####",
             "    ##WW##",
             "    ##WW##",
             "   ##WWWW##",
             "   ##WWWW##",
             "  ##WWWWWW##",
             "  ##WWWWWW##",
             " ##WWWWWWWW##",
             " ##WWWWWWWW##",
             "##WWWWWWWWWW##",
             "##WWWWWWWWWW##",
             "#####WWWW#####",
             "#####WWWW#####",
             "   ##WWWW##",
             "   ##WWWW##",
             "   ##WWWW##",
             "   ##WWWW##",
             "   ##WWWW##",
             "   ##WWWW##",
             "   ##WWWW##",
             "   ##WWWW##",
             "   ##WWWW##",
             "   ##WWWW##",
             "   ########",
             "   ########",
         },
         {"up_arrow", "sb_up_arrow", "center_ptr"}},
        // Not one of the original system pointers; drawn in the same style
        // for the links modern programs have.
        {Qt::PointingHandCursor, 5, 0,
         {
             "     ##",
             "    #WW#",
             "    #WW#",
             "    #WW#",
             "    #WW#",
             "    #WW###",
             "    #WW#WW###",
             "    #WW#WW#WW##",
             "    #WW#WW#WW#W#",
             "### #WW#WW#WW#WW#",
             "#WW##WWWWWWWWWWW#",
             "#WWW#WWWWWWWWWWW#",
             " #WWWWWWWWWWWWWW#",
             "  #WWWWWWWWWWWWW#",
             "  #WWWWWWWWWWWW#",
             "   #WWWWWWWWWWW#",
             "   #WWWWWWWWWW#",
             "    #WWWWWWWWW#",
             "    #WWWWWWWWW#",
             "    ###########",
         },
         {"hand2", "hand1", "hand", "pointer", "pointing_hand", "grab", "openhand"}},
    };
}

void writeWord(QIODevice &device, quint32 value)
{
    const char bytes[4] = {char(value & 0xff), char((value >> 8) & 0xff), char((value >> 16) & 0xff),
                           char((value >> 24) & 0xff)};
    device.write(bytes, 4);
}

// The X cursor file format: a table of contents, then one image per size.
// `base` is the picture at its plain size; the larger sizes repeat its pixels.
bool writeCursorFile(const QString &path, const QImage &base, int hotX, int hotY)
{
    static const quint32 imageType = 0xfffd0002;
    static const int cell = 32;
    static const int scales[] = {1, 2, 3, 4};
    const int count = int(std::size(scales));

    QSaveFile file(path);
    if (!file.open(QIODevice::WriteOnly))
        return false;

    file.write("Xcur", 4);
    writeWord(file, 16);
    writeWord(file, 0x10000);
    writeWord(file, quint32(count));

    QList<QImage> images;
    quint32 position = 16 + 12 * quint32(count);
    for (int scale : scales) {
        const QImage image = base.scaled(base.width() * scale, base.height() * scale, Qt::IgnoreAspectRatio,
                                         Qt::FastTransformation)
                                 .convertToFormat(QImage::Format_ARGB32_Premultiplied);
        writeWord(file, imageType);
        writeWord(file, quint32(cell * scale));
        writeWord(file, position);
        position += 36 + 4 * quint32(image.width() * image.height());
        images.append(image);
    }
    for (int i = 0; i < count; ++i) {
        const QImage &image = images.at(i);
        writeWord(file, 36);
        writeWord(file, imageType);
        writeWord(file, quint32(cell * scales[i]));
        writeWord(file, 1);
        writeWord(file, quint32(image.width()));
        writeWord(file, quint32(image.height()));
        writeWord(file, quint32(hotX * scales[i]));
        writeWord(file, quint32(hotY * scales[i]));
        writeWord(file, 0);
        for (int y = 0; y < image.height(); ++y) {
            const QRgb *line = reinterpret_cast<const QRgb *>(image.constScanLine(y));
            for (int x = 0; x < image.width(); ++x)
                writeWord(file, line[x]);
        }
    }
    return file.commit();
}

// Programs expect an image as large as the size it is filed under.
QImage onCell(const QImage &picture)
{
    static const int cell = 32;
    if (picture.width() >= cell && picture.height() >= cell)
        return picture;
    QImage image(qMax(cell, picture.width()), qMax(cell, picture.height()), QImage::Format_ARGB32_Premultiplied);
    image.fill(Qt::transparent);
    for (int y = 0; y < picture.height(); ++y) {
        for (int x = 0; x < picture.width(); ++x)
            image.setPixel(x, y, picture.pixel(x, y));
    }
    return image;
}

quint32 wordAt(const QByteArray &data, qsizetype offset)
{
    return qFromLittleEndian<quint32>(reinterpret_cast<const uchar *>(data.constData()) + offset);
}

// An X cursor file holds the picture at several sizes (and, when it moves,
// several frames of each). The first one nearest the desktop's own size is
// taken.
PointerImage readXCursor(const QByteArray &data)
{
    static const quint32 imageType = 0xfffd0002;
    PointerImage result;
    if (data.size() < 16)
        return result;
    const quint32 entries = wordAt(data, 12);
    const qsizetype table = wordAt(data, 4);
    if (entries > 4096 || table < 16 || table + 12 * qsizetype(entries) > data.size())
        return result;

    qsizetype best = -1;
    int bestDistance = 0;
    for (quint32 i = 0; i < entries; ++i) {
        const qsizetype entry = table + 12 * qsizetype(i);
        if (wordAt(data, entry) != imageType)
            continue;
        const int distance = qAbs(int(wordAt(data, entry + 4)) - 32);
        if (best < 0 || distance < bestDistance) {
            best = qsizetype(wordAt(data, entry + 8));
            bestDistance = distance;
        }
    }
    if (best < 0 || best + 36 > data.size())
        return result;
    const quint32 width = wordAt(data, best + 16);
    const quint32 height = wordAt(data, best + 20);
    if (width == 0 || height == 0 || width > 512 || height > 512
        || best + 36 + 4 * qsizetype(width) * qsizetype(height) > data.size())
        return result;

    QImage image(int(width), int(height), QImage::Format_ARGB32_Premultiplied);
    qsizetype offset = best + 36;
    for (int y = 0; y < image.height(); ++y) {
        QRgb *line = reinterpret_cast<QRgb *>(image.scanLine(y));
        for (int x = 0; x < image.width(); ++x, offset += 4)
            line[x] = wordAt(data, offset);
    }
    result.image = image;
    result.hotX = int(qMin(wordAt(data, best + 24), width - 1));
    result.hotY = int(qMin(wordAt(data, best + 28), height - 1));
    return result;
}

// A Windows cursor is an icon file whose directory gives the hot spot.
PointerImage readWindowsCursor(const QByteArray &data)
{
    PointerImage result;
    QBuffer buffer;
    buffer.setData(data);
    buffer.open(QIODevice::ReadOnly);
    QImageReader reader(&buffer, "ico");
    const QImage image = reader.read();
    if (image.isNull() || data.size() < 22)
        return result;
    const uchar *bytes = reinterpret_cast<const uchar *>(data.constData());
    result.image = image.convertToFormat(QImage::Format_ARGB32_Premultiplied);
    if (bytes[2] == 2) {
        result.hotX = qMin(int(qFromLittleEndian<quint16>(bytes + 10)), image.width() - 1);
        result.hotY = qMin(int(qFromLittleEndian<quint16>(bytes + 12)), image.height() - 1);
    }
    return result;
}

QString hexName(const QString &file)
{
    return QString::fromLatin1(file.toUtf8().toHex());
}

struct ListedShape {
    Qt::CursorShape shape;
    const char *name;
    const char *key;
};
const ListedShape listedShapes[] = {
    {Qt::ArrowCursor, "Arrow", "Arrow"},
    {Qt::IBeamCursor, "I-Beam", "IBeam"},
    {Qt::WaitCursor, "Wait", "Wait"},
    {Qt::CrossCursor, "Crosshair", "Crosshair"},
    {Qt::UpArrowCursor, "Up Arrow", "UpArrow"},
    {Qt::SizeAllCursor, "Size", "SizeAll"},
    {Qt::SizeFDiagCursor, "Size NWSE", "SizeNWSE"},
    {Qt::SizeBDiagCursor, "Size NESW", "SizeNESW"},
    {Qt::SizeHorCursor, "Size WE", "SizeWE"},
    {Qt::SizeVerCursor, "Size NS", "SizeNS"},
    {Qt::PointingHandCursor, "Hand", "Hand"},
};

} // namespace

PointerShape::PointerShape(QObject *parent)
    : QObject(parent)
{
    qGuiApp->installEventFilter(this);
}

const QList<PointerPicture> &PointerShape::pictures()
{
    static const QList<PointerPicture> list = buildPictures();
    return list;
}

const PointerPicture &PointerShape::picture(Qt::CursorShape shape)
{
    if (shape == Qt::BusyCursor)
        shape = Qt::WaitCursor;
    else if (shape == Qt::OpenHandCursor || shape == Qt::ClosedHandCursor)
        shape = Qt::PointingHandCursor;
    const QList<PointerPicture> &list = pictures();
    for (const PointerPicture &entry : list) {
        if (entry.shape == shape)
            return entry;
    }
    return list.first();
}

QImage PointerShape::image(const PointerPicture &picture, int scale, int canvas)
{
    qsizetype columns = canvas;
    qsizetype lines = qMax(qsizetype(canvas), picture.rows.size());
    for (const QString &row : picture.rows)
        columns = qMax(columns, row.size());

    QImage image(int(columns) * scale, int(lines) * scale, QImage::Format_ARGB32_Premultiplied);
    image.fill(Qt::transparent);
    for (qsizetype y = 0; y < picture.rows.size(); ++y) {
        const QString &row = picture.rows.at(y);
        for (qsizetype x = 0; x < row.size(); ++x) {
            const QChar key = row.at(x);
            if (key != QLatin1Char('#') && key != QLatin1Char('W'))
                continue;
            const QRgb colour = key == QLatin1Char('#') ? qRgb(0, 0, 0) : qRgb(255, 255, 255);
            for (int dy = 0; dy < scale; ++dy) {
                for (int dx = 0; dx < scale; ++dx)
                    image.setPixel(int(x) * scale + dx, int(y) * scale + dy, colour);
            }
        }
    }
    return image;
}

bool PointerShape::writeTheme(const QString &iconsDirectory, const QString &themeName)
{
    m_themeIcons = iconsDirectory;
    m_themeName = themeName;
    const QString themeDirectory = iconsDirectory + QLatin1Char('/') + themeName;
    const QString cursorDirectory = themeDirectory + QStringLiteral("/cursors");
    if (!QDir().mkpath(cursorDirectory))
        return false;

    QSaveFile index(themeDirectory + QStringLiteral("/index.theme"));
    if (!index.open(QIODevice::WriteOnly))
        return false;
    index.write("[Icon Theme]\nName=" + themeName.toUtf8() + "\nComment=Windows 3.1 style pointers\n");
    if (!index.commit())
        return false;

    for (const PointerPicture &entry : pictures()) {
        const QString first = cursorDirectory + QLatin1Char('/') + entry.names.first();
        const auto replaced = m_replaced.constFind(int(entry.shape));
        const bool written = replaced != m_replaced.constEnd()
            ? writeCursorFile(first, onCell(replaced->image), replaced->hotX, replaced->hotY)
            : writeCursorFile(first, image(entry, 1, 32), entry.hotX, entry.hotY);
        if (!written)
            return false;
        for (qsizetype i = 1; i < entry.names.size(); ++i) {
            const QString alias = cursorDirectory + QLatin1Char('/') + entry.names.at(i);
            QFile::remove(alias);
            if (!QFile::link(entry.names.first(), alias))
                return false;
        }
    }
    return true;
}

int PointerShape::hotX() const
{
    const auto replaced = m_replaced.constFind(int(m_current));
    return replaced != m_replaced.constEnd() ? replaced->hotX : picture(m_current).hotX;
}

int PointerShape::hotY() const
{
    const auto replaced = m_replaced.constFind(int(m_current));
    return replaced != m_replaced.constEnd() ? replaced->hotY : picture(m_current).hotY;
}

QString PointerShape::source() const
{
    const auto replaced = m_replaced.constFind(int(m_current));
    return replaced != m_replaced.constEnd() ? pictureUrl(int(m_current), replaced->file) : QString();
}

PointerImage PointerShape::readCursorFile(const QString &path)
{
    PointerImage result;
    QFile file(path);
    if (path.isEmpty() || !file.open(QIODevice::ReadOnly) || file.size() > 16 * 1024 * 1024)
        return result;
    const QByteArray data = file.readAll();
    if (data.startsWith("Xcur"))
        result = readXCursor(data);
    else if (data.size() > 4 && data.at(0) == 0 && data.at(1) == 0 && (data.at(2) == 1 || data.at(2) == 2)
             && data.at(3) == 0)
        result = readWindowsCursor(data);
    if (result.image.isNull())
        return result;

    // A picture much larger than a pointer is brought down to size.
    static const int limit = 64;
    if (result.image.width() > limit || result.image.height() > limit) {
        const QImage smaller = result.image.scaled(limit, limit, Qt::KeepAspectRatio, Qt::SmoothTransformation);
        result.hotX = result.hotX * smaller.width() / result.image.width();
        result.hotY = result.hotY * smaller.height() / result.image.height();
        result.image = smaller;
    }
    result.file = path;
    return result;
}

QVariantList PointerShape::shapes() const
{
    QVariantList list;
    for (const ListedShape &listed : listedShapes) {
        const auto replaced = m_replaced.constFind(int(listed.shape));
        list.append(QVariantMap{
            {QStringLiteral("shape"), int(listed.shape)},
            {QStringLiteral("name"), QString::fromLatin1(listed.name)},
            {QStringLiteral("key"), QString::fromLatin1(listed.key)},
            {QStringLiteral("file"), replaced != m_replaced.constEnd() ? replaced->file : QString()},
        });
    }
    return list;
}

QString PointerShape::pictureUrl(int shape, const QString &file) const
{
    return QStringLiteral("image://pointer/%1/%2").arg(shape).arg(hexName(file));
}

QVariantMap PointerShape::inspect(const QString &file) const
{
    const PointerImage read = readCursorFile(file);
    return {
        {QStringLiteral("valid"), !read.image.isNull()},
        {QStringLiteral("width"), read.image.width()},
        {QStringLiteral("height"), read.image.height()},
        {QStringLiteral("hotX"), read.hotX},
        {QStringLiteral("hotY"), read.hotY},
    };
}

bool PointerShape::replace(int shape, const QString &file)
{
    if (file.isEmpty()) {
        if (m_replaced.remove(shape) == 0)
            return true;
    } else {
        const PointerImage read = readCursorFile(file);
        if (read.image.isNull())
            return false;
        m_replaced.insert(shape, read);
    }
    if (!m_themeName.isEmpty())
        writeTheme(m_themeIcons, m_themeName);
    emit changed();
    return true;
}

void PointerShape::load(const Settings &settings)
{
    for (const ListedShape &listed : listedShapes) {
        const QString file = settings.text(QStringLiteral("Cursors"), QString::fromLatin1(listed.key));
        if (file.isEmpty())
            continue;
        const PointerImage read = readCursorFile(file);
        if (!read.image.isNull())
            m_replaced.insert(int(listed.shape), read);
    }
}

PointerImageProvider::PointerImageProvider()
    : QQuickImageProvider(QQuickImageProvider::Image)
{
}

QImage PointerImageProvider::requestImage(const QString &id, QSize *size, const QSize &)
{
    const qsizetype slash = id.indexOf(QLatin1Char('/'));
    const int shape = (slash < 0 ? id : id.left(slash)).toInt();
    const QString file = slash < 0 ? QString() : QString::fromUtf8(QByteArray::fromHex(id.mid(slash + 1).toLatin1()));

    QImage image;
    if (!file.isEmpty())
        image = PointerShape::readCursorFile(file).image;
    if (image.isNull())
        image = PointerShape::image(PointerShape::picture(Qt::CursorShape(shape)), 1);
    if (size)
        *size = image.size();
    return image;
}

void PointerShape::setForcedShape(int shape)
{
    if (shape == m_forced)
        return;
    m_forced = shape;
    emit forcedShapeChanged();
    refresh();
}

// Qt Quick sets the window's cursor while it delivers a pointer event, so
// the shape is read once that delivery has finished.
bool PointerShape::eventFilter(QObject *watched, QEvent *event)
{
    switch (event->type()) {
    case QEvent::MouseMove:
    case QEvent::MouseButtonPress:
    case QEvent::MouseButtonRelease:
    case QEvent::Enter:
    case QEvent::CursorChange:
        if (watched->isWindowType()) {
            m_window = static_cast<QWindow *>(watched);
            if (event->type() == QEvent::MouseButtonPress || event->type() == QEvent::MouseButtonRelease) {
                const bool down = static_cast<QMouseEvent *>(event)->buttons() != Qt::NoButton;
                if (down != m_buttonDown) {
                    m_buttonDown = down;
                    emit buttonDownChanged();
                }
            }
            if (!m_refreshQueued) {
                m_refreshQueued = true;
                QMetaObject::invokeMethod(this, &PointerShape::refresh, Qt::QueuedConnection);
            }
        }
        break;
    default:
        break;
    }
    return false;
}

void PointerShape::refresh()
{
    m_refreshQueued = false;
    if (m_window)
        m_tracked = m_window->cursor().shape();

    const Qt::CursorShape wanted = m_forced >= 0 ? Qt::CursorShape(m_forced) : m_tracked;
    const Qt::CursorShape shown = picture(wanted).shape;
    if (shown == m_current)
        return;
    m_current = shown;
    emit changed();
}
