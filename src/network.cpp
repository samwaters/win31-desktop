#include "network.h"

#include <QProcess>
#include <QProcessEnvironment>
#include <QSet>
#include <QUuid>
#include <algorithm>

namespace {

QString typeName(const QString &type)
{
    if (type == QLatin1String("802-3-ethernet") || type == QLatin1String("ethernet"))
        return QStringLiteral("Wired");
    if (type == QLatin1String("802-11-wireless") || type == QLatin1String("wifi"))
        return QStringLiteral("Wireless");
    if (type == QLatin1String("vpn"))
        return QStringLiteral("VPN");
    if (type == QLatin1String("wireguard"))
        return QStringLiteral("WireGuard");
    if (type == QLatin1String("gsm") || type == QLatin1String("cdma"))
        return QStringLiteral("Mobile");
    if (type == QLatin1String("bluetooth") || type == QLatin1String("bt"))
        return QStringLiteral("Bluetooth");
    if (type == QLatin1String("pppoe"))
        return QStringLiteral("DSL");
    return type;
}

// Connections the system makes for itself, which nobody picks from a list.
bool isPlumbing(const QString &type)
{
    static const QSet<QString> types{
        QStringLiteral("loopback"), QStringLiteral("bridge"), QStringLiteral("tun"),
        QStringLiteral("veth"),     QStringLiteral("dummy"),  QStringLiteral("wifi-p2p"),
    };
    return types.contains(type);
}

QString errorText(const QString &error)
{
    QString text = error.trimmed();
    const int lineEnd = text.indexOf(QLatin1Char('\n'));
    if (lineEnd >= 0)
        text.truncate(lineEnd);
    if (text.startsWith(QLatin1String("Error: ")))
        text.remove(0, 7);
    return text;
}

} // namespace

Network::Network(QObject *parent)
    : QObject(parent)
    , m_program(qEnvironmentVariable("WIN31DE_NMCLI", QStringLiteral("nmcli")))
{
}

QStringList Network::splitTerse(const QString &line)
{
    QStringList fields;
    QString field;
    for (int i = 0; i < line.size(); ++i) {
        const QChar c = line.at(i);
        if (c == QLatin1Char('\\') && i + 1 < line.size()) {
            field.append(line.at(++i));
        } else if (c == QLatin1Char(':')) {
            fields.append(field);
            field.clear();
        } else {
            field.append(c);
        }
    }
    fields.append(field);
    return fields;
}

QString Network::securityKind(const QString &security)
{
    const QStringList words = security.split(QLatin1Char(' '), Qt::SkipEmptyParts);
    if (words.isEmpty() || security == QLatin1String("--"))
        return QStringLiteral("open");
    if (words.contains(QLatin1String("802.1X")))
        return QStringLiteral("enterprise");
    if (words.contains(QLatin1String("WPA1")) || words.contains(QLatin1String("WPA2")))
        return QStringLiteral("psk");
    if (words.contains(QLatin1String("WPA3")))
        return QStringLiteral("sae");
    if (words.contains(QLatin1String("WEP")))
        return QStringLiteral("wep");
    if (words.contains(QLatin1String("OWE")))
        return QStringLiteral("owe");
    return QStringLiteral("psk");
}

// Runs nmcli and hands its result to `done`; a code of -1 means it could not
// be started at all. Messages are asked for in English, because some of them
// are looked at.
void Network::run(const QStringList &arguments, Done done, const QByteArray &input)
{
    auto *process = new QProcess(this);
    QProcessEnvironment environment = QProcessEnvironment::systemEnvironment();
    environment.insert(QStringLiteral("LC_ALL"), QStringLiteral("C"));
    process->setProcessEnvironment(environment);

    auto finished = std::make_shared<bool>(false);
    auto finish = [process, done, finished](int code) {
        if (*finished)
            return;
        *finished = true;
        const QString output = QString::fromUtf8(process->readAllStandardOutput());
        const QString error = QString::fromUtf8(process->readAllStandardError());
        process->deleteLater();
        done(code, output, error);
    };
    connect(process, &QProcess::finished, this, [finish](int code, QProcess::ExitStatus status) {
        finish(status == QProcess::NormalExit ? code : 1);
    });
    connect(process, &QProcess::errorOccurred, this, [finish](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart)
            finish(-1);
    });
    connect(process, &QProcess::started, this, [process, input] {
        if (!input.isEmpty())
            process->write(input);
        process->closeWriteChannel();
    });
    process->start(m_program, arguments);
}

