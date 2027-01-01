#pragma once

#include <QByteArray>
#include <QDBusConnection>
#include <QDBusObjectPath>
#include <QMap>
#include <QObject>
#include <QString>
#include <QStringList>
#include <QTimer>
#include <QVariantList>
#include <QVariantMap>

#include <functional>

class DesktopServices;
class QDBusServiceWatcher;
class QProcess;
class Settings;

// A secret as the Secret Service standard passes it: the session it was
// prepared for, the session's parameters (the initial value of the cipher),
// the secret itself, and what kind of data it is.
struct SecretValue {
    QDBusObjectPath session;
    QByteArray parameters;
    QByteArray value;
    QString contentType;
};
using SecretAttributes = QMap<QString, QString>;

// What the Keychain window shows and does: the passwords saved in the
// user's password store, and locking, unlocking and changing them.
//
// The desktop keeps no passwords itself. They are kept by one of two
// existing stores, GNOME Keyring or KDE Wallet, whichever the user picks
// the first time the window is opened. Both answer to the same standard,
// the freedesktop Secret Service, on the session bus, so the programs that
// save passwords (browsers, mail, git...) find the store without knowing
// which one it is. The chosen store is started with the desktop.
//
// Passwords cross the bus encrypted with a key agreed for the session,
// where the store can do that (see secret_crypto.h), and are never put on
// a command line or in a file by the desktop.
class Keychain final : public QObject
{
    Q_OBJECT
    // The store the user picked: "gnome", "kde" or "" before the choice.
    Q_PROPERTY(QString provider READ provider NOTIFY providerChanged)
    Q_PROPERTY(bool gnomeInstalled READ gnomeInstalled CONSTANT)
    Q_PROPERTY(bool kdeInstalled READ kdeInstalled CONSTANT)
    // The store that is running: "gnome", "kde", "other" or "".
    Q_PROPERTY(QString running READ running NOTIFY changed)
    Q_PROPERTY(QString storeName READ storeName NOTIFY changed)
    // "unchosen"  no store has been picked
    // "starting"  the store is being started or asked
    // "missing"   it cannot be reached; `problem` says why
    // "empty"     it runs, but has no keychain yet
    // "locked"    the keychain is locked
    // "open"      the keychain is open and `items` lists it
    Q_PROPERTY(QString state READ state NOTIFY changed)
    Q_PROPERTY(QString problem READ problem NOTIFY changed)
    // Set when the store that runs is not the one that was picked.
    Q_PROPERTY(QString notice READ notice NOTIFY changed)
    // Whether the keychain's own password is asked for and changed in the
    // desktop's dialogs. Otherwise the store shows its own.
    Q_PROPERTY(bool ownPrompts READ ownPrompts NOTIFY changed)
    // One entry per saved password: path (the store's name for it), name,
    // details (what it is for, as the program that saved it described it),
    // created and changed (dates as text).
    Q_PROPERTY(QVariantList items READ items NOTIFY changed)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    // Set while the window is open; the list is only kept up to date then.
    Q_PROPERTY(bool watching READ watching WRITE setWatching NOTIFY watchingChanged)

public:
    Keychain(Settings *settings, DesktopServices *services, QObject *parent = nullptr);
    ~Keychain() override;

    QString provider() const { return m_provider; }
    bool gnomeInstalled() const { return !m_gnomeProgram.isEmpty(); }
    bool kdeInstalled() const { return !m_kdeProgram.isEmpty(); }
    QString running() const { return m_running; }
    QString storeName() const;
    QString state() const { return m_state; }
    QString problem() const { return m_problem; }
    QString notice() const;
    bool ownPrompts() const { return m_running == QLatin1String("gnome") || m_running == QLatin1String("kde"); }
    QVariantList items() const { return m_items; }
    bool busy() const { return m_busy > 0; }
    bool watching() const { return m_watching; }
    void setWatching(bool watching);

    // Once the desktop's display is up: starts the store that was picked.
    Q_INVOKABLE void start();
    // Picks a store, remembers the choice and starts it.
    Q_INVOKABLE void choose(const QString &provider);
    Q_INVOKABLE void refresh();

    // Makes the keychain, protected by `password`.
    Q_INVOKABLE void create(const QString &password);
    Q_INVOKABLE void unlock(const QString &password);
    // Leaves asking for the password to the store's own dialog.
    Q_INVOKABLE void unlockWithStore();
    Q_INVOKABLE void lock();
    Q_INVOKABLE void changePassword(const QString &current, const QString &replacement);

    // Answers with secretRead.
    Q_INVOKABLE void reveal(const QString &path);
    Q_INVOKABLE void add(const QString &name, const QString &user, const QString &usedFor, const QString &password);
    // An empty password leaves the saved one as it is.
    Q_INVOKABLE void change(const QString &path, const QString &name, const QString &password);
    Q_INVOKABLE void remove(const QString &path);

signals:
    void providerChanged();
    void changed();
    void busyChanged();
    void watchingChanged();
    // `message` says what went wrong when `ok` is false. `wrongPassword`
    // is set when it was the keychain's password that was refused.
    void actionFinished(bool ok, const QString &message, bool wrongPassword);
    void secretRead(const QString &path, const QString &password);

private slots:
    void noteChange();
    void ownerChanged(const QString &name, const QString &oldOwner, const QString &newOwner);
    // The store's own dialog was answered or dismissed.
    void promptCompleted(bool dismissed, const QDBusVariant &result);

private:
    using Done = std::function<void(bool ok, const QString &message)>;

    void setState(const QString &state, const QString &problem = {});
    void setBusy(bool busy);
    void finish(bool ok, const QString &message = {}, bool wrongPassword = false);
    void startStore();
    void identify(std::function<void()> then);
    void look();
    void readCollection(const QString &path);
    void readItems(const QStringList &paths);
    void pickCollection(const QStringList &paths);

    void withSession(std::function<void(bool ok)> then);
    void openSession(bool encrypted, int triesLeft, std::function<void(bool ok)> then);
    SecretValue wrap(const QByteArray &secret) const;
    QByteArray unwrap(const SecretValue &value, bool *ok) const;

    // Shows the store's dialog `prompt`, if it names one, then calls `then`.
    void runPrompt(const QString &prompt, Done then);
    void unlockByStore(Done then);
    void openWallet(const QString &password, bool mayCreate);
    QString walletSaltFile() const;

    QDBusConnection m_bus;
    Settings *m_settings;
    DesktopServices *m_services;
    QDBusServiceWatcher *m_watcher = nullptr;
    QProcess *m_daemon = nullptr;
    QTimer m_settle;
    QTimer m_startTimeout;
    QString m_gnomeProgram;
    QString m_kdeProgram;
    QString m_provider;
    QString m_running;
    QString m_runningProgram;
    // The KDE Wallet service and object, when that is what runs.
    QString m_walletService;
    QString m_walletPath;
    QString m_walletName = QStringLiteral("kdewallet");
    QString m_state = QStringLiteral("unchosen");
    QString m_problem;
    QString m_collection;
    QVariantList m_items;
    int m_busy = 0;
    bool m_watching = false;
    bool m_stale = true;
    bool m_looking = false;
    bool m_lookAgain = false;
    bool m_started = false;
    bool m_triedStart = false;
    bool m_triedQuietUnlock = false;

    QString m_session;
    QByteArray m_sessionKey;    // empty for a session without encryption
    QString m_promptPath;
    Done m_promptDone;
    bool m_promptWasBusy = false;
};
