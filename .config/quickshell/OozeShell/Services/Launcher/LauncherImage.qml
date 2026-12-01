// LauncherImage.qml — LAUNCHER

import QtQuick
import "../../COMMON"

Item {
    id: root

    // ─── Propiedades ───────────────────────────────────────────

    property url source: ""
    property string fit: "crop"
    property real posX: 50
    property real posY: 50
    property real zoom: 100
    property int maxHeight: 1200

    readonly property int status: img.status

    signal failed()

    clip: true

    // ─── Geometría ─────────────────────────────────────────────

    readonly property real natW: Math.max(1, img.implicitWidth)
    readonly property real natH: Math.max(1, img.implicitHeight)
    readonly property real baseScale: {
        const sx = root.width / root.natW
        const sy = root.height / root.natH
        return root.fit === "fit" ? Math.min(sx, sy) : Math.max(sx, sy)
    }
    readonly property real zoomK: Math.max(0.1, root.zoom / 100)
    readonly property real drawW: root.fit === "stretch" ? root.width * root.zoomK : root.natW * root.baseScale * root.zoomK
    readonly property real drawH: root.fit === "stretch" ? root.height * root.zoomK : root.natH * root.baseScale * root.zoomK

    // ─── Imagen ────────────────────────────────────────────────

    Image {
        id: img

        width: root.drawW
        height: root.drawH
        x: (root.width - width) * Math.max(0, Math.min(100, root.posX)) / 100
        y: (root.height - height) * Math.max(0, Math.min(100, root.posY)) / 100

        source: root.source
        fillMode: Image.Stretch
        asynchronous: true
        smooth: true
        sourceSize.height: root.maxHeight
        opacity: status === Image.Ready ? 1.0 : 0.0

        Behavior on opacity { NumberAnimation { duration: Theme.animDuration(400) } }
        onStatusChanged: if (status === Image.Error) root.failed()
    }
}
