// ======================================================================
//  ListRow.qml  -  统一列表行
//
//  改造前各页的列表行各写一套 Rectangle + MouseArea:
//     待处理 24px / 本地未提交 26px / 回收站 28px / 设置拖拽行 40px
//  斑马纹底色也各挑各的(bgPanel 交替 / bgCard 交替 / 全 bgCard)。
//  这里收敛成: 行高 Theme.rowHCompact, 斑马纹 Theme.rowAlt,
//  悬停统一 Theme.bgHover + Theme.durHover。
//
//  用法:
//      ListRow {
//          required property string name
//          alt: index % 2 === 1
//          Layout.fillWidth: true
//          onClicked: Bridge.openItemLocation(name)
//          ToolTip.visible: hovered
//          RowLayout { anchors.fill: parent; /* ... */ }   // 子项自动进内容槽
//      }
//
//  ★ interactive 为 false 时内部 MouseArea 关闭, 既不悬停也不吃点击
//    (纯展示行用); 此时 hovered 恒为 false。
// ======================================================================
import QtQuick 2.15

Rectangle {
    id: root

    // 斑马纹: true = 用 Theme.rowAlt 作为行底
    property bool alt: false
    // 是否可交互(悬停提亮 + 点击). 纯展示行设 false
    property bool interactive: true
    property int rowHeight: Theme.rowHCompact
    // 悬停状态对外暴露: ToolTip.visible: row.hovered
    readonly property bool hovered: mouse.containsMouse
    signal clicked()

    implicitHeight: rowHeight
    radius: Theme.radiusSm
    color: interactive && mouse.containsMouse ? Theme.bgHover
                                              : (alt ? Theme.rowAlt : "transparent")
    Behavior on color { ColorAnimation { duration: Theme.durHover } }

    // 内容槽: 调用处写的子项统一进这里
    default property alias content: contentArea.data
    Item { id: contentArea; anchors.fill: parent }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.interactive
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.clicked()
    }
}
