// ======================================================================
//  PageHeader.qml  -  40px 全局顶栏
//
//  为什么要有它: 全局信息(同步状态 / 更新时刻)原先只散落在首页与云盘页
//  内部 —— 站在书签 / 密码 / 设置页时看不到同步状态, 也不知道数据是几秒前
//  更新的。顶栏常驻后, 任何一页看到的都是**同一份**全局信息, 不必猜。
//
//  组成(左 -> 右):
//    页名 · 状态 chip(点击跳云盘页) · 更新时刻 · 弹性空白 · 刷新
//
//  ★ 页名来自 Main 的 pageTitle, 与窗口标题同源 —— 两处各写各的必然走偏。
//  ★ 顶栏不显示告警: 告警横幅由 Main 注入在顶栏**下方**, 是独立的一条,
//    高度可变(可能多行)。挤进 40px 顶栏会把状态 chip 顶出可视区。
// ======================================================================
import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Rectangle {
    id: root

    // 页名(Main.pageTitle)
    property string pageName: ""
    // 状态 chip 被点击(调用方通常跳云盘页)
    signal stateClicked()

    implicitHeight: Theme.headerH
    color: Theme.bgRoot

    // 底部 1px 分隔线: 顶栏与内容区同底色, 没有这条线就没有"栏"的感觉
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: Theme.border
    }

    // 当前状态色(状态名 -> 色, 映射见 Theme.stateColor)
    readonly property color stateColor: Theme.stateColor(Bridge.stateName)

    // 在跑的队列项数, 按状态挑一路(双向传输是两路之和)。
    // chip 上只在有数时补 "· N 项", 常态下不显示 0。
    readonly property int activeCount: {
        switch (Bridge.stateName) {
        case "上传中":   return Bridge.upCount
        case "下载中":   return Bridge.dlCount
        case "删除中":   return Bridge.delCount
        case "双向传输": return Bridge.upCount + Bridge.dlCount
        }
        return 0
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.spL
        anchors.rightMargin: Theme.spL
        spacing: Theme.sp

        Label {
            text: root.pageName
            color: Theme.textHi
            font.pixelSize: Theme.fsTitle
            font.bold: true
        }

        // ── 状态 chip ──
        // 底色用状态色的 14% alpha: 直接用状态色再压 opacity 会把 chip 里
        // 的文字一起压暗(这是 P1 收 tint 时就踩过的坑)。
        Rectangle {
            id: chip
            height: 22
            width: chipRow.implicitWidth + 16
            radius: Theme.radiusPill
            color: Qt.rgba(root.stateColor.r, root.stateColor.g,
                           root.stateColor.b, 0.14)

            RowLayout {
                id: chipRow
                anchors.centerIn: parent
                spacing: 5

                StatusDot {
                    size: Theme.dotSm
                    dotColor: root.stateColor
                    Layout.alignment: Qt.AlignVCenter
                }
                Label {
                    text: Bridge.stateName
                         + (root.activeCount > 0 ? " · " + root.activeCount + " 项" : "")
                    color: root.stateColor
                    font.pixelSize: Theme.fsSmall
                    Layout.alignment: Qt.AlignVCenter
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.stateClicked()
                ToolTip.visible: containsMouse
                ToolTip.text: Bridge.stateDetail + "\n点击查看云盘详情"
                ToolTip.delay: 400
            }
        }

        // ── 更新时刻 ──
        // 快照时间(sidecar 每次采样更新), 旁路离线时为空 -> 显示占位符,
        // 不能留空让顶栏中间突然空一块。
        Label {
            text: "更新 " + (Bridge.timestamp !== "" ? Bridge.timestamp : "—")
            color: Theme.textLo
            font.pixelSize: Theme.fsSmall
        }

        Item { Layout.fillWidth: true }

        AppButton {
            kind: "ghost"
            minW: 60
            padH: 6
            text: "刷新"
            onClicked: Bridge.refreshNow()
            ToolTip.visible: hovered
            ToolTip.text: "立即刷新 (每 " + Bridge.refreshSec + " 秒自动)"
            ToolTip.delay: 500
        }
    }
}
