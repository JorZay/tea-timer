import QtCore
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Dialogs as Dialogs
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as P5Support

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
            append(tea);
        }
    }

    function append(tea) {
        teaModel.append({
            teaId: tea.id,
            name: tea.name,
            subtitle: tea.subtitle,
            temperature: tea.temperature ? String(tea.temperature) : "",
            dose: tea.dose ? Tea.formatGrams(tea.dose) : "",
            steeps: Tea.formatSteeps(tea.steeps),
            valid: JSON.stringify(tea.steeps)
        });
    }

    // The teas as they would be saved, including changes not applied yet
    function current() {
        return Tea.parseTeas(JSON.stringify(collect()));
    }

    function store() {
        written = JSON.stringify(collect());
        cfg_teas = written;
    }

    function collect() {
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
                    // Likewise for the dose
                    dose: Tea.parseDose(row.dose) || 0,
                    steeps: JSON.parse(row.valid)
                });
            }
        }
        return teas;
    }

    // Import and export --------------------------------------------------

    // Teas read from a file, waiting for "Replace" or "Add"
    property var imported: []

    function localPath(url) {
        return decodeURIComponent(url.toString().replace(/^file:\/\//, ""));
    }

    function report(type, text) {
        message.type = type;
        message.text = text;
        message.visible = true;
    }

    function importFile(path) {
        shell.run("cat -- " + Tea.shellQuote(path), (code, out, err) => {
            if (code !== 0) {
                report(Kirigami.MessageType.Error, i18n("Could not read %1: %2", path, err.trim()));
                return;
            }
            const result = Tea.importTeas(out);
            if (result.error) {
                report(Kirigami.MessageType.Error,
                    result.error === "json" ? i18n("%1 is not a JSON file.", path)
                    : result.error === "format" ? i18n("%1 has no list of teas.", path)
                    : i18n("%1 has no tea with a name and valid times.", path));
                return;
            }
            imported = result.teas;
            importSkipped = result.skipped;
            if (teaModel.count === 0) {
                finishImport(true);
            } else {
                importChoice.open();
            }
        });
    }

    property int importSkipped: 0

    function finishImport(replace) {
        if (replace) {
            teaModel.clear();
        }
        const taken = new Set();
        for (let i = 0; i < teaModel.count; i++) {
            taken.add(teaModel.get(i).teaId);
        }
        for (const tea of imported) {
            const id = Tea.uniqueId(tea.id, taken);
            taken.add(id);
            append(Object.assign({}, tea, { id: id }));
        }
        store();
        report(importSkipped > 0 ? Kirigami.MessageType.Warning : Kirigami.MessageType.Positive,
            i18np("Imported 1 tea.", "Imported %1 teas.", imported.length)
            + (importSkipped > 0 ? " " + i18np("1 entry without a name or valid times was left out.", "%1 entries without a name or valid times were left out.", importSkipped) : "")
            + " " + i18n("Apply to keep the changes."));
        imported = [];
    }

    function exportFile(path) {
        const teas = current();
        shell.run("printf %s " + Tea.shellQuote(Tea.exportTeas(teas)) + " > " + Tea.shellQuote(path), (code, out, err) => {
            if (code !== 0) {
                report(Kirigami.MessageType.Error, i18n("Could not write %1: %2", path, err.trim()));
            } else {
                report(Kirigami.MessageType.Positive, i18np("Exported 1 tea to %2.", "Exported %1 teas to %2.", teas.length, path));
            }
        });
    }

    // Runs a shell command; QML cannot read or write files by itself
    P5Support.DataSource {
        id: shell
        engine: "executable"
        property var callbacks: ({})

        function run(command, callback) {
            callbacks[command] = callback;
            connectSource(command);
        }

        onNewData: (source, data) => {
            const callback = callbacks[source];
            delete callbacks[source];
            disconnectSource(source);
            if (callback) {
                callback(data["exit code"], data.stdout, data.stderr);
            }
        }
    }

    Dialogs.FileDialog {
        id: importDialog
        title: i18n("Import Teas")
        fileMode: Dialogs.FileDialog.OpenFile
        currentFolder: StandardPaths.writableLocation(StandardPaths.DocumentsLocation)
        nameFilters: [i18n("JSON files (%1)", "*.json"), i18n("All files (%1)", "*")]
        onAccepted: page.importFile(page.localPath(selectedFile))
    }

    Dialogs.FileDialog {
        id: exportDialog
        title: i18n("Export Teas")
        fileMode: Dialogs.FileDialog.SaveFile
        defaultSuffix: "json"
        currentFolder: StandardPaths.writableLocation(StandardPaths.DocumentsLocation)
        nameFilters: [i18n("JSON files (%1)", "*.json"), i18n("All files (%1)", "*")]
        onAccepted: page.exportFile(page.localPath(selectedFile))
    }

    Kirigami.PromptDialog {
        id: importChoice
        title: i18n("Import Teas")
        subtitle: i18np("The file has 1 tea. Replace your teas with it, or add it to them?",
            "The file has %1 teas. Replace your teas with them, or add them to yours?", page.imported.length)
        standardButtons: Kirigami.Dialog.Cancel
        customFooterActions: [
            Kirigami.Action {
                icon.name: "edit-paste"
                text: i18n("Replace")
                onTriggered: {
                    page.finishImport(true);
                    importChoice.close();
                }
            },
            Kirigami.Action {
                icon.name: "list-add"
                text: i18n("Add")
                onTriggered: {
                    page.finishImport(false);
                    importChoice.close();
                }
            }
        ]
        onRejected: page.imported = []
    }

    ListModel {
        id: teaModel
    }

    header: ColumnLayout {
        spacing: Kirigami.Units.smallSpacing

        Kirigami.InlineMessage {
            id: message
            Layout.fillWidth: true
            showCloseButton: true
            visible: false
        }
        QQC2.Label {
            Layout.fillWidth: true
            text: i18n("Write the time of each infusion in order, separated by commas: 5, 5, 10, 15, 1:30. Plain numbers are seconds; 1:30, 90s and 1m30s also work.")
            wrapMode: Text.Wrap
        }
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
            required property string dose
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
                    QQC2.TextField {
                        Layout.preferredWidth: Kirigami.Units.gridUnit * 3.5
                        Layout.leftMargin: Kirigami.Units.smallSpacing
                        placeholderText: i18nc("grams of tea per 100 ml, optional", "Dose")
                        Accessible.name: i18n("Grams of tea per 100 ml")
                        horizontalAlignment: Text.AlignRight
                        inputMethodHints: Qt.ImhFormattedNumbersOnly
                        color: Tea.parseDose(text) === null ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.textColor
                        Component.onCompleted: text = row.dose
                        onTextEdited: {
                            teaModel.setProperty(row.index, "dose", text);
                            page.store();
                        }
                        QQC2.ToolTip.text: i18n("Grams of tea per 100 ml of water, such as 5 or 5.5; leave empty for none")
                        QQC2.ToolTip.visible: hovered || activeFocus
                        QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
                    }
                    QQC2.Label {
                        text: i18nc("grams per 100 millilitres", "g/100 ml")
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
                teaModel.append({ teaId: Tea.newTeaId(Date.now(), Math.random()), name: "", subtitle: "", temperature: "", dose: "", steeps: "", valid: "" });
                list.positionViewAtEnd();
            }
        }
        Item {
            Layout.fillWidth: true
        }
        QQC2.Button {
            icon.name: "document-import"
            text: i18n("Import…")
            onClicked: importDialog.open()
        }
        QQC2.Button {
            icon.name: "document-export"
            text: i18n("Export…")
            enabled: list.count > 0
            onClicked: exportDialog.open()
        }
    }
}
