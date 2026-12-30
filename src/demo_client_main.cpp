#include <QApplication>
#include <QComboBox>
#include <QLabel>
#include <QLineEdit>
#include <QMainWindow>
#include <QMenuBar>
#include <QPushButton>
#include <QVBoxLayout>
#include <QWidget>

// A small client for trying the compositor: a menu and a combo box (both
// open popup surfaces), a text field for keyboard focus, and a button.
int main(int argc, char *argv[])
{
    QApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("Win31DE demo client"));

    QMainWindow window;
    window.setWindowTitle(QStringLiteral("Wayland client test"));
    window.resize(480, 260);

    QMenu *fileMenu = window.menuBar()->addMenu(QStringLiteral("&File"));
    fileMenu->addAction(QStringLiteral("&New"));
    fileMenu->addAction(QStringLiteral("&Open..."));
    fileMenu->addSeparator();
    QObject::connect(fileMenu->addAction(QStringLiteral("E&xit")), &QAction::triggered,
                     &app, &QApplication::quit);

    auto *central = new QWidget;
    auto *layout = new QVBoxLayout(central);
    auto *label = new QLabel(QStringLiteral(
        "This is a separate Qt application connected to the Win31DE compositor."));
    label->setWordWrap(true);
    layout->addWidget(label);
    layout->addWidget(new QLineEdit);
    auto *combo = new QComboBox;
    combo->addItems({QStringLiteral("First choice"), QStringLiteral("Second choice"),
                     QStringLiteral("Third choice")});
    layout->addWidget(combo);
    layout->addStretch();
    layout->addWidget(new QPushButton(QStringLiteral("A client-side button")));
    window.setCentralWidget(central);

    window.show();
    return app.exec();
}
