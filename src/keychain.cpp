#include "keychain.h"

#include "desktop_services.h"
#include "secret_crypto.h"
#include "settings.h"

#include <QDBusArgument>
#include <QDBusError>
#include <QDBusMessage>
#include <QDBusMetaType>
#include <QDBusPendingCallWatcher>
#include <QDBusServiceWatcher>
#include <QDBusVariant>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QLocale>
#include <QProcess>
#include <QStandardPaths>

#include <algorithm>
#include <csignal>
#include <memory>

#include <sys/prctl.h>

QDBusArgument &operator<<(QDBusArgument &argument, const SecretValue &secret)
{
    argument.beginStructure();
    argument << secret.session << secret.parameters << secret.value << secret.contentType;
    argument.endStructure();
    return argument;
}

const QDBusArgument &operator>>(const QDBusArgument &argument, SecretValue &secret)
{
    argument.beginStructure();
    argument >> secret.session >> secret.parameters >> secret.value >> secret.contentType;
    argument.endStructure();
    return argument;
}

namespace {

const QString service = QStringLiteral("org.freedesktop.secrets");
const QString rootPath = QStringLiteral("/org/freedesktop/secrets");
const QString serviceInterface = QStringLiteral("org.freedesktop.Secret.Service");
const QString collectionInterface = QStringLiteral("org.freedesktop.Secret.Collection");
const QString itemInterface = QStringLiteral("org.freedesktop.Secret.Item");
const QString promptInterface = QStringLiteral("org.freedesktop.Secret.Prompt");
const QString propertiesInterface = QStringLiteral("org.freedesktop.DBus.Properties");
const QString busService = QStringLiteral("org.freedesktop.DBus");
const QString busPath = QStringLiteral("/org/freedesktop/DBus");
// GNOME Keyring's own calls for a keychain password that was asked for
// somewhere else than in its dialog. Its login module uses them too.
const QString gnomeInterface = QStringLiteral("org.gnome.keyring.InternalUnsupportedGuiltRiddenInterface");
const QString walletInterface = QStringLiteral("org.kde.KWallet");
const QString encryptedSession = QStringLiteral("dh-ietf1024-sha256-aes128-cbc-pkcs7");
// Exactly this: KDE Wallet hands the label back as it was given, and
// programs take a secret for a password only when it says just this.
const QString textContent = QStringLiteral("text/plain");
const QString wrongPassword = QStringLiteral("The password is not correct.");

QString storeTitle(const QString &kind)
{
    if (kind == QLatin1String("gnome"))
        return QStringLiteral("GNOME Keyring");
    if (kind == QLatin1String("kde"))
        return QStringLiteral("KDE Wallet");
    return {};
}

QString firstProgram(const QStringList &names)
{
    for (const QString &name : names) {
        const QString found = QStandardPaths::findExecutable(name);
        if (!found.isEmpty())
            return found;
    }
    return {};
}

bool failed(const QDBusMessage &reply)
{
    return reply.type() != QDBusMessage::ReplyMessage;
}

QString explain(const QDBusMessage &reply)
{
    const QDBusError error(reply);
    const QString name = error.name();
    if (error.type() == QDBusError::ServiceUnknown || name.endsWith(QLatin1String("NameHasNoOwner")))
        return QStringLiteral("The password store is not running.");
    if (error.type() == QDBusError::NoReply || error.type() == QDBusError::Timeout)
        return QStringLiteral("The password store did not answer.");
    if (name.endsWith(QLatin1String("IsLocked")))
        return QStringLiteral("The keychain is locked.");
    if (name.endsWith(QLatin1String("NoSuchObject")) || error.type() == QDBusError::UnknownObject)
        return QStringLiteral("It is no longer in the keychain.");
    const QString message = error.message();
    return message.isEmpty() ? QStringLiteral("The password store refused the request.") : message;
}

// Runs `request` and hands the answer, or the error, to `done`.
void ask(const QDBusConnection &bus, QObject *owner, const QDBusMessage &request,
         std::function<void(const QDBusMessage &)> done, int timeout = 25000)
{
    auto *watcher = new QDBusPendingCallWatcher(bus.asyncCall(request, timeout), owner);
    QObject::connect(watcher, &QDBusPendingCallWatcher::finished, owner, [watcher, done = std::move(done)] {
        const QDBusMessage reply = watcher->reply();
        watcher->deleteLater();
        done(reply);
    });
}

QDBusMessage method(const QString &path, const QString &interface, const QString &name)
{
    return QDBusMessage::createMethodCall(service, path, interface, name);
}

QString pathOf(const QVariant &value)
{
    const QString path = qdbus_cast<QDBusObjectPath>(value).path();
    return path == QLatin1String("/") ? QString() : path;
}

QStringList pathsOf(const QVariant &value)
{
    QStringList paths;
    const QList<QDBusObjectPath> objects = qdbus_cast<QList<QDBusObjectPath>>(value);
    for (const QDBusObjectPath &object : objects)
        paths.append(object.path());
    return paths;
}

QList<QDBusObjectPath> objectList(const QString &path)
{
    return {QDBusObjectPath(path)};
}

QString dateText(const QVariant &seconds)
{
    const qulonglong value = seconds.toULongLong();
    if (value == 0)
        return {};
    return QLocale().toString(QDateTime::fromSecsSinceEpoch(qint64(value)), QLocale::ShortFormat);
}

} // namespace

