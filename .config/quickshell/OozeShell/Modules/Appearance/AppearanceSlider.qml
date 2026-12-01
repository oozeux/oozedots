// AppearanceSlider.qml — APPEARANCE

import QtQuick
import "../../COMMON"

Item {
    id: sliderRoot

    // ─── Propiedades ───────────────────────────────────────────

    property string label: ""
    property string keyName: ""

    property real minValue: 0
    property real maxValue: 100
    property real stepValue: 1
    property int decimals: 0

    property real value: 0
    property real sliderValue: value

    readonly property bool dragging: dragArea.pressed
    readonly property real ratio: Math.min(1, Math.max(0, (sliderValue - minValue) / Math.max(0.0001, maxValue - minValue)))

    property real lastPreview: NaN
    property bool awaitingSync: false

    property var colors: ({
        accent: "#4a90d9",
        text: "#e1e2e8",
        subtext: "#8e9ab0",
        track: "#232530"
    })

    // ─── Señales ───────────────────────────────────────────────

    signal previewChanged(string key, real value)
    signal committed(string key, real value)

    // ─── Dimensiones ───────────────────────────────────────────

    readonly property int trackHeight: 10
    readonly property int handleSize: 24
    implicitHeight: 64

    // ─── Sincronización con el estado externo ──────────────────

    function sameValue(a, b) {
        return Math.abs(a - b) < Math.max(0.0001, stepValue / 2)
    }

    function adoptExternal() {
        sliderValue = value
        lastPreview = NaN
        awaitingSync = false
    }

    onValueChanged: {
        if (dragging || valueBox.editing || keyCommit.running) return
        if (awaitingSync) {
            if (sameValue(value, sliderValue)) {
                awaitingSync = false
                settle.stop()
            }
            return
        }
        sliderValue = value
    }

    Timer {
        id: settle
        interval: 700
        onTriggered: {
            if (!sliderRoot.dragging && !valueBox.editing && !keyCommit.running)
                sliderRoot.adoptExternal()
        }
    }

    // ─── Cálculo de valores ────────────────────────────────────

    function clamp(v) {
        return Math.min(maxValue, Math.max(minValue, v))
    }

    function snap(v) {
        const stepped = Math.round((v - minValue) / stepValue) * stepValue + minValue
        return parseFloat(clamp(stepped).toFixed(decimals))
    }

    function fromX(x) {
        const usable = Math.max(1, track.width - handleSize)
        const r = Math.min(1, Math.max(0, (x - handleSize / 2) / usable))
        return snap(minValue + r * (maxValue - minValue))
    }

    function setSliderValue(v) {
        const newValue = snap(v)
        sliderValue = newValue
        if (newValue !== lastPreview) {
            lastPreview = newValue
            previewChanged(keyName, newValue)
        }
    }

    function commitNow() {
        lastPreview = NaN
        awaitingSync = true
        settle.restart()
        committed(keyName, sliderValue)
    }

    function keyNudge(dir, t) {
        if (t && t !== dragArea) return false
        setSliderValue(sliderValue + dir * stepValue)
        keyCommit.restart()
        return true
    }

    Timer {
        id: keyCommit
        interval: 350
        onTriggered: sliderRoot.commitNow()
    }

    // ─── Contenido ─────────────────────────────────────────────

    Column {
        anchors.fill: parent
        spacing: 8

        Row {
            width: parent.width

            Text {
                text: sliderRoot.label
                color: sliderRoot.colors.text
                font.pixelSize: Theme.fs(14)
                font.family: Theme.fontFamily
                verticalAlignment: Text.AlignVCenter
                width: parent.width - valueBox.implicitWidth - 8
                elide: Text.ElideRight
            }

            Item {
                id: valueBox

                implicitWidth: Math.max(valueText.implicitWidth, valueInput.implicitWidth, 44)
                implicitHeight: Math.max(valueText.implicitHeight, valueInput.implicitHeight)

                property bool editing: false

                Text {
                    id: valueText

                    visible: !valueBox.editing
                    anchors.right: parent.right
                    text: sliderRoot.sliderValue.toFixed(sliderRoot.decimals)
                    color: sliderRoot.dragging ? sliderRoot.colors.accent : sliderRoot.colors.subtext
                    font.pixelSize: Theme.fs(14)
                    font.bold: sliderRoot.dragging
                    font.family: Theme.fontFamily

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        cursorShape: Qt.IBeamCursor
                        onClicked: {
                            valueInput.text = sliderRoot.sliderValue.toFixed(sliderRoot.decimals)
                            valueBox.editing = true
                            valueInput.forceActiveFocus()
                            valueInput.selectAll()
                        }
                    }
                }

                TextInput {
                    id: valueInput

                    visible: valueBox.editing
                    anchors.right: parent.right
                    width: Math.max(implicitWidth, 44)
                    color: sliderRoot.colors.text
                    font.pixelSize: Theme.fs(14)
                    font.family: Theme.fontFamily
                    horizontalAlignment: Text.AlignRight
                    selectByMouse: true
                    inputMethodHints: Qt.ImhFormattedNumbersOnly
                    validator: DoubleValidator {
                        bottom: sliderRoot.minValue
                        top: sliderRoot.maxValue
                        decimals: sliderRoot.decimals
                        notation: DoubleValidator.StandardNotation
                    }

                    function commitTyped() {
                        if (!valueBox.editing) return
                        const parsed = parseFloat(valueInput.text.replace(",", "."))
                        valueBox.editing = false
                        if (isNaN(parsed)) return
                        sliderRoot.setSliderValue(parsed)
                        sliderRoot.commitNow()
                    }

                    Keys.onReturnPressed: valueInput.commitTyped()
                    Keys.onEnterPressed: valueInput.commitTyped()
                    Keys.onEscapePressed: valueBox.editing = false
                    onActiveFocusChanged: if (!activeFocus) valueInput.commitTyped()
                }
            }
        }

        Item {
            id: track

            width: parent.width
            height: sliderRoot.handleSize

            Rectangle {
                id: rail

                width: parent.width
                height: sliderRoot.trackHeight
                anchors.verticalCenter: parent.verticalCenter
                radius: Theme.rad(height / 2)
                color: sliderRoot.colors.track

                Rectangle {
                    id: fill

                    anchors.left: parent.left
                    height: parent.height
                    radius: Theme.rad(height / 2)
                    color: sliderRoot.colors.accent
                    width: sliderRoot.handleSize / 2 + sliderRoot.ratio * (track.width - sliderRoot.handleSize)

                    Behavior on width {
                        enabled: !sliderRoot.dragging
                        NumberAnimation { duration: Theme.animDuration(120); easing.type: Easing.OutCubic }
                    }
                }
            }

            Rectangle {
                id: handle

                width: sliderRoot.handleSize
                height: sliderRoot.handleSize
                radius: Theme.rad(width / 2)
                color: "#ffffff"
                border.color: sliderRoot.colors.accent
                border.width: 3
                y: (track.height - height) / 2
                x: sliderRoot.ratio * (track.width - width)
                scale: sliderRoot.dragging ? 1.12 : 1

                Behavior on x {
                    enabled: !sliderRoot.dragging
                    NumberAnimation { duration: Theme.animDuration(120); easing.type: Easing.OutCubic }
                }
                Behavior on scale {
                    NumberAnimation { duration: Theme.animDuration(100) }
                }
            }

            MouseArea {
                id: dragArea

                anchors.fill: parent
                anchors.topMargin: -10
                anchors.bottomMargin: -10
                preventStealing: true
                cursorShape: Qt.PointingHandCursor

                function posX(mouse) {
                    return mapToItem(track, mouse.x, mouse.y).x
                }

                onPressed: mouse => {
                    keyCommit.stop()
                    settle.stop()
                    sliderRoot.awaitingSync = false
                    sliderRoot.setSliderValue(sliderRoot.fromX(posX(mouse)))
                }

                onPositionChanged: mouse => {
                    if (!pressed) return
                    sliderRoot.setSliderValue(sliderRoot.fromX(posX(mouse)))
                }

                onReleased: mouse => {
                    sliderRoot.setSliderValue(sliderRoot.fromX(posX(mouse)))
                    sliderRoot.commitNow()
                }

                onCanceled: {
                    sliderRoot.commitNow()
                }
            }
        }
    }
}
