import QtQuick
import QtQuick.Shapes

// Far ink-wash mountains, in the text colour so they suit any theme
Shape {
    id: mountains

    property color color

    preferredRendererType: Shape.CurveRenderer

    // viewBox 0 0 300 100, scaled to the item
    transform: Scale { xScale: mountains.width / 300; yScale: mountains.height / 100 }

    ShapePath {
        strokeColor: "transparent"
        fillColor: Qt.alpha(mountains.color, 0.035)
        PathSvg {
            path: "M0 62 C18 50 30 34 46 30 C58 27 64 44 78 46 C96 49 104 22 124 14 C140 8 150 30 162 38 C176 47 190 40 204 32 C220 24 232 36 246 44 C262 53 280 48 300 40 L300 100 L0 100 Z"
        }
    }
    ShapePath {
        strokeColor: "transparent"
        fillColor: Qt.alpha(mountains.color, 0.05)
        PathSvg {
            path: "M0 80 C20 72 34 60 52 58 C70 56 80 70 98 72 C118 74 132 54 150 50 C166 47 176 64 196 68 C214 72 226 60 244 58 C264 56 282 70 300 66 L300 100 L0 100 Z"
        }
    }
}
