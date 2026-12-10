import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

MouseArea {
    id: compact

    required property var plasmoidItem

    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property bool showClock: plasmoidItem.steeping
    readonly property int iconSize: Math.min(vertical ? width : height, Kirigami.Units.iconSizes.huge)

    Layout.minimumWidth: vertical ? 0 : grid.implicitWidth
    Layout.maximumWidth: vertical ? Infinity : Layout.minimumWidth
    Layout.minimumHeight: vertical ? grid.implicitHeight : 0
    Layout.maximumHeight: vertical ? Layout.minimumHeight : Infinity

    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
    hoverEnabled: true

    Accessible.role: Accessible.Button
    Accessible.name: plasmoidItem.toolTipMainText
    Accessible.description: plasmoidItem.toolTipSubText

    onClicked: mouse => {
        if (mouse.button === Qt.MiddleButton) {
            plasmoidItem.toggle();
            return;
        }
        if (plasmoidItem.alerting) {
            plasmoidItem.acknowledge();
        }
        plasmoidItem.expanded = !plasmoidItem.expanded;
    }

    Rectangle {
        anchors.fill: parent
        radius: Kirigami.Units.cornerRadius
        color: Kirigami.Theme.highlightColor
        visible: compact.plasmoidItem.alerting
        opacity: 0.5

        SequentialAnimation on opacity {
            running: compact.plasmoidItem.alerting && Kirigami.Units.longDuration > 0
            loops: Animation.Infinite
            NumberAnimation { from: 0.15; to: 0.7; duration: 600; easing.type: Easing.InOutSine }
            NumberAnimation { from: 0.7; to: 0.15; duration: 600; easing.type: Easing.InOutSine }
        }
    }

    GridLayout {
        id: grid
        anchors.centerIn: parent
        flow: compact.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
        rows: compact.vertical ? -1 : 1
        columns: compact.vertical ? 1 : -1
        rowSpacing: 0
        columnSpacing: Kirigami.Units.smallSpacing

        Kirigami.Icon {
            Layout.alignment: Qt.AlignCenter
            Layout.preferredWidth: compact.iconSize
            Layout.preferredHeight: compact.iconSize
            source: compact.plasmoidItem.teaIcon
            isMask: true
            color: Kirigami.Theme.textColor
            active: compact.containsMouse
        }

        PlasmaComponents.Label {
            Layout.alignment: Qt.AlignCenter
            // Fixed width, so that the panel does not move at every tick
            Layout.preferredWidth: compact.vertical ? compact.width : metrics.width + Kirigami.Units.smallSpacing
            visible: compact.showClock
            text: compact.plasmoidItem.clock
            textFormat: Text.PlainText
            horizontalAlignment: Text.AlignHCenter
            fontSizeMode: compact.vertical ? Text.HorizontalFit : Text.FixedSize
            minimumPixelSize: 6
            font.features: { "tnum": 1 }
            opacity: compact.plasmoidItem.running ? 1 : 0.6

            TextMetrics {
                id: metrics
                font: Kirigami.Theme.defaultFont
                text: compact.plasmoidItem.clock.replace(/\d/g, "0")
            }
        }
    }
}
