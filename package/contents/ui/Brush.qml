import QtQuick
import QtQuick.Shapes

// An arc painted like a brush stroke: it presses in at the start, then
// thins out towards the end. Angles in degrees, clockwise from 3 o'clock.
Shape {
    id: brush

    property color color
    property real startAngle: -90
    property real sweep: 360
    property real radius: Math.min(width, height) / 2 - thickness
    property real thickness: 8
    // How much of the width is left at the tail
    property real tail: 0.12

    preferredRendererType: Shape.CurveRenderer

    function outline() {
        const steps = Math.max(2, Math.ceil(Math.abs(sweep) / 3));
        const cx = width / 2;
        const cy = height / 2;
        const outer = [];
        const inner = [];
        for (let i = 0; i <= steps; i++) {
            const t = i / steps;
            // quick press, then a long taper
            const press = Math.min(1, t / 0.06);
            const w = thickness * (0.6 + 0.4 * press) * (1 - (1 - tail) * Math.pow(t, 1.25));
            // a slight waver, as a hand would leave
            const r = radius + Math.sin(t * 9.4) * thickness * 0.08;
            const a = (startAngle + sweep * t) * Math.PI / 180;
            outer.push(Qt.point(cx + Math.cos(a) * (r + w / 2), cy + Math.sin(a) * (r + w / 2)));
            inner.push(Qt.point(cx + Math.cos(a) * (r - w / 2), cy + Math.sin(a) * (r - w / 2)));
        }
        return outer.concat(inner.reverse(), [outer[0]]);
    }

    ShapePath {
        strokeColor: "transparent"
        fillColor: brush.sweep > 0.5 ? brush.color : "transparent"
        PathPolyline {
            path: brush.width > 0 && brush.sweep > 0.5 ? brush.outline() : []
        }
    }
}
