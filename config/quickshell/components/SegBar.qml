import QtQuick
import ".."

Row {
    id: segBarRoot
    property real value: 0.0 // 0.0 a 1.0
    property int segments: 5
    property color activeColor: Theme.accent
    property color inactiveColor: Theme.separator
    property int blockWidth: 6
    property int blockHeight: 8
    property int blockSpacing: 2

    spacing: blockSpacing

    Repeater {
        model: segBarRoot.segments
        Rectangle {
            required property int index
            width: segBarRoot.blockWidth
            height: segBarRoot.blockHeight
            radius: 1
            color: {
                let filled = Math.round(segBarRoot.value * segBarRoot.segments)
                return index < filled ? segBarRoot.activeColor : segBarRoot.inactiveColor
            }
            Behavior on color { ColorAnimation { duration: 150 } }
        }
    }
}
