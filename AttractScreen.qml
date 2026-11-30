import QtQuick 2.12
import "config.js" as Config
import "style.js" as S

// Idle screen: a full-screen "now showing this month" showcase. Each game's screenshot
// fills the screen, drifts slowly and cross-fades to the next. Any input wakes it
// (handled in theme.qml).
Item {
    id: attract

    property var fonts
    property real u: 1
    property bool active: false

    readonly property int count: api.allGames.count
    property int showIndex: 0
    readonly property var showGame: count > 0 ? api.allGames.get(showIndex % count) : null

    // month name, refreshed every time the screen wakes into idle
    property string month: ""
    onActiveChanged: if (active) month = S.upper(Qt.formatDate(new Date(), "MMMM"))

    // two background layers that take turns being on screen
    property bool useA: true
    property string srcA: ""
    property string srcB: ""
    function swapBackground() {
        var s = S.shot(attract.showGame);
        if (attract.useA) { attract.srcB = s; attract.useA = false; zoomB.restart(); }
        else              { attract.srcA = s; attract.useA = true;  zoomA.restart(); }
    }
    onShowGameChanged: swapBackground()
    Component.onCompleted: { srcA = S.shot(showGame); month = S.upper(Qt.formatDate(new Date(), "MMMM")); zoomA.start(); }

    readonly property int slide: Math.max(2, Config.cycleSeconds) * 1000

    Rectangle { anchors.fill: parent; color: S.bg }

    Item {
        anchors.fill: parent
        clip: true

        Image {
            id: bgA
            anchors.fill: parent
            source: attract.srcA
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: attract.useA ? 0.8 : 0
            Behavior on opacity { NumberAnimation { duration: 1000 } }
            NumberAnimation on scale { id: zoomA; from: 1.0; to: 1.12; duration: attract.slide + 1000; running: false }
        }
        Image {
            id: bgB
            anchors.fill: parent
            source: attract.srcB
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: attract.useA ? 0 : 0.8
            Behavior on opacity { NumberAnimation { duration: 1000 } }
            NumberAnimation on scale { id: zoomB; from: 1.0; to: 1.12; duration: attract.slide + 1000; running: false }
        }
    }

    // darken the left (text) side and the bottom
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.95) }
            GradientStop { position: 0.55; color: Qt.rgba(0, 0, 0, 0.55) }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.1) }
        }
    }
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: parent.height * 0.4
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0) }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.95) }
        }
    }

    // ---- brand (top left) ----
    Image {
        x: 96 * attract.u
        y: 64 * attract.u
        width: 300 * attract.u
        height: 48 * attract.u
        source: "assets/indybox-logo.png"
        fillMode: Image.PreserveAspectFit
        horizontalAlignment: Image.AlignLeft
        smooth: true
        mipmap: true
    }
    Text {
        x: (96 + 300 + 24) * attract.u
        y: 64 * attract.u
        height: 48 * attract.u
        verticalAlignment: Text.AlignVCenter
        text: "@" + S.upper(Config.venueName)
        color: S.fg
        font.family: attract.fonts.logo
        font.pixelSize: 36 * attract.u
    }

    // ---- now showing this month (bottom left) ----
    Item {
        id: info
        visible: attract.showGame !== null
        x: 96 * attract.u
        width: 1000 * attract.u
        anchors.bottom: prompt.top
        anchors.bottomMargin: 56 * attract.u
        height: 360 * attract.u

        Text {
            id: kicker
            width: parent.width
            text: "NOW SHOWING  -  " + attract.month
            color: S.accent
            font.family: attract.fonts.pixel
            font.pixelSize: 40 * attract.u
            font.letterSpacing: 2 * attract.u
        }
        Text {
            id: ttl
            y: kicker.height + 10 * attract.u
            width: parent.width
            height: 200 * attract.u
            verticalAlignment: Text.AlignVCenter
            text: S.upper(attract.showGame ? attract.showGame.title : "")
            color: S.fg
            font.family: attract.fonts.display
            font.italic: true
            font.pixelSize: 128 * attract.u
            lineHeight: 0.95
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            fontSizeMode: Text.Fit
            minimumPixelSize: 56 * attract.u
        }
        Text {
            anchors.top: ttl.bottom
            anchors.topMargin: 6 * attract.u
            width: parent.width
            text: attract.showGame && attract.showGame.developer ? ("by " + S.cleanDev(attract.showGame.developer)) : ""
            color: S.fg
            font.family: attract.fonts.text
            font.pixelSize: 40 * attract.u
            elide: Text.ElideRight
        }
    }

    // progress dots, one per game
    Row {
        x: 96 * attract.u
        anchors.bottom: info.top
        anchors.bottomMargin: 18 * attract.u
        spacing: 12 * attract.u
        visible: attract.count > 1
        Repeater {
            model: attract.count
            Rectangle {
                width: 36 * attract.u
                height: 6 * attract.u
                color: index === attract.showIndex % attract.count ? S.accent : "#55ffffff"
            }
        }
    }

    Timer {
        interval: attract.slide
        repeat: true
        running: attract.active && attract.count > 1
        onTriggered: attract.showIndex = (attract.showIndex + 1) % attract.count
    }

    // ---- credits / QR zone (bottom right) ----
    CreditsPanel {
        anchors.right: parent.right
        anchors.rightMargin: 96 * attract.u
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 60 * attract.u
        fonts: attract.fonts
        u: attract.u
        wide: true
        plate: false
        game: attract.showGame
    }

    // ---- blinking prompt ----
    Text {
        id: prompt
        x: 96 * attract.u
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 70 * attract.u
        text: "FREE PLAY  -  PUSH ANY BUTTON"
        color: S.fg
        font.family: attract.fonts.pixel
        font.pixelSize: 44 * attract.u
        font.letterSpacing: 2 * attract.u

        SequentialAnimation on opacity {
            running: attract.active
            loops: Animation.Infinite
            NumberAnimation { to: 0.15; duration: 650 }
            NumberAnimation { to: 1.0;  duration: 650 }
        }
    }
}
