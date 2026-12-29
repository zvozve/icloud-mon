# iCloudMon

Windows 上 iCloud Drive（Store 版）的同步状态监控器。

不猜测、不调私有 API：直接读 iCloud 自己的 SQLite 状态库 `iCloudDrive.db`（只读），
界面上的每个计数都是真实值。

技术栈：Qt 6.8.3（msvc2022 64bit）+ QML 界面；数据层是内嵌的 Python 旁路
（纯标准库，随单文件 exe 打包，用户无需安装 Python）；日志用 spdlog（源码随仓库）。

> 工具链变更（1.0.5）：1.0.4 及以前是 Qt 5.15.2 msvc2019 32bit，新旧两套件并存、
> 互不影响；旧 32 位构建目录保留在 `build32/`。

---

## 一、功能

### 页面划分（仿 UWP NavigationView，左侧导航切页）

| 页面 | 回答的问题 | 内容 |
|---|---|---|
| **首页** | 四类同步各自开着吗？ | iCloud 运行面板（开关/进程/游标）+ 卡死告警 + 四张类别卡片 |
| **云盘** | 云盘现在在干什么？ | 状态卡 + 上传/下载/删除三队列 + 云端分布 + 待处理项 + 回收站 |
| **相册 / 密码 / 书签** | 这类有什么数据？ | 摘要 + 明细 + 启用状态来源（三页共用一个数据驱动页面） |
| **设置** | 怎么配？ | 界面主题、类别启用、侧边栏顺序、默认启动页、自启动、刷新间隔、卡死阈值、同步根目录、日志、系统通知 |

- 导航顺序：首页固定最前、设置固定最后，中间四类可拖动/↑↓ 调整，
  存 `QSettings` 的 `nav/order`；默认启动页存 `nav/defaultPage`（只在启动时取一次）。
- 界面主题：**跟随系统（默认） / 浅色 / 深色** 三档，存 `ui/themeMode`。
  两套配色集中在 `ui/Theme.qml` 的 `pDark` / `pLight`，组件一律引用 `Theme.xxx` 不写死颜色。

### 卡死判定

「活动状态」+「活动指纹」同时成立且持续超过阈值（默认 300s，可调）即判定卡死：
红色横幅 + Windows 系统通知。指纹只由真实计数（待上传/下载/字节数等）构成，
**不含任何时间戳或速率**，否则每秒都在变、永远检不出来。

### 关键数据语义（最容易搞错的几处）

| 语义 | 判据 | 说明 |
|---|---|---|
| 追平 | `rankClient == rankServer` 且 `unapplied == 0` | 已同步的判定 |
| 真待处理 | `item_state <> 0` **且** `pcs_state <> 2` | 只看 `item_state` 会把「仅云端」误算成待办 |
| 仅云端 | `pcs_state = 2` | 按需下载（Files On-Demand），正常状态，单独计数 |
| 回收站 | `local_items.item_restore_path` 非空 | 值即原始路径；删除队列没有 `deleted_count`，用回收站数对应 |
| 类别启用 | 自动检测只是**参考值** | 开关存在被 iCloudHome 独占锁定的 `settings.dat` 里读不到；注册表 StartupTask 只对云盘/相册吻合，密码/书签不吻合。所以生效值由用户在设置页手动指定，点「自动」回退 |

---

## 二、数据来源

```
C:\Users\<用户>\AppData\Local\Packages\AppleInc.iCloud_nzyj5cx40ttqa\
    LocalCache\Local\Apple Inc\iCloudDrive\iCloudDrive.db
```

- 库被 iCloud 独占，每次采样先把 **三件套一起** 拷到临时目录再只读打开：
  `iCloudDrive.db` + `.db-wal`（漏了读到旧数据）+ `.db-shm`（漏了打不开）。
- staging 临时目录（约 18MB）用完必须删，两个清理口缺一不可：
  `atexit`（正常退出）+ 下次启动 sweep（被 kill 的场景）；sweep 有两道闸
  （目录里必须有 db、mtime 超过 6 小时），宁可漏删不误删。

