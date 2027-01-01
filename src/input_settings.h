#pragma once

#include <QElapsedTimer>
#include <QObject>
#include <QPointer>
#include <QString>
#include <QTimer>
#include <QWindow>

class SeatInput;

// How the keyboard and mouse behave, as Control Panel's Keyboard, Mouse and
// Desktop items set it: key repeat, double-click time, pointer speed, swapped
// buttons and the text cursor's blink rate. It also knows which mouse buttons
// are held, and how long it is since the user last did anything.
class InputSettings final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool leftDown READ leftDown NOTIFY buttonsChanged)
    Q_PROPERTY(bool rightDown READ rightDown NOTIFY buttonsChanged)
    // Whether pointer speed and swapped buttons can be applied: only when
    // the desktop reads the mouse itself, in the login session.
    Q_PROPERTY(bool ownsDevices READ ownsDevices CONSTANT)
    // Whether there is a touch pad to set tapping for; only known when the
    // desktop reads the devices itself.
    Q_PROPERTY(bool touchPad READ touchPad NOTIFY touchPadChanged)
    // While set, `activity` is sent for every key press, button and movement.
    Q_PROPERTY(bool watching MEMBER m_watching NOTIFY watchingChanged)

public:
    explicit InputSettings(SeatInput *seat, QObject *parent = nullptr);

    bool leftDown() const { return m_leftDown; }
    bool rightDown() const { return m_rightDown; }
    bool ownsDevices() const { return m_seat != nullptr; }
    bool touchPad() const;

    // `speed` is 0 (about 2 a second) to 31 (30 a second); `delay` is 0
    // (a quarter of a second) to 3 (one second), as the keyboard counts them.
    Q_INVOKABLE void setKeyboard(int speed, int delay);
    Q_INVOKABLE int repeatInterval() const { return m_repeatInterval; }
    Q_INVOKABLE int repeatDelay() const { return m_repeatDelay; }
    Q_INVOKABLE void setDoubleClickTime(int milliseconds);
    // The time the cursor stays on, and then off.
    Q_INVOKABLE void setCursorBlinkRate(int milliseconds);
    // 0 (slowest) to 6 (fastest); 2 is the device's own speed.
    Q_INVOKABLE void setPointerSpeed(int step);
    Q_INVOKABLE void setSwapButtons(bool swap);
    Q_INVOKABLE void setTapToClick(bool tap);
    Q_INVOKABLE int idleSeconds() const;

    bool eventFilter(QObject *watched, QEvent *event) override;

signals:
    void buttonsChanged();
    void touchPadChanged();
    void watchingChanged();
    void activity();

private:
    void repeat();

    SeatInput *m_seat = nullptr;
    bool m_leftDown = false;
    bool m_rightDown = false;
    bool m_watching = false;
    QElapsedTimer m_sinceInput;

    // The key being held, for the desktop's own repeating of it.
    QTimer m_repeatTimer;
    QPointer<QWindow> m_repeatWindow;
    int m_repeatInterval = 33;
    int m_repeatDelay = 500;
    int m_key = 0;
    Qt::KeyboardModifiers m_modifiers;
    quint32 m_scanCode = 0;
    quint32 m_virtualKey = 0;
    quint32 m_nativeModifiers = 0;
    QString m_text;
};
