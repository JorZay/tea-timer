import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

import "../code/tea.js" as Tea
import "shared"

PlasmoidItem {
    id: root

    // The session, the teas and the alert are the same in every instance
    readonly property var teas: Shared.teas
    readonly property url teaIcon: Shared.teaIcon
    // Oriental look: serif type and cinnabar ink
    readonly property string serif: "Noto Serif CJK SC"
    readonly property color cinnabar: "#c23a2b"

    readonly property var session: Shared.session
    readonly property bool alerting: Shared.alerting
    readonly property bool running: Shared.running
    readonly property bool steeping: Shared.steeping
    readonly property real remaining: Shared.remaining
    readonly property string clock: Shared.clock
    // ml
    readonly property int vessel: Shared.vessel

    function update(next) { Shared.update(next); }
    function acknowledge() { Shared.acknowledge(); }
    function open(tea) { Shared.open(tea); }
    function close() { Shared.close(); }
    function toggle() { Shared.toggle(); }
    function setVessel(ml) { Shared.setVessel(ml); }

    // This instance's settings, as a copy of the shared ones
    function copy() {
        const result = {};
        for (const key of Tea.sharedKeys()) {
            result[key] = Plasmoid.configuration[key];
        }
        return result;
    }

    property bool saving: false

    function save() {
        saving = true;
        for (const key of Tea.sharedKeys()) {
            if (Plasmoid.configuration[key] !== Shared.config[key]) {
                Plasmoid.configuration[key] = Shared.config[key];
            }
        }
        saving = false;
        Plasmoid.configuration.writeConfig();
    }

    // What the settings dialog can change; a change goes to every instance
    readonly property var settings: ({
        teas: Plasmoid.configuration.teas,
        soundEnabled: Plasmoid.configuration.soundEnabled,
        soundFile: Plasmoid.configuration.soundFile,
        soundVolume: Plasmoid.configuration.soundVolume,
        soundRepeats: Plasmoid.configuration.soundRepeats,
        showNotification: Plasmoid.configuration.showNotification
    })
    onSettingsChanged: {
        if (!saving) {
            Shared.offer(settings);
        }
    }

    Component.onCompleted: {
        Shared.join(copy());
        save();
    }

    Connections {
        target: Shared
        function onSaved() {
            root.save();
        }
    }

    Plasmoid.icon: teaIcon
    // NeedsAttention also brings back a hidden panel
    Plasmoid.status: alerting ? PlasmaCore.Types.NeedsAttentionStatus
        : steeping ? PlasmaCore.Types.ActiveStatus
        : PlasmaCore.Types.PassiveStatus

    toolTipMainText: !session ? i18n("Tea Infusions")
        : session.subtitle ? i18n("%1 · %2", session.name, session.subtitle)
        : session.name
    toolTipSubText: {
        if (!session) {
            return i18n("Choose a tea to begin");
        }
        const infusion = i18n("Infusion %1 of %2", session.current + 1, session.steeps.length);
        switch (session.state) {
        case "running": return i18n("%1: %2 left\nMiddle-click to pause", infusion, clock);
        case "paused": return i18n("%1: paused, %2 left\nMiddle-click to resume", infusion, clock);
        case "ready": return i18n("%1: %2\nMiddle-click to start", infusion, clock);
        default: return i18n("All infusions done");
        }
    }

    switchWidth: Kirigami.Units.gridUnit * 12
    switchHeight: Kirigami.Units.gridUnit * 14

    compactRepresentation: CompactRepresentation {
        plasmoidItem: root
    }
    fullRepresentation: FullRepresentation {
        plasmoidItem: root
    }
}
