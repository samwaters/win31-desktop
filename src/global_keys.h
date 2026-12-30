#pragma once

#include <QObject>
#include <QSet>

// Key combinations that belong to the desktop rather than to whichever
// window has the keyboard: Alt+Tab, Alt+Esc, Ctrl+Esc, Alt+F4, Alt+Space,
// and Ctrl+Alt with +, - or 0 to change the size of the whole desktop.
// They are taken before the focused item, or a client, can see them.
class GlobalKeys final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool enabled MEMBER m_enabled NOTIFY enabledChanged)
    // Set while the Alt+Tab box is up, so releasing Alt can commit it.
    Q_PROPERTY(bool switching MEMBER m_switching NOTIFY switchingChanged)

public:
    explicit GlobalKeys(QObject *parent = nullptr);

signals:
    void enabledChanged();
    void switchingChanged();
    void switchRequested(bool backwards);
    void switchCommitted();
    void switchCancelled();
    void cycleRequested();
    void taskListRequested();
    void closeRequested();
    void systemMenuRequested();
    void scaleStepRequested(int delta);
    void scaleResetRequested();

protected:
    bool eventFilter(QObject *watched, QEvent *event) override;

private:
    bool handlePress(int key, Qt::KeyboardModifiers modifiers);

    bool m_enabled = true;
    bool m_switching = false;
    QSet<int> m_swallowed;     // keys whose press was taken, so the release is too
};
