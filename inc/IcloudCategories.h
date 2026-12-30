// ======================================================================
//  IcloudCategories.h  -  iCloud 四类同步 (云盘/相册/密码/书签) 的状态读取
//
//  为什么要单独一个模块:
//    云盘的数据在 iCloudDrive.db, 其余三类各有各的数据源 ——
//      书签  : LocalCache/Local/Apple Inc/ChromeBookmarks/ChromeBookmarks.db
//      密码  : LocalCache/Roaming/Apple Computer/Keychains/keychain-2.db
//      相册  : LocalCache/Roaming/Apple Computer/MediaStream/local.db
//    以及各类的 UWP 后台任务开关(注册表 StartupTask\State)
//
//  ⚠ 关于"是否启用": P13 起这个概念已彻底移除。
//    历史背景: 注册表 StartupTask\State(2=启用 0=未启用) 只对云盘和
//    相册与 iCloud 设置界面吻合, 密码/书签对不上(真正的开关存在被
//    iCloud 独占锁定的 settings.dat 里, 拿不到权威值), 于是曾设计过
//    "自动检测仅供参考 + 设置页手动指定"的双轨机制。实践证明用户
//    根本不想管理这件事(四类常年全开), 手动开关只会造成困惑,
//    随 P13 整个删除: 四类一律按"可用"对待, 没有启用/未启用之分,
//    自动检测(StartupTask/State)也一并不再读取。
// ======================================================================
#ifndef ICLOUDCATEGORIES_H
#define ICLOUDCATEGORIES_H

#include <QString>
#include <QVector>

#include "IcloudSnapshot.h"

namespace icloud {

// 一条明细(标签 + 值)。页面上按行铺开显示。
struct CatDetail
{
    QString label;
    QString value;
};

struct CategoryStatus
{
    QString key;          // "drive" | "photos" | "passwords" | "bookmarks"
    QString name;         // 云盘 / 相册 / 密码 / 书签

    bool    hasData = false;   // 是否读到了真实数据
    QString summary;           // 首页卡片上的一句话
    QString note;              // 该类别页的补充说明(例如"iCloud 未暴露同步计数")
    QVector<CatDetail> details;

    // ── P5 首页仪表盘: 每类一个"核心数字" ──
    // 来自现有 payload/统计, 不新增查询。coreNum 是**已格式化**的展示串
    // (千分位/"—"), coreLabel 是单位说明("项待处理"/"条同步记录"…)。
    // coreNum 为 "—" 时首页卡片不显示数字行。
    QString coreNum;
    QString coreLabel;
};

// 四类的固定顺序(与 iCloud 设置界面一致)
inline QStringList categoryKeys()
{
    return { QStringLiteral("drive"), QStringLiteral("photos"),
             QStringLiteral("passwords"), QStringLiteral("bookmarks") };
}

class IcloudCategories
{
public:
    // 读四类的当前状态。云盘复用已采样的 Snapshot, 其余三类读各自的库。
    static QVector<CategoryStatus> readAll(const Snapshot &snap);

private:
    static CategoryStatus readDrive(const Snapshot &snap);
    static CategoryStatus readPhotos();
    static CategoryStatus readPasswords();
    static CategoryStatus readBookmarks();
};

}  // namespace icloud

#endif  // ICLOUDCATEGORIES_H