Keychain::Keychain(Settings *settings, DesktopServices *services, QObject *parent)
    : QObject(parent)
    , m_bus(QDBusConnection::sessionBus())
    , m_settings(settings)
    , m_services(services)
    , m_gnomeProgram(firstProgram({QStringLiteral("gnome-keyring-daemon")}))
    // Newer versions of KDE keep the wallet in ksecretd; kwalletd is then
    // only a door to it for older programs.
    , m_kdeProgram(firstProgram({QStringLiteral("ksecretd"), QStringLiteral("kwalletd6"), QStringLiteral("kwalletd5")}))
{
    qDBusRegisterMetaType<SecretValue>();
    qDBusRegisterMetaType<SecretAttributes>();

    const QString chosen = m_settings->text(QStringLiteral("Keychain"), QStringLiteral("Provider"));
    if (chosen == QLatin1String("gnome") || chosen == QLatin1String("kde")) {
        m_provider = chosen;
        m_state = QStringLiteral("starting");
    }

    m_settle.setSingleShot(true);
    m_settle.setInterval(300);
    connect(&m_settle, &QTimer::timeout, this, &Keychain::refresh);
    m_startTimeout.setSingleShot(true);
    m_startTimeout.setInterval(15000);
    connect(&m_startTimeout, &QTimer::timeout, this, [this] {
        if (m_state == QLatin1String("starting") && m_running.isEmpty())
            setState(QStringLiteral("missing"), storeTitle(m_provider) + QStringLiteral(" did not start."));
    });

    if (!m_bus.isConnected())
        return;
    for (const char *signal : {"ItemCreated", "ItemDeleted", "ItemChanged"}) {
        m_bus.connect(service, QString(), collectionInterface, QLatin1String(signal), this, SLOT(noteChange()));
    }
    for (const char *signal : {"CollectionCreated", "CollectionDeleted", "CollectionChanged"}) {
        m_bus.connect(service, rootPath, serviceInterface, QLatin1String(signal), this, SLOT(noteChange()));
    }
    m_bus.connect(service, QString(), propertiesInterface, QStringLiteral("PropertiesChanged"), this,
                  SLOT(noteChange()));
    m_watcher = new QDBusServiceWatcher(service, m_bus, QDBusServiceWatcher::WatchForOwnerChange, this);
    connect(m_watcher, &QDBusServiceWatcher::serviceOwnerChanged, this, &Keychain::ownerChanged);
}

Keychain::~Keychain()
{
    SecretCrypto::wipe(m_sessionKey);
    if (m_daemon && m_daemon->state() != QProcess::NotRunning) {
        m_daemon->terminate();
        if (!m_daemon->waitForFinished(1500))
            m_daemon->kill();
    }
}

QString Keychain::storeName() const
{
    if (m_running == QLatin1String("other"))
        return m_runningProgram;
    return storeTitle(m_running.isEmpty() ? m_provider : m_running);
}

QString Keychain::notice() const
{
    if (m_provider.isEmpty() || m_running.isEmpty() || m_running == m_provider)
        return {};
    return storeTitle(m_provider) + QStringLiteral(" was chosen, but ") + storeName()
        + QStringLiteral(" is already running and is the one in use. "
                         "The choice takes effect the next time you start Windows.");
}

void Keychain::setWatching(bool watching)
{
    if (watching == m_watching)
        return;
    m_watching = watching;
    emit watchingChanged();
    if (m_watching && m_stale)
        refresh();
}

void Keychain::noteChange()
{
    m_stale = true;
    if (m_watching)
        m_settle.start();
}

void Keychain::ownerChanged(const QString &, const QString &, const QString &newOwner)
{
    // Whatever was agreed with the old owner is gone with it.
    m_session.clear();
    SecretCrypto::wipe(m_sessionKey);
    m_running.clear();
    m_runningProgram.clear();
    m_collection.clear();
    m_triedQuietUnlock = false;
    if (!newOwner.isEmpty())
        m_startTimeout.stop();
    if (!m_provider.isEmpty())
        m_settle.start();
}

void Keychain::setState(const QString &state, const QString &problem)
{
    const bool listed = state == QLatin1String("open");
    if (state == m_state && problem == m_problem && (listed || m_items.isEmpty()))
        return;
    m_state = state;
    m_problem = problem;
    if (!listed)
        m_items.clear();
    emit changed();
}

void Keychain::setBusy(bool busy)
{
    const bool was = m_busy > 0;
    m_busy = std::max(0, m_busy + (busy ? 1 : -1));
    if (was != (m_busy > 0))
        emit busyChanged();
}

void Keychain::finish(bool ok, const QString &message, bool wrong)
{
    setBusy(false);
    emit actionFinished(ok, message, wrong);
    refresh();
}

void Keychain::start()
{
    if (m_started)
        return;
    m_started = true;
    if (!m_provider.isEmpty())
        look();
}

