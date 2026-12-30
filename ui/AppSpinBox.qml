// ======================================================================
//  AppSpinBox.qml  -  全局唯一样式的数字输入框
//
//  P6: 设置页"刷新间隔/卡死判定阈值"从滑块改输入框 —— 滑块改一个
//  精确值要拖很久, 输入框直接键入。样式与 AppButton/AppComboBox 一套
//  (Theme 底色/边框/圆角, 高度 btnH), 右侧 +/− 两个小步进键。
//
//  接线约定(同 AppSwitch 的绑定规则):
//    value: Bridge.xxx        ← 绑定, 永远显示后端真值
//    onValueModified: Bridge.xxx = value
//    onValueModified 只在用户改值时触发, 绑定推送不会触发它,
//    所以不会形成回环; 后端写失败 emit xxxChanged 推回真值, 显示自动复位。
// ======================================================================
import QtQuick 2.15
import QtQuick.Controls 2.15

SpinBox {
    id: control

    implicitHeight: Theme.btnH
    // 输入区 + 两个步进键的宽度由各使用处按需给 Layout.preferredWidth
    font.pixelSize: Theme.fsSmall
    editable: true
    // 数字用等宽字体, 键入时宽度不跳
    font.family: "Consolas, monospace"

    // ── 输入框主体 ──
    background: Rectangle {
        radius: Theme.radius
        color: (control.pressed || control.hovered) ? Theme.bgHover : Theme.bgInput
        border.color: control.hovered ? Theme.info : Theme.borderHi
        border.width: 1
        Behavior on color { ColorAnimation { duration: Theme.durHover } }
        Behavior on border.color { ColorAnimation { duration: Theme.durHover } }
    }

    // ── 数字输入区 ──
    // editable SpinBox 的 contentItem 必须是 TextInput(承担键入与校验),
    // 宽度让开右侧两个步进键。
    contentItem: TextInput {
        z: 2
        width: control.width
              - control.up.indicator.width - control.down.indicator.width
              - Theme.sp
        x: Theme.sp / 2
        height: control.height

        text: control.displayText
        font: control.font
        color: control.enabled ? Theme.textMid : Theme.textLo
        selectionColor: Theme.info
        selectedTextColor: Theme.bgInput
        horizontalAlignment: TextInput.AlignHCenter
        verticalAlignment: TextInput.AlignVCenter
        readOnly: !control.editable
        validator: control.validator
        inputMethodHints: Qt.ImhFormattedNumbersOnly
    }

    // ── 步进键: 减 / 加 ──
    // 用文字 +/-(普通 ASCII 字形, 无字体回退风险; 此前用过 U+2014 一类
    // 符号在部分字体下渲染成实心竖条, 教训见 HomePage 卡片注释)。
    // ★ 步进键**永远不铺底色**(P7): 原来悬停时铺 bgHover, 那块不透明
    //   填充会把压在下面的外框边线盖掉, 输入框变成"只有中间两条横线、
    //   左右不封口"的破相(用户实测截图)。悬停反馈只做**符号提亮**,
    //   外框在任何状态下都完整闭合。
    // ★ 不加 MouseArea: SpinBox 的指示器点击由控件原生处理(官方
    //   Customizing SpinBox 示例也是纯 Item + 文字), 再叠 MouseArea 会
    //   与原生处理打架(可能双步进)。
    down.indicator: Rectangle {
        x: 0
        width: Theme.btnH * 0.7
        height: control.height
        color: "transparent"

        Text {
            anchors.centerIn: parent
            text: "-"
            color: control.enabled
                   ? (control.down.pressed || control.down.hovered
                      ? Theme.textHi : Theme.textMid)
                   : Theme.textLo
            font.pixelSize: Theme.fsBody
            font.bold: true
            Behavior on color { ColorAnimation { duration: Theme.durHover } }
        }
    }

    up.indicator: Rectangle {
        x: control.width - width
        width: Theme.btnH * 0.7
        height: control.height
        color: "transparent"

        Text {
            anchors.centerIn: parent
            text: "+"
            color: control.enabled
                   ? (control.up.pressed || control.up.hovered
                      ? Theme.textHi : Theme.textMid)
                   : Theme.textLo
            font.pixelSize: Theme.fsBody
            font.bold: true
            Behavior on color { ColorAnimation { duration: Theme.durHover } }
        }
    }

    // ── 输入区与步进键之间的细分隔线 ──
    // 两个步进键本身无底色, 需要一根 1px 竖线把"这里可以点"的
    // 热区边界画出来, 否则三块连成一片, 看不出哪是输入哪是步进。
    Rectangle {
        x: control.down.indicator.width
        width: 1
        height: control.height - 6
        y: 3
        color: Theme.border
    }
    Rectangle {
        x: control.width - control.up.indicator.width - 1
        width: 1
        height: control.height - 6
        y: 3
        color: Theme.border
    }
}
