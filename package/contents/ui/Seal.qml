import QtQuick

// A red seal, as stamped on paintings and tea wrappers
Rectangle {
    id: seal

    property string text: "茶"
    property string fontFamily

    implicitWidth: implicitHeight
    radius: height * 0.12
    color: "#c23a2b"

    Text {
        anchors.centerIn: parent
        text: seal.text
        color: "#fbf3e4"
        font.family: seal.fontFamily
        font.weight: Font.Bold
        font.pixelSize: seal.height * 0.72
    }
}