void Keychain::choose(const QString &provider)
{
    if (provider != QLatin1String("gnome") && provider != QLatin1String("kde"))
        return;
    if (provider != m_provider) {
        m_provider = provider;
        m_settings->store(QStringLiteral("Keychain"), QStringLiteral("Provider"), provider);
        emit providerChanged();
    }
    m_triedStart = false;
    if (m_state == QLatin1String("unchosen") || m_state == QLatin1String("missing"))
        setState(QStringLiteral("starting"));
    emit changed();
    look();
}

void Keychain::refresh()
{
    if (m_provider.isEmpty())
        setState(QStringLiteral("unchosen"));
    else
        look();
}

// Starts the store that was picked. It runs as a child of the desktop and
// ends with it.
void Keychain::startStore()
{
    m_triedStart = true;
    const bool gnome = m_provider == QLatin1String("gnome");
    const QString program = gnome ? m_gnomeProgram : m_kdeProgram;
    if (program.isEmpty()) {
        setState(QStringLiteral("missing"), storeTitle(m_provider) + QStringLiteral(" is not installed."));
        return;
    }
    setState(QStringLiteral("starting"));
    if (m_daemon) {
        m_daemon->disconnect(this);
        m_daemon->deleteLater();
    }
    m_daemon = new QProcess(this);
    m_daemon->setProcessEnvironment(m_services->clientEnvironment());
    m_daemon->setProcessChannelMode(QProcess::ForwardedErrorChannel);
    // GNOME Keyring prints settings for a shell to take over; nobody reads them.
    m_daemon->setStandardOutputFile(QProcess::nullDevice());
    m_daemon->setStandardInputFile(QProcess::nullDevice());
    // However the desktop ends, the store ends with it: an unlocked
    // keychain must not outlive the session that unlocked it.
    m_daemon->setChildProcessModifier([] { prctl(PR_SET_PDEATHSIG, SIGTERM); });
    connect(m_daemon, &QProcess::errorOccurred, this, [this](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart && m_running.isEmpty()) {
            m_startTimeout.stop();
            setState(QStringLiteral("missing"), storeTitle(m_provider) + QStringLiteral(" could not be started."));
        }
    });
    // With --start it hands over to one that the login already started,
    // and leaves; the look that follows finds that one.
    connect(m_daemon, &QProcess::finished, this, [this] {
        if (m_running.isEmpty())
            m_settle.start();
    });
    m_startTimeout.start();
    m_daemon->start(program, gnome ? QStringList{QStringLiteral("--start"), QStringLiteral("--foreground"),
                                                 QStringLiteral("--components=secrets")}
                                   : QStringList());
}

// Finds out which program answers for the Secret Service.
void Keychain::identify(std::function<void()> then)
{
    if (!m_running.isEmpty()) {
        then();
        return;
    }
    QDBusMessage owner = QDBusMessage::createMethodCall(busService, busPath, busService,
                                                        QStringLiteral("GetNameOwner"));
    owner << service;
    ask(m_bus, this, owner, [this, then](const QDBusMessage &reply) {
        if (failed(reply) || reply.arguments().isEmpty()) {
            then();
            return;
        }
        QDBusMessage process = QDBusMessage::createMethodCall(busService, busPath, busService,
                                                              QStringLiteral("GetConnectionUnixProcessID"));
        process << reply.arguments().at(0).toString();
        ask(m_bus, this, process, [this, then](const QDBusMessage &answer) {
            QString program;
            if (!failed(answer) && !answer.arguments().isEmpty()) {
                QFile name(QStringLiteral("/proc/%1/comm").arg(answer.arguments().at(0).toUInt()));
                if (name.open(QIODevice::ReadOnly))
                    program = QString::fromLocal8Bit(name.readAll()).trimmed();
            }
            m_runningProgram = program.isEmpty() ? QStringLiteral("Another password store") : program;
            if (program.startsWith(QLatin1String("gnome-keyring"))) {
                m_running = QStringLiteral("gnome");
            } else if (program.startsWith(QLatin1String("ksecretd")) || program.startsWith(QLatin1String("kwalletd"))) {
                m_running = QStringLiteral("kde");
                const QString module = program.startsWith(QLatin1String("ksecretd")) ? QStringLiteral("ksecretd")
                    : program.startsWith(QLatin1String("kwalletd5")) ? QStringLiteral("kwalletd5")
                    : QStringLiteral("kwalletd6");
                m_walletService = QStringLiteral("org.kde.") + module;
                m_walletPath = QStringLiteral("/modules/") + module;
            } else {
                m_running = QStringLiteral("other");
            }
            then();
        });
    });
}

