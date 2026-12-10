import QtQuick
import QtMultimedia

Item {
    id: bell

    // A path; empty for the built-in sound
    property string file
    property int volume: 100
    property int repeats: 1
    readonly property bool ringing: player.playbackState === MediaPlayer.PlayingState
    readonly property bool failed: player.error !== MediaPlayer.NoError

    function ring() {
        player.stop();
        player.play();
    }

    function silence() {
        player.stop();
    }

    MediaPlayer {
        id: player
        // Encoded by hand because a path may contain '#', '?' or '%'
        source: bell.file ? "file://" + bell.file.split("/").map(encodeURIComponent).join("/")
            : Qt.resolvedUrl("../sounds/zen-tone-high.mp3")
        loops: bell.repeats
        audioOutput: AudioOutput {
            volume: bell.volume / 100
        }
    }
}
