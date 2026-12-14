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

    // ---- made by + QR (bottom right): a stepped black plate bleeding off the corner,
    // every edge padded by the same `pad`; sizes come from the content ----
    readonly property real pad: 40 * u
    readonly property real qrSize: 266 * u
    readonly property real blockX: width - 2 * pad - qrSize          // left edge of the QR block
    readonly property real blockY: height - 2 * pad - qrSize         // top edge of the QR block
    readonly property real textW: 232 * u
    // show just the site name: https://www.example.com/page -> example.com
    function domain(u) { return ("" + u).replace(/^[a-z]+:\/\//i, "").replace(/^www\./i, "").split("/")[0]; }
    readonly property real lowerX: blockX - textW - 2 * pad          // left edge of the "made by" block
    readonly property real lowerY: height - 2 * pad - madeBy.height  // top edge of the "made by" block
    readonly property string qrSrc: S.fileUrl(S.extra(showGame, "qr")) || "assets/qr-placeholder.png"
    readonly property string devName: showGame && showGame.developer ? S.upper(S.cleanDev(showGame.developer)) : ""

    Rectangle {
        x: attract.lowerX
        y: attract.lowerY
        width: attract.width - x + 80 * attract.u
        height: attract.height - y + 80 * attract.u
        color: "#000000"
    }
    Rectangle {
        x: attract.blockX
        y: attract.blockY
        width: attract.width - x + 80 * attract.u
        height: attract.height - y + 80 * attract.u
        color: "#000000"
    }

    Column {
        id: madeBy
        visible: attract.devName !== ""
        x: attract.lowerX + attract.pad
        y: attract.height - attract.pad - height
        width: attract.textW
        spacing: 6 * attract.u
        Text {
            text: "MADE BY"
            color: S.muted
            font.family: attract.fonts.pixel
            font.pixelSize: 24 * attract.u
            font.letterSpacing: 1 * attract.u
        }
        Text {
            width: parent.width
            height: 90 * attract.u
            verticalAlignment: Text.AlignVCenter
            text: attract.devName
            color: S.fg
            font.family: attract.fonts.display
            font.italic: true
            font.pixelSize: 38 * attract.u
            lineHeight: 0.95
            wrapMode: Text.WordWrap
            fontSizeMode: Text.Fit
            minimumPixelSize: 18 * attract.u
        }
        Text {
            width: parent.width
            text: attract.domain(S.extra(attract.showGame, "url"))
            visible: text !== ""
            color: S.muted
            font.family: attract.fonts.pixel
            font.pixelSize: 20 * attract.u
            elide: Text.ElideRight
        }
    }
    Rectangle {
        visible: attract.qrSrc !== ""
        x: attract.blockX + attract.pad
        y: attract.blockY + attract.pad
        width: attract.qrSize
        height: attract.qrSize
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
        y: attract.height - attract.pad - madeBy.height / 2 - height / 2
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
