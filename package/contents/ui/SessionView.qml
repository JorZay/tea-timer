import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents

import "../code/tea.js" as Tea

ColumnLayout {
    id: view

    required property var plasmoidItem
    // Kept while the view is being unloaded, when the session is already null
    readonly property var session: plasmoidItem.session ?? Tea.newSession({ name: "", steeps: [1] })
    readonly property int pending: Tea.firstPending(session)
    readonly property bool done: session.state === "done"

    spacing: Kirigami.Units.largeSpacing

    Item {
        id: dial
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: Kirigami.Units.gridUnit * 7
        Layout.margins: Kirigami.Units.largeSpacing
        Layout.bottomMargin: 0

        readonly property real thickness: Kirigami.Units.smallSpacing * 1.5
        readonly property real radius: (Math.min(width, height) - thickness) / 2
        readonly property real fraction: view.done ? 0
            : Math.min(1, view.plasmoidItem.remaining / (view.session.steeps[view.session.current] * 1000))

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: Qt.alpha(Kirigami.Theme.textColor, 0.15)
                strokeWidth: dial.thickness
                fillColor: "transparent"
                PathAngleArc {
                    centerX: dial.width / 2
                    centerY: dial.height / 2
                    radiusX: dial.radius
                    radiusY: dial.radius
                    startAngle: 0
                    sweepAngle: 360
                }
            }
            ShapePath {
                strokeColor: dial.fraction > 0 ? Kirigami.Theme.highlightColor : "transparent"
                strokeWidth: dial.thickness
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathAngleArc {
                    centerX: dial.width / 2
                    centerY: dial.height / 2
                    radiusX: dial.radius
                    radiusY: dial.radius
                    startAngle: -90
                    sweepAngle: 360 * dial.fraction
                }
            }
        }

        ColumnLayout {
            anchors.centerIn: parent
            width: dial.radius * 1.6
            spacing: 0

            PlasmaComponents.Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: view.done ? i18n("Done") : view.plasmoidItem.clock
                textFormat: Text.PlainText
                font.pixelSize: Math.max(12, dial.radius * 0.5)
                font.features: { "tnum": 1 }
                opacity: view.session.state === "paused" ? 0.6 : 1
            }
            PlasmaComponents.Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: view.done
                    ? i18np("%1 infusion", "%1 infusions", view.session.steeps.length)
                    : i18n("Infusion %1 of %2", view.session.current + 1, view.session.steeps.length)
                textFormat: Text.PlainText
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 8
                opacity: 0.7
            }
        }
    }

    RowLayout {
        Layout.alignment: Qt.AlignHCenter

        PlasmaComponents.Button {
            visible: !view.done
            focus: true
            icon.name: view.plasmoidItem.running ? "media-playback-pause" : "media-playback-start"
            text: view.plasmoidItem.running ? i18n("Pause")
                : view.session.state === "paused" ? i18n("Resume")
                : i18n("Start")
            onClicked: view.plasmoidItem.toggle()
        }
        PlasmaComponents.Button {
            visible: view.plasmoidItem.steeping
            icon.name: "media-playback-stop"
            text: i18n("Cancel")
            onClicked: view.plasmoidItem.update(Tea.cancel(view.session))
        }
        PlasmaComponents.Button {
            visible: view.plasmoidItem.alerting
            icon.name: "notifications-disabled"
            text: i18n("Silence")
            onClicked: view.plasmoidItem.acknowledge()
        }
        PlasmaComponents.Button {
            visible: view.done
            icon.name: "list-add"
            text: i18n("One More")
            onClicked: view.plasmoidItem.update(Tea.addInfusion(view.session))
        }
        PlasmaComponents.Button {
            visible: view.done
            icon.source: view.plasmoidItem.gaiwan
            text: i18n("New Session")
            onClicked: view.plasmoidItem.close()
        }
    }

    // Only the current infusion; the arrows go to the previous or next one
    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: Kirigami.Units.smallSpacing

        readonly property bool movable: !view.plasmoidItem.steeping

        function go(index) {
            view.plasmoidItem.acknowledge();
            view.plasmoidItem.update(Tea.select(view.session, index));
        }

        PlasmaComponents.ToolButton {
            icon.name: "go-previous"
            text: i18n("Previous infusion")
            display: PlasmaComponents.AbstractButton.IconOnly
            enabled: parent.movable && !view.done && view.session.current > 0
            onClicked: parent.go(view.session.current - 1)
            PlasmaComponents.ToolTip.text: text
            PlasmaComponents.ToolTip.visible: hovered
            PlasmaComponents.ToolTip.delay: Kirigami.Units.toolTipDelay
        }

        PlasmaComponents.Label {
            id: current
            readonly property int seconds: view.session.steeps[view.session.current] ?? 0
            readonly property bool changed: view.session.current < view.session.template.length
                && seconds !== view.session.template[view.session.current]

            Layout.minimumWidth: Kirigami.Units.gridUnit * 7
            horizontalAlignment: Text.AlignHCenter
            textFormat: Text.PlainText
            font.bold: changed
            font.features: { "tnum": 1 }
            opacity: view.done ? 0.5 : 1
            text: i18nc("infusion number · its time", "#%1 · %2", view.session.current + 1, Tea.formatDuration(seconds))
        }

        PlasmaComponents.ToolButton {
            icon.name: "go-next"
            text: i18n("Next infusion")
            display: PlasmaComponents.AbstractButton.IconOnly
            enabled: parent.movable && !view.done && view.session.current + 1 < view.session.steeps.length
            onClicked: parent.go(view.session.current + 1)
            PlasmaComponents.ToolTip.text: text
            PlasmaComponents.ToolTip.visible: hovered
            PlasmaComponents.ToolTip.delay: Kirigami.Units.toolTipDelay
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        Layout.margins: Kirigami.Units.largeSpacing
        Layout.topMargin: 0
        spacing: Kirigami.Units.smallSpacing
        enabled: view.pending < view.session.steeps.length

        PlasmaComponents.Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            textFormat: Text.PlainText
            opacity: 0.7
            text: {
                const last = view.session.steeps.length;
                const first = view.pending + 1;
                return first > last ? i18n("No infusions left to adjust")
                    : first === last ? i18n("Adjust infusion %1", last)
                    : i18n("Adjust infusions %1 to %2", first, last);
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Kirigami.Units.smallSpacing

            Repeater {
                model: [-5, -1, 1, 5]

                PlasmaComponents.Button {
                    required property int modelData
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 2.8
                    text: (modelData > 0 ? "+" : "−") + Math.abs(modelData) + "s"
                    enabled: Tea.canAdjust(view.session, modelData)
                    onClicked: view.plasmoidItem.update(Tea.adjust(view.session, modelData))
                }
            }

            PlasmaComponents.ToolButton {
                icon.name: "edit-undo"
                text: i18n("Back to the template's times")
                display: PlasmaComponents.AbstractButton.IconOnly
                enabled: Tea.canReset(view.session)
                onClicked: view.plasmoidItem.update(Tea.reset(view.session))
                PlasmaComponents.ToolTip.text: text
                PlasmaComponents.ToolTip.visible: hovered
                PlasmaComponents.ToolTip.delay: Kirigami.Units.toolTipDelay
            }
        }
    }
}