void Keychain::look()
{
    if (m_looking) {
        m_lookAgain = true;
        return;
    }
    if (!m_bus.isConnected()) {
        setState(QStringLiteral("missing"), QStringLiteral("The session message bus is not available."));
        return;
    }
    m_looking = true;
    m_stale = false;
    identify([this] {
        if (m_running.isEmpty()) {
            m_looking = false;
            if (!m_triedStart)
                startStore();
            else if (!m_startTimeout.isActive())
                setState(QStringLiteral("missing"), storeTitle(m_provider) + QStringLiteral(" is not running."));
            return;
        }
        m_startTimeout.stop();
        QDBusMessage alias = method(rootPath, serviceInterface, QStringLiteral("ReadAlias"));
        alias << QStringLiteral("default");
        ask(m_bus, this, alias, [this](const QDBusMessage &reply) {
            const QString path = failed(reply) || reply.arguments().isEmpty() ? QString()
                                                                               : pathOf(reply.arguments().at(0));
            if (!path.isEmpty()) {
                readCollection(path);
                return;
            }
            QDBusMessage collections = method(rootPath, propertiesInterface, QStringLiteral("Get"));
            collections << serviceInterface << QStringLiteral("Collections");
            ask(m_bus, this, collections, [this](const QDBusMessage &answer) {
                if (failed(answer) || answer.arguments().isEmpty()) {
                    m_looking = false;
                    setState(QStringLiteral("missing"), explain(answer));
                    return;
                }
                pickCollection(pathsOf(answer.arguments().at(0).value<QDBusVariant>().variant()));
            });
        });
    });
}

// With no keychain marked as the default one: the one either store makes
// for the login, else any that is not the store's scratch space.
void Keychain::pickCollection(const QStringList &paths)
{
    QString chosen;
    for (const QString &path : paths) {
        const QString name = path.section(QLatin1Char('/'), -1);
        if (name == QLatin1String("session"))
            continue;
        if (name == QLatin1String("login") || name == m_walletName) {
            chosen = path;
            break;
        }
        if (chosen.isEmpty())
            chosen = path;
    }
    if (chosen.isEmpty()) {
        m_looking = false;
        m_collection.clear();
        setState(QStringLiteral("empty"));
        if (m_lookAgain) {
            m_lookAgain = false;
            look();
        }
        return;
    }
    readCollection(chosen);
}

void Keychain::readCollection(const QString &path)
{
    QDBusMessage all = method(path, propertiesInterface, QStringLiteral("GetAll"));
    all << collectionInterface;
    ask(m_bus, this, all, [this, path](const QDBusMessage &reply) {
        auto done = [this] {
            m_looking = false;
            if (m_lookAgain) {
                m_lookAgain = false;
                look();
            }
        };
        if (failed(reply) || reply.arguments().isEmpty()) {
            // The default keychain is named but gone: as good as none.
            const bool gone = QDBusError(reply).type() == QDBusError::UnknownObject
                || QDBusError(reply).name().endsWith(QLatin1String("NoSuchObject"));
            m_collection.clear();
            setState(gone ? QStringLiteral("empty") : QStringLiteral("missing"), gone ? QString() : explain(reply));
            done();
            return;
        }
        const QVariantMap properties = qdbus_cast<QVariantMap>(reply.arguments().at(0));
        m_collection = path;
        if (!properties.value(QStringLiteral("Locked")).toBool()) {
            readItems(pathsOf(properties.value(QStringLiteral("Items"))));
            return;
        }
        // KDE Wallet calls a wallet locked until it is asked for, even one
        // that is already open; asking then takes no password.
        if (m_running == QLatin1String("kde")) {
            QDBusMessage open = QDBusMessage::createMethodCall(m_walletService, m_walletPath, walletInterface,
                                                               QStringLiteral("isOpen"));
            open << m_walletName;
            ask(m_bus, this, open, [this, done](const QDBusMessage &answer) {
                const bool isOpen = !failed(answer) && !answer.arguments().isEmpty()
                    && answer.arguments().at(0).toBool();
                // One try for each time the wallet is found open, so that a
                // wallet that stays "locked" all the same is not asked forever.
                if (!isOpen || m_triedQuietUnlock) {
                    if (!isOpen)
                        m_triedQuietUnlock = false;
                    setState(QStringLiteral("locked"));
                    done();
                    return;
                }
                m_triedQuietUnlock = true;
                unlockByStore([this, done](bool, const QString &) {
                    done();
                    look();
                });
            });
            return;
        }
        setState(QStringLiteral("locked"));
        done();
    });
}

void Keychain::readItems(const QStringList &paths)
{
    struct Pending {
        int remaining = 0;
        QVariantList items;
    };
    auto pending = std::make_shared<Pending>();
    pending->remaining = int(paths.size());
    auto done = [this, pending] {
        std::sort(pending->items.begin(), pending->items.end(), [](const QVariant &a, const QVariant &b) {
            const int order = QString::localeAwareCompare(a.toMap().value(QStringLiteral("name")).toString().toLower(),
                                                          b.toMap().value(QStringLiteral("name")).toString().toLower());
            return order != 0 ? order < 0
                              : a.toMap().value(QStringLiteral("path")).toString()
                                    < b.toMap().value(QStringLiteral("path")).toString();
        });
        m_looking = false;
        m_triedQuietUnlock = false;
        if (m_state != QLatin1String("open") || !m_problem.isEmpty() || pending->items != m_items) {
            m_state = QStringLiteral("open");
            m_problem.clear();
            m_items = pending->items;
            emit changed();
        }
        if (m_lookAgain) {
            m_lookAgain = false;
            look();
        }
    };
    if (paths.isEmpty()) {
        done();
        return;
    }
    for (const QString &path : paths) {
        QDBusMessage all = method(path, propertiesInterface, QStringLiteral("GetAll"));
        all << itemInterface;
        ask(m_bus, this, all, [pending, path, done](const QDBusMessage &reply) {
            if (!failed(reply) && !reply.arguments().isEmpty()) {
                const QVariantMap properties = qdbus_cast<QVariantMap>(reply.arguments().at(0));
                const SecretAttributes attributes
                    = qdbus_cast<SecretAttributes>(properties.value(QStringLiteral("Attributes")));
                QStringList details;
                for (auto it = attributes.constBegin(); it != attributes.constEnd(); ++it) {
                    if (it.key() != QLatin1String("xdg:schema") && !it.value().isEmpty())
                        details.append(it.key() + QStringLiteral(": ") + it.value());
                }
                const QString label = properties.value(QStringLiteral("Label")).toString();
                pending->items.append(QVariantMap{
                    {QStringLiteral("path"), path},
                    {QStringLiteral("name"), label.isEmpty() ? QStringLiteral("(No name)") : label},
                    {QStringLiteral("details"), details.join(QStringLiteral(", "))},
                    {QStringLiteral("created"), dateText(properties.value(QStringLiteral("Created")))},
                    {QStringLiteral("changed"), dateText(properties.value(QStringLiteral("Modified")))},
                });
            }
            if (--pending->remaining == 0)
                done();
        });
    }
}

