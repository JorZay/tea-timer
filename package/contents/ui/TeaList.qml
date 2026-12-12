import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.extras as PlasmaExtras
import org.kde.plasma.plasmoid

import "../code/tea.js" as Tea

ColumnLayout {
    id: view

    // Most recently used first
    required property var teas
    required property string icon
    required property string fontFamily
    signal chosen(var tea)

    readonly property Kirigami.Action configureAction: Kirigami.Action {
        icon.name: "configure"
        text: i18n("Configure teas…")
        onTriggered: Plasmoid.internalAction("configure").trigger()
    }

    readonly property var shown: teas.filter(tea => Tea.matches(tea, search.text))

    function focusSearch() {
        search.text = "";
        search.forceActiveFocus();
    }

    function choose(index) {
        if (index >= 0 && index < shown.length) {
            chosen(shown[index]);
        }
    }

    spacing: 0

    PlasmaExtras.SearchField {
        id: search
        Layout.fillWidth: true
        Layout.margins: Kirigami.Units.smallSpacing
        visible: view.teas.length > 0
        placeholderText: i18n("Search teas…")
        focus: true
        onTextChanged: list.currentIndex = text === "" ? -1 : 0
        onAccepted: view.choose(Math.max(0, list.currentIndex))
        Keys.onDownPressed: {
            list.forceActiveFocus();
            list.currentIndex = Math.min(Math.max(list.currentIndex, 0), list.count - 1);
        }
    }

    PlasmaComponents.ScrollView {
        Layout.fillWidth: true
        Layout.fillHeight: true

        ListView {
            id: list
            model: view.shown
            clip: true
            currentIndex: -1
            keyNavigationWraps: false
            highlight: PlasmaExtras.Highlight {}
            highlightMoveDuration: 0
            Keys.onReturnPressed: view.choose(currentIndex)
            Keys.onEnterPressed: view.choose(currentIndex)
            Keys.onUpPressed: {
                if (currentIndex <= 0) {
                    search.forceActiveFocus();
                } else {
                    decrementCurrentIndex();
                }
            }

            delegate: PlasmaComponents.ItemDelegate {
                id: item
                required property int index
                required property var modelData

                width: ListView.view.width
                padding: Kirigami.Units.largeSpacing
                onHoveredChanged: {
                    if (hovered) {
                        list.currentIndex = index;
                    }
                }
                onClicked: view.chosen(modelData)
                Accessible.name: modelData.subtitle ? modelData.name + ", " + modelData.subtitle : modelData.name

                contentItem: ColumnLayout {
                    spacing: 0
                    PlasmaComponents.Label {
                        Layout.fillWidth: true
                        text: item.modelData.name
                        textFormat: Text.PlainText
                        font.family: view.fontFamily
                        font.pixelSize: Kirigami.Theme.defaultFont.pixelSize * 1.1
                        elide: Text.ElideRight
                    }
                    PlasmaComponents.Label {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: item.modelData.subtitle
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        opacity: 0.85
                    }
                    PlasmaComponents.Label {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: [item.modelData.temperature ? i18nc("degrees Celsius", "%1 °C", item.modelData.temperature) : "",
                            item.modelData.dose ? i18nc("grams per 100 millilitres", "%1 g/100 ml", Tea.formatGrams(item.modelData.dose)) : ""]
                            .filter(part => part !== "").join(" · ")
                        textFormat: Text.PlainText
                        font: Kirigami.Theme.smallFont
                        opacity: 0.7
                        elide: Text.ElideRight
                    }
                }
            }

            PlasmaExtras.PlaceholderMessage {
                anchors.centerIn: parent
                width: parent.width - Kirigami.Units.gridUnit * 4
                visible: list.count === 0
                iconName: view.teas.length === 0 ? view.icon : "edit-none"
                text: view.teas.length === 0 ? i18n("No teas configured") : i18n("No teas match “%1”", search.text)
                helpfulAction: view.teas.length > 0 ? null : view.configureAction
            }
        }
    }
}
