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
    // 折叠态悬停提示的自定义文案。默认为空时退回 text;
    // 无文字标签的项(如导航展开/收起切换钮)用它给出操作语义。
    property string tipText: ""
    signal activated()

    // ── 侧边栏拖动排序(P6, 替代设置页的排序区) ──
    // reorderable: 该项是否可拖动重排(仅中间四类; 首页/设置固定)。
    // navIndex:    在 navOrder 里的行号(位移折算落点用)。
    // navCount:    可排序项总数(夹住落点用)。
    // dragIndex/dropIndex/dragDelta: 列表级共享状态(由 Main 持有并回填):
    //   正被拖的行 / 当前目标行 / 指针相对按下点的竖向位移。
    // dragMoved(from,to): 拖动中目标行变化 —— Main 更新共享状态。
    // dragged(dy):         拖动中指针位移变化 —— Main 更新共享位移。
    // dropCommitted(from,to): 松手提交 —— Main 调 Bridge.moveCategoryTo。
    property bool reorderable: false
    property int navIndex: -1
    property int navCount: 0
    property int dragIndex: -1
    property int dropIndex: -1
    property real dragDelta: 0
    signal dragMoved(int from, int to)
    signal dragged(real dy)
    signal dropCommitted(int from, int to)

    // 正被拖: 半透明 + 微放大 + 抬层级(跟随指针的位移在 shiftY 里)
    readonly property bool isDragging: dragIndex === navIndex
    z: isDragging ? 10 : 0
    opacity: isDragging ? 0.7 : 1.0
    scale: isDragging ? 1.02 : 1.0
    Behavior on opacity { NumberAnimation { duration: Theme.durHover } }
    Behavior on scale { NumberAnimation { duration: Theme.durHover } }

    // ── 实时让位位移(P8) ──
    // 拖动中**模型不动**(动了 navOrder 就变, Repeater 全量重建,
    // 正在抓按的委托会被销毁, 拖拽当场断掉 —— 设置页旧排序区因此只能
    // 松手提交)。视觉全靠 transform:
    //   被拖项: 跟随指针(夹在列表范围内);
    //   途经项: 各自让出一行(向下拖 → 被跨过的项上移一格, 反之亦然);
    //   其余项: 不动。
    // transform 不参与布局, 与 ColumnLayout 不打架。
    readonly property real shiftY: {
        if (dragIndex < 0 || navIndex < 0)
            return 0
        if (navIndex === dragIndex) {
            var up = -navIndex * height
            var down = (navCount - 1 - navIndex) * height
            return Math.max(up, Math.min(down, dragDelta))
        }
        if (dragIndex < dropIndex && navIndex > dragIndex
                && navIndex <= dropIndex)
            return -height
        if (dragIndex > dropIndex && navIndex >= dropIndex
                && navIndex < dragIndex)
            return height
        return 0
    }
    transform: Translate {
        id: shift
        y: item.shiftY
        Behavior on y {
            NumberAnimation {
                // 被拖项跟指针不缓动(0ms), 让位项短缓动顺滑换位
                duration: item.isDragging ? 0 : 120
                easing.type: Easing.OutCubic
            }
        }
    }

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
    // P11 图标窄栏(Clash Verge 风格)下不画 —— 选中表达交给整块高亮底,
    // 窄栏再叠一条左缘竖条太挤。
    Rectangle {
        visible: item.selected && !item.collapsed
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

    // 拖动中不再画插入指示线: 途经项实时让位后, "会插到哪"一眼可见,
    // 再叠一条线反而多一层噪音。

    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        // ── 拖动排序状态(本地) ──
        // pressY: 按下时的 y; pressIndex: 按下行的行号;
        // dragged: 是否已构成"拖动"(位移超 6px), 构成后松手不再触发点击。
        property real pressY: 0
        property int pressIndex: -1
        property bool dragged: false

        onPressed: function(mouse) {
            if (!item.reorderable) return
            pressY = mouse.y
            pressIndex = item.navIndex
            dragged = false
        }
        onPositionChanged: function(mouse) {
            if (pressIndex < 0) return
            // ★ 用位移量折算落点(行高固定、上下紧邻), 不查 indexAt ——
            //   indexAt 在两行间隙返回 -1、少参时抛异常, 设置页旧实现
            //   踩过(详见被删的排序区注释, 已随 P6 移除)。
            if (Math.abs(mouse.y - pressY) > 6) dragged = true
            if (!dragged) return
            var dy = mouse.y - pressY
            var moved = Math.round(dy / item.height)
            var target = Math.max(0, Math.min(item.navCount - 1,
                                               pressIndex + moved))
            item.dragMoved(pressIndex, target)
            item.dragged(dy)
        }
        onReleased: {
            if (pressIndex >= 0 && dragged) {
                var to = item.dropIndex
                item.dragMoved(-1, -1)
                item.dragged(0)
                if (to >= 0 && to !== pressIndex)
                    item.dropCommitted(pressIndex, to)
            }
            pressIndex = -1
            // clicked 在 released 之后触发: 拖动过的这次按压不算点击
            if (dragged) { suppressClick = true; dragged = false }
        }
        property bool suppressClick: false
        onClicked: {
            if (suppressClick) { suppressClick = false; return }
            item.activated()
        }
    }

    // 折叠后看不到文字, 用 ToolTip 补上
    ToolTip.visible: item.collapsed && hover.containsMouse
    ToolTip.text: item.tipText !== ""
                  ? item.tipText
                  : (item.dimmed ? (item.text + "（未启用）") : item.text)
    ToolTip.delay: 500
}
