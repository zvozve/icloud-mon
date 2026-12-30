// ======================================================================
//  NavIcon.qml  -  程序内全部几何图标(统一线风格)
//
//  P6 重画: 原实现是各写各的图元 —— 实心块与描边混用(相册是空框,
//  首页/云盘/密码/书签是实心), 各字形在 16px 盒子里的起点也不一致
//  (书签内缩 14%、首页整体居中、云盘顶满), 视觉左缘参差, 在导航栏里
//  表现为"图标没对齐、风格不一致"。
//  现在统一为一套规则:
//    · 全部字形画在同一个 24x24 设计网格里, 按控件尺寸等比缩放
//      -> 所有图标的可绘范围一致, 左缘天然对齐;
//    · 全部**只描边不填充**, 线宽统一 2(24 网格), 圆头圆角连接
//      -> 线重一致, 不再实心/空心混杂;
//    · Canvas 绘制, 颜色/尺寸变化时 requestPaint。
//  kind: "menu" | "home" | "status" | "settings"
//        | "drive" | "photos" | "passwords" | "bookmarks"
//        | "folder" | "file" | "upload" | "download" | "trash"
//
//  maskColor 已不再需要(线风格没有挖空), 属性保留只为兼容旧调用点,
//  传入值被忽略。
// ======================================================================
import QtQuick 2.15

