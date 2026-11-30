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
    onActiveChanged: if (active) month = Qt.formatDate(new Date(), "MMMM")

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
    Component.onCompleted: { srcA = S.shot(showGame); month = Qt.formatDate(new Date(), "MMMM"); zoomA.start(); }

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
        id: logoImg
        x: 196 * attract.u
        y: 120 * attract.u
        width: 283 * attract.u
        height: 45 * attract.u
        source: "assets/indybox-logo.png"
        fillMode: Image.PreserveAspectFit
        horizontalAlignment: Image.AlignLeft
        smooth: true
        mipmap: true
    }
    Text {
        x: logoImg.x + logoImg.width + 8 * attract.u
        y: logoImg.y
        height: logoImg.height
        verticalAlignment: Text.AlignVCenter
        text: "@" + S.upper(Config.venueName)
        color: S.fg
        font.family: attract.fonts.logo
        font.pixelSize: 56 * attract.u
    }

    // ---- now showing this month (left) ----
    Text {
        id: kicker
        visible: attract.showGame !== null
        x: 196 * attract.u
        y: 536 * attract.u
        width: 1000 * attract.u
        text: "Now Showing | " + attract.month
        color: S.accent
        font.family: attract.fonts.pixel
        font.pixelSize: 56 * attract.u
    }
    Text {
        id: ttl
        visible: attract.showGame !== null
        x: 196 * attract.u
        y: 610 * attract.u
        width: 1000 * attract.u
        height: 140 * attract.u
        verticalAlignment: Text.AlignVCenter
        text: S.upper(attract.showGame ? attract.showGame.title : "")
        color: S.fg
        font.family: attract.fonts.display
        font.italic: true
        font.pixelSize: 115 * attract.u
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: 56 * attract.u
        elide: Text.ElideRight
    }

    Timer {
        interval: attract.slide
        repeat: true
        running: attract.active && attract.count > 1
        onTriggered: attract.showIndex = (attract.showIndex + 1) % attract.count
    }

    // ---- made by + QR (bottom right) ----
    readonly property string qrSrc: S.fileUrl(S.extra(showGame, "qr")) || "assets/qr-placeholder.png"
    readonly property string devName: showGame && showGame.developer ? S.upper(S.cleanDev(showGame.developer)) : ""

    // stepped plate that bleeds off the bottom-right corner: lower part under "made by",
    // taller part under the QR, with a rounded notch where they meet
    Canvas {
        id: plate
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        property real k: attract.u
        onKChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d"), s = attract.u;
            var W = width, H = height;
            var L = 1142 * s, N = 1470 * s, lowTop = 832 * s, upTop = 678 * s, R = 36 * s;
            ctx.clearRect(0, 0, W, H);
            ctx.fillStyle = Qt.rgba(0, 0, 0, 0.9);
            ctx.beginPath();
            ctx.moveTo(L, H);
            ctx.lineTo(L, lowTop + R);
            ctx.arcTo(L, lowTop, L + R, lowTop, R);
            ctx.lineTo(N - R, lowTop);
            ctx.arcTo(N, lowTop, N, lowTop - R, R);
            ctx.lineTo(N, upTop + R);
            ctx.arcTo(N, upTop, N + R, upTop, R);
            ctx.lineTo(W, upTop);
            ctx.lineTo(W, H);
            ctx.closePath();
            ctx.fill();
        }
    }
    Column {
        visible: attract.devName !== ""
        x: 1197 * attract.u
        y: 870 * attract.u
        width: 255 * attract.u
        spacing: 4 * attract.u
        Text {
            text: "MADE BY"
            color: S.muted
            font.family: attract.fonts.pixel
            font.pixelSize: 24 * attract.u
            font.letterSpacing: 1 * attract.u
        }
        Text {
            width: parent.width
            text: attract.devName
            color: S.fg
            font.family: attract.fonts.display
            font.italic: true
            font.pixelSize: 38 * attract.u
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 20 * attract.u
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            text: S.extra(attract.showGame, "url")
            visible: text !== ""
            color: S.muted
            font.family: attract.fonts.pixel
            font.pixelSize: 20 * attract.u
            elide: Text.ElideRight
        }
    }
    Rectangle {
        visible: attract.qrSrc !== ""
        x: parent.width - 332 * attract.u
        y: 714 * attract.u
        width: 266 * attract.u
        height: 266 * attract.u
        color: "#ffffff"
        Image {
            anchors.fill: parent
            anchors.margins: 4 * attract.u
            source: attract.qrSrc
            fillMode: Image.PreserveAspectFit
            smooth: false
        }
    }

    // ---- blinking prompt ----
    Text {
        id: prompt
        x: 196 * attract.u
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 120 * attract.u
        text: "FREE PLAY  -  PUSH ANY BUTTON"
        color: S.fg
        font.family: attract.fonts.pixel
        font.pixelSize: 40 * attract.u
        font.letterSpacing: 1.5 * attract.u

        SequentialAnimation on opacity {
            running: attract.active
            loops: Animation.Infinite
            NumberAnimation { to: 0.15; duration: 1500 }
            NumberAnimation { to: 1.0;  duration: 1500 }
        }
    }
}
