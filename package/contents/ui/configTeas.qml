import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami

import "../code/tea.js" as Tea

KCM.ScrollViewKCM {
    id: page

    property string cfg_teas
    // What this page last wrote, to tell its own changes from outside ones
    property string written

    onCfg_teasChanged: load()
    Component.onCompleted: load()

    function load() {
        if (cfg_teas === written) {
            return;
        }
        written = cfg_teas;
        teaModel.clear();
        for (const tea of Tea.parseTeas(cfg_teas)) {
            teaModel.append({ teaId: tea.id, name: tea.name, subtitle: tea.subtitle, temperature: tea.temperature ? String(tea.temperature) : "", steeps: Tea.formatSteeps(tea.steeps), valid: JSON.stringify(tea.steeps) });
        }
    }

    function store() {
        const teas = [];
        for (let i = 0; i < teaModel.count; i++) {
            const row = teaModel.get(i);
            // A row is left out until it has a first valid list of times; after
            // that, text that is not valid leaves the last valid one in place
            if (row.valid) {
                teas.push({
                    id: row.teaId,
                    name: row.name.trim() || i18n("Unnamed tea"),
                    subtitle: row.subtitle.trim(),
                    // Text that is not a valid temperature counts as none
                    temperature: Tea.parseTemperature(row.temperature) || 0,
                    steeps: JSON.parse(row.valid)
                });
            }
        }
        written = JSON.stringify(teas);
        cfg_teas = written;
    }

    ListModel {
        id: teaModel
    }

    header: QQC2.Label {
        text: i18n("Write the time of each infusion in order, separated by commas: 5, 5, 10, 15, 1:30. Plain numbers are seconds; 1:30, 90s and 1m30s also work.")
        wrapMode: Text.Wrap
    }

    view: ListView {
        id: list
        model: teaModel
        clip: true
        reuseItems: false

        delegate: QQC2.ItemDelegate {
            id: row

            required property int index
            required property string name
            required property string subtitle
            required property string temperature
            required property string steeps

            readonly property var parsed: Tea.parseSteeps(steeps)

            width: ListView.view.width
            hoverEnabled: false
            down: false

            contentItem: GridLayout {
                columns: 3
                columnSpacing: Kirigami.Units.smallSpacing
                rowSpacing: Kirigami.Units.smallSpacing

                QQC2.TextField {
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 8
                    placeholderText: i18n("Title")
                    Accessible.name: placeholderText
                    Component.onCompleted: {
                        text = row.name;
                        if (row.name === "") {
                            forceActiveFocus();
                        }
                    }
                    onTextEdited: {
                        teaModel.setProperty(row.index, "name", text);
                        page.store();
                    }
                }
                QQC2.TextField {
                    Layout.fillWidth: true
                    placeholderText: i18n("5, 5, 10, 15, 20")
                    Accessible.name: i18n("Infusion times")
                    Component.onCompleted: text = row.steeps
                    onTextEdited: {
                        const steeps = Tea.parseSteeps(text).steeps;
                        teaModel.setProperty(row.index, "steeps", text);
                        if (steeps) {
                            teaModel.setProperty(row.index, "valid", JSON.stringify(steeps));
                        }
                        page.store();
                    }
                }
                RowLayout {
                    spacing: 0
                    QQC2.ToolButton {
                        icon.name: "go-up"
                        text: i18n("Move up")
                        display: QQC2.AbstractButton.IconOnly
                        enabled: row.index > 0
                        onClicked: {
                            teaModel.move(row.index, row.index - 1, 1);
                            page.store();
                        }
                    }
                    QQC2.ToolButton {
                        icon.name: "go-down"
                        text: i18n("Move down")
                        display: QQC2.AbstractButton.IconOnly
                        enabled: row.index < list.count - 1
                        onClicked: {
                            teaModel.move(row.index, row.index + 1, 1);
                            page.store();
                        }
                    }
                    QQC2.ToolButton {
                        icon.name: "edit-delete"
                        text: i18n("Remove")
                        display: QQC2.AbstractButton.IconOnly
                        onClicked: {
                            teaModel.remove(row.index);
                            page.store();
                        }
                    }
                }

                QQC2.TextField {
                    Layout.column: 0
                    Layout.row: 1
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 8
                    placeholderText: i18n("Subtitle (optional)")
                    Accessible.name: i18n("Subtitle")
                    Component.onCompleted: text = row.subtitle
                    onTextEdited: {
                        teaModel.setProperty(row.index, "subtitle", text);
                        page.store();
                    }
                }
                RowLayout {
                    Layout.column: 2
                    Layout.row: 1
                    spacing: Kirigami.Units.smallSpacing

                    QQC2.TextField {
                        id: temperatureField
                        Layout.preferredWidth: Kirigami.Units.gridUnit * 3.5
                        placeholderText: i18nc("suggested water temperature, optional", "Temp.")
                        Accessible.name: i18n("Suggested water temperature in °C")
                        horizontalAlignment: Text.AlignRight
                        inputMethodHints: Qt.ImhDigitsOnly
                        color: Tea.parseTemperature(text) === null ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.textColor
                        Component.onCompleted: text = row.temperature
                        onTextEdited: {
                            teaModel.setProperty(row.index, "temperature", text);
                            page.store();
                        }
                        QQC2.ToolTip.text: i18n("Suggested water temperature in °C, from 1 to 100; leave empty for none")
                        QQC2.ToolTip.visible: hovered || activeFocus
                        QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
                    }
                    QQC2.Label {
                        text: i18nc("degrees Celsius", "°C")
                    }
                }
                QQC2.Label {
                    Layout.column: 1
                    Layout.row: 1
                    Layout.fillWidth: true
                    font: Kirigami.Theme.smallFont
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    color: row.parsed.steeps || row.steeps === "" ? Kirigami.Theme.disabledTextColor : Kirigami.Theme.negativeTextColor
                    text: {
                        if (row.parsed.steeps) {
                            return i18np("%1 infusion", "%1 infusions", row.parsed.steeps.length)
                                + " · " + i18n("%1 in total", Tea.formatDuration(Tea.total(row.parsed.steeps)));
                        }
                        return row.steeps === "" ? i18n("Enter at least one time")
                            : row.parsed.error === "" ? i18n("There is an empty time between commas")
                            : i18n("“%1” is not a time", row.parsed.error);
                    }
                }
            }
        }

        Kirigami.PlaceholderMessage {
            anchors.centerIn: parent
            visible: list.count === 0
            text: i18n("No teas yet")
        }
    }

    footer: RowLayout {
        QQC2.Button {
            icon.name: "list-add"
            text: i18n("Add Tea")
            onClicked: {
                teaModel.append({ teaId: Tea.newTeaId(Date.now(), Math.random()), name: "", subtitle: "", temperature: "", steeps: "", valid: "" });
                list.positionViewAtEnd();
            }
        }
    }
}
