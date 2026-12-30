#include "global_keys.h"

#include <QGuiApplication>
#include <QKeyEvent>

GlobalKeys::GlobalKeys(QObject *parent)
    : QObject(parent)
{
    qGuiApp->installEventFilter(this);
}

bool GlobalKeys::eventFilter(QObject *watched, QEvent *event)
{
    if (!watched->isWindowType())
        return false;

    if (event->type() == QEvent::KeyPress) {
        const auto *keyEvent = static_cast<QKeyEvent *>(event);
        if (handlePress(keyEvent->key(), keyEvent->modifiers())) {
            m_swallowed.insert(keyEvent->key());
            return true;
        }
    } else if (event->type() == QEvent::KeyRelease) {
        const auto *keyEvent = static_cast<QKeyEvent *>(event);
        if (m_switching && keyEvent->key() == Qt::Key_Alt)
            emit switchCommitted();
        if (!keyEvent->isAutoRepeat() && m_swallowed.remove(keyEvent->key()))
            return true;
    }
    return false;
}

bool GlobalKeys::handlePress(int key, Qt::KeyboardModifiers modifiers)
{
    const bool alt = modifiers.testFlag(Qt::AltModifier);
    const bool control = modifiers.testFlag(Qt::ControlModifier);

    if (m_switching && key == Qt::Key_Escape) {
        emit switchCancelled();
        return true;
    }
    if (alt && control) {
        if (key == Qt::Key_Plus || key == Qt::Key_Equal) {
            emit scaleStepRequested(1);
            return true;
        }
        if (key == Qt::Key_Minus || key == Qt::Key_Underscore) {
            emit scaleStepRequested(-1);
            return true;
        }
        if (key == Qt::Key_0 || key == Qt::Key_ParenRight) {
            emit scaleResetRequested();
            return true;
        }
    }
    if (!m_enabled)
        return false;

    if (alt && !control && (key == Qt::Key_Tab || key == Qt::Key_Backtab)) {
        emit switchRequested(key == Qt::Key_Backtab || modifiers.testFlag(Qt::ShiftModifier));
        return true;
    }
    if (key == Qt::Key_Escape && control && !alt) {
        emit taskListRequested();
        return true;
    }
    if (key == Qt::Key_Escape && alt && !control) {
        emit cycleRequested();
        return true;
    }
    if (key == Qt::Key_F4 && alt && !control) {
        emit closeRequested();
        return true;
    }
    if (key == Qt::Key_Space && alt && !control) {
        emit systemMenuRequested();
        return true;
    }
    return false;
}
