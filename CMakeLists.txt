cmake_minimum_required(VERSION 3.21)

project(Win31DE VERSION 0.2.0 LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

include(GNUInstallDirs)

find_package(Qt6 6.5 REQUIRED COMPONENTS Core Gui Qml Quick Widgets WaylandCompositor)
find_package(PkgConfig REQUIRED)
pkg_check_modules(WIN31DE_X11 REQUIRED IMPORTED_TARGET xcb xcb-composite wayland-server)

qt_standard_project_setup(REQUIRES 6.5)

qt_add_executable(win31de-compositor
    src/compositor_main.cpp
    src/desktop_entry.cpp
    src/desktop_entry.h
    src/desktop_services.cpp
    src/desktop_services.h
    src/decorations.cpp
    src/decorations.h
    src/display_scale.cpp
    src/display_scale.h
    src/global_keys.cpp
    src/global_keys.h
    src/icon_provider.cpp
    src/icon_provider.h
    src/pointer_shape.cpp
    src/pointer_shape.h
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
    ClientWindow
    ComboBox
    ControlsGallery
    DesktopIcon
    DesktopWindow
    DialogWindow
    EditField
    ExitDialog
    Glyphs
    GroupBox
    GroupDialog
    GroupIcon
    GroupWindow
    IconDialog
    IconTitle
    ItemDialog
    Label
    ListBox
    Main
    MenuBar
    MessageDialog
    MoveCopyDialog
    NewObjectDialog
    PopupMenu
    ProgramIcon
    ProgramItem
    ProgramManager
    PushButton
    RadioButton
    RunDialog
    ScrollArrow
    ScrollBar
    SwitchBox
    SystemMenu
    TaskList
    Theme
    WindowFrame
    WindowManager
    XClientWindow
    XPopup
)
set(WIN31DE_QML_SINGLETONS Glyphs Theme WindowManager)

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
target_compile_definitions(win31de-compositor PRIVATE WIN31DE_VERSION="${PROJECT_VERSION}")

target_link_libraries(win31de-compositor PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
    Qt6::WaylandCompositor
    PkgConfig::WIN31DE_X11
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