void Network::refresh(bool rescan)
{
    if (m_parts > 0) {
        // One at a time; remember that another look was asked for.
        m_refreshAgain = true;
        m_rescanAgain = m_rescanAgain || rescan;
        return;
    }
    m_next = Snapshot();
    m_details.clear();
    m_seenNetworks.clear();
    m_wifiHardware = false;
    m_wifiDevice.clear();
    m_parts = 4;

    run({QStringLiteral("-t"), QStringLiteral("-f"), QStringLiteral("STATE,CONNECTIVITY,WIFI-HW,WIFI"),
         QStringLiteral("general"), QStringLiteral("status")},
        [this, rescan](int code, const QString &output, const QString &error) {
            if (code == 0) {
                const QStringList fields = splitTerse(output.section(QLatin1Char('\n'), 0, 0));
                m_next.available = true;
                m_next.state = fields.value(0);
                m_next.connectivity = fields.value(1);
                m_wifiHardware = fields.value(2) != QLatin1String("missing");
                m_next.wifiEnabled = fields.value(3) == QLatin1String("enabled");
            } else if (code == -1) {
                m_next.problem = QStringLiteral("NetworkManager's nmcli program is not installed.");
            } else if (error.contains(QLatin1String("not running"))) {
                m_next.problem = QStringLiteral("NetworkManager is not running.");
            } else {
                m_next.problem = errorText(error);
            }
            if (m_next.available && m_wifiHardware) {
                ++m_parts;
                readWifi(rescan);
            }
            partDone();
        });

    run({QStringLiteral("-t"), QStringLiteral("-f"), QStringLiteral("DEVICE,TYPE,STATE,CONNECTION"),
         QStringLiteral("device"), QStringLiteral("status")},
        [this](int code, const QString &output, const QString &) {
            const QStringList lines = code == 0 ? output.split(QLatin1Char('\n'), Qt::SkipEmptyParts) : QStringList();
            for (const QString &line : lines) {
                const QStringList fields = splitTerse(line);
                const QString type = fields.value(1);
                const QString state = fields.value(2);
                if (type == QLatin1String("wifi") && m_wifiDevice.isEmpty() && state != QLatin1String("unmanaged"))
                    m_wifiDevice = fields.value(0);
                if (isPlumbing(type) || state == QLatin1String("unmanaged"))
                    continue;
                m_next.devices.append(QVariantMap{
                    {QStringLiteral("device"), fields.value(0)},
                    {QStringLiteral("type"), type},
                    {QStringLiteral("typeName"), typeName(type)},
                    {QStringLiteral("state"), state},
                    // Also "connected (externally)": set up by something other
                    // than NetworkManager, but connected all the same.
                    {QStringLiteral("connected"), state.startsWith(QLatin1String("connected"))},
                    {QStringLiteral("connection"), fields.value(3)},
                });
            }
            partDone();
        });

    run({QStringLiteral("-t"), QStringLiteral("-f"),
         QStringLiteral("GENERAL.DEVICE,IP4.ADDRESS,IP4.GATEWAY,IP4.DNS"), QStringLiteral("device"),
         QStringLiteral("show")},
        [this](int code, const QString &output, const QString &) {
            QString device;
            const QStringList lines = code == 0 ? output.split(QLatin1Char('\n')) : QStringList();
            for (const QString &line : lines) {
                const QStringList fields = splitTerse(line);
                const QString name = fields.value(0);
                const QString value = fields.value(1);
                if (name == QLatin1String("GENERAL.DEVICE")) {
                    device = value;
                } else if (device.isEmpty() || value.isEmpty()) {
                    continue;
                } else if (name.startsWith(QLatin1String("IP4.ADDRESS"))) {
                    if (!m_details[device].contains(QStringLiteral("address")))
                        m_details[device].insert(QStringLiteral("address"), value.section(QLatin1Char('/'), 0, 0));
                } else if (name == QLatin1String("IP4.GATEWAY")) {
                    m_details[device].insert(QStringLiteral("gateway"), value);
                } else if (name.startsWith(QLatin1String("IP4.DNS"))) {
                    if (!m_details[device].contains(QStringLiteral("dns")))
                        m_details[device].insert(QStringLiteral("dns"), value);
                }
            }
            partDone();
        });

    run({QStringLiteral("-t"), QStringLiteral("-f"), QStringLiteral("NAME,UUID,TYPE,DEVICE,STATE"),
         QStringLiteral("connection"), QStringLiteral("show")},
        [this](int code, const QString &output, const QString &) {
            QStringList wireless;
            const QStringList lines = code == 0 ? output.split(QLatin1Char('\n'), Qt::SkipEmptyParts) : QStringList();
            for (const QString &line : lines) {
                const QStringList fields = splitTerse(line);
                const QString type = fields.value(2);
                if (isPlumbing(type))
                    continue;
                if (type == QLatin1String("802-11-wireless"))
                    wireless.append(fields.value(1));
                m_next.connections.append(QVariantMap{
                    {QStringLiteral("name"), fields.value(0)},
                    {QStringLiteral("uuid"), fields.value(1)},
                    {QStringLiteral("type"), type},
                    {QStringLiteral("typeName"), typeName(type)},
                    {QStringLiteral("device"), fields.value(3)},
                    // Coming up, up, or going down, as opposed to idle.
                    {QStringLiteral("active"), !fields.value(4).isEmpty()},
                    {QStringLiteral("status"), fields.value(4) == QLatin1String("activated")    ? QStringLiteral("Connected")
                                               : fields.value(4) == QLatin1String("activating") ? QStringLiteral("Connecting")
                                               : QString()},
                });
            }
            // Which network each saved wireless connection joins is asked
            // only when the set of them has changed.
            QStringList known = m_profiles.keys();
            QStringList found = wireless;
            known.sort();
            found.sort();
            if (code == 0 && (m_profilesStale || known != found)) {
                if (wireless.isEmpty()) {
                    m_profiles.clear();
                    m_profilesStale = false;
                } else {
                    ++m_parts;
                    readProfiles(wireless);
                }
            }
            partDone();
        });
}

