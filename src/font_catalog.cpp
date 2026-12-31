#include "font_catalog.h"

#include <QCollator>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QMap>
#include <QSaveFile>
#include <QStandardPaths>
#include <QXmlStreamReader>
#include <QXmlStreamWriter>

#include <algorithm>

#include "settings.h"

namespace {

const QString listFormat = QStringLiteral("%{family[0]}|%{style[0]}|%{file}|%{scalable}|%{fontformat}|%{pixelsize}\\n");
const QStringList fontSuffixes{QStringLiteral("ttf"), QStringLiteral("ttc"), QStringLiteral("otf"),
                               QStringLiteral("otc"), QStringLiteral("otb"), QStringLiteral("pfb"),
                               QStringLiteral("pfa"), QStringLiteral("pcf"), QStringLiteral("bdf"),
                               QStringLiteral("fon"), QStringLiteral("fnt")};
// The font formats fontconfig names, other than TrueType.
const QStringList otherFormats{QStringLiteral("CFF"), QStringLiteral("Type 1"), QStringLiteral("CID Type 1"),
                               QStringLiteral("Type 42"), QStringLiteral("PCF"), QStringLiteral("BDF"),
                               QStringLiteral("PFR"), QStringLiteral("Windows FNT")};
const int batchSize = 12;

QByteArray run(const QString &program, const QStringList &arguments, int timeout = 15000)
{
    QProcess process;
    process.start(program, arguments);
    if (!process.waitForFinished(timeout)) {
        process.kill();
        process.waitForFinished(1000);
        return {};
    }
    return process.readAllStandardOutput();
}

bool isFontFile(const QString &name)
{
    QString lower = name.toLower();
    if (lower.endsWith(QLatin1String(".gz")))
        lower.chop(3);
    return fontSuffixes.contains(QFileInfo(lower).suffix());
}

QString formatLabel(const QString &format)
{
    if (format == QLatin1String("CFF"))
        return QStringLiteral("OpenType");
    return format;
}

} // namespace

FontCatalog::FontCatalog(Settings *settings, QObject *parent)
    : QObject(parent)
    , m_settings(settings)
{
    connect(&m_scanner, &QProcess::finished, this, [this] {
        m_scanOutput += m_scanner.readAllStandardOutput();
        scanNext();
    });
    connect(&m_scanner, &QProcess::errorOccurred, this, [this](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart)
            scanNext();
    });
}

// One line per face from fc-list or fc-scan, gathered into the fonts shown:
// the faces of a bitmap font differ only in size and make one entry.
QVariantList FontCatalog::describe(const QByteArray &listing) const
{
    struct Entry {
        QString family;
        QString style;
        QString format;
        bool scalable = true;
        QStringList files;
        QList<int> sizes;
    };
    QMap<QString, Entry> entries;

    const QStringList lines = QString::fromUtf8(listing).split(QLatin1Char('\n'), Qt::SkipEmptyParts);
    for (const QString &line : lines) {
        const QStringList fields = line.split(QLatin1Char('|'));
        if (fields.size() < 6 || fields.at(0).isEmpty())
            continue;
        const QString key = fields.at(0) + QLatin1Char('|') + fields.at(1);
        Entry &entry = entries[key];
        entry.family = fields.at(0);
        entry.style = fields.at(1);
        entry.scalable = fields.at(3) == QLatin1String("True");
        entry.format = fields.at(4);
        if (!entry.files.contains(fields.at(2)))
            entry.files.append(fields.at(2));
        const QStringList sizes = fields.at(5).split(QLatin1Char(','), Qt::SkipEmptyParts);
        for (const QString &size : sizes) {
            const int pixels = qRound(size.toDouble());
            if (pixels > 0 && !entry.sizes.contains(pixels))
                entry.sizes.append(pixels);
        }
    }

    QVariantList fonts;
    for (Entry &entry : entries) {
        std::sort(entry.sizes.begin(), entry.sizes.end());
        QString name = entry.family;
        const QString style = entry.style.toLower();
        const bool plain = style.isEmpty() || style == QLatin1String("regular") || style == QLatin1String("normal")
            || style == QLatin1String("book") || style == QLatin1String("roman") || style == QLatin1String("medium");
        if (!plain)
            name += QLatin1Char(' ') + entry.style;
        QVariantList sizes;
        if (!entry.scalable) {
            QStringList labels;
            for (int size : std::as_const(entry.sizes)) {
                labels.append(QString::number(size));
                sizes.append(size);
            }
            if (!labels.isEmpty())
                name += QLatin1Char(' ') + labels.join(QLatin1Char(','));
        } else if (!entry.format.isEmpty()) {
            name += QStringLiteral(" (%1)").arg(formatLabel(entry.format));
        }
        qint64 bytes = 0;
        for (const QString &file : std::as_const(entry.files))
            bytes += QFileInfo(file).size();
        fonts.append(QVariantMap{
            {QStringLiteral("name"), name},
            {QStringLiteral("family"), entry.family},
            {QStringLiteral("style"), entry.style},
            {QStringLiteral("files"), entry.files},
            {QStringLiteral("scalable"), entry.scalable},
            {QStringLiteral("format"), formatLabel(entry.format)},
            {QStringLiteral("sizes"), sizes},
            {QStringLiteral("kilobytes"), int((bytes + 1023) / 1024)},
        });
    }

    QCollator order;
    order.setCaseSensitivity(Qt::CaseInsensitive);
    order.setNumericMode(true);
    std::sort(fonts.begin(), fonts.end(), [&order](const QVariant &a, const QVariant &b) {
        return order.compare(a.toMap().value(QStringLiteral("name")).toString(),
                             b.toMap().value(QStringLiteral("name")).toString()) < 0;
    });
    return fonts;
}

