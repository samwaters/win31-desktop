#include "display_scale.h"

#include <QGuiApplication>
#include <QScreen>
#include <QSettings>
#include <QStandardPaths>

namespace {

const int maximumScale = 8;
const char settingsKey[] = "Display/Scale";

int validScale(const QVariant &value)
{
    bool ok = false;
    const int scale = value.toInt(&ok);
    return ok && scale >= 1 && scale <= maximumScale ? scale : 0;
}

} // namespace

DisplayScale::DisplayScale(int requested, bool fullScreen, QObject *parent)
    : QObject(parent)
{
    // Nested in another desktop, that desktop already scales the window.
    m_detected = fullScreen ? detect() : 1;

    int chosen = validScale(requested);
    if (!chosen)
        chosen = validScale(qEnvironmentVariable("WIN31DE_SCALE"));
    if (!chosen)
        chosen = validScale(QSettings(settingsFile(), QSettings::IniFormat).value(QLatin1String(settingsKey)));

    m_automatic = chosen == 0;
    m_scale = chosen ? chosen : m_detected;
}

QString DisplayScale::settingsFile()
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
        + QStringLiteral("/win31de/win31de.ini");
}

// The original graphics were drawn for screens of about 96 pixels per inch.
// Screens that do not report a believable size are judged by their height.
int DisplayScale::detect()
{
    const QScreen *screen = QGuiApplication::primaryScreen();
    if (!screen)
        return 1;

    const qreal ratio = screen->devicePixelRatio();
    const qreal widthPixels = screen->size().width() * ratio;
    const qreal heightPixels = screen->size().height() * ratio;
    const qreal widthMillimetres = screen->physicalSize().width();

    // Without a size from the monitor, Qt's direct-to-screen back end
    // assumes exactly 100 pixels per inch; that says nothing either.
    const qreal density = widthMillimetres > 0 ? widthPixels * 25.4 / widthMillimetres : 0;
    const bool believable = density >= 60 && density <= 600 && qAbs(density - 100.0) > 0.5;

    int scale = 1;
    if (ratio != 1)
        scale = 1;                                  // the window system already magnifies
    else if (believable)
        scale = int(density / 96.0 + 0.6);
    else
        scale = int(heightPixels / 1080.0 + 0.4);

    // Never magnify so far that less than a VGA screen is left.
    scale = qMin(scale, int(qMin(widthPixels / 640.0, heightPixels / 480.0)));
    scale = qBound(1, scale, maximumScale);
    qInfo("Screen: %.0fx%.0f pixels, %.0f mm wide (%.0f per inch%s): desktop size x%d",
          widthPixels, heightPixels, widthMillimetres, density, believable ? "" : ", not used", scale);
    return scale;
}

void DisplayScale::step(int delta)
{
    const int next = qBound(1, m_scale + delta, maximumScale);
    if (next == m_scale && !m_automatic)
        return;
    m_scale = next;
    m_automatic = false;
    store(next);
    emit scaleChanged();
}

void DisplayScale::reset()
{
    if (m_automatic && m_scale == m_detected)
        return;
    m_scale = m_detected;
    m_automatic = true;
    store(0);
    emit scaleChanged();
}

void DisplayScale::store(int value)
{
    QSettings settings(settingsFile(), QSettings::IniFormat);
    if (value > 0)
        settings.setValue(QLatin1String(settingsKey), value);
    else
        settings.remove(QLatin1String(settingsKey));
}
