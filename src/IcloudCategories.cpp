#include "IcloudCategories.h"

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QHash>
#include <QSqlDatabase>
#include <QSqlError>
#include <QSqlQuery>
#include <QTemporaryDir>

#include "IcloudPaths.h"
#include "Log.h"

namespace icloud {

namespace {

// P5: 千分位格式化(首页卡片核心数字用)。C locale 的分组符就是逗号。
QString commaNumber(int v)
{
    return QLocale::c().toString(static_cast<qlonglong>(v));
}

// ── 复制 db + -wal + -shm 到进程级临时目录后只读打开 ──────────────
// 与读 iCloudDrive.db 同样的两个理由:
//   1. 直接打开会撞 iCloud 的独占锁
//   2. WAL 里未 checkpoint 的数据读不到
// 临时目录按 tag 缓存并故意不释放(随进程退出清理), 避免每次采样都新建。
struct StagedDb
{
    QSqlDatabase db;
    QString      cname;
    bool         ok = false;
};

StagedDb openStaged(const QString &src, const QString &tag, QString *err)
{
    StagedDb r;

    if (!QFile::exists(src)) {
        *err = QStringLiteral("文件不存在");
        return r;
    }

    static QHash<QString, QTemporaryDir *> dirs;
    if (!dirs.contains(tag)) {
        auto *d = new QTemporaryDir();
        if (!d->isValid()) {
            delete d;
            *err = QStringLiteral("临时目录创建失败");
            return r;
        }
        dirs.insert(tag, d);
    }
    const QString dst =
        dirs.value(tag)->filePath(QFileInfo(src).fileName());

    // 主库必须复制成功; wal/shm 可选
    QFile::remove(dst);
    if (!QFile::copy(src, dst)) {
        *err = QStringLiteral("复制主库失败");
        return r;
    }
    for (const QString &suf : { QStringLiteral("-wal"),
                                QStringLiteral("-shm") }) {
        if (!QFile::exists(src + suf))
            continue;
        QFile::remove(dst + suf);
        QFile::copy(src + suf, dst + suf);
    }

    // 连接名唯一即可; 用 tag 便于在日志里对上
    r.cname = QStringLiteral("cat_%1_%2")
                  .arg(tag)
                  .arg(QDateTime::currentMSecsSinceEpoch());
    r.db = QSqlDatabase::addDatabase(QStringLiteral("QSQLITE"), r.cname);
    // QSQLITE 默认不解析 file: URI, 必须开这个选项, 否则整串被当文件名
    r.db.setConnectOptions(QStringLiteral("QSQLITE_OPEN_URI"));
    r.db.setDatabaseName(QStringLiteral("file:%1?mode=ro").arg(dst));
    if (!r.db.open()) {
        *err = QStringLiteral("打开失败: %1").arg(r.db.lastError().text());
        r.db = QSqlDatabase();
        QSqlDatabase::removeDatabase(r.cname);
        return r;
    }
    r.ok = true;
    return r;
}

void closeStaged(StagedDb &s)
{
    if (!s.ok)
        return;
    // 必须先置空句柄再 removeDatabase, 否则报 "connection is still in use"
    s.db = QSqlDatabase();
    QSqlDatabase::removeDatabase(s.cname);
    s.ok = false;
}

// 单值查询。失败返回 -1 并把原因写进 err。
int scalar(QSqlDatabase &db, const QString &sql, QString *err)
{
    // 注意: 必须显式绑定连接 —— 无参构造的 QSqlQuery 绑的是"默认连接",
    // 而这里用的是具名连接, 会报 Driver not loaded。
    QSqlQuery q(db);
    if (!q.exec(sql) || !q.next()) {
        if (err)
            *err = q.lastError().text();
        return -1;
    }
    return q.value(0).toInt();
}

// 目录里的文件数(只数一层)
int countFiles(const QString &dir)
{
    QDir d(dir);
    if (!d.exists())
        return -1;
    return int(d.entryList(QDir::Files | QDir::NoDotAndDotDot).size());
}

}  // namespace

// ════════════════════════════════════════════════════════════════
//  四类读取
//
//  P13: "是否启用"概念已删除(见 IcloudCategories.h 头部说明)。
//  原来这里每类还会读注册表 StartupTask\State 当"自动检测参考值"
//  并输出"后台任务"明细行 —— 那套机制只对云盘/相册可靠, 密码/书签
//  检测不出且用户不想管理, 随整个启用概念一并移除(含 startupTaskState/
//  taskDesc 两个辅助函数与用户手动值存取四个静态接口)。
// ════════════════════════════════════════════════════════════════
CategoryStatus IcloudCategories::readDrive(const Snapshot &snap)
{
    CategoryStatus c;
    c.key  = QStringLiteral("drive");
    c.name = QStringLiteral("云盘");

    c.hasData = snap.dbOk;
    if (!snap.dbOk) {
        c.summary = snap.stateDetail().isEmpty()
                        ? QStringLiteral("数据库不可读")
                        : snap.stateDetail();
        c.note = QStringLiteral("iCloudDrive.db 不可读, 暂时拿不到同步明细。");
        c.coreNum = QStringLiteral("—");
        return c;
    }

    const QueueStat &q = snap.queue;
    // P5: 核心数字 = 真实待处理项(排除仅云端, 口径与首页详情一致)
    c.coreNum   = commaNumber(snap.pendingItems.size() + snap.pendingDirCount);
    c.coreLabel = QStringLiteral("项待处理");
    c.summary = QStringLiteral("%1 · 上传 %2 · 下载 %3 · 删除 %4")
                    .arg(snap.stateName())
                    .arg(q.needUpCount)
                    .arg(q.needDlCount)
                    .arg(q.needDelCount);

    c.details.append({ QStringLiteral("当前状态"), snap.stateName() });
    c.details.append({ QStringLiteral("同步游标"),
                       snap.hasRank
                           ? QStringLiteral("client=%1 server=%2 待应用=%3 → %4")
                                 .arg(snap.rankClient).arg(snap.rankServer)
                                 .arg(snap.unapplied)
                                 .arg(snap.inSync ? QStringLiteral("已追平")
                                                  : QStringLiteral("追赶中"))
                           : QStringLiteral("不可读") });
    c.details.append({ QStringLiteral("待上传"),
                       QStringLiteral("%1 个").arg(q.needUpCount) });
    c.details.append({ QStringLiteral("待下载"),
                       QStringLiteral("%1 个").arg(q.needDlCount) });
    c.details.append({ QStringLiteral("待删除"),
                       QStringLiteral("%1 个").arg(q.needDelCount) });
    c.details.append({ QStringLiteral("待处理项"),
                       QStringLiteral("%1 个")
                           .arg(snap.pendingItems.size()
                                + snap.pendingDirCount) });
    c.details.append({ QStringLiteral("回收站"),
                       QStringLiteral("%1 项（可恢复）").arg(snap.trashCount) });
    c.details.append({ QStringLiteral("仅云端"),
                       QStringLiteral("%1 项（按需下载）").arg(snap.cloudOnlyCount) });
    // 这一项原来叫"活跃 zone", 显示 server_zones 里 currentrequestid<>' 的
    // 数量。实测那**不是活跃信号** —— com.apple.CloudDocs 与
    // iCloud.md.obsidian 的 currentrequestid 是 iCloud 常驻注册的请求 id,
    // 常态非空、同步完成后也不清, 所以这个数字长期是 2, 毫无信息量,
    // 还会让人以为"一直有 2 个任务在跑"。
    // 换成真正反映同步进度的游标: client/server 是否追平 + 待应用条数。
    c.details.append({ QStringLiteral("同步游标"),
                       QStringLiteral("%1（待应用 %2 项）")
                           .arg(snap.inSync ? QStringLiteral("已追平")
                                            : QStringLiteral("未追平"))
                           .arg(snap.unapplied) });

    c.note = QStringLiteral("云盘的全部计数都来自 iCloudDrive.db, 是真实值。");
    return c;
}

CategoryStatus IcloudCategories::readPhotos()
{
    CategoryStatus c;
    c.key  = QStringLiteral("photos");
    c.name = QStringLiteral("相册");

    // 媒体流库
    QString err;
    StagedDb m = openStaged(paths::mediaStreamDb(), QStringLiteral("ms"), &err);
    int nLib = -1, nAsset = -1, nDown = -1;
    if (m.ok) {
        nLib   = scalar(m.db, QStringLiteral("SELECT COUNT(*) FROM Library"), nullptr);
        nAsset = scalar(m.db, QStringLiteral("SELECT COUNT(*) FROM Asset"), nullptr);
        nDown  = scalar(m.db,
                        QStringLiteral("SELECT COUNT(*) FROM DownloadedAssets"),
                        nullptr);
        closeStaged(m);
    }

    const int thumbsHi =
        countFiles(paths::photoLibraryDir() + QStringLiteral("/ThumbsHigh"));
    const int thumbsLo =
        countFiles(paths::photoLibraryDir() + QStringLiteral("/ThumbsLow"));

    // 有数据 = 媒体流库里有图库记录, 或缩略图目录非空
    c.hasData = (nLib > 0) || (thumbsHi > 0) || (thumbsLo > 0);

    c.details.append({ QStringLiteral("图库记录"),
                       nLib < 0 ? QStringLiteral("读取失败")
                                : QStringLiteral("%1 行").arg(nLib) });
    c.details.append({ QStringLiteral("本地 Asset"),
                       nAsset < 0 ? QStringLiteral("读取失败")
                                  : QStringLiteral("%1 行").arg(nAsset) });
    c.details.append({ QStringLiteral("已下载 Asset"),
                       nDown < 0 ? QStringLiteral("读取失败")
                                 : QStringLiteral("%1 行").arg(nDown) });
    c.details.append({ QStringLiteral("本地缩略图"),
                       QStringLiteral("高 %1 / 低 %2")
                           .arg(thumbsHi < 0 ? QStringLiteral("无")
                                             : QString::number(thumbsHi))
                           .arg(thumbsLo < 0 ? QStringLiteral("无")
                                             : QString::number(thumbsLo)) });
    c.details.append({ QStringLiteral("媒体流库"), paths::mediaStreamDb() });
    if (m.ok == false && !err.isEmpty())
        c.details.append({ QStringLiteral("读取媒体流库"), err });

    if (c.hasData) {
        c.coreNum   = nLib < 0 ? QStringLiteral("—") : commaNumber(nLib);
        c.coreLabel = QStringLiteral("行图库记录");
        c.summary = QStringLiteral("%1 个图库 · 缩略图 %2")
                        .arg(nLib < 0 ? 0 : nLib)
                        .arg(thumbsHi < 0 ? 0 : thumbsHi);
    } else {
        c.summary = QStringLiteral("本地无相册数据");
        c.coreNum   = QStringLiteral("—");
        c.coreLabel = QStringLiteral("行图库记录");
    }

    c.note = QStringLiteral(
        "iCloud 未暴露相册的同步进度, 这里只能给出本地图库与缩略图的实有数据。"
        "相册关闭时这些都会是空的。");
    return c;
}

CategoryStatus IcloudCategories::readPasswords()
{
    CategoryStatus c;
    c.key  = QStringLiteral("passwords");
    c.name = QStringLiteral("密码");

    QString err;
    StagedDb k = openStaged(paths::keychainDb(), QStringLiteral("kc"), &err);
    int nInet = -1, nGenp = -1, nKeys = -1;
    if (k.ok) {
        // inet = 网站/互联网密码, genp = 通用密码
        nInet = scalar(k.db, QStringLiteral("SELECT COUNT(*) FROM inet"), nullptr);
        nGenp = scalar(k.db, QStringLiteral("SELECT COUNT(*) FROM genp"), nullptr);
        nKeys = scalar(k.db, QStringLiteral("SELECT COUNT(*) FROM keys"), nullptr);
        closeStaged(k);
    }

    c.hasData = (nInet > 0) || (nGenp > 0);

    c.details.append({ QStringLiteral("网站密码"),
                       nInet < 0 ? QStringLiteral("读取失败")
                                 : QStringLiteral("%1 条").arg(nInet) });
    c.details.append({ QStringLiteral("通用密码"),
                       nGenp < 0 ? QStringLiteral("读取失败")
                                 : QStringLiteral("%1 条").arg(nGenp) });
    c.details.append({ QStringLiteral("密钥"),
                       nKeys < 0 ? QStringLiteral("读取失败")
                                 : QStringLiteral("%1 条").arg(nKeys) });
    c.details.append({ QStringLiteral("钥匙串库"), paths::keychainDb() });
    if (!k.ok && !err.isEmpty() && err != QStringLiteral("文件不存在"))
        c.details.append({ QStringLiteral("读取钥匙串库"), err });

    if (c.hasData) {
        c.coreNum   = commaNumber((nInet < 0 ? 0 : nInet) + (nGenp < 0 ? 0 : nGenp));
        c.coreLabel = QStringLiteral("条密码");
        c.summary = QStringLiteral("本地钥匙串 %1 条")
                        .arg((nInet < 0 ? 0 : nInet) + (nGenp < 0 ? 0 : nGenp));
    } else {
        c.summary = QStringLiteral("本地无钥匙串数据");
        c.coreNum   = QStringLiteral("—");
        c.coreLabel = QStringLiteral("条密码");
    }

    c.note = QStringLiteral(
        "iCloud 未暴露密码的同步计数, 这里只统计本地钥匙串条目数。");
    return c;
}

CategoryStatus IcloudCategories::readBookmarks()
{
    CategoryStatus c;
    c.key  = QStringLiteral("bookmarks");
    c.name = QStringLiteral("书签");

    QString err;
    StagedDb b = openStaged(paths::bookmarksDb(), QStringLiteral("bm"), &err);
    int nCli = -1, nSrv = -1, nSync = -1, nDel = -1, nZone = -1;
    if (b.ok) {
        nCli  = scalar(b.db, QStringLiteral("SELECT COUNT(*) FROM ClientRecords"), nullptr);
        nSrv  = scalar(b.db, QStringLiteral("SELECT COUNT(*) FROM ServerRecords"), nullptr);
        nSync = scalar(b.db, QStringLiteral("SELECT COUNT(*) FROM SyncRecords"), nullptr);
        nDel  = scalar(b.db, QStringLiteral("SELECT COUNT(*) FROM DeletedRecordIDs"), nullptr);
        nZone = scalar(b.db, QStringLiteral("SELECT COUNT(*) FROM Zones"), nullptr);
        closeStaged(b);
    }

    c.hasData = (nCli > 0) || (nSrv > 0);

    c.details.append({ QStringLiteral("客户端记录"),
                       nCli < 0 ? QStringLiteral("读取失败")
                                : QStringLiteral("%1 条").arg(nCli) });
    c.details.append({ QStringLiteral("服务端记录"),
                       nSrv < 0 ? QStringLiteral("读取失败")
                                : QStringLiteral("%1 条").arg(nSrv) });
    c.details.append({ QStringLiteral("同步记录"),
                       nSync < 0 ? QStringLiteral("读取失败")
                                 : QStringLiteral("%1 条").arg(nSync) });
    c.details.append({ QStringLiteral("待删除记录"),
                       nDel < 0 ? QStringLiteral("读取失败")
                                : QStringLiteral("%1 条").arg(nDel) });
    c.details.append({ QStringLiteral("同步区"),
                       nZone < 0 ? QStringLiteral("读取失败")
                                 : QStringLiteral("%1 个").arg(nZone) });
    c.details.append({ QStringLiteral("书签库"), paths::bookmarksDb() });
    if (!b.ok && !err.isEmpty() && err != QStringLiteral("文件不存在"))
        c.details.append({ QStringLiteral("读取书签库"), err });

    if (c.hasData) {
        c.coreNum   = nSync < 0 ? QStringLiteral("—") : commaNumber(nSync);
        c.coreLabel = QStringLiteral("条同步记录");
        c.summary = QStringLiteral("本地 %1 条 / 云端 %2 条")
                        .arg(nCli < 0 ? 0 : nCli).arg(nSrv < 0 ? 0 : nSrv);
    } else {
        c.summary = QStringLiteral("本地无书签数据");
        c.coreNum   = QStringLiteral("—");
        c.coreLabel = QStringLiteral("条同步记录");
    }

    c.note = QStringLiteral(
        "注意: 以上数字来自 ChromeBookmarks.db, 是真实记录数。");
    return c;
}

QVector<CategoryStatus> IcloudCategories::readAll(const Snapshot &snap)
{
    QVector<CategoryStatus> v;
    v.append(readDrive(snap));
    v.append(readPhotos());
    v.append(readPasswords());
    v.append(readBookmarks());
    return v;
}

}  // namespace icloud
