#pragma once

#include <QObject>
#include <QString>

// Whole-number magnification of the desktop, for screens whose pixels are
// too small for the original 1:1 graphics. The value comes from, in order:
// the command line, WIN31DE_SCALE, the settings file, and otherwise the
// screen's pixel density.
class DisplayScale final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(int scale READ scale NOTIFY scaleChanged)
    Q_PROPERTY(bool automatic READ automatic NOTIFY scaleChanged)

public:
    // `requested` is the command-line value, 0 when none was given.
    DisplayScale(int requested, bool fullScreen, QObject *parent = nullptr);

    int scale() const { return m_scale; }
    bool automatic() const { return m_automatic; }

    // Makes everything one step larger or smaller and remembers the choice.
    Q_INVOKABLE void step(int delta);
    // Goes back to the size chosen from the screen and forgets the choice.
    Q_INVOKABLE void reset();

    static QString settingsFile();
    static int detect();

signals:
    void scaleChanged();

private:
    void store(int value);

    int m_scale = 1;
    int m_detected = 1;
    bool m_automatic = true;
};
