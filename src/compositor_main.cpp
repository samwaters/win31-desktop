#include <QCommandLineParser>
#include <QCursor>
#include <QDir>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QStandardPaths>
#include <QVariantMap>
#include <cstdlib>

#include "desktop_services.h"
#include "client_keyboards.h"
#include "decorations.h"
#include "display_scale.h"
#include "drives.h"
#include "global_keys.h"
#include "icon_provider.h"
#include "font_catalog.h"
#include "input_settings.h"
#include "keychain.h"
#include "network.h"
#include "pointer_shape.h"
#include "seat_input.h"
#include "settings.h"
#include "xwayland.h"

namespace {

QString loadFontFamily(const QString &resourcePath)
{
    const int id = QFontDatabase::addApplicationFont(resourcePath);
    if (id < 0)
        return {};
    return QFontDatabase::applicationFontFamilies(id).value(0);
}

// The bundled fonts are bitmap fonts with a single strike each, so the pixel
// sizes below are the only ones that render without scaling.
QVariantMap chooseFonts()
{
    const QString system = loadFontFamily(QStringLiteral(":/fonts/system.ttf"));
    const QString sans = loadFontFamily(QStringLiteral(":/fonts/ms_sans_serif.ttf"));
    const bool pixelFonts = !system.isEmpty() && !sans.isEmpty();
    const QString fallback = QStringLiteral("Liberation Sans");

    return {
        {QStringLiteral("pixelFonts"), pixelFonts},
        {QStringLiteral("systemFamily"), pixelFonts ? system : fallback},
        {QStringLiteral("systemPixelSize"), pixelFonts ? 16 : 13},
        {QStringLiteral("systemBold"), !pixelFonts},
        {QStringLiteral("sansFamily"), pixelFonts ? sans : fallback},
        {QStringLiteral("sansPixelSize"), pixelFonts ? 13 : 11},
    };
}

// Applications draw their own pointer while it is over them. Handing them a
// cursor theme made from the desktop's pictures keeps it looking the same.
void offerPointerTheme(PointerShape &pointerShape)
{
    QString runtime = QStandardPaths::writableLocation(QStandardPaths::RuntimeLocation);
    if (runtime.isEmpty())
        runtime = QDir::tempPath();
    const QString icons = runtime + QStringLiteral("/win31de/icons");
    const QString theme = QStringLiteral("Win31DE");
    if (!pointerShape.writeTheme(icons, theme))
        return;

    QString path = qEnvironmentVariable("XCURSOR_PATH");
    if (path.isEmpty()) {
        path = QDir::homePath() + QStringLiteral("/.local/share/icons:") + QDir::homePath()
            + QStringLiteral("/.icons:/usr/share/icons:/usr/share/pixmaps");
    }
    qputenv("XCURSOR_PATH", (icons + QLatin1Char(':') + path).toLocal8Bit());
    qputenv("XCURSOR_THEME", theme.toLocal8Bit());
    qputenv("XCURSOR_SIZE", "32");
}

} // namespace