// Secrets are sent inside a session. The store is first asked for one that
// encrypts them; a store that cannot gets a plain one, which is what every
// program falls back to.
void Keychain::withSession(std::function<void(bool ok)> then)
{
    if (!m_session.isEmpty()) {
        then(true);
        return;
    }
    openSession(true, 3, std::move(then));
}

void Keychain::openSession(bool encrypted, int triesLeft, std::function<void(bool ok)> then)
{
    QDBusMessage open = method(rootPath, serviceInterface, QStringLiteral("OpenSession"));
    if (!encrypted) {
        open << QStringLiteral("plain") << QVariant::fromValue(QDBusVariant(QString()));
        ask(m_bus, this, open, [this, then](const QDBusMessage &reply) {
            if (failed(reply) || reply.arguments().size() < 2) {
                then(false);
                return;
            }
            m_session = pathOf(reply.arguments().at(1));
            SecretCrypto::wipe(m_sessionKey);
            then(!m_session.isEmpty());
        });
        return;
    }
    SecretCrypto::KeyPair pair = SecretCrypto::newKeyPair();
    if (pair.shared.isEmpty()) {
        openSession(false, 0, std::move(then));
        return;
    }
    open << encryptedSession << QVariant::fromValue(QDBusVariant(pair.shared));
    ask(m_bus, this, open, [this, then, pair, triesLeft](const QDBusMessage &reply) mutable {
        QByteArray key;
        QString session;
        if (!failed(reply) && reply.arguments().size() >= 2) {
            session = pathOf(reply.arguments().at(1));
            key = SecretCrypto::sessionKey(pair.secret,
                                           reply.arguments().at(0).value<QDBusVariant>().variant().toByteArray());
        }
        SecretCrypto::wipe(pair.secret);
        if (!session.isEmpty() && !key.isEmpty()) {
            m_session = session;
            m_sessionKey = key;
            then(true);
            return;
        }
        if (!session.isEmpty()) {
            m_bus.send(method(session, QStringLiteral("org.freedesktop.Secret.Session"), QStringLiteral("Close")));
            if (triesLeft > 1) {
                openSession(true, triesLeft - 1, std::move(then));
                return;
            }
        }
        openSession(false, 0, std::move(then));
    });
}

SecretValue Keychain::wrap(const QByteArray &secret) const
{
    SecretValue value;
    value.session = QDBusObjectPath(m_session);
    value.contentType = textContent;
    if (m_sessionKey.isEmpty())
        value.value = secret;
    else
        value.value = SecretCrypto::encrypt(m_sessionKey, secret, &value.parameters);
    return value;
}

QByteArray Keychain::unwrap(const SecretValue &value, bool *ok) const
{
    if (m_sessionKey.isEmpty()) {
        *ok = true;
        return value.value;
    }
    return SecretCrypto::decrypt(m_sessionKey, value.parameters, value.value, ok);
}

// While the store's dialog is up the desktop is not the one that is busy.
void Keychain::runPrompt(const QString &prompt, Done then)
{
    if (prompt.isEmpty() || prompt == QLatin1String("/")) {
        then(true, {});
        return;
    }
    if (!m_promptPath.isEmpty()) {
        then(false, QStringLiteral("The password store is already asking a question."));
        return;
    }
    m_promptPath = prompt;
    m_promptDone = std::move(then);
    m_bus.connect(service, prompt, promptInterface, QStringLiteral("Completed"), this,
                  SLOT(promptCompleted(bool, QDBusVariant)));
    m_promptWasBusy = busy();
    if (m_promptWasBusy)
        setBusy(false);
    QDBusMessage show = method(prompt, promptInterface, QStringLiteral("Prompt"));
    show << QString();
    ask(m_bus, this, show, [this, prompt](const QDBusMessage &reply) {
        if (!failed(reply) || m_promptPath != prompt)
            return;
        m_bus.disconnect(service, prompt, promptInterface, QStringLiteral("Completed"), this,
                         SLOT(promptCompleted(bool, QDBusVariant)));
        m_promptPath.clear();
        Done done = std::move(m_promptDone);
        m_promptDone = nullptr;
        if (m_promptWasBusy)
            setBusy(true);
        if (done)
            done(false, explain(reply));
    });
}

