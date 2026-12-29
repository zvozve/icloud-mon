// ======================================================================
//  StatusDot.qml  -  统一状态点
//
//  改造前同一个"状态灯"在五个地方用了四种尺寸(10/7/5/12), 每处都就地
//  画一个 Rectangle。这里收敛成一个组件 + Theme.dot* 三档尺寸:
//      dotSm 5  → 密集列表行首的警示点
//      dotMd 7  → 图例、Toast
//      dotLg 10 → 页面主状态(首页卡片、类别页标题、状态卡)
//
//  用法: StatusDot { size: Theme.dotLg; dotColor: Theme.ok }
//
//  ★ 属性刻意不叫 color: 与 Rectangle 自带的 color 同名会变成自引用
//    (color: dot.color), 必须叫 dotColor 再转给 color。
// ======================================================================
import QtQuick 2.15

Rectangle {
    id: root

    property int size: Theme.dotMd
    property color dotColor: Theme.ok

    width: size
    height: size
    radius: size / 2
    color: dotColor
}
