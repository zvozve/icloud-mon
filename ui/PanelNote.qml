// ======================================================================
//  PanelNote.qml  -  统一说明块
//
//  改造前"说明 / 来源"类信息块有两套样式:
//     启用状态来源: bgInput 底 + border 描边
//     未启用说明:   bgInput 底 + borderHi 描边 + 写死 44 高度
//  同一信息层级两种描边; 写死高度在文字换行时会压字。这里统一成
//  bgInput 底 + border 描边 + 内容自撑高。
//
//  用法一(纯文字):
//      PanelNote { Layout.fillWidth: true; text: "此类同步当前标记为未启用…" }
//  用法二(带标题的多行内容, 子项自动进内部 ColumnLayout):
//      PanelNote {
//          Layout.fillWidth: true
//          Label { text: "启用状态来源"; ... }
//          Label { Layout.fillWidth: true; wrapMode: Text.WordWrap; ... }
//      }
// ======================================================================
import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Rectangle {
    id: root

    property string text: ""
    property color textColor: Theme.textMid
    property int padding: Theme.sp
    property int spacing: 4

    color: Theme.bgInput
    radius: Theme.radius
    border.color: Theme.border
    border.width: 1

    // 高度由内部内容撑开(不写死), 换行/多行都准确
    implicitHeight: inner.implicitHeight + padding * 2

    default property alias content: inner.data

    ColumnLayout {
        id: inner
        width: parent.width - root.padding * 2
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.spacing

        Label {
            visible: root.text !== ""
            text: root.text
            color: root.textColor
            font.pixelSize: Theme.fsSmall
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }
    }
}
