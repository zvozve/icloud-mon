// ======================================================================
//  NavItem.qml  -  导航栏的一行 (仿 UWP NavigationView 的 NavigationViewItem)
//
//  选中态: 左侧 3px 强调色指示条 + 高亮底
//  折叠态: 只留图标并居中, 文字淡出, 悬停用 ToolTip 补文字
//
//  P2 新增:
//    · dimmed    未启用类别灰化显示(不再从侧边栏消失), 尾部加"未启用"角标
//    · activity  尾部活动点: 该类有任务在跑时亮(目前只有云盘有队列)
//    · 悬停底改**圆角块** —— 原来是通栏直角色块, 周围元素全是圆角,
//      鼠标一放上去就出现一块直角灰条, 很突兀。规则见 Theme 悬停段。
// ======================================================================
import QtQuick 2.15
import QtQuick.Controls 2.15

Rectangle {
    id: item

    property string text: ""
    property string icon: "home"
    property bool selected: false
    property bool collapsed: false
    // 未启用: 图标与文字降一级, 尾部显示 badgeText
    property bool dimmed: false
    // 该类有任务在跑
    property bool activity: false
    property string badgeText: ""
    signal activated()

    height: Theme.navItemH
    radius: Theme.radius
    // 灰化的项不做悬停提亮: 它本来就是"不可用"的表达, 亮起来会自相矛盾
    // 透明端用 fade0(navHover): "transparent" 会被 ColorAnimation 当成
    // 黑色+alpha0 插值, 悬停瞬间先闪一层深黑半透明膜(见 Theme.fade0 注)。
    color: selected ? Theme.navActive
                    : (hover.containsMouse && !dimmed ? Theme.navHover
                                                      : Theme.fade0(Theme.navHover))
    Behavior on color { ColorAnimation { duration: Theme.durHover } }

    // ── 选中指示条 ──
    // x 用负值顶回导航栏左沿: Main 里给 NavItem 留了 4px 左右外边距
    // (悬停圆角块必须和栏边留白), 但指示条要贴住栏边才是 UWP 的观感。
    Rectangle {
        visible: item.selected
        width: 3
        height: item.height * 0.6
        anchors.verticalCenter: parent.verticalCenter
        x: -4
        radius: 1.5
        color: Theme.accent
    }

    // ── 图标 ──
    // 折叠时居中, 展开时靠左。x 用动画过渡, 和 UWP 的收展观感一致。
    NavIcon {
        id: ic
        kind: item.icon
        color: item.selected ? Theme.accent
                             : (item.dimmed ? Theme.textLo
                                            : (hover.containsMouse ? Theme.textHi
                                                                   : Theme.textMid))
        // 挖空色必须跟着底色走: 选中/悬停时底不是 navBg, 传错会在图标上
        // 留下几块对不上色的补丁(锁孔、书签缺口、设置旋钮都是挖出来的)。
        maskColor: item.selected ? Theme.navActive
                                 : (hover.containsMouse && !item.dimmed
                                    ? Theme.navHover : Theme.navBg)
        anchors.verticalCenter: parent.verticalCenter
        x: item.collapsed ? (item.width - width) / 2 : 16
        Behavior on x {
            NumberAnimation { duration: Theme.durColor; easing.type: Easing.OutCubic }
        }
    }

    // ── 文字 ──
    // 右边界让给角标/活动点, 否则长类名会压到它们身上。
    Label {
        id: label
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.leftMargin: 44
        anchors.right: badge.visible ? badge.left : (actDot.visible
                                                     ? actDot.left
                                                     : parent.right)
        anchors.rightMargin: 8
        text: item.text
        color: item.selected ? Theme.textHi
                             : (item.dimmed ? Theme.textLo
                                            : (hover.containsMouse ? Theme.textHi
                                                                   : Theme.textMid))
        font.pixelSize: Theme.fsBody
        font.bold: item.selected
        elide: Text.ElideRight
        opacity: item.collapsed ? 0 : 1
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.durHover } }
    }

    // ── 尾部角标("未启用") ──
    Rectangle {
        id: badge
        visible: item.badgeText !== "" && !item.collapsed
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: 10
        height: 16
        width: badgeLabel.implicitWidth + 10
        radius: Theme.radiusSm
        color: Theme.bgInput
        border.width: 1
        border.color: Theme.border

        Text {
            id: badgeLabel
            anchors.centerIn: parent
            text: item.badgeText
            color: Theme.textLo
            font.pixelSize: Theme.fsTiny
        }
    }

    // ── 活动点 ──
    // 折叠态没有文字和角标的位置, 点放到右上角; 展开态贴在内容右端。
    Rectangle {
        id: actDot
        visible: item.activity
        width: 6
        height: 6
        radius: Theme.radiusPill
        color: Theme.info
        x: item.collapsed ? item.width - 12
                          : (badge.visible ? badge.x - 10 : item.width - 14)
        y: item.collapsed ? 8 : (item.height - height) / 2
    }

    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: item.activated()
    }

    // 折叠后看不到文字, 用 ToolTip 补上
    ToolTip.visible: item.collapsed && hover.containsMouse
    ToolTip.text: item.dimmed ? (item.text + "（未启用）") : item.text
    ToolTip.delay: 500
}
