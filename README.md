# Tea Infusions

A Plasma 6 widget that times the infusions of a tea session.

    kpackagetool6 -t Plasma/Applet -i package    # install
    kpackagetool6 -t Plasma/Applet -u package    # update, then log in again or restart plasmashell
    kpackagetool6 -t Plasma/Applet -r local.teatimer    # remove
    node --test    # tests for the session logic

- `package/contents/code/tea.js`: session logic, without any QML
- `package/contents/ui/main.qml`: timer, bell, notification and saved session
- `package/contents/ui/config*.qml`: settings pages
    tools/preview/preview.sh out.png    # render the popup to an image, without Plasma