| 表 / 字段 | 含义 |
|---|---|
| `client_state` / `server_state` 的 `next_syncdown_rank` | 客户端 / 服务端同步游标 |
| `unapplied_ranks` | 两游标间未应用条目数 |
| `item_recursive_properties` | 队列计数：`needs_upload_count` / `needs_download_count` / `needs_delete_doc_count` / `uploaded_count` / `downloaded_count` |
| `server_items.pcs_state` | 0=空文件 1=有本地实体 2=仅云端 4=目录 |
| `item_state` / `item_localsyncupstate` | 0=干净，非 0=待处理 / 卡在进行中 |

---

## 三、架构与目录

三层分工：**QML 界面**（只管展示与交互）→ **C++ 桥**（Bridge：进程管理、注册表、
系统通知、托盘）→ **Python 旁路**（唯一读库层，NDJSON 向 Bridge 推快照）。

```
icloud-mon/
├─ inc/ + src/       C++ 侧: Bridge / SidecarClient / SystemNotifier / AutoStart / Log…
├─ ui/               QML 全部平铺(同目录类型解析只认导入目录, 不建子目录)
│    Theme / Main / NavIcon / NavItem / HomePage / DrivePage / CategoryPage /
│    SettingsPage / StatusCard / QueuePanel / PcsPanel / AlertBanner /
│    StatusDot / ListRow / PanelNote(基础件: 状态点 / 列表行 / 说明块) /
│    AppButton / AppSwitch / AppSlider / AppComboBox
├─ resources/        qrc(QML 打包进 exe) + qmldir + icloud.svg
├─ sidecar/          Python 旁路: serve.py + icloudmon/ 包 + tests/
├─ packaging/        package.py(单文件 exe) / release.py(发版)
├─ third_party/spdlog/
└─ build.bat / CMakeLists.txt
```

统一控件约定：按钮 / 开关 / 滑块 / 下拉一律走 `AppButton` / `AppSwitch` /
`AppSlider` / `AppComboBox`，尺寸与配色取自 `Theme.btnH` 等 token，不各页手写。
图标用 `NavIcon` 图元绘制，不用图标字体（码点记错会显示成方框）。

---

## 四、构建

环境：Qt 6.8.3 msvc2022_64、CMake 3.16+、MSVC 2022 Build Tools。

```bat
build.bat                        REM vcvars64 + cmake + build + windeployqt
python packaging\package.py --version 1.0.8    REM 出单文件绿色版
```

手动构建：

```bat
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat"
cmake -S . -B build -G "Visual Studio 17 2022" -A x64 ^
      -DCMAKE_PREFIX_PATH=<Qt6 msvc2022_64 路径>
cmake --build build --config Release
```

| 坑 | 处理 |
|---|---|
| `AUTOMOC` 只扫 target sources | `add_executable` 显式列出全部 `inc/*.h` |
| spdlog 头文件多，MSVC 报 C1128 | 加 `/bigobj` |
| `qt5_add_resources` 不跟踪 QML 改动 | 用 `CMAKE_AUTORCC ON`（跟踪 qrc 内每个文件） |
| 生成器不能中途换 | 固定 VS 生成器；要换先删 `build/` |
| `windeployqt` 必须同套件 | 构建与部署指向同一 kit，Qt5/Qt6 混用必炸 |
| 环境里有 `HTTP_PROXY`/`http_proxy` 重复变量 | MSBuild 报 MSB6001；构建前清一个 |
| QML 单例 | `pragma Singleton` 必须配 `resources/qmldir` 声明 |
| 部署扫描 | `windeployqt --qmldir=ui` 必须给，否则缺 QtQuick/Dialogs |
| Qt6 选目录对话框 | 用 `FolderDialog` 取 `selectedFolder`；`FileDialog` 没有 `selectFolder`，写错不报错只打一条告警 |
| QML 布局限制 | Layout 管理的子项不能用 anchors 居中；`Rectangle` 边框在 `border.color` 分组属性里 |

---

## 五、运行时行为

