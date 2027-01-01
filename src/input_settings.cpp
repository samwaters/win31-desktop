#include "input_settings.h"

#include <QCoreApplication>
#include <QGuiApplication>
#include <QKeyEvent>
#include <QMouseEvent>
#include <QStyleHints>

#include "seat_input.h"

namespace {

bool isModifier(int key)
{
    switch (key) {
    case Qt::Key_Shift:
    case Qt::Key_Control:
    case Qt::Key_Alt:
    case Qt::Key_AltGr:
    case Qt::Key_Meta:
    case Qt::Key_Super_L:
    case Qt::Key_Super_R:
    case Qt::Key_CapsLock:
    case Qt::Key_NumLock:
    case Qt::Key_ScrollLock:
        return true;
    default:
        return false;
    }
}

} // namespace

InputSettings::InputSettings(SeatInput *seat, QObject *parent)
    : QObject(parent)
    , m_seat(seat)
{
    m_sinceInput.start();
    m_repeatTimer.setTimerType(Qt::PreciseTimer);
    connect(&m_repeatTimer, &QTimer::timeout, this, &InputSettings::repeat);
    qGuiApp->installEventFilter(this);
    if (m_seat)
        connect(m_seat, &SeatInput::touchPadsChanged, this, &InputSettings::touchPadChanged);
}

bool InputSettings::touchPad() const
{
    return m_seat && m_seat->hasTouchPad();
}

// The keyboard's own typematic table: 30 characters a second at one end,
// 2 a second at the other.
void InputSettings::setKeyboard(int speed, int delay)
{
    const int code = 31 - qBound(0, speed, 31);
    m_repeatInterval = qRound((8 + (code & 7)) * (1 << (code >> 3)) * 1000.0 / 240.0);
    m_repeatDelay = 250 * (qBound(0, delay, 3) + 1);
}

void InputSettings::setDoubleClickTime(int milliseconds)
{
    QGuiApplication::styleHints()->setMouseDoubleClickInterval(milliseconds);
}

void InputSettings::setCursorBlinkRate(int milliseconds)
{
    QGuiApplication::styleHints()->setCursorFlashTime(2 * milliseconds);
}

void InputSettings::setPointerSpeed(int step)
{
    if (m_seat)
        m_seat->setPointerSpeed((qBound(0, step, 6) - 2) / 4.0);
}

void InputSettings::setSwapButtons(bool swap)
{
    if (m_seat)
        m_seat->setLeftHanded(swap);
}

void InputSettings::setTapToClick(bool tap)
{
    if (m_seat)
        m_seat->setTapToClick(tap);
}

int InputSettings::idleSeconds() const
{
    return int(m_sinceInput.elapsed() / 1000);
}

// Keys repeat at the speed set here rather than at whatever the window
// system or the device code would do: their repeats are dropped, and the
// held key is sent again from a timer.
bool InputSettings::eventFilter(QObject *watched, QEvent *event)
{
    if (!watched->isWindowType())
        return false;

    switch (event->type()) {
    case QEvent::KeyPress:
    case QEvent::KeyRelease: {
        if (!event->spontaneous())
            return false;
        auto *keyEvent = static_cast<QKeyEvent *>(event);
        if (keyEvent->isAutoRepeat())
            return true;
        m_sinceInput.restart();
        if (m_watching)
            emit activity();
        if (event->type() == QEvent::KeyPress && !isModifier(keyEvent->key())) {
            m_key = keyEvent->key();
            m_modifiers = keyEvent->modifiers();
            m_scanCode = keyEvent->nativeScanCode();
            m_virtualKey = keyEvent->nativeVirtualKey();
            m_nativeModifiers = keyEvent->nativeModifiers();
            m_text = keyEvent->text();
            m_repeatWindow = static_cast<QWindow *>(watched);
            m_repeatTimer.start(m_repeatDelay);
        } else if (event->type() == QEvent::KeyRelease && keyEvent->key() == m_key) {
            m_repeatTimer.stop();
            m_key = 0;
        }
        return false;
    }
    case QEvent::MouseButtonPress:
    case QEvent::MouseButtonRelease: {
        const Qt::MouseButtons buttons = static_cast<QMouseEvent *>(event)->buttons();
        const bool left = buttons.testFlag(Qt::LeftButton);
        const bool right = buttons.testFlag(Qt::RightButton);
        if (left != m_leftDown || right != m_rightDown) {
            m_leftDown = left;
            m_rightDown = right;
            emit buttonsChanged();
        }
        Q_FALLTHROUGH();
    }
    case QEvent::MouseMove:
    case QEvent::Wheel:
    case QEvent::TouchBegin:
    case QEvent::TouchUpdate:
        m_sinceInput.restart();
        if (m_watching)
            emit activity();
        return false;
    case QEvent::FocusOut:
        // The key's release may go elsewhere.
        m_repeatTimer.stop();
        m_key = 0;
        return false;
    default:
        return false;
    }
}

void InputSettings::repeat()
{
    if (!m_key || !m_repeatWindow) {
        m_repeatTimer.stop();
        return;
    }
    m_repeatTimer.setInterval(m_repeatInterval);
    QCoreApplication::postEvent(m_repeatWindow,
                                new QKeyEvent(QEvent::KeyPress, m_key, m_modifiers, m_scanCode, m_virtualKey,
                                              m_nativeModifiers, m_text, true, 1));
}