void Keychain::promptCompleted(bool dismissed, const QDBusVariant &)
{
    if (m_promptPath.isEmpty())
        return;
    m_bus.disconnect(service, m_promptPath, promptInterface, QStringLiteral("Completed"), this,
                     SLOT(promptCompleted(bool, QDBusVariant)));
    m_promptPath.clear();
    Done done = std::move(m_promptDone);
    m_promptDone = nullptr;
    if (m_promptWasBusy)
        setBusy(true);
    // A dismissed dialog is the user's choice, not an error to report.
    if (done)
        done(!dismissed, {});
}

void Keychain::unlockByStore(Done then)
{
    if (m_collection.isEmpty()) {
        then(false, QStringLiteral("There is no keychain to unlock."));
        return;
    }
    QDBusMessage unlock = method(rootPath, serviceInterface, QStringLiteral("Unlock"));
    unlock << QVariant::fromValue(objectList(m_collection));
    ask(m_bus, this, unlock, [this, then](const QDBusMessage &reply) {
        if (failed(reply) || reply.arguments().size() < 2) {
            then(false, explain(reply));
            return;
        }
        runPrompt(pathOf(reply.arguments().at(1)), then);
    }, 120000);
}

void Keychain::unlockWithStore()
{
    if (busy())
        return;
    setBusy(true);
    unlockByStore([this](bool ok, const QString &message) { finish(ok, message); });
}

QString Keychain::walletSaltFile() const
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation) + QStringLiteral("/kwalletd/")
        + m_walletName + QStringLiteral(".salt");
}

// KDE Wallet opens a wallet for its login module with a hash of the
// password instead of the password, and makes the wallet if there is none.
// The desktop does what that module does, with the password typed into its
// own dialog. A wallet from before that scheme has no salt to hash with:
// for that one KDE Wallet has to ask itself.
void Keychain::openWallet(const QString &password, bool mayCreate)
{
    const QString saltFile = walletSaltFile();
    const QString walletFile = saltFile.left(saltFile.size() - 5) + QStringLiteral(".kwl");
    QByteArray salt;
    bool madeSalt = false;
    QFile file(saltFile);
    if (file.open(QIODevice::ReadOnly)) {
        salt = file.readAll();
        file.close();
    }
    if (salt.size() != SecretCrypto::walletSaltSize) {
        if (QFile::exists(walletFile) || !mayCreate) {
            unlockByStore([this](bool ok, const QString &message) { finish(ok, message); });
            return;
        }
        salt = SecretCrypto::randomBytes(SecretCrypto::walletSaltSize);
        QDir().mkpath(QFileInfo(saltFile).absolutePath());
        if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate)
            || !file.setPermissions(QFileDevice::ReadOwner | QFileDevice::WriteOwner)
            || file.write(salt) != salt.size()) {
            file.remove();
            finish(false, QStringLiteral("The wallet could not be prepared in ") + QFileInfo(saltFile).absolutePath()
                              + QStringLiteral("."));
            return;
        }
        file.close();
        madeSalt = true;
    }

    QByteArray secret = password.toUtf8();
    QByteArray hash = SecretCrypto::walletHash(secret, salt);
    SecretCrypto::wipe(secret);
    if (hash.isEmpty()) {
        finish(false, QStringLiteral("The password could not be prepared for KDE Wallet."));
        return;
    }
    // Takes no answer; the question after it is dealt with once it is done.
    QDBusMessage open = QDBusMessage::createMethodCall(m_walletService, m_walletPath, walletInterface,
                                                       QStringLiteral("pamOpen"));
    open << m_walletName << hash << 0;
    m_bus.send(open);
    SecretCrypto::wipe(hash);

    QDBusMessage isOpen = QDBusMessage::createMethodCall(m_walletService, m_walletPath, walletInterface,
                                                         QStringLiteral("isOpen"));
    isOpen << m_walletName;
    ask(m_bus, this, isOpen, [this, madeSalt, saltFile](const QDBusMessage &reply) {
        if (failed(reply) || reply.arguments().isEmpty()) {
            if (madeSalt)
                QFile::remove(saltFile);
            finish(false, explain(reply));
            return;
        }
        if (!reply.arguments().at(0).toBool()) {
            if (madeSalt)
                QFile::remove(saltFile);
            finish(false, wrongPassword, true);
            return;
        }
        m_triedQuietUnlock = false;
        // The wallet may be new: the look that follows finds it.
        if (m_collection.isEmpty()) {
            finish(true);
            return;
        }
        unlockByStore([this](bool ok, const QString &message) { finish(ok, message); });
    });
}

