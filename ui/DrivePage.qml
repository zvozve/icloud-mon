// ======================================================================
//  DrivePage.qml  -  云盘页 (P3 三段式)
//
//  首屏即结论, 明细收进 Tabs:
//    段一  状态 hero     —— StatusCard(状态名 20px + 详情同行 + 游标)
//    段二  上传/下载/删除 —— 三个 QueuePanel 并排
//    段三  Tabs 明细      —— 待处理(计数) / 云端分布 / 回收站(计数)
//
//  设计依据: 界面设计评估与重构方案 6.3 (D1 五块等权单列 → 三段式;
//  待处理/分布/回收站都是低频明细, 互相平级, 收进 Tabs, tab 带计数徽标)。
//  大多数时间"待处理=0、回收站=空", 三段式让首屏一屏给完结论,
//  想看明细再点 tab, 不再为"确认没事"滚两三屏。
//
//  高度策略(历史坑, 见 Theme 悬停段同款注释风格): 一律内容自撑,
//  列表给"最多 N 行"的固定内容高度、超出内部滚动; **不手算高度公式**,
//  不用 fillHeight —— 两类坑(绑定循环/手算偏小)都踩过, 注释里有案底。
// ======================================================================
import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Item {
    id: page

    // ── 段三 Tabs 当前选中项: 0=待处理 1=云端分布 2=回收站 ──
    property int detailTab: 0

    // tab 定义: 标题 + 是否带计数。计数直接进标题文案(mockup 6.3 同款
    // "待处理（0）"), 不另做徽标胶囊 —— tab 头 36px 高里放胶囊太挤。
    readonly property var detailTabs: [
        { title: "待处理",  showCount: true,  count: Bridge.pendingRealCount
                                                       + Bridge.localPendingTotal },
        { title: "云端分布", showCount: false, count: 0 },
        { title: "回收站",  showCount: true,  count: Bridge.trashItems.count }
    ]

    Flickable {
        id: body
        anchors.fill: parent
        contentWidth: width
        // 不要把自身 height 掺进来。Math.max(height, ...) 会给布局留下回环,
        // 实测软件渲染后端下 Qt 会报
        //   QML Flickable: Binding loop detected for property "contentHeight".
        // 而且它本来就多余: 内容不足一屏时下面的 ScrollBar policy 自己会判
        // 成 AlwaysOff, 不需要靠撑大 contentHeight 来消除滚动条。
        // 上下留白必须与 col 的 y 偏移(Theme.spL)和底部收尾一致,
        // 否则底部会多出或少掉一段空白。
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
            // 模块之间的间距用 spL(16) 而不是 sp(8)。这些面板都有边框,
            // 8px 间距时相邻两个边框几乎贴在一起, 视觉上分不清是两个模块。
            spacing: Theme.spL

            // ── 段一: 状态 hero ──
            // 状态名/详情/游标/最近错误 + 打开目录, 全部结论一行给出。
            // 卡死告警横幅已上移到 Main 层(顶栏下方), 任何页面都能看到,
            // 这里不再重复; "刷新"也在顶栏, 同理不重复。
            StatusCard {
                Layout.fillWidth: true
            }

            // ── 段二: 上传 / 下载 / 删除 三个队列 ──
            //
            // ★ 高度由内容自撑(QueuePanel 内部 ColumnLayout 的
            //   implicitHeight), RowLayout 自动把同列子项对齐到最高者,
            //   三个面板底边齐平, 不用 fillHeight 硬撑。
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.sp

                QueuePanel {
                    Layout.fillWidth: true
                    title: "上传"
                    accent: Theme.up
                    done: Bridge.upDone
                    total: Bridge.upTotal
                    pendingCount: Bridge.upCount
                    pendingSize: Bridge.upSize
                    busy: Bridge.upBusy
                    icon: "upload"
                }

                QueuePanel {
                    Layout.fillWidth: true
                    title: "下载"
                    accent: Theme.down
                    done: Bridge.dlDone
                    total: Bridge.dlTotal
                    pendingCount: Bridge.dlCount
                    pendingSize: Bridge.dlSize
                    extraText: Bridge.dlPending > 0
                                ? ("取回队列 " + Bridge.dlPending + " 条") : ""
                    busy: Bridge.dlBusy
                    icon: "download"
                }

                // 删除: 待删除 = needs_delete_doc_count;
                // "已完成"侧用回收站项数对应(表里没有 deleted_count)。
                // 删除没有字节数概念, pendingSize 传空串 -> 那一栏自动隐藏。
                //
                // noProgress: 删除队列没有"进度"语义。原来 done/total 画出的
                // 进度条只要回收站非空就恒为满格, 加上 accent 是红色,
                // 于是一根红色满条长期挂在界面上, 看着像告警 —— 实际只是
                // "回收站里有几项、当前没有待删除"。改后标题右侧直接写
                // "回收站 N 项", 不再画进度条。
                QueuePanel {
                    Layout.fillWidth: true
                    title: "删除"
                    accent: Theme.err
                    done: Bridge.delDone
                    total: Bridge.delTotal
                    pendingCount: Bridge.delCount
                    pendingSize: ""
                    countLabel: "待删除"
                    noProgress: true
                    extraText: Bridge.delDone > 0
                                ? ("回收站 " + Bridge.delDone + " 项") : ""
                    busy: Bridge.delBusy
                    icon: "trash"
                }
            }

            // ── 段三: Tabs 明细 ──
            //
            // 待处理 / 云端分布 / 回收站三个低频明细互相平级, 收进 Tabs。
            // tab 头 36px: 文案 + 计数, 选中项下划 2px 强调色; 悬停底走
            // Theme 统一悬停规则(bgHover 圆角块, 透明端用 fade0 防黑闪)。
            //
            // ★ tab 内容切换用 visible 而不是 StackLayout: visible=false
            //   的子项不参与 ColumnLayout 布局, 每个面板高度都按自己的
            //   内容走(内容自撑原则); StackLayout 的隐含高度是所有子项
            //   的最大值, 空回收站 tab 会顶出一块用不上的高度。
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                // ── tab 头 ──
                Item {
                    Layout.fillWidth: true
                    implicitHeight: 36
                    Layout.preferredHeight: 36

                    // 底部 1px 分隔线: 与选中下划线形成"轨道 + 滑块"结构
                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 1
                        color: Theme.border
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.sp
                        anchors.rightMargin: Theme.sp
                        spacing: Theme.sp

                        Repeater {
                            model: page.detailTabs

                            delegate: Item {
                                id: tab
                                required property var modelData
                                required property int index

                                // 宽度由文案决定, 高度占满 36
                                implicitWidth: tabRow.implicitWidth + Theme.sp * 3
                                Layout.preferredWidth: implicitWidth
                                Layout.fillHeight: true

                                readonly property bool selected:
                                    page.detailTab === tab.index

                                // 悬停底: 圆角块, 走统一悬停规则。
                                // ★ 必须声明在 RowLayout **之前**(画在文字下面) ——
                                //   QML 同级按声明序叠放, 放后面会变成一块不透明
                                //   底色盖在文字上, 悬停瞬间"字没了"。
                                //   选中项不再叠悬停底(下划线已表达选中)。
                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: 2
                                    radius: Theme.radiusSm
                                    color: tabArea.containsMouse && !tab.selected
                                           ? Theme.bgHover
                                           : Theme.fade0(Theme.bgHover)
                                    Behavior on color {
                                        ColorAnimation { duration: Theme.durHover }
                                    }
                                }

                                RowLayout {
                                    id: tabRow
                                    anchors.centerIn: parent
                                    spacing: 6

                                    Label {
                                        text: tab.modelData.title
                                              + (tab.modelData.showCount
                                                 ? "（" + tab.modelData.count + "）" : "")
                                        color: tab.selected ? Theme.textHi : Theme.textMid
                                        font.pixelSize: Theme.fsBody
                                        font.bold: tab.selected
                                        Behavior on color {
                                            ColorAnimation { duration: Theme.durHover }
                                        }
                                    }
                                }

                                // 选中下划线: 2px 强调色, 压在 1px 轨道线上
                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    width: parent.width
                                    height: 2
                                    color: Theme.accent
                                    visible: tab.selected
                                }

                                MouseArea {
                                    id: tabArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: page.detailTab = tab.index
                                }
                            }
                        }

                        Item { Layout.fillWidth: true }
                    }
                }

                // ── tab 0: 待处理项明细 ──
                // 内容自撑; 内部列表"最多 8 行, 超出内部滚动"。
                Rectangle {
                    Layout.fillWidth: true
                    visible: page.detailTab === 0
                    implicitHeight: pendingCol.implicitHeight + Theme.sp * 2
                    color: Theme.bgPanel
                    radius: Theme.radius
                    border.color: Theme.border
                    border.width: 1
                    // 必须 clip: 内部"本地未提交"是 Repeater(不可滚动),
                    // 条目一多会超出面板。不裁剪的话内容会画到面板外面。
                    clip: true

                    ColumnLayout {
                        id: pendingCol
                        anchors.fill: parent
                        anchors.margins: Theme.sp
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            Label {
                                text: "待处理项"
                                color: Theme.textHi
                                font.pixelSize: Theme.fsBody
                                font.bold: true
                            }
                            Item { Layout.fillWidth: true }
                            Label {
                                // "仅云端"必须和"待处理"分开说清: 那只是本地没有
                                // 实体(iCloud 按需下载), 属正常状态, 不是待办。
                                // 孤立记录(文件已删、状态未清)也单独报, 它不占队列。
                                text: Bridge.pendingRealCount + " 待处理"
                                      + (Bridge.pendingOrphanCount > 0
                                         ? " + " + Bridge.pendingOrphanCount + " 孤立"
                                         : "")
                                      + " + " + Bridge.localPendingTotal + " 本地未提交"
                                color: Bridge.pendingRealCount > 0 ? Theme.warn
                                                                   : Theme.textLo
                                font.pixelSize: Theme.fsTiny
                            }
                            Label {
                                visible: Bridge.cloudOnlyCount > 0
                                text: "· 仅云端 " + Bridge.cloudOnlyCount
                                      + " 项(按需下载)"
                                color: Theme.textLo
                                font.pixelSize: Theme.fsTiny
                            }
                        }

                        // ── 本地未提交项(卡死源头, 优先展示) ──
                        Repeater {
                            model: Bridge.localPendings

                            delegate: ListRow {
                                id: lpRow
                                required property string name
                                required property string stateText
                                required property string path
                                Layout.fillWidth: true
                                // 本地未提交项整行带底色, 与云端待处理的斑马纹区分
                                alt: true
                                onClicked: Bridge.openItemLocation(lpRow.path)

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 6
                                    anchors.rightMargin: 6
                                    spacing: 6

                                    StatusDot {
                                        size: Theme.dotSm
                                        dotColor: Theme.warn
                                    }
                                    Label {
                                        text: lpRow.name
                                        color: Theme.textMid
                                        font.pixelSize: Theme.fsSmall
                                        elide: Text.ElideMiddle
                                        Layout.fillWidth: true
                                    }
                                    Label {
                                        text: lpRow.stateText
                                        color: Theme.warn
                                        font.pixelSize: Theme.fsTiny
                                    }
                                }

                                ToolTip.visible: hovered
                                ToolTip.text: lpRow.path !== ""
                                              ? (lpRow.name + "\n" + lpRow.path
                                                 + "\n(点击定位)")
                                              : (lpRow.name + "\n(无路径)")
                                ToolTip.delay: 400
                            }
                        }

                        // 本地未提交只展示前几条, 超出部分用这行提示总数
                        Label {
                            Layout.fillWidth: true
                            visible: Bridge.localPendingTotal > Bridge.localPendings.count
                            text: "… 另有 " + (Bridge.localPendingTotal - Bridge.localPendings.count) + " 项本地未提交"
                            color: Theme.textLo
                            font.pixelSize: Theme.fsTiny
                            elide: Text.ElideRight
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 1
                            color: Theme.border
                            visible: Bridge.localPendings.count > 0
                                     && Bridge.pendingItems.count > 0
                        }

                        // ── 云端待处理项 ──
                        ListView {
                            Layout.fillWidth: true
                            // 按内容取高(最多 8 行, 超出则内部滚动), 列表短
                            // 就短 —— 空态提示紧跟在列表下方。不 fillHeight。
                            Layout.preferredHeight: Math.min(8, Math.max(1, Bridge.pendingItems.count)) * Theme.rowHCompact
                            clip: true
                            model: Bridge.pendingItems
                            spacing: 0
                            ScrollBar.vertical: ScrollBar {}

                            delegate: ListRow {
                                required property string name
                                required property string sizeText
                                required property bool isDir
                                required property string path
                                required property bool missing
                                required property int index
                                id: piRow
                                width: ListView.view.width
                                alt: index % 2 === 1
                                // 孤立记录(文件已删)整体压暗: 它不是真在排队
                                opacity: piRow.missing ? 0.55 : 1.0
                                onClicked: Bridge.openItemLocation(piRow.path)

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 6
                                    anchors.rightMargin: 6
                                    spacing: 6

                                    NavIcon {
                                        kind: piRow.isDir ? "folder" : "file"
                                        color: Theme.textLo
                                        Layout.alignment: Qt.AlignVCenter
                                    }
                                    Label {
                                        text: piRow.name
                                        color: piRow.missing ? Theme.textLo
                                                              : Theme.textMid
                                        font.pixelSize: Theme.fsSmall
                                        elide: Text.ElideMiddle
                                        Layout.fillWidth: true
                                    }
                                    Label {
                                        visible: piRow.missing
                                        text: "文件已删除"
                                        color: Theme.textLo
                                        font.pixelSize: Theme.fsTiny
                                    }
                                    Label {
                                        text: piRow.sizeText
                                        color: Theme.textLo
                                        font.pixelSize: Theme.fsTiny
                                    }
                                }

                                ToolTip.visible: hovered
                                ToolTip.text: piRow.missing
                                              ? (piRow.name
                                                 + "\n文件已删除, iCloud 状态未清理干净"
                                                 + "\n不占传输队列, 可忽略")
                                              : (piRow.path !== ""
                                                 ? (piRow.name + "\n" + piRow.path
                                                    + "\n(点击定位)")
                                                 : (piRow.name + "\n(无路径, 无法定位)"))
                                ToolTip.delay: 400
                            }
                        }

                        // 空态提示: 紧跟在列表下面, 不沉到面板底部。
                        Label {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: 6
                            text: Bridge.pendingRealCount === 0
                                  && Bridge.localPendings.count === 0
                                  ? "无待处理项，同步已追平" : ""
                            visible: text !== ""
                            color: Theme.textLo
                            font.pixelSize: Theme.fsSmall
                        }
                    }
                }

                // ── tab 1: 云端状态分布 ──
                PcsPanel {
                    Layout.fillWidth: true
                    visible: page.detailTab === 1
                }

                // ── tab 2: 回收站(删除队列的另一面) ──
                Rectangle {
                    Layout.fillWidth: true
                    visible: page.detailTab === 2
                    implicitHeight: trashCol.implicitHeight + Theme.sp * 2
                    color: Theme.bgPanel
                    radius: Theme.radius
                    border.color: Theme.border
                    border.width: 1
                    clip: true

                    ColumnLayout {
                        id: trashCol
                        anchors.fill: parent
                        anchors.margins: Theme.sp
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Label {
                                text: "回收站"
                                color: Theme.textHi
                                font.pixelSize: Theme.fsBody
                                font.bold: true
                            }
                            Item { Layout.fillWidth: true }

                            // 两个"打开回收站"入口, 随 tab 保留。
                            // ★ 两个都是**只看不改**的入口, 不含任何删除/清空
                            //   动作 —— 删除不可逆, 不该由监控程序代劳。
                            AppButton {
                                kind: "ghost"
                                minW: 0
                                padH: 5
                                text: "云盘回收站"
                                onClicked: Bridge.openCloudTrash()
                                ToolTip.visible: hovered
                                ToolTip.text: "打开 iCloud 回收站目录"
                                ToolTip.delay: 600
                            }

                            AppButton {
                                kind: "ghost"
                                minW: 0
                                padH: 5
                                text: "系统回收站"
                                onClicked: Bridge.openSystemTrash()
                                ToolTip.visible: hovered
                                ToolTip.text: "打开 Windows 系统回收站"
                                ToolTip.delay: 600
                            }

                            Label {
                                text: Bridge.trashItems.count + " 项（可恢复）"
                                color: Theme.textLo
                                font.pixelSize: Theme.fsTiny
                            }
                        }

                        ListView {
                            Layout.fillWidth: true
                            // 按内容取高(最多 8 行, 超出内部滚动)。不 fillHeight。
                            Layout.preferredHeight: Math.min(8, Math.max(1, Bridge.trashItems.count)) * Theme.rowHCompact
                            clip: true
                            model: Bridge.trashItems
                            spacing: 0
                            ScrollBar.vertical: ScrollBar {}

                            delegate: ListRow {
                                required property string name
                                required property string restorePath
                                required property int index
                                id: trRow
                                width: ListView.view.width
                                alt: index % 2 === 1
                                // 点整行打开该文件删除前所在的目录。
                                // 用 openTrashLocation 而不是 openItemLocation: 回收站项的文件
                                // 已被删除, 原路径下没有它, 定位不到文件本身, 打开原目录才有意义。
                                onClicked: Bridge.openTrashLocation(trRow.restorePath)

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 6
                                    anchors.rightMargin: 6
                                    spacing: 6

                                    Label {
                                        text: trRow.name
                                        color: Theme.textMid
                                        font.pixelSize: Theme.fsSmall
                                        elide: Text.ElideMiddle
                                        Layout.fillWidth: true
                                    }
                                    Label {
                                        // 原始路径: 光看名字认不出是什么,
                                        // 原路径才能判断该不该恢复
                                        text: "原位于 " + trRow.restorePath
                                        color: Theme.textLo
                                        font.pixelSize: Theme.fsTiny
                                        elide: Text.ElideLeft
                                        Layout.preferredWidth: 240
                                    }
                                }

                                ToolTip.visible: hovered
                                ToolTip.text: "原名: " + trRow.name
                                              + "\n原路径: " + trRow.restorePath
                                              + "\n(已删除, 点击打开原所在目录)"
                                ToolTip.delay: 400
                            }
                        }

                        Label {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: 12
                            text: Bridge.trashItems.count === 0 ? "回收站为空" : ""
                            visible: text !== ""
                            color: Theme.textLo
                            font.pixelSize: Theme.fsSmall
                        }
                    }
                }
            }

            Item { Layout.preferredHeight: Theme.sp }
        }
    }
}
