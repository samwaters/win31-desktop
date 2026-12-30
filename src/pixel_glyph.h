#pragma once

#include <QColor>
#include <QQuickPaintedItem>
#include <QStringList>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

// Draws a small piece of pixel art described as rows of characters. Each
// character is looked up in `colors`; unmapped characters stay transparent.
class PixelGlyph : public QQuickPaintedItem
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QStringList rows READ rows WRITE setRows NOTIFY rowsChanged)
    Q_PROPERTY(QVariantMap colors READ colors WRITE setColors NOTIFY colorsChanged)

public:
    explicit PixelGlyph(QQuickItem *parent = nullptr);

    QStringList rows() const { return m_rows; }
    void setRows(const QStringList &rows);

    QVariantMap colors() const { return m_colors; }
    void setColors(const QVariantMap &colors);

    void paint(QPainter *painter) override;

signals:
    void rowsChanged();
    void colorsChanged();

private:
    QStringList m_rows;
    QVariantMap m_colors;
};

// One-pixel dotted outline (alternate pixels set), used as the focus rectangle.
class DottedRect : public QQuickPaintedItem
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QColor color READ color WRITE setColor NOTIFY colorChanged)

public:
    explicit DottedRect(QQuickItem *parent = nullptr);

    QColor color() const { return m_color; }
    void setColor(const QColor &color);

    void paint(QPainter *painter) override;

signals:
    void colorChanged();

private:
    QColor m_color = Qt::black;
};
