import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import org.kde.kirigami as Kirigami
import "../code/tea.js" as Tea

Window {
    id: win
    width: 1280; height: 520; visible: true
    color: Kirigami.Theme.backgroundColor

    readonly property var teas: Tea.parseTeas(JSON.stringify([
        { id: "a", name: "Green", subtitle: "Spring picking", temperature: 80, steeps: [15, 15, 20, 30, 45] },
        { id: "b", name: "Pu-erh", subtitle: "Aged cake", temperature: 95, dose: 5.5, steeps: [5, 5, 10] },
        { id: "c", name: "White", subtitle: "Silver tips", temperature: 85, steeps: [20, 20, 30] },
        { id: "d", name: "Oolong", subtitle: "Rolled leaf", temperature: 95, steeps: [10, 10, 15] }]))

    component Stub: QtObject {
        property var session: null
        property var teas: win.teas
        property url teaIcon: Qt.resolvedUrl("../icons/cha.svg")
        property bool expanded: true
        property bool alerting: false
        property string serif: "Noto Serif CJK SC"
        property color cinnabar: "#c23a2b"
        readonly property bool running: session !== null && session.state === "running"
        readonly property bool steeping: session !== null && Tea.isSteeping(session)
        property real remaining: 0
        property int vessel: 120
        readonly property string clock: Tea.formatClock(remaining)
        function update(s) {} function acknowledge() {} function toggle() {} function close() {} function open(t) {} function setVessel(ml) {}
    }

    Row {
        id: row
        spacing: 20; padding: 20
        Repeater {
            model: [null,
                Object.assign(Tea.newSession(win.teas[1]), { current: 2, state: "running", deadline: 1e15 }),
                Object.assign(Tea.newSession(win.teas[1]), { current: 1, state: "ready" }),
                Object.assign(Tea.newSession(win.teas[0]), { current: 3, state: "done" })]
            Rectangle {
                required property var modelData
                required property int index
                width: index === 2 ? 480 : 300; height: 480
                color: Kirigami.Theme.backgroundColor
                border.color: Qt.alpha(Kirigami.Theme.textColor, 0.2)
                FullRepresentation {
                    anchors.fill: parent
                    plasmoidItem: Stub { session: modelData; remaining: modelData ? 9400 : 0 }
                }
            }
        }
    }

    Timer {
        interval: 1500; running: true
        onTriggered: row.grabToImage(r => { r.saveToFile(Qt.application.arguments[Qt.application.arguments.length - 1]); Qt.quit(); })
    }
}
