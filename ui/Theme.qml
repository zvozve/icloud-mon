// ======================================================================
//  Theme.qml  -  全局主题 (单例)
//
//  颜色/字号只在这里定义, 组件一律引用, 不写死。
//
//  ★ 从 1.0.9 起有**两套配色**(深色 / 浅色)和**三档模式**:
//      "auto"  跟随系统 —— 系统是深色就用深色, 系统是浅色就用浅色,
//                        系统在设置里切换时界面跟着变(不需要重启);
//      "light" 固定浅色;
//      "dark"  固定深色(1.0.8 及以前的唯一形态)。
//
//  分层结构见下方两套调色板: 四个背景层次(bgRoot < bgPanel < bgCard)
//  + 导航栏 + 输入框 + 边框 + 三级文字 + 语义色。浅色那套是同一套语义
//  反过来取色(越大越亮), 组件不需要知道自己处在哪套主题里。
//
//  ★ 系统明暗怎么取: Application.styleHints.colorScheme(Qt 6.5+)。
//    Qt 6.8 的 Windows 平台插件会读取系统的"应用模式"
//    (HKCU\...\Themes\Personalize\AppsUseLightTheme), 并在用户切换时
//    发 colorSchemeChanged —— 所以这里用绑定就够了, 不必轮询注册表。
//
//  ★ 用户的模式选择不在这里持久化: 它由 Bridge.themeMode 持有(写注册表
//    ui/themeMode), Main.qml 启动与设置变更时把它同步进 mode。
//    单例里不直接读 Bridge 上下文属性的原因: 单例由引擎创建, 不保证能
//    解析到主窗口的上下文属性, 显式转一手最稳。
// ======================================================================
pragma Singleton
import QtQuick 2.15