Canvas {
    id: root

    property string kind: "home"
    property color color: Theme.textMid
    // 兼容旧 API: 线风格图标不需要挖空底色, 忽略。
    property color maskColor: "transparent"

    implicitWidth: Theme.navIconSize
    implicitHeight: Theme.navIconSize
    width: implicitWidth
    height: implicitHeight

    antialiasing: true

    onKindChanged: requestPaint()
    onColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    Component.onCompleted: requestPaint()

    onPaint: {
        var ctx = getContext("2d")
        ctx.reset()

        // 24x24 设计网格缩放到当前尺寸; lineWidth 随缩放(2/24 的线重)
        var s = width / 24
        ctx.scale(s, s)
        ctx.strokeStyle = root.color
        ctx.lineWidth = 2
        ctx.lineCap = "round"
        ctx.lineJoin = "round"

        // ── 小工具 ──
        // 直线
        function ln(x1, y1, x2, y2) {
            ctx.moveTo(x1, y1); ctx.lineTo(x2, y2)
        }
        // 折线(points: [[x,y],...])
        function poly(pts) {
            ctx.moveTo(pts[0][0], pts[0][1])
            for (var i = 1; i < pts.length; ++i) ctx.lineTo(pts[i][0], pts[i][1])
        }
        // 圆角矩形路径
        function rrect(x, y, w, h, r) {
            ctx.moveTo(x + r, y)
            ctx.lineTo(x + w - r, y); ctx.quadraticCurveTo(x + w, y, x + w, y + r)
            ctx.lineTo(x + w, y + h - r); ctx.quadraticCurveTo(x + w, y + h, x + w - r, y + h)
            ctx.lineTo(x + r, y + h); ctx.quadraticCurveTo(x, y + h, x, y + h - r)
            ctx.lineTo(x, y + r); ctx.quadraticCurveTo(x, y, x + r, y)
        }

        ctx.beginPath()
        switch (kind) {

        case "menu":
            // 三横线(汉堡)
            ln(3, 6, 21, 6); ln(3, 12, 21, 12); ln(3, 18, 21, 18)
            break

        case "home":
            // 屋顶 + 门(描边小屋)
            ctx.moveTo(3, 9); ctx.lineTo(12, 2); ctx.lineTo(21, 9)
            ctx.lineTo(21, 20); ctx.quadraticCurveTo(21, 22, 19, 22)
            ctx.lineTo(5, 22); ctx.quadraticCurveTo(3, 22, 3, 20)
            ctx.closePath()
            ctx.moveTo(9, 22); ctx.lineTo(9, 12); ctx.lineTo(15, 12); ctx.lineTo(15, 22)
            break

        case "status":
            // 三根柱
            ln(6, 20, 6, 14); ln(12, 20, 12, 4); ln(18, 20, 18, 10)
            break

        case "drive":
            // 云朵: 平底 + 三个圆丘(贝塞尔拟合, 无填充)
            ctx.moveTo(5, 19)
            ctx.lineTo(17, 19)
            ctx.quadraticCurveTo(21.5, 19, 21, 14.5)   // 右端上收
            ctx.quadraticCurveTo(20.8, 9.5, 15.5, 9.5) // 右丘
            ctx.quadraticCurveTo(14.5, 4.5, 10, 5)     // 顶丘
            ctx.quadraticCurveTo(3.5, 5, 3.5, 10.5)    // 左丘
            ctx.quadraticCurveTo(3.5, 18, 5, 19)       // 左端收口回起点
            break

        case "photos":
            // 画框 + 太阳 + 山
            rrect(3, 3, 18, 18, 2)
            ctx.moveTo(4.5, 16.5); ctx.lineTo(9, 11.5); ctx.lineTo(12.5, 15)
            ctx.moveTo(14, 13.5); ctx.lineTo(17, 16.5); ctx.lineTo(19.5, 13.5)
            ctx.moveTo(10.2, 6.8); ctx.arc(8.5, 6.8, 1.7, 0, Math.PI * 2)
            break

        case "passwords":
            // 锁: 锁梁 + 锁体
            ctx.moveTo(7, 11); ctx.lineTo(7, 7)
            ctx.arc(10, 7, 3, Math.PI, Math.PI * 2, false)
            ctx.lineTo(13, 11)
            ctx.moveTo(3, 11)
            rrect(3, 11, 18, 10, 2)
            break

        case "bookmarks":
            // 书签: 顶边圆角 + 底部燕尾
            ctx.moveTo(5, 21); ctx.lineTo(5, 5)
            ctx.quadraticCurveTo(5, 3, 7, 3)
            ctx.lineTo(17, 3)
            ctx.quadraticCurveTo(19, 3, 19, 5)
            ctx.lineTo(19, 21)
            ctx.lineTo(12, 16)
            ctx.closePath()
            break

        case "settings":
            // 三根滑条 + 旋钮位
            ln(5, 21, 5, 14); ln(5, 10, 5, 3)
            ln(12, 21, 12, 16); ln(12, 12, 12, 3)
            ln(19, 21, 19, 12); ln(19, 8, 19, 3)
            ln(2, 14, 8, 14); ln(9, 12, 15, 12); ln(16, 8, 22, 8)
            break

        case "folder":
            // 文件夹: 后标签 + 主体
            ctx.moveTo(3, 6)
            ctx.quadraticCurveTo(3, 4, 5, 4)
            ctx.lineTo(10, 4); ctx.lineTo(12, 7)
            ctx.lineTo(19, 7)
            ctx.quadraticCurveTo(21, 7, 21, 9)
            ctx.lineTo(21, 19)
            ctx.quadraticCurveTo(21, 21, 19, 21)
            ctx.lineTo(5, 21)
            ctx.quadraticCurveTo(3, 21, 3, 19)
            ctx.closePath()
            break

        case "file":
            // 页 + 折角
            ctx.moveTo(6, 3)
            ctx.quadraticCurveTo(4, 3, 4, 5)
            ctx.lineTo(4, 19)
            ctx.quadraticCurveTo(4, 21, 6, 21)
            ctx.lineTo(18, 21)
            ctx.quadraticCurveTo(20, 21, 20, 19)
            ctx.lineTo(20, 8)
            ctx.lineTo(14, 3)
            ctx.closePath()
            ctx.moveTo(14, 3); ctx.lineTo(14, 8); ctx.lineTo(20, 8)
            break

        case "upload":
            // 底托 + 上箭头
            ctx.moveTo(3, 15)
            ctx.lineTo(3, 19); ctx.quadraticCurveTo(3, 21, 5, 21)
            ctx.lineTo(19, 21); ctx.quadraticCurveTo(21, 21, 21, 19)
            ctx.lineTo(21, 15)
            poly([[17, 8], [12, 3], [7, 8]])
            ln(12, 3, 12, 15)
            break

        case "download":
            // 底托 + 下箭头
            ctx.moveTo(3, 15)
            ctx.lineTo(3, 19); ctx.quadraticCurveTo(3, 21, 5, 21)
            ctx.lineTo(19, 21); ctx.quadraticCurveTo(21, 21, 21, 19)
            ctx.lineTo(21, 15)
            poly([[7, 10], [12, 15], [17, 10]])
            ln(12, 3, 12, 15)
            break

        case "trash":
            // 桶盖 + 提手 + 桶身 + 两道竖纹
            ln(3, 6, 21, 6)
            ctx.moveTo(9, 6); ctx.lineTo(9, 4)
            ctx.quadraticCurveTo(9, 2, 11, 2)
            ctx.lineTo(13, 2)
            ctx.quadraticCurveTo(15, 2, 15, 4)
            ctx.lineTo(15, 6)
            ctx.moveTo(5, 6)
            ctx.lineTo(5, 20); ctx.quadraticCurveTo(5, 22, 7, 22)
            ctx.lineTo(17, 22); ctx.quadraticCurveTo(19, 22, 19, 20)
            ctx.lineTo(19, 6)
            ln(10, 11, 10, 17); ln(14, 11, 14, 17)
            break
        }
        ctx.stroke()
    }
}
