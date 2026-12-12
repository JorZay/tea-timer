pragma Singleton

import QtQuick
import org.kde.notification

import ".." as Ui
import "../../code/tea.js" as Tea

// One per plasmashell: every instance of the widget (desktop, panels, other
// screens) shows this session, rings this bell and edits these teas.
// Each instance keeps a copy in its own settings (see main.qml); at startup
// the newest copy wins.
QtObject {
    id: shared

    // The shared settings, as stored: { key: value } for Tea.sharedKeys()
    property var config: null
    // Set when an instance should copy the shared state into its settings
    signal saved()

    readonly property var lastUsed: Tea.parseLastUsed(config ? config.lastUsed : "")
    // Most recently used first
    readonly property var teas: config ? Tea.byLastUsed(Tea.parseTeas(config.teas), lastUsed) : []
    readonly property var session: config ? Tea.parseSession(config.session) : null
    readonly property int vessel: Tea.vesselOf(config ? config.vessel : 100)
    readonly property url teaIcon: Qt.resolvedUrl("../../icons/cha.svg")

    property real now: Date.now()
    // An infusion is over and nobody has reacted to it yet
    property bool alerting: false

    readonly property bool running: session !== null && session.state === "running"
    readonly property bool steeping: session !== null && Tea.isSteeping(session)
    readonly property real remaining: session ? Tea.remainingMs(session, now) : 0
    readonly property string clock: Tea.formatClock(remaining)

    // An instance's copy of the settings, when it starts
    function join(copy) {
        const chosen = Tea.newer(config, copy);
        if (chosen === config) {
            return;
        }
        config = chosen;
        saved();
        const restored = session;
        // Ended long before Plasma came back: too late to ring
        if (restored && running && Date.now() - restored.deadline > 60000) {
            finish(true);
        }
    }

    // Settings changed in an instance's settings dialog
    function offer(copy) {
        if (!config) {
            return;
        }
        const changes = Tea.differences(config, copy, Tea.sharedKeys().filter(key => key !== "session" && key !== "lastUsed" && key !== "changed"));
        if (changes) {
            change(changes);
        }
    }

    function change(fields) {
        config = Object.assign({}, config, fields, { changed: Date.now() });
        saved();
    }

    function setVessel(ml) {
        if (Tea.vesselOf(ml) === ml && ml !== vessel) {
            change({ vessel: ml });
        }
    }

    function update(next) {
        now = Date.now();
        change({ session: next ? JSON.stringify(next) : "" });
    }

    function acknowledge() {
        alerting = false;
        bell.silence();
        notification.close();
    }

    function open(tea) {
        acknowledge();
        now = Date.now();
        change({
            lastUsed: JSON.stringify(Tea.markUsed(lastUsed, tea.id, Date.now(), teas)),
            session: JSON.stringify(Tea.newSession(tea))
        });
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

    // i18n comes from each widget's context, which a singleton may not have
    function tr(text, ...args) {
        return typeof i18n === "function" ? i18n(text, ...args)
            : text.replace(/%(\d)/g, (match, n) => args[n - 1]);
    }

    function finish(silent) {
        const finished = session.current + 1;
        update(Tea.finish(session));
        if (silent) {
            return;
        }
        alerting = true;
        if (config.soundEnabled) {
            bell.ring();
        }
        if (config.showNotification) {
            const done = session.state === "done";
            notification.title = tr("%1: infusion %2 is ready", session.name, finished);
            notification.text = done
                ? tr("That was the last infusion.")
                : tr("Next: infusion %1, %2", session.current + 1, Tea.formatDuration(session.steeps[session.current]));
            notification.actions = done ? [] : [startNext];
            notification.sendEvent();
        }
    }

    readonly property Timer ticker: Timer {
        interval: 100
        repeat: true
        running: shared.running
        triggeredOnStart: true
        onTriggered: {
            shared.now = Date.now();
            if (shared.now >= shared.session.deadline) {
                shared.finish(false);
            }
        }
    }

    readonly property Ui.Bell bell: Ui.Bell {
        file: shared.config ? shared.config.soundFile : ""
        volume: shared.config ? shared.config.soundVolume : 80
        repeats: shared.config ? shared.config.soundRepeats : 1
    }

    readonly property Notification notification: Notification {
        componentName: "plasma_workspace"
        eventId: "notification"
        // A path is also accepted here, but not a file: URL
        iconName: shared.teaIcon.toString().replace(/^file:\/\//, "")
        urgency: Notification.HighUrgency
        autoDelete: false
    }

    readonly property NotificationAction startNext: NotificationAction {
        label: shared.tr("Start Next Infusion")
        onActivated: {
            if (shared.session && shared.session.state === "ready") {
                shared.start();
            }
        }
    }
}
