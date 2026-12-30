// ======================================================================
//  ListRow.qml  -  统一列表行
//
//  改造前各页的列表行各写一套 Rectangle + MouseArea:
//     待处理 24px / 本地未提交 26px / 回收站 28px / 设置拖拽行 40px
//  斑马纹底色也各挑各的(bgPanel 交替 / bgCard 交替 / 全 bgCard)。
//  这里收敛成: 行高 Theme.rowHCompact, 斑马纹 Theme.rowAlt,
//  悬停 Theme.rowHover。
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
//
//  ★ 悬停为什么是整行平铺、不带圆角:
//    之前是 radius 4 的圆角色块, 而列表行高只有 26px、行间也没有间距,
//    相邻行紧贴时鼠标扫过去, 那块圆角底色看起来像"被刷了半截的色条"。
//    列表本身是一块连续区域, 行悬停就该铺满整行。规则见 Theme 的悬停段。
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
    readonly property bool hovered: interactive && mouse.containsMouse
    signal clicked()

    implicitHeight: rowHeight
    // 整行平铺, 不做圆角色块(见文件头说明)
    radius: 0
    // 透明端用 fade0(rowHover): 直接写 "transparent" 会被 ColorAnimation
    // 当成黑色+alpha0 插值, 悬停瞬间先闪一层深黑半透明膜(见 Theme.fade0 注)。
    color: hovered ? Theme.rowHover
                   : (alt ? Theme.rowAlt : Theme.fade0(Theme.rowHover))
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