int main(int argc, char *argv[])
{
    // Must come first: it decides whether Qt opens the input devices itself.
    QScopedPointer<SeatInput> seatInput(SeatInput::open(argc, argv));

    QGuiApplication app(argc, argv);
    QGuiApplication::setApplicationName(QStringLiteral("Win31DE"));
    QGuiApplication::setOrganizationName(QStringLiteral("Win31DE"));
    QGuiApplication::setApplicationVersion(QStringLiteral(WIN31DE_VERSION));

    QCommandLineParser parser;
    parser.setApplicationDescription(QStringLiteral("Windows 3.1 style Wayland desktop"));
    parser.addHelpOption();
    parser.addVersionOption();
    const QCommandLineOption sizeOption(
        QStringLiteral("size"),
        QStringLiteral("Size of the output window when running nested, e.g. 1024x768."),
        QStringLiteral("WxH"), QStringLiteral("1024x768"));
    const QCommandLineOption fullScreenOption(
        QStringLiteral("fullscreen"),
        QStringLiteral("Cover the whole screen, as a login session does."));
    const QCommandLineOption galleryOption(
        QStringLiteral("gallery"),
        QStringLiteral("Open the controls gallery at startup (for visual checks)."));
    parser.addOption(sizeOption);
    parser.addOption(fullScreenOption);
    const QCommandLineOption noXwaylandOption(
        QStringLiteral("no-xwayland"),
        QStringLiteral("Do not start XWayland; X11 programs will not run."));
    const QCommandLineOption scaleOption(
        QStringLiteral("scale"),
        QStringLiteral("Magnify the desktop by a whole number. Without it the size is chosen from the screen."),
        QStringLiteral("N"));
    parser.addOption(galleryOption);
    parser.addOption(noXwaylandOption);
    parser.addOption(scaleOption);
    parser.process(app);

    int width = 1024;
    int height = 768;
    const QStringList sizeParts = parser.value(sizeOption).split(QLatin1Char('x'));
    if (sizeParts.size() == 2 && sizeParts.at(0).toInt() >= 320 && sizeParts.at(1).toInt() >= 240) {
        width = sizeParts.at(0).toInt();
        height = sizeParts.at(1).toInt();
    }

    const QVariantMap startupOptions{
        {QStringLiteral("width"), width},
        {QStringLiteral("height"), height},
        {QStringLiteral("fullScreen"), parser.isSet(fullScreenOption)},
        {QStringLiteral("gallery"), parser.isSet(galleryOption)},
        {QStringLiteral("xwayland"), !parser.isSet(noXwaylandOption)},
    };

    IconProvider::chooseTheme();
    // The pointer is part of the scene (see Main.qml), so the window system's
    // own is switched off.
    QGuiApplication::setOverrideCursor(QCursor(Qt::BlankCursor));

    DesktopServices desktopServices;
    GlobalKeys globalKeys;
    DisplayScale displayScale(parser.value(scaleOption).toInt(), parser.isSet(fullScreenOption));
    Settings settings;
    PointerShape pointerShape;
    pointerShape.load(settings);
    offerPointerTheme(pointerShape);
    Decorations decorations;
    ClientKeyboards clientKeyboards;
    Network network;
    Drives drives;
    Keychain keychain(&settings, &desktopServices);
    XWayland xwayland;
    InputSettings inputSettings(seatInput.data());
    FontCatalog fontCatalog(&settings);
    QObject::connect(&xwayland, &XWayland::displayChanged, &desktopServices,
                     [&desktopServices](const QString &display) { desktopServices.setX11Display(display); });
    QQmlApplicationEngine engine;
    engine.addImageProvider(QStringLiteral("icon"), new IconProvider);
    engine.addImageProvider(QStringLiteral("pattern"), new PatternProvider);
    engine.addImageProvider(QStringLiteral("pointer"), new PointerImageProvider);
    engine.rootContext()->setContextProperty(QStringLiteral("settings"), &settings);
    engine.rootContext()->setContextProperty(QStringLiteral("inputSettings"), &inputSettings);
    engine.rootContext()->setContextProperty(QStringLiteral("fonts"), &fontCatalog);
    engine.rootContext()->setContextProperty(QStringLiteral("desktopServices"), &desktopServices);
    engine.rootContext()->setContextProperty(QStringLiteral("globalKeys"), &globalKeys);
    engine.rootContext()->setContextProperty(QStringLiteral("xwayland"), &xwayland);
    engine.rootContext()->setContextProperty(QStringLiteral("displayScale"), &displayScale);
    engine.rootContext()->setContextProperty(QStringLiteral("pointerShape"), &pointerShape);
    engine.rootContext()->setContextProperty(QStringLiteral("decorations"), &decorations);
    engine.rootContext()->setContextProperty(QStringLiteral("clientKeyboards"), &clientKeyboards);
    engine.rootContext()->setContextProperty(QStringLiteral("network"), &network);
    engine.rootContext()->setContextProperty(QStringLiteral("drives"), &drives);
    engine.rootContext()->setContextProperty(QStringLiteral("keychain"), &keychain);
    engine.rootContext()->setContextProperty(QStringLiteral("seatInput"), seatInput.data());
    engine.rootContext()->setContextProperty(QStringLiteral("fontInfo"), chooseFonts());
    engine.rootContext()->setContextProperty(QStringLiteral("startupOptions"), startupOptions);
    engine.loadFromModule("Win31DE", "Main");
    if (engine.rootObjects().isEmpty())
        return EXIT_FAILURE;
    if (seatInput)
        seatInput->start();

    return app.exec();
}
