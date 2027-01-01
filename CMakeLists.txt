cmake_minimum_required(VERSION 3.21)

project(Win31DE VERSION 1.07 LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

include(GNUInstallDirs)

# The version the program reports. Package builds pass their own, which can be
# longer than a CMake version (1.04+3.gabc1234); left empty, it is the
# project's.
set(WIN31DE_VERSION "" CACHE STRING "Version shown by the program, if not the project's")
if(WIN31DE_VERSION STREQUAL "")
    set(WIN31DE_REPORTED_VERSION "${PROJECT_VERSION}")
else()
    set(WIN31DE_REPORTED_VERSION "${WIN31DE_VERSION}")
endif()

find_package(Qt6 6.5 REQUIRED COMPONENTS Core DBus Gui Qml Quick Svg Widgets WaylandCompositor)
# Qt's own translation of libinput events into key, mouse and touch events
# (from qt6-base-private-dev). Private Qt API: rebuild after a Qt update.
find_package(Qt6 6.5 REQUIRED COMPONENTS InputSupportPrivate)
find_package(PkgConfig REQUIRED)
pkg_check_modules(WIN31DE_X11 REQUIRED IMPORTED_TARGET xcb xcb-composite xcb-xtest wayland-server)
pkg_check_modules(WIN31DE_SEAT REQUIRED IMPORTED_TARGET libseat libinput>=1.19 libudev libdrm)
# The arithmetic of the Keychain's encrypted session with the password store.
pkg_check_modules(WIN31DE_CRYPT REQUIRED IMPORTED_TARGET libgcrypt)

qt_standard_project_setup(REQUIRES 6.5)

qt_add_executable(win31de-compositor
    src/compositor_main.cpp
    src/desktop_entry.cpp
    src/desktop_entry.h
    src/desktop_services.cpp
    src/desktop_services.h
    src/client_keyboards.cpp
    src/client_keyboards.h
    src/decorations.cpp
    src/decorations.h
    src/display_scale.cpp
    src/display_scale.h
    src/drives.cpp
    src/drives.h
    src/global_keys.cpp
    src/global_keys.h
    src/icon_provider.cpp
    src/icon_provider.h
    src/font_catalog.cpp
    src/font_catalog.h
    src/input_settings.cpp
    src/input_settings.h
    src/keychain.cpp
    src/keychain.h
    src/network.cpp
    src/network.h
    src/pointer_shape.cpp
    src/pointer_shape.h
    src/seat_input.cpp
    src/secret_crypto.cpp
    src/secret_crypto.h
    src/seat_input.h
    src/settings.cpp
    src/settings.h
    src/xwayland.cpp
    src/xwayland.h
)

set(WIN31DE_QML_TYPES
    AboutDialog
    AppIcon
    Bevel
    BrowseDialog
    CaptionButton
    CheckBox
    ColorDialog
    ColorGrid
    ColorSample
    ColorSelector
    ClientWindow
    ComboBox
    Config
    ControlPanel
    ControlsGallery
    CursorsDialog
    DateTimeDialog
    DesktopDialog
    DesktopIcon
    DesktopWindow
    DialogWindow
    DrivesWindow
    EditField
    ExitDialog
    FontsDialog
    Glyphs
    GroupBox
    GroupDialog
    GroupIcon
    GroupWindow
    IconDialog
    IconTitle
    ItemDialog
    KeyboardDialog
    KeychainItemDialog
    KeychainPasswordDialog
    KeychainStoreDialog
    KeychainWindow
    Label
    ListBox
    Main
    MenuBar
    HiddenNetworkDialog
    MessageDialog
    MouseDialog
    NetworkPasswordDialog
    NetworkWindow
    MoveCopyDialog
    NewObjectDialog
    PopupMenu
    ProgramIcon
    ProgramItem
    PatternDialog
    ProgramManager
    PushButton
    RadioButton
    RunDialog
    ScrollArrow
    SaverSetupDialog
    ScreenSaver
    ScrollBar
    SliderBar
    SpinArrow
    SwitchBox
    SystemMenu
    TaskList
    Theme
    WindowFrame
    WindowManager
    XClientWindow
    XPopup
)
set(WIN31DE_QML_SINGLETONS Config Glyphs Theme WindowManager)

# The QML files live in qml/ but form one flat module.
set(WIN31DE_QML_FILES)
foreach(type IN LISTS WIN31DE_QML_TYPES)
    set_source_files_properties(qml/${type}.qml PROPERTIES QT_RESOURCE_ALIAS ${type}.qml)
    list(APPEND WIN31DE_QML_FILES qml/${type}.qml)
endforeach()
foreach(type IN LISTS WIN31DE_QML_SINGLETONS)
    set_source_files_properties(qml/${type}.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)
endforeach()

qt_add_qml_module(win31de-compositor
    URI Win31DE
    VERSION 1.0
    NO_IMPORT_SCAN
    QML_FILES ${WIN31DE_QML_FILES}
    SOURCES
        src/pixel_glyph.cpp
        src/pixel_glyph.h
)

qt_add_resources(win31de-compositor "fonts"
    PREFIX "/fonts"
    BASE assets/fonts
    FILES
        assets/fonts/system.ttf
        assets/fonts/ms_sans_serif.ttf
)

# GTK programs ask through this protocol whether the desktop draws title bars.
qt6_generate_wayland_protocol_server_sources(win31de-compositor
    FILES ${CMAKE_CURRENT_SOURCE_DIR}/protocols/server-decoration.xml
)

target_include_directories(win31de-compositor PRIVATE src)
target_compile_definitions(win31de-compositor PRIVATE WIN31DE_VERSION="${WIN31DE_REPORTED_VERSION}")

target_link_libraries(win31de-compositor PRIVATE
    Qt6::Core
    Qt6::DBus
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
    Qt6::Svg
    Qt6::WaylandCompositor
    Qt6::GuiPrivate
    Qt6::InputSupportPrivate
    PkgConfig::WIN31DE_X11
    PkgConfig::WIN31DE_SEAT
    PkgConfig::WIN31DE_CRYPT
)

qt_add_executable(win31de-demo-client
    src/demo_client_main.cpp
)

target_link_libraries(win31de-demo-client PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Widgets
)

install(TARGETS win31de-compositor win31de-demo-client RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
install(PROGRAMS data/win31de-session DESTINATION ${CMAKE_INSTALL_BINDIR})
install(FILES data/win31de.desktop DESTINATION ${CMAKE_INSTALL_DATADIR}/wayland-sessions)
