import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: i18n("Teas")
        icon: Qt.resolvedUrl("../icons/gaiwan.svg")
        source: "configTeas.qml"
    }
    ConfigCategory {
        name: i18n("Alert")
        icon: "preferences-desktop-notification-bell"
        source: "configAlert.qml"
    }
}
