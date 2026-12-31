import QtQuick
import QtQuick.Shapes

Item {
    id: root

    property real progress: 0
    property real thickness: 3
    property color trackColor: Theme.indicatorDim
    property color fillColor: Theme.accent
    property int sweepDuration: Theme.durationMedium

    default property alias content: centre.data

    readonly property real clamped: Math.max(0, Math.min(1, root.progress))
    readonly property real radius: (Math.min(root.width, root.height) - root.thickness) / 2

    implicitWidth: 22
    implicitHeight: 22

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: root.thickness
            strokeColor: root.trackColor
            fillColor: "transparent"

            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root.radius
                radiusY: root.radius
                startAngle: -90
                sweepAngle: 360
            }
        }

        ShapePath {
            strokeWidth: root.thickness
            strokeColor: root.fillColor
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: root.radius
                radiusY: root.radius
                startAngle: -90
                sweepAngle: root.clamped <= 0 ? 0 : Math.max(2, 360 * root.clamped)

                Behavior on sweepAngle {
                    NumberAnimation { duration: root.sweepDuration; easing.type: Easing.OutCubic }
                }
            }
        }
    }

    Item {
        id: centre
        anchors.fill: parent
    }
}