void Network::readWifi(bool rescan)
{
    run({QStringLiteral("-t"), QStringLiteral("-f"), QStringLiteral("IN-USE,SSID,SIGNAL,SECURITY"),
         QStringLiteral("device"), QStringLiteral("wifi"), QStringLiteral("list"), QStringLiteral("--rescan"),
         rescan ? QStringLiteral("yes") : QStringLiteral("auto")},
        [this](int code, const QString &output, const QString &) {
            // One row per network name: the access point in use, or else the
            // strongest.
            QHash<QString, QVariantMap> byName;
            const QStringList lines = code == 0 ? output.split(QLatin1Char('\n'), Qt::SkipEmptyParts) : QStringList();
            for (const QString &line : lines) {
                const QStringList fields = splitTerse(line);
                const QString ssid = fields.value(1);
                if (ssid.isEmpty() || ssid == QLatin1String("--"))
                    continue;
                const bool inUse = fields.value(0).trimmed() == QLatin1String("*");
                const int signal = fields.value(2).toInt();
                const auto existing = byName.constFind(ssid);
                if (existing != byName.constEnd()) {
                    const bool existingInUse = existing->value(QStringLiteral("inUse")).toBool();
                    if (existingInUse || (!inUse && existing->value(QStringLiteral("signal")).toInt() >= signal))
                        continue;
                }
                const QString security = fields.value(3) == QLatin1String("--") ? QString() : fields.value(3);
                byName.insert(ssid, QVariantMap{
                    {QStringLiteral("ssid"), ssid},
                    {QStringLiteral("signal"), signal},
                    {QStringLiteral("security"), security},
                    {QStringLiteral("kind"), securityKind(security)},
                    {QStringLiteral("inUse"), inUse},
                });
            }
            QList<QVariantMap> networks = byName.values();
            // In use first, then by strength in steps of a quarter so that
            // rows do not swap places with every small change, then by name.
            std::sort(networks.begin(), networks.end(), [](const QVariantMap &a, const QVariantMap &b) {
                const bool aUse = a.value(QStringLiteral("inUse")).toBool();
                const bool bUse = b.value(QStringLiteral("inUse")).toBool();
                if (aUse != bUse)
                    return aUse;
                const int aBand = a.value(QStringLiteral("signal")).toInt() / 25;
                const int bBand = b.value(QStringLiteral("signal")).toInt() / 25;
                if (aBand != bBand)
                    return aBand > bBand;
                return a.value(QStringLiteral("ssid")).toString().compare(b.value(QStringLiteral("ssid")).toString(),
                                                                         Qt::CaseInsensitive) < 0;
            });
            for (const QVariantMap &network : std::as_const(networks))
                m_seenNetworks.append(network);
            partDone();
        });
}