| 项 | 位置 / 说明 |
|---|---|
| 用户设置 | `QSettings`：`HKCU\Software\iCloudMon\iCloudMon`（`nav/order`、`nav/defaultPage`、`ui/closeToTray`、`ui/minimizeNotify`、`ui/themeMode`、`driveRoot`、`cat_*_enabled`） |
| 日志 | exe 同级 `log\`（不可写则退 AppData），按天切分、追加写、保留 30 天、UTF-8；前缀 `[RUN]/[SYNC]/[ACTION]/[ANOMALY]/[PERF]/[SQL]/[QT]`，Qt 告警经 `qInstallMessageHandler` 转发并限流 |
| 同步根目录优先级 | 环境变量 `ICLOUD_DRIVE_ROOT` > 注册表 `driveRoot` > **数据库自动推导**（权威）> `%USERPROFILE%\iCloudDrive` |
| 根目录校验 | QML 递进来的 `file:///` URL 统一在 `paths::normalizeDriveRoot()` 规范化后再校验（目录存在 + 应有 `.Trash`） |
| 历史基线 | `%APPDATA%\iCloudMon\iCloudMon\icloud_state.jsonl`（exe 可能装在只读位置，所以不写 exe 同级） |
| 系统通知 | `SystemNotifier`：专属 STA 线程直调 WinRT ABI，UI 线程只入队；固定 tag 去重；系统通知被关时设置页显式提示并补窗口内提醒 |
| 拉起 iCloud | `explorer.exe shell:AppsFolder/AppleInc.iCloud_nzyj5cx40ttqa!iCloud`（AUMID 从 AppxManifest 取，别猜） |
| 进程探测 | `CreateToolhelp32Snapshot` 一次读内核快照（不用 tasklist，避免 GUI 线程阻塞） |

---

## 六、界面自测（离屏截图）

改 QML 后在无交互桌面也能肉眼核对：

```bat
set QT_QUICK_BACKEND=software
set ICLOUDMON_SHOT=C:/tmp/shots
set ICLOUDMON_SHOT_PAGES=首页,设置        REM 不设则逐页全截
icloudmon.exe
```

钩子只在设置了 `ICLOUDMON_SHOT` 时生效，截完自动退出（退出码 0 可作回归判据）。

---

## 七、历史关键坑（结论速查）

细节都在代码注释与 git log 里，这里只留结论防重蹈：

| 症状 | 根因 / 修法 |
|---|---|
| `Driver not loaded` 但 `db.open()` 为 true | `QSqlQuery` 无参构造绑定默认连接；本项目用具名连接，必须 `QSqlQuery q(db)` |
| 退出时崩溃（code 139） | `spdlog::shutdown()` 销毁默认 logger 后析构路径再打日志 → 用 `LogShutdownGuard` 让关日志落在所有析构之后 |
| 日志每次启动被清空、30 天保留失效 | `daily_file_sink` 参数错位（第 4 参是 `truncate`）；按真实签名重传 |
| 根目录永远是默认值 / 选目录报「不存在」 | 推导缓存被兜底值污染（None 不入缓存）；`file://` 协议头统一在 `normalizeDriveRoot()` 剥 |
| 重启 iCloud 拉不起来 | AUMID 写成了微软商店的；从 AppxManifest 取 |
| 拖动窗口周期性卡顿 | tasklist 每 3s 阻塞 GUI 线程 → 换 Toolhelp32；无限呼吸动画删除；Qt 消息按内容+10s 窗口限流 |
| 告警刷屏 | 异常是每采样上报一次的持续状态 → 去重标志先取再赋值；通知用固定 tag 替换 |

---

## 八、第三方与许可

| 组件 | 版本 | 许可 | 位置 |
|---|---|---|---|
| spdlog | v1.14.1 | MIT | `third_party/spdlog/`（含 LICENSE） |
| Qt | 6.8.3（msvc2022_64） | LGPL v3 / 商业 | 外部安装，不入库 |
| Python | 3.13（embeddable） | PSF | 打包时下载到 `build-tools/`，不入库 |
| iCloud 图标 | selfhst/icloud（Iconify） | 商标归 Apple Inc. | `resources/icloud.svg`，仅只读展示用途 |

iCloud Drive 的状态库由 Apple 创建，本项目**只读**，不修改、不上传。

> AI生成
