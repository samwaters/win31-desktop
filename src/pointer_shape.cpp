#include "pointer_shape.h"

#include <QDir>
#include <QEvent>
#include <QFile>
#include <QGuiApplication>
#include <QList>
#include <QMetaObject>
#include <QMouseEvent>
#include <QSaveFile>
#include <iterator>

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
bool writeCursorFile(const QString &path, const PointerPicture &picture)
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
        // Programs expect an image as large as the size it is filed under.
        const QImage image = PointerShape::image(picture, scale, cell);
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
        writeWord(file, quint32(picture.hotX * scales[i]));
        writeWord(file, quint32(picture.hotY * scales[i]));
        writeWord(file, 0);
        for (int y = 0; y < image.height(); ++y) {
            const QRgb *line = reinterpret_cast<const QRgb *>(image.constScanLine(y));
            for (int x = 0; x < image.width(); ++x)
                writeWord(file, line[x]);
        }
    }
    return file.commit();
}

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
        if (!writeCursorFile(first, entry))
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
