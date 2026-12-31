#pragma once

#include <QHash>
#include <QObject>
#include <QString>
#include <QStringList>
#include <QVariantList>
#include <QVariantMap>
#include <functional>

// What the Network window shows and does, through NetworkManager's own
// command-line client, nmcli. Everything runs in the background; `changed`
// is sent when a refresh found something different, and `actionFinished`
// when a connect, disconnect or radio change is over.
//
// Passwords are never put on a command line, where other users of the
// machine could read them: they are written to nmcli's standard input.
class Network : public QObject
{
    Q_OBJECT
    // False when nmcli is missing or NetworkManager is not running; `problem`
    // then says which.
    Q_PROPERTY(bool available READ available NOTIFY changed)
    Q_PROPERTY(QString problem READ problem NOTIFY changed)
    // NetworkManager's overall state ("connected", "connecting", ...) and
    // what it can reach ("full", "limited", "portal", "none", "unknown").
    Q_PROPERTY(QString state READ state NOTIFY changed)
    Q_PROPERTY(QString connectivity READ connectivity NOTIFY changed)
    // Managed devices: device, type, state, connected, connection, address,
    // gateway, dns.
    Q_PROPERTY(QVariantList devices READ devices NOTIFY changed)
    // Saved connections: name, uuid, type, typeName, device, active, status.
    Q_PROPERTY(QVariantList connections READ connections NOTIFY changed)
    Q_PROPERTY(bool wifiPresent READ wifiPresent NOTIFY changed)
    Q_PROPERTY(bool wifiEnabled READ wifiEnabled NOTIFY changed)
    // Networks in range: ssid, signal, security, kind, inUse, uuid (of a
    // saved connection for it, or empty).
    Q_PROPERTY(QVariantList wifiNetworks READ wifiNetworks NOTIFY changed)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)

public:
    explicit Network(QObject *parent = nullptr);

    bool available() const { return m_now.available; }
    QString problem() const { return m_now.problem; }
    QString state() const { return m_now.state; }
    QString connectivity() const { return m_now.connectivity; }
    QVariantList devices() const { return m_now.devices; }
    QVariantList connections() const { return m_now.connections; }
    bool wifiPresent() const { return m_now.wifiPresent; }
    bool wifiEnabled() const { return m_now.wifiEnabled; }
    QVariantList wifiNetworks() const { return m_now.wifiNetworks; }
    bool busy() const { return m_busy; }

    // Reads everything again. With `rescan` the wireless card looks for
    // networks first, which takes a few seconds.
    Q_INVOKABLE void refresh(bool rescan = false);
    // Brings a saved connection up. `password` is only needed when
    // NetworkManager has none stored, or the stored one was refused.
    Q_INVOKABLE void connectProfile(const QString &uuid, const QString &password = QString());
    Q_INVOKABLE void disconnectProfile(const QString &uuid);
    // Joins a wireless network, making a saved connection for it if there is
    // none. `kind` is one of securityKinds(); `hidden` is for a network that
    // does not announce its name.
    Q_INVOKABLE void connectNetwork(const QString &ssid, const QString &kind, const QString &password,
                                    bool hidden);
    Q_INVOKABLE void setWifiEnabled(bool enabled);

    // "open", "psk" (WPA/WPA2 password), "sae" (WPA3 password), "wep",
    // "owe" or "enterprise", from nmcli's SECURITY column.
    Q_INVOKABLE static QString securityKind(const QString &security);
    // Splits one line of nmcli's terse output at its unescaped colons.
    static QStringList splitTerse(const QString &line);

signals:
    void changed();
    void busyChanged();
    // `needsPassword` is set when the attempt failed for want of one.
    void actionFinished(bool ok, const QString &message, bool needsPassword);

private:
    struct Snapshot
    {
        bool available = false;
        QString problem;
        QString state;
        QString connectivity;
        QVariantList devices;
        QVariantList connections;
        bool wifiPresent = false;
        bool wifiEnabled = false;
        QVariantList wifiNetworks;
    };
    struct Profile
    {
        QString ssid;
        QString keyManagement;
    };
    using Done = std::function<void(int code, const QString &output, const QString &error)>;

    void run(const QStringList &arguments, Done done, const QByteArray &input = QByteArray());
    void readWifi(bool rescan);
    void readProfiles(const QStringList &uuids);
    void partDone();
    void commit();
    void setBusy(bool busy);
    void finishAction(int code, const QString &error);
    void bringUp(const QString &uuid, const QString &secretName, const QString &password, bool deleteOnFailure);

    QString m_program;
    Snapshot m_now;
    Snapshot m_next;
    QHash<QString, QVariantMap> m_details;   // device -> address, gateway, dns
    QHash<QString, Profile> m_profiles;      // uuid of a saved wireless connection -> what it joins
    QVariantList m_seenNetworks;
    bool m_wifiHardware = false;
    QString m_wifiDevice;
    int m_parts = 0;
    bool m_refreshAgain = false;
    bool m_rescanAgain = false;
    bool m_profilesStale = true;
    bool m_busy = false;
};
