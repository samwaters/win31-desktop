#include "pixel_glyph.h"

#include <QColor>
#include <QHash>
#include <QPainter>

PixelGlyph::PixelGlyph(QQuickItem *parent)
    : QQuickPaintedItem(parent)
{
    setAntialiasing(false);
    setSmooth(false);
}

void PixelGlyph::setRows(const QStringList &rows)
{
    if (rows == m_rows)
        return;
    m_rows = rows;

    qsizetype columns = 0;
    for (const QString &row : m_rows)
        columns = qMax(columns, row.size());
    setImplicitSize(columns, m_rows.size());

    emit rowsChanged();
    update();
}

void PixelGlyph::setColors(const QVariantMap &colors)
{
    if (colors == m_colors)
        return;
    m_colors = colors;
    emit colorsChanged();
    update();
}

void PixelGlyph::paint(QPainter *painter)
{
    QHash<QChar, QColor> palette;
    for (auto it = m_colors.constBegin(); it != m_colors.constEnd(); ++it) {
        if (it.key().isEmpty())
            continue;
        const QColor color = it.value().value<QColor>();
        if (color.isValid())
            palette.insert(it.key().at(0), color);
    }

    painter->setRenderHint(QPainter::Antialiasing, false);
    for (qsizetype y = 0; y < m_rows.size(); ++y) {
        const QString &row = m_rows.at(y);
        qsizetype x = 0;
        while (x < row.size()) {
            const QChar key = row.at(x);
            qsizetype end = x + 1;
            while (end < row.size() && row.at(end) == key)
                ++end;
            const auto color = palette.constFind(key);
            if (color != palette.constEnd())
                painter->fillRect(QRectF(x, y, end - x, 1), *color);
            x = end;
        }
    }
}

DottedRect::DottedRect(QQuickItem *parent)
    : QQuickPaintedItem(parent)
{
    setAntialiasing(false);
    setSmooth(false);
}

void DottedRect::setColor(const QColor &color)
{
    if (color == m_color)
        return;
    m_color = color;
    emit colorChanged();
    update();
}

void DottedRect::paint(QPainter *painter)
{
    const int w = qRound(width());
    const int h = qRound(height());
    if (w < 2 || h < 2)
        return;

    painter->setRenderHint(QPainter::Antialiasing, false);
    const auto dot = [&](int x, int y) {
        if (((x + y) & 1) == 0)
            painter->fillRect(QRect(x, y, 1, 1), m_color);
    };
    for (int x = 0; x < w; ++x) {
        dot(x, 0);
        dot(x, h - 1);
    }
    for (int y = 1; y < h - 1; ++y) {
        dot(0, y);
        dot(w - 1, y);
    }
}
