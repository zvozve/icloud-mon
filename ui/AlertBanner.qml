// ======================================================================
//  AlertBanner.qml  -  异常告警横幅
//  仅在 Bridge.anomalous 为 true 时可见 (外层控 visible)
// ======================================================================
import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

Rectangle {
    id: root
    implicitHeight: content.implicitHeight + Theme.sp * 2
    color: Theme.alertBg                    // 告警底色(深色暗红 / 浅色淡红)
    radius: Theme.radius
    border.color: Theme.err
    border.width: 1

    RowLayout {
        id: content
        anchors.fill: parent
        anchors.margins: Theme.sp
        spacing: Theme.sp

        // 图标
        Rectangle {
            Layout.preferredWidth: 22
            Layout.preferredHeight: 22
            // P1: 原来是"err 色 + opacity 0.18" —— 透明度会把里面那个 ! 也压暗;
            //     改用带 12% alpha 的语义底色 token, 文字保持原色。
            radius: Theme.radiusPill
            color: Theme.errTint

            Text {
                anchors.centerIn: parent
                text: "!"
                color: Theme.err
                font.pixelSize: Theme.fsBody
                font.bold: true
            }
        }

        // 文本
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Label {
                text: Bridge.anomalyTitle
                color: Theme.err
                font.pixelSize: Theme.fsBody
                font.bold: true
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            Label {
                text: Bridge.anomalyDetail
                visible: text !== ""
                color: Theme.alertText
                font.pixelSize: Theme.fsSmall
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }

            // 多个异常类型
            Row {
                spacing: 4
                visible: Bridge.anomalyList.length > 1
                Repeater {
                    model: Bridge.anomalyList
                    delegate: Rectangle {
                        required property string modelData
                        height: 18
                        width: tagText.implicitWidth + 10
                        radius: Theme.radiusPill
                        color: Theme.errTint
                        Text {
                            id: tagText
                            anchors.centerIn: parent
                            text: modelData
                            color: Theme.err
                            font.pixelSize: Theme.fsTiny
                        }
                    }
                }
            }
        }

        // 处理按钮
        ColumnLayout {
            spacing: 4
            Layout.alignment: Qt.AlignTop

            AppButton {
                id: fixBtn
                kind: "danger"
                minW: 88
                onClicked: Bridge.restartIcloud()
                enabled: !Bridge.busyRestarting
                text: Bridge.busyRestarting ? "处理中" : "重启 iCloud"
            }

            Label {
                Layout.alignment: Qt.AlignHCenter
                text: "重启期间 iCloud 会短暂离线，属正常现象"
                color: Theme.textLo
                font.pixelSize: Theme.fsTiny
            }
        }
    }
}