void Keychain::create(const QString &password)
{
    if (busy() || password.isEmpty())
        return;
    setBusy(true);
    if (m_running == QLatin1String("kde")) {
        openWallet(password, true);
        return;
    }
    if (m_running != QLatin1String("gnome")) {
        // Any other store asks for the new password itself.
        QDBusMessage create = method(rootPath, serviceInterface, QStringLiteral("CreateCollection"));
        create << QVariantMap{{QStringLiteral("org.freedesktop.Secret.Collection.Label"), QStringLiteral("Keychain")}}
               << QStringLiteral("default");
        ask(m_bus, this, create, [this](const QDBusMessage &reply) {
            if (failed(reply) || reply.arguments().size() < 2) {
                finish(false, explain(reply));
                return;
            }
            runPrompt(pathOf(reply.arguments().at(1)),
                      [this](bool ok, const QString &message) { finish(ok, message); });
        }, 120000);
        return;
    }
    withSession([this, password](bool ok) {
        if (!ok) {
            finish(false, QStringLiteral("The password store did not open a session."));
            return;
        }
        // GNOME Keyring's login module opens the keychain named "login"
        // with the login password; this is that keychain.
        QByteArray secret = password.toUtf8();
        QDBusMessage create = method(rootPath, gnomeInterface, QStringLiteral("CreateWithMasterPassword"));
        create << QVariantMap{{QStringLiteral("org.freedesktop.Secret.Collection.Label"), QStringLiteral("login")}}
               << QVariant::fromValue(wrap(secret));
        SecretCrypto::wipe(secret);
        ask(m_bus, this, create, [this](const QDBusMessage &reply) {
            if (failed(reply) || reply.arguments().isEmpty()) {
                finish(false, explain(reply));
                return;
            }
            QDBusMessage alias = method(rootPath, serviceInterface, QStringLiteral("SetAlias"));
            alias << QStringLiteral("default") << reply.arguments().at(0);
            ask(m_bus, this, alias, [this](const QDBusMessage &) { finish(true); });
        });
    });
}

void Keychain::unlock(const QString &password)
{
    if (busy() || m_collection.isEmpty())
        return;
    if (m_running != QLatin1String("gnome") && m_running != QLatin1String("kde")) {
        unlockWithStore();
        return;
    }
    setBusy(true);
    if (m_running == QLatin1String("kde")) {
        openWallet(password, false);
        return;
    }
    withSession([this, password](bool ok) {
        if (!ok) {
            finish(false, QStringLiteral("The password store did not open a session."));
            return;
        }
        QByteArray secret = password.toUtf8();
        QDBusMessage unlock = method(rootPath, gnomeInterface, QStringLiteral("UnlockWithMasterPassword"));
        unlock << QVariant::fromValue(QDBusObjectPath(m_collection)) << QVariant::fromValue(wrap(secret));
        SecretCrypto::wipe(secret);
        ask(m_bus, this, unlock, [this](const QDBusMessage &reply) {
            if (!failed(reply)) {
                finish(true);
                return;
            }
            const QDBusError error(reply);
            // A version of GNOME Keyring without this call asks itself.
            if (error.type() == QDBusError::UnknownMethod || error.type() == QDBusError::UnknownInterface) {
                unlockByStore([this](bool ok, const QString &message) { finish(ok, message); });
                return;
            }
            const bool refused = error.type() != QDBusError::ServiceUnknown && error.type() != QDBusError::NoReply
                && error.type() != QDBusError::Timeout && error.type() != QDBusError::UnknownMethod;
            finish(false, refused ? wrongPassword : explain(reply), refused);
        });
    });
}

void Keychain::lock()
{
    if (busy() || m_collection.isEmpty())
        return;
    setBusy(true);
    QDBusMessage lock = method(rootPath, serviceInterface, QStringLiteral("Lock"));
    lock << QVariant::fromValue(objectList(m_collection));
    ask(m_bus, this, lock, [this](const QDBusMessage &reply) {
        if (failed(reply)) {
            finish(false, explain(reply));
            return;
        }
        runPrompt(reply.arguments().size() < 2 ? QString() : pathOf(reply.arguments().at(1)),
                  [this](bool ok, const QString &message) {
            // KDE Wallet only lets go of the wallet on the caller's behalf;
            // locking it means closing it for everybody.
            if (ok && m_running == QLatin1String("kde")) {
                QDBusMessage close = QDBusMessage::createMethodCall(m_walletService, m_walletPath, walletInterface,
                                                                    QStringLiteral("close"));
                close << m_walletName << true;
                ask(m_bus, this, close, [this](const QDBusMessage &) {
                    m_triedQuietUnlock = false;
                    finish(true);
                });
                return;
            }
            finish(ok, message);
        });
    });
}

