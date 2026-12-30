// ======================================================================
//  HomePage.qml  -  首页 (P5 仪表盘)
//
//  回答一个问题: 四类同步各自开着吗、各自的核心数字是多少。
//
//  P5 按 6.2 改:
//    - 控制面板收成**一行**(状态 + 开关 + 版本): 采样时刻/刷新在顶栏(P2),
//      游标在云盘 hero(P3), 进程也移入云盘 hero —— 入口页不再当控制台。
//    - 类别卡 2×2 网格: 每卡一个核心数字(Bridge.categories 的 coreNum,
//      来自现有统计, 不新增查询), 未启用卡灰化显示, 与侧边栏一致。
//    - "点卡片进入..."教学文案删除(H3): 改为卡片悬停 ToolTip。
// ======================================================================
import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Item {
    id: page

    // P5: 四类全部显示(2×2 网格), 未启用的灰化 + 角标, 与侧边栏一致 ——
    // 不再"直接消失": 入口页就该给出全部四类的结论, 关掉的那类也要能
    // 一眼看到"它现在是关的"。
    readonly property var allCats: Bridge.categories

    Flickable {
        id: body
        anchors.fill: parent
        contentWidth: width
        // 不要把自身 height 掺进来。Math.max(height, ...) 会给布局留下回环,
        // 实测软件渲染后端下 Qt 会报
        //   QML Flickable: Binding loop detected for property "contentHeight".
        // 而且它本来就多余: 内容不足一屏时下面的 ScrollBar policy 自己会判
        // 成 AlwaysOff, 不需要靠撑大 contentHeight 来消除滚动条。
        contentHeight: col.implicitHeight + Theme.spL * 2
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ScrollBar.vertical: ScrollBar {
            policy: body.contentHeight > body.height + 1 ? ScrollBar.AsNeeded
                                                        : ScrollBar.AlwaysOff
        }

        ColumnLayout {
            id: col
            width: body.width - Theme.spL * 2
            x: Theme.spL
            y: Theme.spL
            spacing: Theme.spL

            // ── iCloud 控制区(P5 收一行) ──
            //
            // ★ 原先这些控件在顶部固定栏(顶栏)里, 但顶栏是所有页面共用的,
            //   "启停 iCloud"这种全局操作挂在每个页面的顶栏上并不合适
            //   (书签页/密码页顶部也摆一个 iCloud 开关, 与该页内容无关)。
            //   现移到首页: 首页是应用的入口页, 全局操作放这里最自然。
            //
            // ★ P5 收一行: 只留 状态 + 开关 + 版本。采样时刻/刷新在顶栏(P2),
            //   游标在云盘 hero(P3), 进程也移入云盘 hero —— 都不是入口页
            //   该回答的问题。
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: controlRow.implicitHeight + Theme.spL * 2
                color: Theme.bgPanel
                radius: Theme.radius
                border.color: Theme.border
                border.width: 1

                RowLayout {
                    id: controlRow
                    anchors.fill: parent
                    anchors.margins: Theme.spL
                    spacing: Theme.sp

                    Label {
                        text: "iCloud"
                        color: Theme.textHi
                        font.pixelSize: Theme.fsBig
                        font.bold: true
                    }

                    Rectangle {
                        width: 1; height: 20
                        color: Theme.border
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Label {
                        text: Bridge.icloudRunning ? "运行中" : "已停止"
                        color: Bridge.icloudRunning ? Theme.ok : Theme.err
                        font.pixelSize: Theme.fsBody
                        font.bold: true
                    }

                    AppSwitch {
                        id: icloudSwitch
                        // ★ 开关状态完全由后端进程事实驱动。
                        //   **绝对不要在这里写 `checked = ...`** ——
                        //   那是对绑定属性的 JS 赋值, 会把
                        //   `checked: Bridge.icloudRunning` 这个绑定删除
                        //   (QML 规则: C++ 内部写属性不移除绑定, JS 赋值会)。
                        //   绑定一旦被删, checked 永久停在用户最后拨到的值,
                        //   不再跟随真实进程状态。点击只调后端动作,
                        //   由 onProcTimer 经 icloudStateChanged 推回来。
                        checked: Bridge.icloudRunning
                        enabled: !Bridge.busyRestarting
                        onToggled: {
                            if (checked) Bridge.startIcloud()
                            else         Bridge.stopIcloud()
                        }
                        ToolTip.visible: hovered
                        ToolTip.text: Bridge.icloudRunning
                                      ? "点一下停止 iCloud"
                                      : "点一下启动 iCloud"
                        ToolTip.delay: 500
                    }

                    Item { Layout.fillWidth: true }

                    Label {
                        text: Bridge.dbOk ? ("v" + Bridge.clientVersion)
                                          : "数据库不可读"
                        color: Bridge.dbOk ? Theme.textLo : Theme.err
                        font.pixelSize: Theme.fsSmall
                    }
                }
            }

            // ── 类别卡 2×2 网格(P5, 方案 6.2) ──
            //
            // 每卡: 状态灯 + 类名 + [核心数字 + 单位] + 一句话摘要 + 查看详情。
            // 核心数字来自 Bridge.categories 的 coreNum/coreLabel(C++ 侧从
            // 现有统计取, 不新增查询): 云盘=待处理项 / 相册=图库记录 /
            // 密码=钥匙串条目 / 书签=同步记录。
            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: Theme.spL
                rowSpacing: Theme.spL

                Repeater {
                    model: page.allCats

                    delegate: Rectangle {
                        id: card
                        required property var modelData

                        // 注意: 不要把这个属性叫 "on" —— 会和 onXxx 信号处理器
                        // 的语法前缀擦边, 叫 isOn 更稳。
                        readonly property bool isOn: modelData.enabled === true
                        // C++ 侧 coreNum 缺省时(undefined)按无数字处理
                        readonly property bool hasCore:
                            modelData.coreNum !== undefined
                            && modelData.coreNum !== "—"
                            && modelData.coreNum !== ""

                        Layout.fillWidth: true
                        // 2×2 网格里同排两卡高度必须一致, 用统一卡高:
                        // 状态行 20 + 数字行 30 + 摘要 17 + 上下边距 32 + 行距 8
                        Layout.preferredHeight: 112

                        // 悬停规则(见 Theme 悬停段): 底色升一档 + 边框转 info,
                        // **不叠半透明覆盖层**。bgPanel -> bgCard 在两种主题下都是变亮。
                        color: cardArea.containsMouse ? Theme.bgCard : Theme.bgPanel
                        Behavior on color { ColorAnimation { duration: Theme.durHover } }
                        radius: Theme.radius
                        border.width: 1
                        border.color: cardArea.containsMouse ? Theme.info
                                                             : (isOn ? Theme.border : Theme.borderHi)
                        Behavior on border.color { ColorAnimation { duration: Theme.durHover } }
                        // 未启用整体压暗, 和启用的一眼区分
                        opacity: isOn ? 1.0 : 0.55
                        Behavior on opacity { NumberAnimation { duration: Theme.durColor } }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Theme.spL
                            spacing: 4

                            // ── 状态行 ──
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                StatusDot {
                                    size: Theme.dotLg
                                    dotColor: card.isOn ? Theme.ok : Theme.textLo
                                    Layout.alignment: Qt.AlignVCenter
                                }
                                Label {
                                    text: card.modelData.name
                                    color: card.isOn ? Theme.textHi : Theme.textMid
                                    font.pixelSize: Theme.fsTitle
                                    font.bold: true
                                }
                                // 未启用角标
                                Rectangle {
                                    visible: !card.isOn
                                    Layout.alignment: Qt.AlignVCenter
                                    width: 52; height: 18
                                    radius: Theme.radiusPill
                                    color: Theme.bgInput
                                    border.color: Theme.borderHi
                                    border.width: 1
                                    Text {
                                        anchors.centerIn: parent
                                        text: "未启用"
                                        color: Theme.textLo
                                        font.pixelSize: Theme.fsTiny
                                    }
                                }
                                Item { Layout.fillWidth: true }
                                Label {
                                    // 显式的进入语义(H2), 不再只有整行可点
                                    text: "查看详情 ›"
                                    color: Theme.textLo
                                    font.pixelSize: Theme.fsTiny
                                }
                            }

                            // ── 核心数字行 ──
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Label {
                                    // 启用: 核心数字(千分位, C++ 已格式化)
                                    // 未启用/无数据: 不硬造数字, 直接说状态。
                                    // ★ 别用"—"这类符号: 在部分字体回退下会被
                                    //   渲染成实心竖条(实测), 文字说明最稳。
                                    text: card.isOn && card.hasCore
                                          ? card.modelData.coreNum
                                          : (card.isOn ? "无数据" : "未启用")
                                    color: card.isOn && card.hasCore ? Theme.textHi
                                                                     : Theme.textLo
                                    font.pixelSize: card.isOn && card.hasCore
                                                    ? Theme.fsHuge : Theme.fsTitle
                                    font.bold: true
                                    font.family: card.isOn && card.hasCore
                                                 ? "Consolas, monospace" : ""
                                }
                                Label {
                                    visible: card.isOn && card.hasCore
                                    text: card.modelData.coreLabel !== undefined
                                          ? card.modelData.coreLabel : ""
                                    color: Theme.textLo
                                    font.pixelSize: Theme.fsSmall
                                    Layout.alignment: Qt.AlignVCenter
                                }
                            }

                            // ── 摘要行 ──
                            Label {
                                text: card.modelData.summary
                                color: Theme.textMid
                                font.pixelSize: Theme.fsSmall
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        // H3: 教学文案移入悬停提示
                        ToolTip.visible: cardArea.containsMouse
                        ToolTip.text: card.isOn
                                      ? ("进入「" + card.modelData.name
                                         + "」页看明细\n" + card.modelData.summary)
                                      : ("「" + card.modelData.name
                                         + "」当前未启用, 页面为只读快照\n可在设置 → 导航与类别里开启")
                        ToolTip.delay: 500

                        MouseArea {
                            id: cardArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: win.currentKey = card.modelData.key
                        }
                    }
                }
            }

            Item { Layout.preferredHeight: Theme.sp }
        }
    }
}
