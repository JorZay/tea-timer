# Tea Infusions

A Plasma 6 widget that times the infusions of a tea session.

    kpackagetool6 -t Plasma/Applet -i package    # install
    kpackagetool6 -t Plasma/Applet -u package    # update, then log in again or restart plasmashell
    kpackagetool6 -t Plasma/Applet -r local.teatimer    # remove
    node --test    # tests for the session logic, import and export

- `package/contents/code/tea.js`: session logic, without any QML
- `package/contents/ui/main.qml`: timer, bell, notification and saved session
- `package/contents/ui/config*.qml`: settings pages
    tools/preview/preview.sh out.png    # render the popup to an image, without Plasma

Keys, while the popup is open (on the desktop, after a click on the widget):
in the tea list, type to search, Up and Down to move, Enter to choose; in a
session, Space starts, pauses and resumes, Left and Right go to the previous
or next infusion, and Esc cancels the infusion that is steeping.

Teas can be imported and exported as JSON from the Teas settings page.
The file looks like this; subtitle and temperature (°C) are optional:

    {"format": "tea-infusions", "version": 1, "teas": [
      {"id": "green", "name": "Green", "subtitle": "Spring picking", "temperature": 80, "steeps": [15, 15, 20]}
    ]}

A bare list of teas also imports, and so does an export of a tea app whose
teas list their times as "infusions": [{"duration": seconds}, ...].

The built-in alert sound is "Zen Tone High" by Alex_Jauk
(https://pixabay.com/sound-effects/film-special-effects-zen-tone-high-202554/),
used under the Pixabay Content License.