QVariantList FontCatalog::installed() const
{
    return describe(run(QStringLiteral("fc-list"), {QStringLiteral("--format"), listFormat}));
}

void FontCatalog::scan(const QString &directory)
{
    cancelScan();
    m_scanDirectory = directory;
    const QStringList names = QDir(directory).entryList(QDir::Files | QDir::Readable, QDir::Name | QDir::IgnoreCase);
    for (const QString &name : names) {
        if (isFontFile(name))
            m_scanFiles.append(QDir(directory).filePath(name));
    }
    m_scanTotal = m_scanFiles.size();
    emit scanProgress(0);
    scanNext();
}

void FontCatalog::cancelScan()
{
    m_scanFiles.clear();
    m_scanOutput.clear();
    m_scanTotal = 0;
    if (m_scanner.state() != QProcess::NotRunning) {
        m_scanner.blockSignals(true);
        m_scanner.kill();
        m_scanner.waitForFinished(1000);
        m_scanner.blockSignals(false);
    }
}

void FontCatalog::scanNext()
{
    if (m_scanTotal > 0)
        emit scanProgress(int(100 * (m_scanTotal - m_scanFiles.size()) / m_scanTotal));
    if (m_scanFiles.isEmpty()) {
        const QVariantList fonts = describe(m_scanOutput);
        m_scanOutput.clear();
        m_scanTotal = 0;
        emit scanned(m_scanDirectory, fonts);
        return;
    }
    QStringList arguments{QStringLiteral("--format"), listFormat};
    for (int i = 0; i < batchSize && !m_scanFiles.isEmpty(); ++i)
        arguments.append(m_scanFiles.takeFirst());
    m_scanner.start(QStringLiteral("fc-scan"), arguments);
}

QString FontCatalog::fontDirectory() const
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation) + QStringLiteral("/fonts");
}

QString FontCatalog::rulesFile() const
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
        + QStringLiteral("/fontconfig/conf.d/60-win31de.conf");
}

// The font files turned away by the rules file.
QStringList FontCatalog::rejected() const
{
    QStringList files;
    QFile file(rulesFile());
    if (!file.open(QIODevice::ReadOnly))
        return files;
    QXmlStreamReader xml(&file);
    while (!xml.atEnd()) {
        if (xml.readNext() == QXmlStreamReader::StartElement && xml.name() == QLatin1String("glob"))
            files.append(xml.readElementText());
    }
    return files;
}

bool FontCatalog::writeRules(const QStringList &rejectedFiles) const
{
    QStringList formats;
    if (!trueTypeEnabled())
        formats.append(QStringLiteral("TrueType"));
    else if (trueTypeOnly())
        formats = otherFormats;

    const QString path = rulesFile();
    if (rejectedFiles.isEmpty() && formats.isEmpty()) {
        QFile::remove(path);
        return true;
    }
    if (!QDir().mkpath(QFileInfo(path).path()))
        return false;
    QSaveFile file(path);
    if (!file.open(QIODevice::WriteOnly))
        return false;
    QXmlStreamWriter xml(&file);
    xml.setAutoFormatting(true);
    xml.writeStartDocument();
    xml.writeDTD(QStringLiteral("<!DOCTYPE fontconfig SYSTEM \"urn:fontconfig:fonts.dtd\">"));
    xml.writeComment(QStringLiteral(" Written by Win31DE Control Panel (Fonts). Changes made here are overwritten. "));
    xml.writeStartElement(QStringLiteral("fontconfig"));
    xml.writeStartElement(QStringLiteral("selectfont"));
    xml.writeStartElement(QStringLiteral("rejectfont"));
    for (const QString &rejectedFile : rejectedFiles)
        xml.writeTextElement(QStringLiteral("glob"), rejectedFile);
    for (const QString &format : std::as_const(formats)) {
        xml.writeStartElement(QStringLiteral("pattern"));
        xml.writeStartElement(QStringLiteral("patelt"));
        xml.writeAttribute(QStringLiteral("name"), QStringLiteral("fontformat"));
        xml.writeTextElement(QStringLiteral("string"), format);
        xml.writeEndElement();
        xml.writeEndElement();
    }
    xml.writeEndDocument();
    return file.commit();
}

