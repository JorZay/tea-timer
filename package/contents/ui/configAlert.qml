import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Dialogs
import QtQuick.Layouts
import org.kde.kcmutils as KCM
import org.kde.kirigami as Kirigami

KCM.SimpleKCM {
    id: page

    property alias cfg_soundEnabled: soundEnabled.checked
    property alias cfg_soundFile: soundFile.text
    property alias cfg_soundVolume: volume.value
    property alias cfg_soundRepeats: repeats.value
    property alias cfg_showNotification: showNotification.checked

    Bell {
        id: bell
        file: soundFile.text
        volume: volume.value
    }

    FileDialog {
        id: fileDialog
        title: i18n("Choose a Sound")
        currentFolder: "file:///usr/share/sounds"
        nameFilters: [i18n("Sound files (%1)", "*.oga *.ogg *.opus *.wav *.mp3 *.flac *.m4a"), i18n("All files (%1)", "*")]
        onAccepted: soundFile.text = decodeURIComponent(selectedFile.toString().replace(/^file:\/\//, ""))
    }

    Kirigami.FormLayout {
        QQC2.CheckBox {
            id: showNotification
            Kirigami.FormData.label: i18n("When an infusion is ready:")
            text: i18n("Show a notification")
        }
        QQC2.CheckBox {
            id: soundEnabled
            text: i18n("Ring")
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Sound:")
            enabled: soundEnabled.checked

            QQC2.TextField {
                id: soundFile
                Layout.preferredWidth: Kirigami.Units.gridUnit * 16
                placeholderText: i18n("Zen Tone High (built in)")
            }
            QQC2.Button {
                icon.name: "edit-undo"
                text: i18n("Use the built-in sound")
                display: QQC2.AbstractButton.IconOnly
                visible: soundFile.text !== ""
                onClicked: soundFile.text = ""
                QQC2.ToolTip.text: text
                QQC2.ToolTip.visible: hovered
            }
            QQC2.Button {
                icon.name: "document-open"
                text: i18n("Choose…")
                display: QQC2.AbstractButton.IconOnly
                onClicked: fileDialog.open()
                QQC2.ToolTip.text: text
                QQC2.ToolTip.visible: hovered
            }
            QQC2.Button {
                icon.name: bell.ringing ? "media-playback-stop" : "media-playback-start"
                text: bell.ringing ? i18n("Stop") : i18n("Test")
                onClicked: bell.ringing ? bell.silence() : bell.ring()
            }
        }
        QQC2.Label {
            visible: bell.failed
            text: i18n("This file cannot be played.")
            color: Kirigami.Theme.negativeTextColor
        }
        QQC2.Slider {
            id: volume
            Kirigami.FormData.label: i18n("Volume:")
            Layout.preferredWidth: Kirigami.Units.gridUnit * 16
            enabled: soundEnabled.checked
            from: 0
            to: 100
            stepSize: 5
        }
        QQC2.SpinBox {
            id: repeats
            Kirigami.FormData.label: i18n("Times to ring:")
            enabled: soundEnabled.checked
            from: 1
            to: 50
        }
    }
}
