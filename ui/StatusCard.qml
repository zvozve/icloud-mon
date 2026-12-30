// ======================================================================
//  StatusCard.qml  -  云盘页状态 hero (P3 三段式第一段)
//
//  显示: 状态名 + 详情 + 同步游标 + 最近错误 + 打开目录入口
//
// ★ P3 按 6.3 改为 hero 形态:
//     - 状态名从 fsHuge(30px) 降到 fsBig(20px), 与页标题同档 (D2);
//     - 详情与状态名**同行**, 一行给出"现在在干什么"的结论;
//     - 游标(rankText)从首页移入: 它描述"同步进度到哪了", 属于云盘事实,
//       不是软件开关状态 —— 首页(P5)改一行控制区后不再重复展示;
//     - "刷新"按钮删除: P2 已上移到全局顶栏, 每页都有, 这里重复了;
//     - "打开目录"保留: 只对云盘页有意义的入口放 hero 右侧最自然。
//
// ★ 布局: 左列(状态事实) + 右列(操作入口, 不可压缩)。
//   空间不够时被截的是左边长文本, 不是按钮。
// ======================================================================
import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Rectangle {
    id: root
    // 内容自撑: 状态行 + 游标 + [错误] + 上下边距。不手算高度公式。
    implicitHeight: statusCol.implicitHeight + Theme.spL * 2
    color: Theme.bgPanel
    radius: Theme.radius
    border.width: 1
    border.color: Theme.border

    // 窗口缩到最小宽度时卡片内容可能超宽。显式裁剪兜底。
    clip: true

    RowLayout {
        anchors.fill: parent
        anchors.margins: Theme.spL
        spacing: Theme.spL

        // ── 左列: 状态事实 ──
        ColumnLayout {
            id: statusCol
            spacing: 3
            Layout.alignment: Qt.AlignVCenter
            Layout.fillWidth: true
            Layout.minimumWidth: 0

            // 状态名(20px) + 详情同行: hero 一行给出结论
            RowLayout {
                spacing: 10
                Layout.minimumWidth: 0

                StatusDot {
                    size: Theme.dotLg
                    dotColor: Theme.stateColor(Bridge.stateName)
                    Behavior on dotColor { ColorAnimation { duration: Theme.durColor } }
                }
                Label {
                    text: Bridge.stateName
                    color: Bridge.dbOk ? Theme.stateColor(Bridge.stateName)
                                       : Theme.err
                    font.pixelSize: Theme.fsBig
                    font.bold: true
                    // 状态名是变长文本(最长"双向传输"), 右侧是详情。
                    Layout.maximumWidth: 220
                    Layout.minimumWidth: 0
                    elide: Text.ElideRight
                }
                Label {
                    text: Bridge.stateDetail
                    color: Theme.textMid
                    font.pixelSize: Theme.fsBody
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    elide: Text.ElideRight
                }
            }

            // 同步游标: "本地/服务端各自处理到哪一条"的硬事实。
            // 从首页移入(P3) —— 云盘页才是回答"同步到哪了"的地方。
            Label {
                text: Bridge.rankText
                visible: Bridge.rankText !== ""
                color: Theme.textLo
                font.pixelSize: Theme.fsTiny
                font.family: "Consolas, monospace"
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
            }

            // 进程列表: P5 按 6.2 从首页控制区移入 —— 它与游标同属
            // "iCloud 跑得怎么样"的事实链, 归云盘页; 首页收一行后不再重复。
            Label {
                text: "进程 " + Bridge.icloudProcesses
                visible: Bridge.icloudProcesses !== ""
                color: Bridge.icloudRunning ? Theme.textLo : Theme.err
                font.pixelSize: Theme.fsTiny
                font.family: "Consolas, monospace"
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
            }

            // 最近错误: 与状态同列, 有错才占行。
            Label {
                text: Bridge.lastError
                visible: text !== ""
                color: Theme.err
                font.pixelSize: Theme.fsSmall
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
            }
        }

        // ── 右列: 操作入口(不可压缩) ──
        RowLayout {
            spacing: 6
            Layout.alignment: Qt.AlignVCenter
            Layout.minimumWidth: openDriveBtn.width

            // 打开 iCloud 同步根目录。
            // ★ "刷新"按钮已随 P2 上移到全局顶栏, 这里不再重复。
            AppButton {
                id: openDriveBtn
                kind: "quiet"
                iconKind: "folder"
                minW: 34
                padH: 8
                onClicked: Bridge.openDriveRoot()
                ToolTip.visible: hovered
                ToolTip.text: "打开 iCloud 目录\n" + Bridge.driveRoot
                ToolTip.delay: 600
            }
        }
    }
}