QtObject {
    id: theme

    // ── 模式 ──
    // 取值: "auto" | "light" | "dark"。非法值按 "auto" 处理。
    property string mode: "auto"

    // 系统当前是否深色。
    // colorScheme 是 Unknown 时按深色处理 —— 与旧版界面保持一致,
    // 宁可深色也不要在取不到系统信息时给出一个"半吊子"的亮色界面。
    readonly property bool systemDark: {
        if (typeof Application === "undefined" || !Application.styleHints)
            return true
        return Application.styleHints.colorScheme !== Qt.ColorScheme.Light
    }

    // 当前实际生效的明暗。设置页的按钮选中态也用它(而不是 mode),
    // 这样"跟随系统"那条按钮不会和真实效果打架。
    readonly property bool dark: mode === "dark"
                                 || (mode !== "light" && systemDark)

    // 当前生效主题的中文名, 给设置页的说明文字用
    readonly property string effectiveLabel: dark ? "深色" : "浅色"
    // 模式的中文名, 窗口标题/提示里备用
    readonly property string modeLabel:
        mode === "light" ? "浅色"
      : mode === "dark"  ? "深色"
      : "跟随系统"

    // ══════════════════════════════════════════════════════════════
    //  深色调色板(1.0.8 及以前的配色, 值一个都没改)
    // ══════════════════════════════════════════════════════════════
    readonly property QtObject pDark: QtObject {
        // 背景层次
        readonly property color bgRoot:    "#16181d"   // 最底层
        readonly property color bgPanel:   "#1e2128"   // 面板
        readonly property color bgCard:    "#252932"   // 卡片
        readonly property color bgHover:   "#2e333e"   // 悬停
        readonly property color bgInput:   "#1a1d23"   // 输入框
        readonly property color switchOff: "#1a1d23"   // 开关未选中轨道

        // 导航栏(比面板更深一层)
        readonly property color navBg:     "#1a1d23"
        readonly property color navHover:  "#2e333e"
        readonly property color navActive: "#252932"

        // 边框
        readonly property color border:    "#333945"
        readonly property color borderHi:  "#454d5c"

        // 文字
        readonly property color textHi:    "#e8eaed"
        readonly property color textMid:   "#a8b0bd"
        readonly property color textLo:    "#6b7482"

        // 语义色
        readonly property color ok:        "#3fb950"   // 正常/完成
        readonly property color warn:      "#d29922"   // 警告
        readonly property color err:       "#f85149"   // 错误/卡死
        readonly property color info:      "#58a6ff"   // 信息
        readonly property color infoHi:    "#79c0ff"   // 信息高亮(悬停/按下)
        readonly property color up:        "#3fb950"   // 上传
        readonly property color down:      "#58a6ff"   // 下载
        readonly property color idle:      "#6b7482"   // 空闲
        readonly property color accent:    "#58a6ff"   // 选中指示条/强调色
        readonly property color mixed:     "#a371f7"   // 双向传输

        // 告警横幅(深色底 + 浅红字, 直接铺在页面底色上也压得住)
        readonly property color alertBg:   "#2d1b1e"
        readonly property color alertText: "#d8a0a0"
    }

    // ══════════════════════════════════════════════════════════════
    //  浅色调色板
    //
    //  与深色**同一套语义**, 只是把层次反过来:
    //      bgRoot(灰) < bgPanel(更白) < bgCard(纯白)
    //  语义色用的是浅底上够对比的深色版本 —— 深色那套的
    //  #58a6ff / #3fb950 放到白底上对比不足, 不能直接复用。
    // ══════════════════════════════════════════════════════════════
    readonly property QtObject pLight: QtObject {
        // 背景层次
        readonly property color bgRoot:    "#eef1f5"   // 最底层(窗口)
        readonly property color bgPanel:   "#f7f9fb"   // 面板
        readonly property color bgCard:    "#ffffff"   // 卡片
        readonly property color bgHover:   "#e7ebf0"   // 悬停
        readonly property color bgInput:   "#ffffff"   // 输入框
        readonly property color switchOff: "#c6cfda"   // 开关未选中轨道(白 knob 要能看见)

        // 导航栏(比面板略深, 与深色主题的"更深一层"方向一致)
        readonly property color navBg:     "#e7ebf0"
        readonly property color navHover:  "#dde3ea"
        readonly property color navActive: "#ffffff"

        // 边框
        readonly property color border:    "#d7dce3"
        readonly property color borderHi:  "#b6bfca"

        // 文字
        readonly property color textHi:    "#1a1e24"
        readonly property color textMid:   "#4b5563"
        readonly property color textLo:    "#78808c"

        // 语义色
        readonly property color ok:        "#1a7f37"
        readonly property color warn:      "#9a6700"
        readonly property color err:       "#cf222e"
        readonly property color info:      "#0969da"
        readonly property color infoHi:    "#0550ae"
        readonly property color up:        "#1a7f37"
        readonly property color down:      "#0969da"
        readonly property color idle:      "#6e7681"
        readonly property color accent:    "#0969da"
        readonly property color mixed:     "#8250df"

        // 告警横幅(浅红底 + 深红字)
        readonly property color alertBg:   "#fdeced"
        readonly property color alertText: "#8c2f39"
    }

    // 当前生效的调色板。下面所有颜色都从这里取, 切换主题时整片自动重算。
    readonly property QtObject palette: dark ? pDark : pLight

    // ── 背景层次 ──
    readonly property color bgRoot:    palette.bgRoot
    readonly property color bgPanel:   palette.bgPanel
    readonly property color bgCard:    palette.bgCard
    readonly property color bgHover:   palette.bgHover
    readonly property color bgInput:   palette.bgInput
    // 开关"未选中"轨道。不能直接用 bgInput: 浅色主题下 bgInput 是纯白,
    // 白色圆点落在白色轨道上等于看不见开关。
    readonly property color switchOff: palette.switchOff

    // ── 边框 ──
    readonly property color border:    palette.border
    readonly property color borderHi:  palette.borderHi

    // ── 文字 ──
    readonly property color textHi:    palette.textHi
    readonly property color textMid:   palette.textMid
    readonly property color textLo:    palette.textLo

    // ── 语义色 ──
    readonly property color ok:        palette.ok
    readonly property color warn:      palette.warn
    readonly property color err:       palette.err
    readonly property color info:      palette.info
    readonly property color infoHi:    palette.infoHi
    readonly property color up:        palette.up
    readonly property color down:      palette.down
    readonly property color idle:      palette.idle
    readonly property color accent:    palette.accent
    readonly property color mixed:     palette.mixed

    // ── 告警横幅 ──
    // 原来这两个色写死在 AlertBanner.qml 里(暗红底 + #d8a0a0 正文),
    // 浅色主题下会变成"白底红字配暗红块", 所以收进调色板。
    readonly property color alertBg:   palette.alertBg
    readonly property color alertText: palette.alertText

    // ── 状态色映射 ──
    function stateColor(name) {
        switch (name) {
        // "已同步"用绿色: 它是**达成状态**(所有队列清空、游标追平),
        // 正是最该让人一眼看到的好结果。灰色太像"停用/无事发生",
        // 会让人以为程序没在工作。
        case "已同步":          return ok
        case "空闲":            return idle
        // 队列空闲但本地仍有未提交项: 是"还没提交上去", 不是"正在处理"。
        // 用中性提示色, 别用 warn(橙) —— 橙=警告, 会让人以为出问题了。
        case "待提交":          return info
        case "同步中":          return info
        case "上传中":          return up
        case "下载中":          return down
        case "双向传输":        return mixed
        case "暂存中":          return warn
        case "删除中":          return err
        case "未知":            return err
        default:                return idle
        }
    }

    // ── 导航栏 (仿 UWP NavigationView) ──
    readonly property color navBg:        palette.navBg
    readonly property color navHover:     palette.navHover
    readonly property color navActive:    palette.navActive
    readonly property int   navW:          200        // 展开宽度
    readonly property int   navWMin:        52        // 折叠宽度(仅图标)
    readonly property int   navItemH:       40
    readonly property int   navIconSize:    16

    // ── 字号 ──
    readonly property int fsTiny:  11
    readonly property int fsSmall: 12
    readonly property int fsBody:  13
    readonly property int fsTitle: 15
    readonly property int fsBig:   20
    readonly property int fsHuge:  30

    // ── 间距 ──
    readonly property int sp:      8
    readonly property int spL:     16
    readonly property int spXL:    24

    readonly property int radius:  6

    // ── 控件尺寸 ──
    // 按钮高度集中在这里。改造前 12 处按钮各自写死, 出现过 30 / 28 / 26 / 24
    // 四种高度, 并排时能看出不齐 —— 统一到这一个值。
    readonly property int btnH:       28
    // 开关轨道尺寸同理, 三个 Switch 原本各写各的
    readonly property int switchW:    42
    readonly property int switchH:    22
    readonly property int switchKnob: 16

    // 滑块尺寸。
    // ★ 这三个值必须给到控件本体: Slider 的 implicitHeight 是从
    //   background/handle 的 **implicit** 尺寸推出来的。原来两个滑块
    //   只给 background/handle 设了 width/height, 没设 implicit*,
    //   于是隐含高度算成 0, 控件被压成一条 —— 界面上轨道整条不见,
    //   只剩一个被裁掉一半的圆点。现在把高度交给控件, 内部按可用高度居中。
    readonly property int sliderH:     20
    readonly property int sliderTrack: 4
    readonly property int sliderKnob:  14
}
