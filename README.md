# 收支本 / Daily Ledger

一个以本机存储为主的 Flutter 个人账本，支持简体中文、英文、浅色与深色模式。打开即记账，右上角齿轮进入设置。

A local-first Flutter ledger in Simplified Chinese and English. It opens on the entry pad; the gear on each main page opens settings.

## 使用 / Features

- [记账 / Entry](lib/pages/entry_page.dart)：美元收支、五类支出、日期和备注。相机及相册仅提供小票预览与手工录入，不做 OCR。Record USD income or expenses with a date, category and optional note. Receipt previews are temporary.
- [Muse](lib/pages/muse_page.dart)：在设置中允许「Muse 本机统计」后，可以问“这个月餐饮花了多少？”或“和上个月比呢？”。这是本地计算。普通联网聊天须另配[私人代理](server/README.md)。Opt in to on-device monthly totals. For online chat, configure a trusted HTTPS proxy under Muse → +. No live service or credentials are included.
- [报告 / Reports](lib/pages/report_page.dart)：按日、月、年浏览收支与结余，点进明细查看分类、编辑或左滑删除并撤销。Review daily, monthly or annual totals, trends and categories. Drill down to edit, delete or undo.
- [设置 / Settings](lib/pages/settings_page.dart)：外观、主题色、字体、字号、语言、明细显示货币和 Muse 权限。iOS 还提供应用锁、每日提醒、CSV 导出与 JSON 备份恢复。Choose a theme, type size, language and display currency. iOS also offers device authentication, reminders, export and restore.

## 数据与隐私 / Data and privacy

SQLite 存储整数美分和本地日历日期。数据库升级保留已有账目。JSON 仅包含账目，最大 16 MiB，只能恢复到空账本。CSV 仅用于查阅。两种导出文件都包含备注且未加密，请妥善保管。应用锁是访问控制，不是数据库加密。

SQLite stores integer cents and local calendar dates. Only an empty ledger can import a JSON backup (16 MiB maximum). CSV is for viewing. Both formats contain notes in plain text. The app lock controls access; it does not encrypt the database.

人民币仅用于明细的参考换算，汇率来自 Frankfurter。不会自动向 Muse 发送账本、照片或本地统计问答。网络聊天会发送你输入的文字及最近六轮在线对话；清空对话无法撤回已发送的信息。

Optional CNY display uses indicative Frankfurter rates. Online chat sends your typed message and up to six recent online turns, never the database, local answers or receipt files automatically. Clearing chat cannot retract messages already sent.

## 本地运行 / Development

Flutter 3.50.3 / Dart 3.14；iOS 15+，使用 Xcode 和 Swift Package Manager。在真机运行前，打开 `ios/Runner.xcworkspace` 为 Runner 选择自己的开发团队和可用的 Bundle ID。更新已有安装时保持签名团队与标识符不变，勿卸载旧应用。

Use the Flutter version pinned in [CI](.github/workflows/flutter.yml). For physical iOS devices select a signing team in Xcode. Preserve the existing app identifier and team for in-place updates.

```sh
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
flutter devices
flutter run
```

- [账目存储 / Storage](lib/data/ledger_repository.dart) · [备份格式 / Backup format](lib/services/ledger_archive.dart) · [Muse 服务 / Proxy](server/README.md)
- 在 macOS 项目根目录运行 `swift tool/ledger_icons.swift` 可重新生成图标。Run this command on macOS to regenerate both launcher icon sets.

## 许可证 / License

本仓库暂未提供开源许可证。代码可公开查看，但未授予复制、修改或分发权利。

No open-source license is currently granted. The code is publicly viewable, but permission to copy, modify, or distribute it is not provided.