void Network::readProfiles(const QStringList &uuids)
{
    QStringList arguments{QStringLiteral("-t"), QStringLiteral("-f"),
                          QStringLiteral("connection.uuid,802-11-wireless.ssid,802-11-wireless-security.key-mgmt"),
                          QStringLiteral("connection"), QStringLiteral("show")};
    for (const QString &uuid : uuids)
        arguments << QStringLiteral("uuid") << uuid;
    run(arguments, [this](int code, const QString &output, const QString &) {
        if (code == 0) {
            m_profiles.clear();
            m_profilesStale = false;
            QString uuid;
            const QStringList lines = output.split(QLatin1Char('\n'), Qt::SkipEmptyParts);
            for (const QString &line : lines) {
                const QStringList fields = splitTerse(line);
                if (fields.value(0) == QLatin1String("connection.uuid")) {
                    uuid = fields.value(1);
                    m_profiles.insert(uuid, Profile());
                } else if (uuid.isEmpty()) {
                    continue;
                } else if (fields.value(0) == QLatin1String("802-11-wireless.ssid")) {
                    m_profiles[uuid].ssid = fields.value(1);
                } else if (fields.value(0) == QLatin1String("802-11-wireless-security.key-mgmt")) {
                    m_profiles[uuid].keyManagement = fields.value(1);
                }
            }
        }
        partDone();
    });
}

void Network::partDone()
{
    if (--m_parts > 0)
        return;
    commit();
    if (m_refreshAgain) {
        const bool rescan = m_rescanAgain;
        m_refreshAgain = false;
        m_rescanAgain = false;
        refresh(rescan);
    }
}

void Network::commit()
{
    if (!m_next.available) {
        m_next.devices.clear();
        m_next.connections.clear();
    }
    for (QVariant &entry : m_next.devices) {
        QVariantMap device = entry.toMap();
        const QVariantMap details = m_details.value(device.value(QStringLiteral("device")).toString());
        for (const QString &key : {QStringLiteral("address"), QStringLiteral("gateway"), QStringLiteral("dns")})
            device.insert(key, details.value(key).toString());
        entry = device;
    }
    m_next.wifiPresent = m_next.available && (m_wifiHardware || !m_wifiDevice.isEmpty());
    if (m_next.wifiPresent && m_next.wifiEnabled) {
        for (const QVariant &entry : std::as_const(m_seenNetworks)) {
            QVariantMap network = entry.toMap();
            QString uuid;
            for (auto it = m_profiles.constBegin(); it != m_profiles.constEnd(); ++it) {
                if (it->ssid == network.value(QStringLiteral("ssid")).toString()) {
                    uuid = it.key();
                    break;
                }
            }
            network.insert(QStringLiteral("uuid"), uuid);
            m_next.wifiNetworks.append(network);
        }
    }

    const bool same = m_now.available == m_next.available && m_now.problem == m_next.problem
        && m_now.state == m_next.state && m_now.connectivity == m_next.connectivity
        && m_now.devices == m_next.devices && m_now.connections == m_next.connections
        && m_now.wifiPresent == m_next.wifiPresent && m_now.wifiEnabled == m_next.wifiEnabled
        && m_now.wifiNetworks == m_next.wifiNetworks;
    m_now = m_next;
    if (!same)
        emit changed();
}

void Network::setBusy(bool busy)
{
    if (m_busy == busy)
        return;
    m_busy = busy;
    emit busyChanged();
}

void Network::finishAction(int code, const QString &error)
{
    setBusy(false);
    m_profilesStale = true;
    refresh();
    if (code == 0) {
        emit actionFinished(true, QString(), false);
        return;
    }
    const QString message = code == -1 ? QStringLiteral("NetworkManager's nmcli program is not installed.")
                                       : errorText(error);
    emit actionFinished(false, message, error.contains(QLatin1String("Secrets were required")));
}

// `secretName` is the setting the password belongs to; it goes to nmcli on
// standard input in the form its passwd-file option reads.
void Network::bringUp(const QString &uuid, const QString &secretName, const QString &password, bool deleteOnFailure)
{
    QStringList arguments{QStringLiteral("-w"), QStringLiteral("45"), QStringLiteral("connection"),
                          QStringLiteral("up"), QStringLiteral("uuid"), uuid};
    QByteArray input;
    if (!password.isEmpty()) {
        arguments << QStringLiteral("passwd-file") << QStringLiteral("/dev/stdin");
        input = secretName.toUtf8() + ':' + password.toUtf8() + '\n';
    }
    run(arguments,
        [this, uuid, deleteOnFailure](int code, const QString &, const QString &error) {
            if (code == 0 || !deleteOnFailure) {
                finishAction(code, error);
                return;
            }
            // A connection made just for this attempt is not left behind.
            run({QStringLiteral("connection"), QStringLiteral("delete"), QStringLiteral("uuid"), uuid},
                [this, code, error](int, const QString &, const QString &) { finishAction(code, error); });
        },
        input);
}

