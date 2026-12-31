import QtQuick
import Win31DE

// The screen saver: covers the whole desktop once nothing has been typed or
// moved for the time set in Control Panel, and goes away at the next key,
// click or movement of the mouse. Control Panel's Test button starts it
// directly.
FocusScope {
    id: saver

    property string name: ""
    readonly property bool running: visible
    property Item previousFocus: null
    property real startedAt: 0
    property point restingAt: Qt.point(-1, -1)

    function start(which) {
        if (running)
            return
        name = which
        previousFocus = saver.Window.activeFocusItem
        startedAt = Date.now()
        restingAt = Qt.point(WindowManager.pointerX, WindowManager.pointerY)
        WindowManager.dismissPopups()
        visible = true
        forceActiveFocus()
    }
    function stop() {
        if (!running)
            return
        visible = false
        if (previousFocus)
            previousFocus.forceActiveFocus()
        else
            WindowManager.refocus()
        previousFocus = null
    }
    // The click or key that started a test is still arriving for a moment.
    function settled() { return Date.now() - startedAt > 500 }
    function option(section, key, fallback, low, high) {
        return Math.max(low, Math.min(high, settings.number("Screen Saver." + section, key, fallback)))
    }

    anchors.fill: parent
    visible: false
    z: 1000
    Keys.onPressed: (event) => {
        if (settled())
            stop()
        event.accepted = true
    }
    Keys.onReleased: (event) => { event.accepted = true }

    Timer {
        interval: 1000
        repeat: true
        running: !saver.running && Config.screenSaver !== "(None)" && Config.screenSaveTimeOut > 0
        onTriggered: {
            if (inputSettings.idleSeconds() >= Config.screenSaveTimeOut)
                saver.start(Config.screenSaver)
        }
    }

    Rectangle { anchors.fill: parent; color: "#000000" }
    Loader {
        anchors.fill: parent
        active: saver.running
        sourceComponent: saver.name === "Starfield Simulation" ? stars
                       : saver.name === "Mystify" ? mystify
                       : saver.name === "Marquee" ? marquee : null
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        onPressed: if (saver.settled()) saver.stop()
        onWheel: (wheel) => {
            if (saver.settled())
                saver.stop()
            wheel.accepted = true
        }
        onPositionChanged: (mouse) => {
            if (!saver.settled())
                saver.restingAt = Qt.point(mouse.x, mouse.y)
            else if (Math.abs(mouse.x - saver.restingAt.x) + Math.abs(mouse.y - saver.restingAt.y) > 4)
                saver.stop()
        }
    }

    // Stars rushing past, as seen from a ship.
    Component {
        id: stars

        Canvas {
            id: sky
            property var field: []
            readonly property int density: saver.option("Stars", "Density", 25, 10, 200)
            readonly property int speed: saver.option("Stars", "WarpSpeed", 5, 1, 10)

            function scatter(star, far) {
                star.x = (Math.random() - 0.5) * width
                star.y = (Math.random() - 0.5) * height
                star.z = far ? 1 : 0.1 + Math.random() * 0.9
            }

            onPaint: {
                var context = getContext("2d")
                context.fillStyle = "#000000"
                context.fillRect(0, 0, width, height)
                context.fillStyle = "#ffffff"
                for (var i = 0; i < field.length; ++i) {
                    var star = field[i]
                    var x = Math.round(width / 2 + star.x / star.z * 0.5)
                    var y = Math.round(height / 2 + star.y / star.z * 0.5)
                    var size = star.z < 0.25 ? 3 : star.z < 0.5 ? 2 : 1
                    context.fillRect(x, y, size, size)
                }
            }
            Component.onCompleted: {
                var made = []
                for (var i = 0; i < density; ++i) {
                    var star = {}
                    scatter(star, false)
                    made.push(star)
                }
                field = made
            }

            Timer {
                interval: 40
                repeat: true
                running: true
                onTriggered: {
                    for (var i = 0; i < sky.field.length; ++i) {
                        var star = sky.field[i]
                        star.z -= 0.004 * sky.speed
                        var x = sky.width / 2 + star.x / star.z * 0.5
                        var y = sky.height / 2 + star.y / star.z * 0.5
                        if (star.z <= 0.02 || x < 0 || x >= sky.width || y < 0 || y >= sky.height)
                            sky.scatter(star, true)
                    }
                    sky.requestPaint()
                }
            }
        }
    }

    // Two four-sided figures that drift about, bouncing off the edges and
    // leaving a few copies of themselves behind.
    Component {
        id: mystify

        Canvas {
            id: web
            property var figures: []
            readonly property var hues: ["#ff00ff", "#00ffff", "#ffff00", "#00ff00", "#ff0000", "#0000ff", "#ffffff"]

            onPaint: {
                var context = getContext("2d")
                context.fillStyle = "#000000"
                context.fillRect(0, 0, width, height)
                context.lineWidth = 1
                for (var f = 0; f < figures.length; ++f) {
                    var figure = figures[f]
                    context.strokeStyle = hues[figure.hue % hues.length]
                    for (var t = 0; t < figure.trail.length; ++t) {
                        var corners = figure.trail[t]
                        context.beginPath()
                        context.moveTo(corners[0].x + 0.5, corners[0].y + 0.5)
                        for (var c = 1; c < corners.length; ++c)
                            context.lineTo(corners[c].x + 0.5, corners[c].y + 0.5)
                        context.closePath()
                        context.stroke()
                    }
                }
            }
            Component.onCompleted: {
                var made = []
                for (var f = 0; f < 2; ++f) {
                    var corners = []
                    for (var c = 0; c < 4; ++c) {
                        corners.push({ x: Math.random() * width, y: Math.random() * height,
                                       dx: (3 + Math.random() * 5) * (Math.random() < 0.5 ? -1 : 1),
                                       dy: (3 + Math.random() * 5) * (Math.random() < 0.5 ? -1 : 1) })
                    }
                    made.push({ corners: corners, trail: [], hue: f * 3, age: 0 })
                }
                figures = made
            }

            Timer {
                interval: 50
                repeat: true
                running: true
                onTriggered: {
                    for (var f = 0; f < web.figures.length; ++f) {
                        var figure = web.figures[f]
                        var copy = []
                        for (var c = 0; c < figure.corners.length; ++c) {
                            var corner = figure.corners[c]
                            corner.x += corner.dx
                            corner.y += corner.dy
                            if (corner.x < 0 || corner.x >= web.width) {
                                corner.dx = -corner.dx
                                corner.x = Math.max(0, Math.min(web.width - 1, corner.x))
                            }
                            if (corner.y < 0 || corner.y >= web.height) {
                                corner.dy = -corner.dy
                                corner.y = Math.max(0, Math.min(web.height - 1, corner.y))
                            }
                            copy.push({ x: Math.round(corner.x), y: Math.round(corner.y) })
                        }
                        figure.trail.push(copy)
                        if (figure.trail.length > 6)
                            figure.trail.shift()
                        if (++figure.age % 120 === 0)
                            figure.hue++
                    }
                    web.requestPaint()
                }
            }
        }
    }

    // A line of text crossing the screen from right to left.
    Component {
        id: marquee

        Item {
            id: board
            readonly property int speed: saver.option("Marquee", "Speed", 5, 1, 10)

            Text {
                id: words
                x: board.width
                y: Math.round((board.height - height) / 2)
                text: settings.text("Screen Saver.Marquee", "Text", "Win31DE")
                color: "#ff00ff"
                // The System font comes in one size, so it is enlarged whole.
                font: Theme.systemFont
                scale: 4
                transformOrigin: Item.Left
                smooth: false
                renderType: Text.NativeRendering
            }
            Timer {
                interval: 40
                repeat: true
                running: true
                onTriggered: {
                    words.x -= board.speed
                    if (words.x + words.width * words.scale < 0)
                        words.x = board.width
                }
            }
        }
    }
}
