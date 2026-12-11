import QtQuick
import QtQuick.Layouts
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

    // Previous or next infusion, not while one is steeping
    function canGo(index) {
        return !plasmoidItem.steeping && !done && index >= 0 && index < session.steeps.length;
    }

    function go(index) {
        if (canGo(index)) {
            plasmoidItem.acknowledge();
            plasmoidItem.update(Tea.select(session, index));
        }
    }

    spacing: Kirigami.Units.largeSpacing

    // The view holds the keyboard focus; its buttons take it only with Tab,
    // so a click leaves Space to start and pause
    focus: true
    Keys.onSpacePressed: plasmoidItem.toggle()
    Keys.onLeftPressed: go(session.current - 1)
    Keys.onRightPressed: go(session.current + 1)
    // Otherwise Esc closes the popup, as before
    Keys.onEscapePressed: event => {
        if (plasmoidItem.steeping) {
            plasmoidItem.update(Tea.cancel(session));
        } else {
            event.accepted = false;
        }
    }

    // On the desktop, a click on the widget gives it the keys
    TapHandler {
        onTapped: view.forceActiveFocus()
    }

    Item {
        id: dial
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: Kirigami.Units.gridUnit * 7
        Layout.margins: Kirigami.Units.largeSpacing
        Layout.bottomMargin: 0

        readonly property real thickness: Kirigami.Units.smallSpacing * 2.5
        readonly property real radius: (Math.min(width, height) - thickness * 1.2) / 2
        readonly property real fraction: view.done ? 0
            : Math.min(1, view.plasmoidItem.remaining / (view.session.steeps[view.session.current] * 1000))

        // The whole infusion, faint, as an open ensō
        Brush {
            anchors.fill: parent
            radius: dial.radius
            thickness: dial.thickness
            color: Qt.alpha(Kirigami.Theme.textColor, 0.12)
            startAngle: -78
            sweep: 336
            tail: 0.3
        }
        // What is left of it, in cinnabar
        Brush {
            anchors.fill: parent
            radius: dial.radius
            thickness: dial.thickness
            color: view.plasmoidItem.cinnabar
            startAngle: -90
            sweep: 360 * dial.fraction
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
                font.family: view.plasmoidItem.serif
                font.weight: Font.Light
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
                font.family: view.plasmoidItem.serif
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 8
                opacity: 0.7
            }
        }
    }

    RowLayout {
        Layout.alignment: Qt.AlignHCenter

        PlasmaComponents.Button {

            focusPolicy: Qt.TabFocus
            visible: !view.done
            icon.name: view.plasmoidItem.running ? "media-playback-pause" : "media-playback-start"
            text: view.plasmoidItem.running ? i18n("Pause")
                : view.session.state === "paused" ? i18n("Resume")
                : i18n("Start")
            onClicked: view.plasmoidItem.toggle()
        }
        PlasmaComponents.Button {
            focusPolicy: Qt.TabFocus
            visible: view.plasmoidItem.steeping
            icon.name: "media-playback-stop"
            text: i18n("Cancel")
            onClicked: view.plasmoidItem.update(Tea.cancel(view.session))
        }
        PlasmaComponents.Button {
            focusPolicy: Qt.TabFocus
            visible: view.plasmoidItem.alerting
            icon.name: "notifications-disabled"
            text: i18n("Silence")
            onClicked: view.plasmoidItem.acknowledge()
        }
        PlasmaComponents.Button {
            focusPolicy: Qt.TabFocus
            visible: view.done
            icon.name: "list-add"
            text: i18n("One More")
            onClicked: view.plasmoidItem.update(Tea.addInfusion(view.session))
        }
        PlasmaComponents.Button {
            focusPolicy: Qt.TabFocus
            visible: view.done
            icon.source: view.plasmoidItem.teaIcon
            icon.color: Kirigami.Theme.textColor
            text: i18n("New Session")
            onClicked: view.plasmoidItem.close()
        }
    }

    // Only the current infusion; the arrows go to the previous or next one
    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: Kirigami.Units.smallSpacing

        PlasmaComponents.ToolButton {

            focusPolicy: Qt.TabFocus
            icon.name: "go-previous"
            text: i18n("Previous infusion")
            display: PlasmaComponents.AbstractButton.IconOnly
            enabled: view.canGo(view.session.current - 1)
            onClicked: view.go(view.session.current - 1)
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
            font.family: view.plasmoidItem.serif
            font.features: { "tnum": 1 }
            opacity: view.done ? 0.5 : 1
            text: i18nc("infusion number · its time", "#%1 · %2", view.session.current + 1, Tea.formatDuration(seconds))
        }

        PlasmaComponents.ToolButton {

            focusPolicy: Qt.TabFocus
            icon.name: "go-next"
            text: i18n("Next infusion")
            display: PlasmaComponents.AbstractButton.IconOnly
            enabled: view.canGo(view.session.current + 1)
            onClicked: view.go(view.session.current + 1)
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

                    focusPolicy: Qt.TabFocus
                    required property int modelData
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 2.8
                    text: (modelData > 0 ? "+" : "−") + Math.abs(modelData) + "s"
                    enabled: Tea.canAdjust(view.session, modelData)
                    onClicked: view.plasmoidItem.update(Tea.adjust(view.session, modelData))
                }
            }

            PlasmaComponents.ToolButton {

                focusPolicy: Qt.TabFocus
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
