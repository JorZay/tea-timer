import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.notification
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

import "../code/tea.js" as Tea

PlasmoidItem {
    id: root

    readonly property var lastUsed: Tea.parseLastUsed(Plasmoid.configuration.lastUsed)
    // Most recently used first
    readonly property var teas: Tea.byLastUsed(Tea.parseTeas(Plasmoid.configuration.teas), lastUsed)
    readonly property url gaiwan: Qt.resolvedUrl("../icons/gaiwan.svg")
    // Oriental look: serif type and cinnabar ink
    readonly property string serif: "Noto Serif CJK SC"
    readonly property color cinnabar: "#c23a2b"

    property var session: null
    property real now: Date.now()
    // An infusion is over and nobody has reacted to it yet
    property bool alerting: false

    readonly property bool running: session !== null && session.state === "running"
    readonly property bool steeping: session !== null && Tea.isSteeping(session)
    readonly property real remaining: session ? Tea.remainingMs(session, now) : 0
    readonly property string clock: Tea.formatClock(remaining)

    function update(next) {
        now = Date.now();
        session = next;
        Plasmoid.configuration.session = next ? JSON.stringify(next) : "";
        Plasmoid.configuration.writeConfig();
    }

    function acknowledge() {
        alerting = false;
        bell.silence();
        notification.close();
    }

    function open(tea) {
        acknowledge();
        Plasmoid.configuration.lastUsed = JSON.stringify(Tea.markUsed(lastUsed, tea.id, Date.now(), teas));
        update(Tea.newSession(tea));
    }

    function close() {
        acknowledge();
        update(null);
    }

    function start() {
        acknowledge();
        update(Tea.start(session, Date.now()));
    }

    function pause() {
        update(Tea.pause(session, Date.now()));
    }

    function toggle() {
        if (running) {
            pause();
        } else if (session && session.state !== "done") {
            start();
        }
    }

    function finish(silent) {
        const finished = session.current + 1;
        update(Tea.finish(session));
        if (silent) {
            return;
        }
        alerting = true;
        if (Plasmoid.configuration.soundEnabled) {
            bell.ring();
        }
        if (Plasmoid.configuration.showNotification) {
            const done = session.state === "done";
            notification.title = i18n("%1: infusion %2 is ready", session.name, finished);
            notification.text = done
                ? i18n("That was the last infusion.")
                : i18n("Next: infusion %1, %2", session.current + 1, Tea.formatDuration(session.steeps[session.current]));
            notification.actions = done ? [] : [startNext];
            notification.sendEvent();
        }
    }

    Component.onCompleted: {
        const saved = Tea.parseSession(Plasmoid.configuration.session);
        if (!saved) {
            return;
        }
        session = saved;
        // Ended long before Plasma came back: too late to ring
        if (running && Date.now() - saved.deadline > 60000) {
            finish(true);
        }
    }

    Timer {
        interval: 100
        repeat: true
        running: root.running
        triggeredOnStart: true
        onTriggered: {
            root.now = Date.now();
            if (root.now >= root.session.deadline) {
                root.finish(false);
            }
        }
    }

    Bell {
        id: bell
        file: Plasmoid.configuration.soundFile
        volume: Plasmoid.configuration.soundVolume
        repeats: Plasmoid.configuration.soundRepeats
    }

    Notification {
        id: notification
        componentName: "plasma_workspace"
        eventId: "notification"
        // A path is also accepted here, but not a file: URL
        iconName: root.gaiwan.toString().replace(/^file:\/\//, "")
        urgency: Notification.HighUrgency
        autoDelete: false
    }

    NotificationAction {
        id: startNext
        label: i18n("Start Next Infusion")
        onActivated: {
            if (root.session && root.session.state === "ready") {
                root.start();
            }
        }
    }

    Plasmoid.icon: gaiwan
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
