import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasmoid

PlasmaExtras.Representation {
    id: full

    required property var plasmoidItem
    readonly property var session: plasmoidItem.session

    Layout.minimumWidth: Kirigami.Units.gridUnit * 16
    Layout.minimumHeight: Kirigami.Units.gridUnit * 20
    Layout.preferredWidth: Kirigami.Units.gridUnit * 18
    Layout.preferredHeight: Kirigami.Units.gridUnit * 24

    collapseMarginsHint: true

    header: PlasmaExtras.PlasmoidHeading {
        RowLayout {
            anchors.fill: parent

            PlasmaComponents.ToolButton {
                visible: full.session !== null
                icon.name: "go-previous-symbolic"
                text: i18n("End session and choose another tea")
                display: PlasmaComponents.AbstractButton.IconOnly
                onClicked: full.plasmoidItem.close()
                PlasmaComponents.ToolTip.text: text
                PlasmaComponents.ToolTip.visible: hovered
                PlasmaComponents.ToolTip.delay: Kirigami.Units.toolTipDelay
            }

            Seal {
                visible: !full.session
                Layout.leftMargin: Kirigami.Units.smallSpacing
                Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
                Layout.preferredWidth: Kirigami.Units.iconSizes.smallMedium
                fontFamily: full.plasmoidItem.serif
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                PlasmaExtras.Heading {
                    Layout.fillWidth: true
                    level: 3
                    font.family: full.plasmoidItem.serif
                    text: full.session ? full.session.name : i18n("Tea timer")
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                }
                PlasmaComponents.Label {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: {
                        if (!full.session) {
                            return "";
                        }
                        const parts = [];
                        if (full.session.subtitle) {
                            parts.push(full.session.subtitle);
                        }
                        if (full.session.temperature) {
                            parts.push(i18nc("degrees Celsius", "%1 °C", full.session.temperature));
                        }
                        return parts.join(" · ");
                    }
                    textFormat: Text.PlainText
                    font: Kirigami.Theme.smallFont
                    elide: Text.ElideRight
                    opacity: 0.7
                }
            }

            PlasmaComponents.ToolButton {
                icon.name: "configure"
                text: i18n("Configure teas…")
                display: PlasmaComponents.AbstractButton.IconOnly
                onClicked: Plasmoid.internalAction("configure").trigger()
                PlasmaComponents.ToolTip.text: text
                PlasmaComponents.ToolTip.visible: hovered
                PlasmaComponents.ToolTip.delay: Kirigami.Units.toolTipDelay
            }
        }
    }

    contentItem: Item {
        Mountains {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: Math.min(parent.height * 0.35, parent.width * 0.4)
            color: Kirigami.Theme.textColor
        }
        Loader {
            id: content
            anchors.fill: parent
            focus: true
            sourceComponent: full.session ? sessionView : teaList
            // Starting a session hands the keys to it
            onLoaded: {
                if (full.session) {
                    item.forceActiveFocus();
                }
            }
        }
    }

    Component {
        id: teaList
        TeaList {
            teas: full.plasmoidItem.teas
            icon: full.plasmoidItem.teaIcon
            fontFamily: full.plasmoidItem.serif
            onChosen: tea => full.plasmoidItem.open(tea)
        }
    }

    // Each time the popup opens: a new search on the list, or the keys to the session
    Connections {
        target: full.plasmoidItem
        function onExpandedChanged() {
            if (!full.plasmoidItem.expanded || !content.item) {
                return;
            }
            if (full.session) {
                content.item.forceActiveFocus();
            } else {
                content.item.focusSearch();
            }
        }
    }

    Component {
        id: sessionView
        SessionView {
            plasmoidItem: full.plasmoidItem
        }
    }
}