void FontCatalog::refreshCache() const
{
    run(QStringLiteral("fc-cache"), {fontDirectory()}, 30000);
}

QString FontCatalog::add(const QVariantMap &font, bool copy)
{
    const QString name = font.value(QStringLiteral("name")).toString();
    const QStringList files = font.value(QStringLiteral("files")).toStringList();
    if (files.isEmpty())
        return QStringLiteral("invalid");

    // A font removed earlier but left on the disk only needs letting back in.
    QStringList turnedAway = rejected();
    bool readmitted = false;
    for (const QString &file : files)
        readmitted = turnedAway.removeAll(file) > 0 || readmitted;
    if (readmitted)
        return writeRules(turnedAway) ? QString() : QStringLiteral("copy");

    const auto listed = [this, &name] {
        const QVariantList fonts = installed();
        return std::any_of(fonts.begin(), fonts.end(), [&name](const QVariant &entry) {
            return entry.toMap().value(QStringLiteral("name")).toString() == name;
        });
    };
    if (listed())
        return QStringLiteral("installed");

    const QString directory = fontDirectory();
    if (!QDir().mkpath(directory))
        return QStringLiteral("copy");
    QStringList placed;
    for (const QString &file : files) {
        const QString target = QDir(directory).filePath(QFileInfo(file).fileName());
        const bool done = copy ? QFile::copy(file, target) : QFile::link(file, target);
        if (!done) {
            for (const QString &earlier : std::as_const(placed))
                QFile::remove(earlier);
            return QStringLiteral("copy");
        }
        placed.append(target);
    }
    refreshCache();
    if (!listed()) {
        for (const QString &target : std::as_const(placed))
            QFile::remove(target);
        refreshCache();
        return QStringLiteral("invalid");
    }
    return QString();
}

int FontCatalog::remove(const QVariantMap &font, bool deleteFile)
{
    const QStringList files = font.value(QStringLiteral("files")).toStringList();
    if (files.isEmpty())
        return 0;
    const QString own = QDir(fontDirectory()).absolutePath() + QLatin1Char('/');
    QStringList turnedAway = rejected();
    bool kept = false;
    bool cacheChanged = false;

    for (const QString &file : files) {
        const QFileInfo info(file);
        const bool ours = info.absoluteFilePath().startsWith(own);
        if (ours && info.isSymbolicLink()) {
            // Added without copying: the entry here only points at the font.
            const QString original = info.symLinkTarget();
            if (!QFile::remove(file))
                return 0;
            cacheChanged = true;
            if (deleteFile && !QFile::remove(original))
                kept = true;
            continue;
        }
        if (deleteFile && QFile::remove(file)) {
            cacheChanged = cacheChanged || ours;
            continue;
        }
        kept = kept || deleteFile;
        if (!turnedAway.contains(file))
            turnedAway.append(file);
    }
    if (!writeRules(turnedAway))
        return 0;
    if (cacheChanged)
        refreshCache();
    return kept ? 2 : 1;
}

bool FontCatalog::trueTypeEnabled() const
{
    return m_settings->flag(QStringLiteral("TrueType"), QStringLiteral("TTEnable"), true);
}

bool FontCatalog::trueTypeOnly() const
{
    return m_settings->flag(QStringLiteral("TrueType"), QStringLiteral("TTOnly"), false);
}

void FontCatalog::setTrueType(bool enabled, bool only)
{
    m_settings->store(QStringLiteral("TrueType"), QStringLiteral("TTEnable"), enabled);
    m_settings->store(QStringLiteral("TrueType"), QStringLiteral("TTOnly"), only);
    writeRules(rejected());
    emit trueTypeChanged();
}
