// ======================================================================
//  SettingsPage.qml  -  设置页（独立页面，不再是滑出面板）
//
//  改造自原来的覆盖层版本, 去掉了:
//    - 半透明遮罩 + MouseArea 点击关闭
//    - 滑入/滑出动画与面板圆角、关闭按钮
//  因为现在由左侧导航切页, 不再需要"弹出再收起"这层交互。
//
//  内容是竖长的一列, 所以包在 Flickable 里; 并限宽居中
//  (UWP 设置页就是这个做法, 一行拉太长不好读)。
// ======================================================================
import QtQuick 2.15
import QtQuick.Controls 2.15
// Qt6: 版本化写法(QtQuick.Dialogs 1.3)已不存在, 用无版本号形式
import QtQuick.Dialogs
import QtQuick.Layouts 1.15

Item {
    id: page

    // 默认启动页下拉的模型: 首页 + 中间四类(按当前侧边栏顺序, 只列已启用的)
    // + 设置。顺序与侧边栏保持一致, 否则下拉里的顺序和实际导航对不上;
    // 未启用的类别在侧边栏已隐藏, 这里也不再列为可选启动页。
    readonly property var pageModel: {
        // ★ 必须返回**字符串数组**(页面名), 不能是 {key,name} 对象数组。
        //
        //   原来返回 [{key:"home",name:"首页"}, ...] 并配合 textRole:"name"。
        //   但 ComboBox 的 displayText 是在 **C++ 侧**读的 model —— 对 QML
        //   的 JS 数组, 它取不到对象的 "name" 字段, 于是关闭态显示的是
        //   错的文字(实测显示"云盘"但那一项与实际选择对不上)。
        //   字符串数组是 ComboBox 的原生 model 类型, 显示绝对正确;
        //   需要 key 时用 pageKeys(下标一一对应)。
        var cats = Bridge.categories
        var m = [ "首页" ]
        var o = Bridge.navOrder
        for (var i = 0; i < o.length; ++i) {
            var enabled = true
            for (var j = 0; j < cats.length; ++j)
                if (cats[j].key === o[i]) { enabled = cats[j].enabled === true; break }
            // 只列**已启用**的类别: 未启用的在侧边栏和主页都隐藏了,
            // 这里列出来会让用户选到一个打不开的页面。
            if (enabled) m.push(Bridge.categoryName(o[i]))
        }
        m.push("设置")
        return m
    }

    // 与 pageModel 下标一一对应的 key 数组(首页固定在 0, 设置固定在末尾)
    readonly property var pageKeys: {
        var cats = Bridge.categories
        var k = [ "home" ]
        var o = Bridge.navOrder
        for (var i = 0; i < o.length; ++i) {
            var enabled = true
            for (var j = 0; j < cats.length; ++j)
                if (cats[j].key === o[i]) { enabled = cats[j].enabled === true; break }
            if (enabled) k.push(o[i])
        }
        k.push("settings")
        return k
    }

    // ── P4 小节标题 ──
    // 四组: 主题与外观 / 监控行为 / 数据与路径 / 导航与类别(方案 6.5)。
    // inline component, 组内行式布局不变, 只加标题。
    component SectionLabel: Label {
        property string title: ""
        text: title
        color: Theme.textHi
        font.pixelSize: Theme.fsTitle
        font.bold: true
        Layout.topMargin: 2
    }

    Flickable {
        id: body
        anchors.fill: parent
        contentWidth: width
        // 不要把自身 height 掺进来。Math.max(height, ...) 会给布局留下回环,
        // 实测软件渲染后端下 Qt 会报
        //   QML Flickable: Binding loop detected for property "contentHeight".
        // 而且它本来就多余: 内容不足一屏时下面的 ScrollBar policy 自己会判
        // 成 AlwaysOff, 不需要靠撑大 contentHeight 来消除滚动条。
        // 上下留白必须与 col 的 y 偏移(Theme.spXL)和底部收尾一致,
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
            // 限宽并居中。这里没有 fillHeight 子项, 所以不必给确定高度。
            width: Math.min(body.width - Theme.spL * 2, 640)
            x: (body.width - width) / 2
            y: Theme.spL
            spacing: Theme.spL

            // ★ P2: 原这里有一个 20px 的"设置"大标题 + 一根分隔线。
            //   页名已经在全局顶栏上, 同一屏写两遍"设置"只会让人觉得重复;
            //   标题下方的分隔线本来是给这个标题收尾的, 一并去掉。
            //   (P2 已删页名大标题; P4 起四组小节标题由 SectionLabel 给出。)

            SectionLabel { title: "主题与外观" }

            // ══════════════════════════════════════════════════
            //  界面主题 (跟随系统 / 浅色 / 深色)
            // ══════════════════════════════════════════════════
            // 三档互斥。P6 改下拉框(用户指定, 原为一排三按钮) ——
            // AppComboBox 与默认启动页的下拉同一套观感。
            //
            // ★ 选择写 Bridge.themeMode(持久化在 QSettings), Theme.mode
            //   由 Main.qml 跟随它 —— 这里不直接改 Theme, 单一真相源留在
            //   C++ 侧, 否则重启后界面和配置会对不上。
            RowLayout {
                Layout.fillWidth: true

                ColumnLayout {
                    spacing: 1
                    Layout.fillWidth: true
                    Label {
                        text: "界面主题"
                        color: Theme.textHi
                        font.pixelSize: Theme.fsBody
                        font.bold: true
                    }
                    Label {
                        text: "「跟随系统」随 Windows 的浅色/深色设置自动切换，"
                              + "在系统里改主题后本程序立即跟着变。当前生效："
                              + Theme.effectiveLabel
                        color: Theme.textLo
                        font.pixelSize: Theme.fsSmall
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                }

                // 下拉模型与 Bridge.themeMode 的取值一一对应
                // (auto/light/dark), 不另维护映射表。
                AppComboBox {
                    id: themeBox
                    Layout.preferredWidth: 130
                    Layout.alignment: Qt.AlignVCenter
                    model: [ "跟随系统", "浅色", "深色" ]
                    currentIndex: Bridge.themeMode === "light" ? 1
                                   : (Bridge.themeMode === "dark" ? 2 : 0)
                    onActivated: Bridge.themeMode = [ "auto", "light", "dark" ][index]
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }

            SectionLabel { title: "监控行为" }

            // ══════════════════════════════════════════════════
            //  开机自启动
            // ══════════════════════════════════════════════════
            RowLayout {
                Layout.fillWidth: true

                ColumnLayout {
                    spacing: 1
                    Layout.fillWidth: true
                    Label {
                        text: "开机自启动"
                        color: Theme.textHi
                        font.pixelSize: Theme.fsBody
                        font.bold: true
                    }
                    Label {
                        text: "登录 Windows 后自动运行本监控程序"
                        color: Theme.textLo
                        font.pixelSize: Theme.fsSmall
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                }

                AppSwitch {
                    id: autoStartSwitch
                    checked: Bridge.autoStart
                    onToggled: {
                        // 后端写注册表可能失败(如权限), 失败时需要回滚 UI。
                        //
                        // ★ 但**不能写 `checked = Bridge.autoStart`**:
                        //   那是对绑定属性的 JS 赋值, 会把上面
                        //   `checked: Bridge.autoStart` 这个绑定删除掉,
                        //   之后开关就永远停在最后一次手动拨到的值,
                        //   不再跟随真实状态(注册表被外部改动也感知不到)。
                        //   QML 规则: C++ 内部写属性不移除绑定, JS 赋值会。
                        //   正确做法: 调后端, 由后端在失败时 emit
                        //   autoStartChanged 把真值推回来, 绑定自然复位。
                        if (!Bridge.setAutoStart(checked))
                            console.warn("[Settings] 开机自启动设置失败, 等待后端回推真值")
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }

            // ══════════════════════════════════════════════════
            //  退出按钮执行后台最小化
            // ══════════════════════════════════════════════════
            // 只有两态, 用开关而不是下拉: "退出即结束 / 退出但后台常驻"。
            // 默认关(开=后台常驻), 与历史行为一致。
            RowLayout {
                Layout.fillWidth: true

                ColumnLayout {
                    spacing: 1
                    Layout.fillWidth: true
                    Label {
                        text: "退出按钮执行后台最小化"
                        color: Theme.textHi
                        font.pixelSize: Theme.fsBody
                        font.bold: true
                    }
                    Label {
                        text: "开启：点退出按钮只关闭窗口（不占任务栏），"
                              + "程序仍在后台监控；双击托盘图标可重新打开，"
                              + "右键托盘图标可退出。"
                              + "关闭（默认）：点退出按钮直接结束程序。"
                        color: Theme.textLo
                        font.pixelSize: Theme.fsSmall
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                }

                AppSwitch {
                    id: closeToTraySwitch
                    checked: Bridge.closeToTray
                    onToggled: Bridge.closeToTray = checked
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }

            // ══════════════════════════════════════════════════
            //  关窗到后台时是否弹通知
            // ══════════════════════════════════════════════════
            RowLayout {
                Layout.fillWidth: true

                ColumnLayout {
                    spacing: 1
                    Layout.fillWidth: true
                    Label {
                        text: "关闭窗口后台运行时弹通知"
                        color: Theme.textHi
                        font.pixelSize: Theme.fsBody
                        font.bold: true
                    }
                    Label {
                        text: "仅在开启「退出按钮执行后台最小化」时生效。"
                              + "开启：关闭窗口退到后台时发一条 Windows 系统通知；"
                              + "关闭：静默退到后台，只看托盘图标。"
                        color: Theme.textLo
                        font.pixelSize: Theme.fsSmall
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                }

                AppSwitch {
                    id: minimizeNotifySwitch
                    checked: Bridge.minimizeNotify
                    onToggled: Bridge.minimizeNotify = checked
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }

            // ══════════════════════════════════════════════════
            //  刷新间隔(P6: 滑块 -> 数字输入框, 精确值直接键入)
            // ══════════════════════════════════════════════════
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        text: "刷新间隔"
                        color: Theme.textHi
                        font.pixelSize: Theme.fsBody
                        font.bold: true
                        Layout.fillWidth: true
                    }
                    // 接线同 AppSwitch 规则: value 绑后端真值,
                    // onValueModified(仅用户改动触发)写回; 写失败时
                    // 后端 emit refreshSecChanged 推回真值, 显示自动复位。
                    AppSpinBox {
                        id: refreshSpin
                        Layout.preferredWidth: 120
                        from: 1
                        to: 120
                        stepSize: 1
                        value: Bridge.refreshSec
                        onValueModified: Bridge.refreshSec = value
                    }
                    Label {
                        text: "秒"
                        color: Theme.textLo
                        font.pixelSize: Theme.fsSmall
                    }
                }

                Label {
                    // 间隔越大越省资源, 但反应越慢
                    text: refreshSpin.value <= 2 ? "实时(较耗资源)"
                          : refreshSpin.value <= 10 ? "推荐"
                          : refreshSpin.value <= 30 ? "省资源" : "很省资源(反应慢)"
                    color: Theme.textLo
                    font.pixelSize: Theme.fsTiny
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }

            // ══════════════════════════════════════════════════
            //  卡死阈值(P6: 滑块 -> 数字输入框)
            // ══════════════════════════════════════════════════
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        text: "卡死判定阈值"
                        color: Theme.textHi
                        font.pixelSize: Theme.fsBody
                        font.bold: true
                        Layout.fillWidth: true
                    }
                    // 写回时对齐 30 秒步进: 手键任意值都会归到最近的
                    // 30 倍数(与旧滑块行为一致), 后端推回后输入框显示归一值。
                    AppSpinBox {
                        id: stallSpin
                        Layout.preferredWidth: 120
                        from: 30
                        to: 1800
                        stepSize: 30
                        value: Bridge.stallSec
                        onValueModified:
                            Bridge.stallSec = Math.round(value / 30) * 30
                    }
                    Label {
                        text: "秒"
                        color: Theme.textLo
                        font.pixelSize: Theme.fsSmall
                    }
                }

                Label {
                    text: stallSpin.value <= 120 ? "灵敏(易误报)"
                          : stallSpin.value <= 420 ? "推荐, 5 分钟内无变化即告警"
                          : "迟钝"
                    color: Theme.textLo
                    font.pixelSize: Theme.fsTiny
                }

                Label {
                    text: "判定规则: 有任务在跑, 但队列计数持续不变 = 卡死。空闲不判定。"
                    color: Theme.textLo
                    font.pixelSize: Theme.fsTiny
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }

            // ══════════════════════════════════════════════════
            //  系统通知（Windows 通知中心；窗口在前台时同步弹窗口内提醒）
            //  P4: 归入「监控行为」组 —— 它是告警送达行为的开关与自检。
            // ══════════════════════════════════════════════════
            RowLayout {
                Layout.fillWidth: true

                ColumnLayout {
                    spacing: 1
                    Layout.fillWidth: true
                    Label {
                        text: "系统通知"
                        color: Theme.textHi
                        font.pixelSize: Theme.fsBody
                        font.bold: true
                    }
                    Label {
                        text: "iCloud 卡死时发一条 Windows 系统通知（进通知中心，"
                              + "窗口最小化或隐藏也能收到）；窗口正好在前台时，"
                              + "同时再弹一条窗口内提醒"
                        color: Theme.textLo
                        font.pixelSize: Theme.fsSmall
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                    // 系统通知被用户在 Windows 设置里关掉时必须说出来 ——
                    // 否则告警会"看起来发了、实际没人看见"。
                    Label {
                        visible: !Bridge.systemNotifyAvailable
                        text: "⚠ 系统通知当前不可用（可能被 Windows 设置或"
                              + "专注助手拦下）；告警将只弹窗口内提醒"
                        color: Theme.warn
                        font.pixelSize: Theme.fsSmall
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                }

                AppButton {
                    id: testNotifyBtn
                    kind: "ghost"
                    text: "测试系统通知"
                    onClicked: Bridge.testSystemNotification()
                    ToolTip.visible: hovered
                    ToolTip.text: "立即发一条 Windows 系统通知；窗口在前台时同时弹窗口内提醒"
                    ToolTip.delay: 600
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }

            SectionLabel { title: "数据与路径" }

            // ══════════════════════════════════════════════════
            //  同步根目录
            // ══════════════════════════════════════════════════
            RowLayout {
                Layout.fillWidth: true

                ColumnLayout {
                    spacing: 1
                    Layout.fillWidth: true
                    Label {
                        text: "同步根目录"
                        color: Theme.textHi
                        font.pixelSize: Theme.fsBody
                        font.bold: true
                    }
                    Label {
                        text: "点「浏览」选择 iCloud Drive 本地文件夹"
                        color: Theme.textLo
                        font.pixelSize: Theme.fsSmall
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                    // 当前值走 Bridge 属性而非 DriveRoot 上下文属性 ——
                    // 后者是启动时的快照, 改完不会刷新。
                    Label {
                        text: Bridge.driveRoot
                        color: Theme.info
                        font.pixelSize: Theme.fsTiny
                        font.family: "Consolas, monospace"
                        elide: Text.ElideMiddle
                        Layout.fillWidth: true
                    }
                }

                AppButton {
                    id: browseDriveBtn
                    kind: "ghost"
                    text: "浏览"
                    onClicked: driveDialog.open()
                }

                AppButton {
                    id: resetDriveBtn
                    kind: "ghost"
                    text: "默认"
                    // 只在"用户覆盖过"(注册表里有 driveRoot)时才显示 ——
                    // 以前是拿根目录去比那串硬编码默认值, 硬编码已删。
                    visible: Bridge.driveRootIsCustom
                    onClicked: Bridge.resetDriveRoot()
                    ToolTip.visible: hovered
                    ToolTip.text: "恢复默认路径（自动检测的 iCloud 目录）"
                    ToolTip.delay: 600
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }

            // ══════════════════════════════════════════════════
            //  运行日志
            // ══════════════════════════════════════════════════
            RowLayout {
                Layout.fillWidth: true

                ColumnLayout {
                    spacing: 1
                    Layout.fillWidth: true
                    Label {
                        text: "运行日志"
                        color: Theme.textHi
                        font.pixelSize: Theme.fsBody
                        font.bold: true
                    }
                    Label {
                        text: "按天记录同步变化、运行状态与操作记录"
                        color: Theme.textLo
                        font.pixelSize: Theme.fsSmall
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                    Label {
                        text: Bridge.logFile
                        color: Theme.textLo
                        font.pixelSize: Theme.fsTiny
                        font.family: "Consolas, monospace"
                        elide: Text.ElideMiddle
                        Layout.fillWidth: true
                    }
                }

                AppButton {
                    id: logBtn
                    kind: "ghost"
                    text: "打开"
                    onClicked: Bridge.openLogDir()
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }

            // ══════════════════════════════════════════════════
            //  路径信息 (只读)
            // ══════════════════════════════════════════════════
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: pathCol.implicitHeight + 12
                color: Theme.bgInput
                radius: Theme.radius
                border.color: Theme.border
                border.width: 1

                // ★ pathCol 不用 anchors.fill(只用父宽), 高度也**不能**写
                //   `height: implicitHeight` —— 那是自引用(implicitHeight
                //   由自己的子项算出), 会构成
                //   父矩形高 ← pathCol.implicitHeight ← pathCol.height(自引用)
                //   的绑定循环, 实测报 contentHeight Binding loop。
                //   高度完全不设, 让 Layout 自己按内容撑开。
                ColumnLayout {
                    id: pathCol
                    width: parent.width - 12
                    anchors.horizontalCenter: parent.horizontalCenter
                    // ★ 同 CategoryPage.detailCol: 只写 horizontalCenter 时
                    //   y 默认 0, 内容会压在上边框上(实测上边距仅 3px)。
                    //   必须补垂直居中, 上下才都有留白。
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Label {
                        text: "同步根: " + Bridge.driveRoot
                        color: Theme.textLo
                        font.pixelSize: Theme.fsTiny
                        font.family: "Consolas, monospace"
                        elide: Text.ElideMiddle
                        Layout.fillWidth: true
                    }
                    Label {
                        text: "历史: " + Bridge.stateFilePath()
                        color: Theme.textLo
                        font.pixelSize: Theme.fsTiny
                        font.family: "Consolas, monospace"
                        elide: Text.ElideMiddle
                        Layout.fillWidth: true
                    }
                    Label {
                        text: "版本: " + AppVersion + "  |  iCloud " + Bridge.clientVersion
                        color: Theme.textLo
                        font.pixelSize: Theme.fsTiny
                    }
                }
            }

            // ══════════════════════════════════════════════════
            //  项目仓库 (点击用默认浏览器打开)
            //  P4: 与版本信息并入「数据与路径」组尾卡片。
            // ══════════════════════════════════════════════════
            Rectangle {
                id: repoBox
                Layout.fillWidth: true
                // ★ 固定高度, 不用 repoRow.implicitHeight 推导。
                //   之前写成 anchors.fill 的 RowLayout + 父矩形高度依赖其
                //   implicitHeight, 形成循环: 父.height ← row.implicitHeight
                //   ← (row anchors.fill 父) ← 父.height。点击开关触发重算时
                //   Qt 报 "Binding loop detected for contentHeight",
                //   表现为界面出现随机彩色线条(渲染撕裂)。这里断开依赖。
                Layout.preferredHeight: 28
                color: Theme.bgInput
                radius: Theme.radius
                border.color: repoMouse.containsMouse ? Theme.info : Theme.border
                border.width: 1
                Behavior on border.color { ColorAnimation { duration: Theme.durHover } }

                Label {
                    id: repoTitle
                    anchors.left: parent.left
                    anchors.leftMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    text: "项目仓库"
                    color: Theme.textLo
                    font.pixelSize: Theme.fsTiny
                }

                Label {
                    id: repoLink
                    // 仓库地址单点来源, 换仓库改这一处即可
                    readonly property string url: "https://github.com/zvozve/icloud-mon"
                    anchors.left: repoTitle.right
                    anchors.leftMargin: Theme.sp
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    text: url
                    color: repoMouse.containsMouse ? Theme.infoHi : Theme.info
                    font.pixelSize: Theme.fsTiny
                    font.underline: repoMouse.containsMouse
                    elide: Text.ElideRight
                }

                MouseArea {
                    id: repoMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Bridge.openUrl(repoLink.url)
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }

            SectionLabel { title: "导航与类别" }

            // ══════════════════════════════════════════════════
            //  类别启用状态（手动指定）
            // ══════════════════════════════════════════════════
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        text: "类别启用状态"
                        color: Theme.textHi
                        font.pixelSize: Theme.fsBody
                        font.bold: true
                        Layout.fillWidth: true
                    }
                    // 原「侧边栏顺序」区的恢复默认入口保留在这里(P6 移除了排序区)
                    AppButton {
                        id: resetOrderBtn
                        kind: "ghost"
                        text: "恢复默认顺序"
                        onClicked: Bridge.resetNavOrder()
                        ToolTip.visible: hovered
                        ToolTip.text: "中间四类的排序恢复为 云盘/相册/密码/书签"
                        ToolTip.delay: 600
                    }
                }
                Label {
                    Layout.fillWidth: true
                    text: "自动检测只对云盘和相册可靠；密码和书签检测不出来"
                          + "（真正的开关存在被 iCloud 独占锁定的配置里）。"
                          + "请在下面手动指定，点「自动」可恢复为自动检测。"
                    color: Theme.textLo
                    font.pixelSize: Theme.fsTiny
                    wrapMode: Text.WordWrap
                }
                Label {
                    Layout.fillWidth: true
                    text: "排序：在左侧边栏按住类别项上下拖动即可，首页与设置位置固定。"
                    color: Theme.textLo
                    font.pixelSize: Theme.fsTiny
                    wrapMode: Text.WordWrap
                }

                Repeater {
                    model: Bridge.categories

                    delegate: RowLayout {
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        spacing: Theme.sp

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Label {
                                text: modelData.name
                                      + (modelData.userSet ? "（手动指定）"
                                                           : "（自动检测）")
                                color: Theme.textHi
                                font.pixelSize: Theme.fsSmall
                                font.bold: true
                            }
                            Label {
                                Layout.fillWidth: true
                                text: "自动检测："
                                      + (modelData.autoOn ? "已启用" : "未启用")
                                      + " · " + modelData.autoWhy
                                color: Theme.textLo
                                font.pixelSize: Theme.fsTiny
                                elide: Text.ElideRight
                            }
                        }

                        AppButton {
                            id: autoBtn
                            kind: "ghost"
                            text: "自动"
                            enabled: modelData.userSet === true
                            onClicked: Bridge.clearCategoryEnabled(modelData.key)
                            ToolTip.visible: hovered
                            ToolTip.text: "清除手动指定，回退到自动检测"
                            ToolTip.delay: 600
                        }

                        AppSwitch {
                            checked: modelData.enabled === true
                            onToggled: Bridge.setCategoryEnabled(modelData.key,
                                                                 checked)
                        }
                    }
                }
            }

            // ★ P6: 原「侧边栏顺序」排序区已移除 —— 排序直接在侧边栏按住
            //   导航项上下拖动完成(首页/设置位置固定, 中间四类可拖),
            //   拖拽实现与坑位记录见 NavItem.qml / Main.qml。
            // ══════════════════════════════════════════════════
            //  默认启动页
            // ══════════════════════════════════════════════════
            Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }

            RowLayout {
                Layout.fillWidth: true

                ColumnLayout {
                    spacing: 1
                    Layout.fillWidth: true
                    Label {
                        text: "默认启动页"
                        color: Theme.textHi
                        font.pixelSize: Theme.fsBody
                        font.bold: true
                    }
                    Label {
                        text: "下次启动时打开哪一页"
                        color: Theme.textLo
                        font.pixelSize: Theme.fsSmall
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }
                }

                // 原来用裸 ComboBox, 走 Fusion 浅色默认皮肤, 与深色主题完全不搭。
    // 换统一的 AppComboBox(背景/文字/箭头/下拉列表全部走 Theme)。
    AppComboBox {
                    id: defaultPageBox
                    Layout.preferredWidth: 160
                    // model 现在是**字符串数组**(页面名), ComboBox 直接显示,
                    // 不需要 textRole —— 之前用 textRole 配对象数组是显示错误
                    // 的根源(C++ 侧读不到 JS 对象的 name 字段)。
                    model: page.pageModel
                    currentIndex: {
                        var k = page.pageKeys
                        for (var i = 0; i < k.length; ++i)
                            if (k[i] === Bridge.defaultPage)
                                return i
                        return 0
                    }
                    // 下标对应 pageKeys, 由它取 key 写回。
                    onActivated: Bridge.defaultPage = page.pageKeys[index]
                }
            }

            // ★ 路径信息与项目仓库已上移到「数据与路径」组(P4 重排),
            //   「导航与类别」组以默认启动页收尾。

            Item { Layout.preferredHeight: Theme.spL }
        }

        // ── 目录选择对话框 ──
        // ★ Qt6 的 QtQuick.Dialogs(6.x) 是**另一个实现**, 与 Qt5 的
        //   QtQuick.Dialogs 1.3 只有名字一样, API 完全不通用:
        //     Qt5: FileDialog { selectFolder: true }  结果取 selectedFile
        //     Qt6: **没有** selectFolder, FileDialog.FileMode 也只有
        //          OpenFile/OpenFiles/SaveFile —— 选目录是**另一个类型**
        //          FolderDialog(6.3+), 结果取 selectedFolder。
        //   踩过的坑: 写成 fileMode: FileDialog.OpenDirectory 不会报错退出,
        //   只打一条 "Unable to assign [undefined] to QQuickFileDialog::FileMode",
        //   然后对话框按"选文件"模式打开 —— 界面看着正常, 功能是错的。
        //   Qt5 的 "1.3" 版本号在 Qt6 里也不存在, 所以 import 用无版本号形式。
        FolderDialog {
            id: driveDialog
            title: "选择 iCloud Drive 目录"
            // 从当前路径打开, 避免每次都从盘符根开始翻
            currentFolder: "file:///" + Bridge.driveRoot
            // selectedFolder 是 url, toString() 得到 "file:///C:/..."。
            // ★ 刻意**不在这里**剥协议头: 解析 QUrl 只允许一处实现 ——
            //   Bridge::setDriveRoot 是唯一入口, 由它负责把 file:// URL /
            //   引号 / 分隔符统一规范化后再校验并保存。
            //   (QML 的 url 值类型也没有 toLocalFile() 可用。)
            onAccepted: Bridge.setDriveRoot(selectedFolder.toString())
        }
    }
}