void Keychain::changePassword(const QString &current, const QString &replacement)
{
    if (busy() || m_collection.isEmpty())
        return;
    if (m_running == QLatin1String("kde")) {
        // KDE Wallet has no way to be handed the two passwords: it asks.
        QDBusMessage change = QDBusMessage::createMethodCall(m_walletService, m_walletPath, walletInterface,
                                                             QStringLiteral("changePassword"));
        change << m_walletName << qlonglong(0) << QStringLiteral("win31de");
        m_bus.send(change);
        return;
    }
    if (m_running != QLatin1String("gnome") || replacement.isEmpty()) {
        emit actionFinished(false, storeName() + QStringLiteral(" cannot change the password from here."), false);
        return;
    }
    setBusy(true);
    withSession([this, current, replacement](bool ok) {
        if (!ok) {
            finish(false, QStringLiteral("The password store did not open a session."));
            return;
        }
        QByteArray before = current.toUtf8();
        QByteArray after = replacement.toUtf8();
        QDBusMessage change = method(rootPath, gnomeInterface, QStringLiteral("ChangeWithMasterPassword"));
        change << QVariant::fromValue(QDBusObjectPath(m_collection)) << QVariant::fromValue(wrap(before))
               << QVariant::fromValue(wrap(after));
        SecretCrypto::wipe(before);
        SecretCrypto::wipe(after);
        ask(m_bus, this, change, [this](const QDBusMessage &reply) {
            if (!failed(reply)) {
                finish(true);
                return;
            }
            const QDBusError error(reply);
            const bool refused = error.type() != QDBusError::ServiceUnknown && error.type() != QDBusError::NoReply
                && error.type() != QDBusError::Timeout && error.type() != QDBusError::UnknownMethod;
            finish(false, refused ? wrongPassword : explain(reply), refused);
        });
    });
}

void Keychain::reveal(const QString &path)
{
    if (busy())
        return;
    setBusy(true);
    withSession([this, path](bool ok) {
        if (!ok) {
            finish(false, QStringLiteral("The password store did not open a session."));
            return;
        }
        QDBusMessage get = method(path, itemInterface, QStringLiteral("GetSecret"));
        get << QVariant::fromValue(QDBusObjectPath(m_session));
        ask(m_bus, this, get, [this, path](const QDBusMessage &reply) {
            if (failed(reply) || reply.arguments().isEmpty()) {
                finish(false, explain(reply));
                return;
            }
            bool good = false;
            QByteArray secret = unwrap(qdbus_cast<SecretValue>(reply.arguments().at(0)), &good);
            if (!good) {
                finish(false, QStringLiteral("The password store's answer could not be read."));
                return;
            }
            const QString text = QString::fromUtf8(secret);
            SecretCrypto::wipe(secret);
            setBusy(false);
            emit secretRead(path, text);
        });
    });
}

void Keychain::add(const QString &name, const QString &user, const QString &usedFor, const QString &password)
{
    if (busy() || m_collection.isEmpty() || name.isEmpty())
        return;
    setBusy(true);
    withSession([this, name, user, usedFor, password](bool ok) {
        if (!ok) {
            finish(false, QStringLiteral("The password store did not open a session."));
            return;
        }
        SecretAttributes attributes{{QStringLiteral("xdg:schema"), QStringLiteral("org.freedesktop.Secret.Generic")}};
        if (!user.isEmpty())
            attributes.insert(QStringLiteral("account"), user);
        if (!usedFor.isEmpty())
            attributes.insert(QStringLiteral("service"), usedFor);
        QByteArray secret = password.toUtf8();
        QDBusMessage create = method(m_collection, collectionInterface, QStringLiteral("CreateItem"));
        create << QVariantMap{{QStringLiteral("org.freedesktop.Secret.Item.Label"), name},
                              {QStringLiteral("org.freedesktop.Secret.Item.Attributes"),
                               QVariant::fromValue(attributes)}}
               << QVariant::fromValue(wrap(secret)) << false;
        SecretCrypto::wipe(secret);
        ask(m_bus, this, create, [this](const QDBusMessage &reply) {
            if (failed(reply) || reply.arguments().size() < 2) {
                finish(false, explain(reply));
                return;
            }
            runPrompt(pathOf(reply.arguments().at(1)),
                      [this](bool done, const QString &message) { finish(done, message); });
        });
    });
}

void Keychain::change(const QString &path, const QString &name, const QString &password)
{
    if (busy() || name.isEmpty())
        return;
    setBusy(true);
    QDBusMessage label = method(path, propertiesInterface, QStringLiteral("Set"));
    label << itemInterface << QStringLiteral("Label") << QVariant::fromValue(QDBusVariant(name));
    ask(m_bus, this, label, [this, path, password](const QDBusMessage &reply) {
        if (failed(reply)) {
            finish(false, explain(reply));
            return;
        }
        if (password.isEmpty()) {
            finish(true);
            return;
        }
        withSession([this, path, password](bool ok) {
            if (!ok) {
                finish(false, QStringLiteral("The password store did not open a session."));
                return;
            }
            QByteArray secret = password.toUtf8();
            QDBusMessage set = method(path, itemInterface, QStringLiteral("SetSecret"));
            set << QVariant::fromValue(wrap(secret));
            SecretCrypto::wipe(secret);
            ask(m_bus, this, set, [this](const QDBusMessage &answer) {
                finish(!failed(answer), failed(answer) ? explain(answer) : QString());
            });
        });
    });
}

void Keychain::remove(const QString &path)
{
    if (busy())
        return;
    setBusy(true);
    ask(m_bus, this, method(path, itemInterface, QStringLiteral("Delete")), [this](const QDBusMessage &reply) {
        if (failed(reply)) {
            finish(false, explain(reply));
            return;
        }
        runPrompt(reply.arguments().isEmpty() ? QString() : pathOf(reply.arguments().at(0)),
                  [this](bool ok, const QString &message) { finish(ok, message); });
    });
}