void Network::connectProfile(const QString &uuid, const QString &password)
{
    if (m_busy || uuid.isEmpty())
        return;
    if (password.contains(QLatin1Char('\n'))) {
        emit actionFinished(false, QStringLiteral("The password cannot contain a line break."), false);
        return;
    }
    setBusy(true);
    const bool wep = m_profiles.value(uuid).keyManagement == QLatin1String("none");
    bringUp(uuid,
            wep ? QStringLiteral("802-11-wireless-security.wep-key0") : QStringLiteral("802-11-wireless-security.psk"),
            password, false);
}

void Network::disconnectProfile(const QString &uuid)
{
    if (m_busy || uuid.isEmpty())
        return;
    // Taking the device down, where there is one, also stops NetworkManager
    // from bringing another saved connection straight up in its place.
    QString device;
    for (const QVariant &entry : std::as_const(m_now.connections)) {
        const QVariantMap connection = entry.toMap();
        const QString type = connection.value(QStringLiteral("type")).toString();
        if (connection.value(QStringLiteral("uuid")).toString() == uuid && type != QLatin1String("vpn")
            && type != QLatin1String("wireguard")) {
            device = connection.value(QStringLiteral("device")).toString();
        }
    }
    setBusy(true);
    const QStringList arguments = device.isEmpty()
        ? QStringList{QStringLiteral("-w"), QStringLiteral("20"), QStringLiteral("connection"),
                      QStringLiteral("down"), QStringLiteral("uuid"), uuid}
        : QStringList{QStringLiteral("-w"), QStringLiteral("20"), QStringLiteral("device"),
                      QStringLiteral("disconnect"), device};
    run(arguments, [this](int code, const QString &, const QString &error) { finishAction(code, error); });
}

void Network::connectNetwork(const QString &ssid, const QString &kind, const QString &password, bool hidden)
{
    if (m_busy || ssid.isEmpty())
        return;
    const bool needsPassword = kind == QLatin1String("psk") || kind == QLatin1String("sae") || kind == QLatin1String("wep");
    if (kind == QLatin1String("enterprise")) {
        emit actionFinished(false, QStringLiteral("This network asks for a user name as well as a password (802.1X), "
                                                  "which Network cannot set up."), false);
        return;
    }
    if (password.contains(QLatin1Char('\n')) || (needsPassword && password.isEmpty())) {
        emit actionFinished(false, QStringLiteral("A password is needed for this network."), true);
        return;
    }
    for (auto it = m_profiles.constBegin(); it != m_profiles.constEnd(); ++it) {
        if (it->ssid == ssid) {
            connectProfile(it.key(), needsPassword ? password : QString());
            return;
        }
    }

    setBusy(true);
    const QString uuid = QUuid::createUuid().toString(QUuid::WithoutBraces);
    QStringList arguments{QStringLiteral("connection"), QStringLiteral("add"), QStringLiteral("type"),
                          QStringLiteral("wifi"), QStringLiteral("con-name"), ssid, QStringLiteral("ssid"), ssid,
                          QStringLiteral("connection.uuid"), uuid};
    if (hidden)
        arguments << QStringLiteral("wifi.hidden") << QStringLiteral("yes");
    QString secretName = QStringLiteral("802-11-wireless-security.psk");
    if (kind == QLatin1String("psk")) {
        arguments << QStringLiteral("wifi-sec.key-mgmt") << QStringLiteral("wpa-psk");
    } else if (kind == QLatin1String("sae")) {
        arguments << QStringLiteral("wifi-sec.key-mgmt") << QStringLiteral("sae");
    } else if (kind == QLatin1String("wep")) {
        arguments << QStringLiteral("wifi-sec.key-mgmt") << QStringLiteral("none");
        secretName = QStringLiteral("802-11-wireless-security.wep-key0");
    } else if (kind == QLatin1String("owe")) {
        arguments << QStringLiteral("wifi-sec.key-mgmt") << QStringLiteral("owe");
    }
    run(arguments,
        [this, uuid, secretName, password, needsPassword](int code, const QString &, const QString &error) {
            if (code != 0) {
                finishAction(code, error);
                return;
            }
            bringUp(uuid, secretName, needsPassword ? password : QString(), true);
        });
}

void Network::setWifiEnabled(bool enabled)
{
    if (m_busy)
        return;
    setBusy(true);
    run({QStringLiteral("radio"), QStringLiteral("wifi"), enabled ? QStringLiteral("on") : QStringLiteral("off")},
        [this](int code, const QString &, const QString &error) { finishAction(code, error); });
}
