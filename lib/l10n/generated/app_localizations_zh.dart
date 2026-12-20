// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appName => '收支本';

  @override
  String get convertAmountsToCny => '将明细金额转换为人民币';

  @override
  String get showAmountsInUsd => '切换回美元金额';

  @override
  String get rateError => '无法获取最新汇率，请检查网络后重试。';

  @override
  String get recordTab => '记账';

  @override
  String get transactionsTab => '明细';

  @override
  String get statisticsTab => '报告';

  @override
  String get expense => '支出';

  @override
  String get income => '收入';

  @override
  String get amount => '金额';

  @override
  String get takePhoto => '拍摄小票';

  @override
  String get choosePhoto => '从相册选择';

  @override
  String get photoRecord => '小票照片';

  @override
  String get photoPreviewTitle => '已选择小票';

  @override
  String get photoPreviewMessage => '自动识别功能将在下一阶段开放。现在可以改为手动填写这笔账。';

  @override
  String get continueManually => '手动填写';

  @override
  String get close => '关闭';

  @override
  String get cameraUnavailable => '相机或相册暂时不可用。';

  @override
  String get category => '分类';

  @override
  String get food => '餐饮';

  @override
  String get transport => '交通';

  @override
  String get shopping => '购物';

  @override
  String get housing => '住房';

  @override
  String get other => '其他';

  @override
  String get incomeCategory => '收入';

  @override
  String get date => '日期';

  @override
  String get note => '备注（可选）';

  @override
  String get saveTransaction => '保存这笔账';

  @override
  String get invalidAmount => '请输入大于 \$0 的金额。';

  @override
  String get saved => '保存成功';

  @override
  String get previousMonth => '上个月';

  @override
  String get nextMonth => '下个月';

  @override
  String dailyIncome(String amount) {
    return '收入 $amount';
  }

  @override
  String dailyExpense(String amount) {
    return '支出 $amount';
  }

  @override
  String dailyBalance(String amount) {
    return '结余 $amount';
  }

  @override
  String get noTransactions => '这个月还没有账目';

  @override
  String get noTransactionsHint => '记录第一笔收支后，会显示在这里。';

  @override
  String get recordOne => '去记一笔';

  @override
  String get delete => '删除';

  @override
  String get deleted => '账目已删除';

  @override
  String get undo => '撤销';

  @override
  String get editTransaction => '编辑账目';

  @override
  String get cancel => '取消';

  @override
  String get saveChanges => '保存修改';

  @override
  String get monthlyOverview => '本月概览';

  @override
  String get totalIncome => '收入';

  @override
  String get totalExpense => '支出';

  @override
  String get balance => '结余';

  @override
  String get expenseBreakdown => '支出分类';

  @override
  String get noExpenses => '这个月还没有支出';

  @override
  String get noExpensesHint => '记录支出后，这里会显示分类占比。';

  @override
  String chartSummary(String summary) {
    return '支出分类：$summary';
  }

  @override
  String percentage(String value) {
    return '$value%';
  }

  @override
  String get loading => '正在加载…';

  @override
  String get settings => '设置';

  @override
  String get lockReason => '验证身份以访问收支本';

  @override
  String get unlock => '解锁收支本';

  @override
  String get prefsError => '暂时无法保存设置，请稍后重试。';

  @override
  String get openError => '暂时无法打开本机账本。';

  @override
  String get retry => '重试';

  @override
  String get entryTitle => '记一笔';

  @override
  String get entryToday => '今天';

  @override
  String get entryNote => '备注';

  @override
  String get entryDetails => '明细';

  @override
  String get entryBackspace => '退格';

  @override
  String get entrySaveError => '无法确认保存结果，请先查看明细。';

  @override
  String get museTitle => 'Muse AI';

  @override
  String get museSettings => '设置';

  @override
  String get museInput => '发送消息';

  @override
  String get museSend => '发送';

  @override
  String get museActions => '对话选项';

  @override
  String get museClear => '清空对话';

  @override
  String get museClearPrompt => '清除本机上的本次对话和临时代理口令？账本不会受到影响。';

  @override
  String get museRetry => '重试';

  @override
  String museToday(String time) {
    return '今天  $time';
  }

  @override
  String get museWelcome => '想问 Muse 什么？';

  @override
  String get museLocalHint => '月度收支在本机计算。在线聊天仅通过代理向 Meta 发送在线对话内容。';

  @override
  String get musePrivateHint => '尚未允许 Muse 读取账本。可在设置中开启本机统计。';

  @override
  String get museExample => '这个月餐饮花了多少？';

  @override
  String get museCompareExample => '和上个月比呢？';

  @override
  String get museOffline => '尚未配置 Muse 代理。请点「+」→「私人代理地址」设置在线聊天。';

  @override
  String get museProxy => '私人代理地址';

  @override
  String get museProxyHint =>
      '请只填写可信的 HTTPS 地址，不要包含口令或密钥。更换或清除地址将移除本机的在线对话和临时口令，保留本机统计问答。';

  @override
  String get museProxyInvalid => '请输入有效的 HTTPS 代理地址，不含账号、口令、查询参数或片段。';

  @override
  String get museProxyRemove => '清除地址';

  @override
  String get museConnect => '连接 Muse';

  @override
  String museConsent(String host) {
    return '本次消息与近期在线对话将通过 $host 发往 Meta，不附带本地问答或账本数据。请输入代理口令，请勿输入 Meta API 密钥。';
  }

  @override
  String get museToken => '代理口令';

  @override
  String get museAuthError => '代理口令无效，请重试并重新输入。';

  @override
  String get museRateError => '请求过于频繁，请稍后重试。';

  @override
  String get museNetworkError => '暂时收不到 Muse 的回复，请检查网络后重试。';

  @override
  String get museLocalError => '暂时无法读取月度汇总，请重试。';

  @override
  String get museLocal => '本机统计';

  @override
  String get museOnline => '在线';

  @override
  String get museCurrentMonth => '本月';

  @override
  String get musePreviousMonth => '上月';

  @override
  String museTotal(String period, String label, String amount) {
    return '$period$label为 $amount。';
  }

  @override
  String museCategory(
    String period,
    String label,
    String amount,
    String percent,
  ) {
    return '$period$label花了 $amount，占当月支出的 $percent。';
  }

  @override
  String museCompare(String label, String previous, String current) {
    return '$label上月为 $previous，本月为 $current。';
  }

  @override
  String museMore(String amount) {
    return '本月多了 $amount。';
  }

  @override
  String museLess(String amount) {
    return '本月少了 $amount。';
  }

  @override
  String get museSame => '两个月相同。';

  @override
  String museNoData(String period) {
    return '$period暂无记录。';
  }

  @override
  String get reportTitle => '收支报告';

  @override
  String get reportDay => '日';

  @override
  String get reportMonth => '月';

  @override
  String get reportYear => '年';

  @override
  String get reportDayBalance => '当日结余';

  @override
  String get reportMonthBalance => '本月结余';

  @override
  String get reportYearBalance => '本年结余';

  @override
  String get reportPrevious => '上一期';

  @override
  String get reportNext => '下一期';

  @override
  String get reportCurrent => '返回当前';

  @override
  String get reportDailyExpenses => '每日支出';

  @override
  String get reportMonthlyExpenses => '每月支出';

  @override
  String get reportDailyIncome => '每日收入';

  @override
  String get reportMonthlyIncome => '每月收入';

  @override
  String get reportDetails => '查看明细';

  @override
  String reportCount(int count) {
    return '$count 笔';
  }

  @override
  String get reportEmpty => '该期间暂无账目';

  @override
  String get reportNoExpenses => '该期间暂无支出';

  @override
  String get reportNoIncome => '该期间暂无收入';

  @override
  String get reportError => '无法读取账目';

  @override
  String get reportRetry => '重试';

  @override
  String get prefAppearance => '外观';

  @override
  String get prefMode => '外观模式';

  @override
  String get prefSystem => '跟随系统';

  @override
  String get prefLight => '浅色';

  @override
  String get prefDark => '深色';

  @override
  String get prefAccent => '主题色';

  @override
  String get prefBlue => '系统蓝';

  @override
  String get prefTeal => '青绿';

  @override
  String get prefGraphite => '石墨';

  @override
  String get prefFont => '字体';

  @override
  String get prefDefault => '系统默认';

  @override
  String get prefSerif => '衬线体';

  @override
  String get prefScale => '字号';

  @override
  String get prefGeneral => '通用';

  @override
  String get prefLanguage => '语言';

  @override
  String get prefChinese => '简体中文';

  @override
  String get prefEnglish => 'English';

  @override
  String get prefCurrency => '明细货币';

  @override
  String get prefUsd => '美元';

  @override
  String get prefCny => '人民币';

  @override
  String get prefCurrencyHint => '仅明细显示人民币参考金额，原账目仍以美元记录。';

  @override
  String get prefReminder => '记账提醒';

  @override
  String get prefTime => '提醒时间';

  @override
  String get prefNotification => '记下今天的收支吧。';

  @override
  String get prefDenied => '未获通知权限，请在系统设置中允许通知。';

  @override
  String get prefPrivacy => '隐私与数据';

  @override
  String get prefLock => '应用锁';

  @override
  String get prefVerify => '请通过面容 ID、触控 ID 或设备密码验证身份，以更改应用锁设置。';

  @override
  String get prefSummary => 'Muse 本机统计';

  @override
  String get prefExport => '导出账单';

  @override
  String get prefBackup => '备份账本';

  @override
  String get prefRestore => '恢复备份';

  @override
  String get prefSummaryHint => '本机统计允许 Muse 在设备上计算收支，不会自动上传账目。';

  @override
  String get prefFilesHint => 'CSV 供查看，JSON 可恢复账本。两种文件均含全部账目及备注，未经加密，请妥善保管。';

  @override
  String get prefIos => '提醒、应用锁和文件操作仅支持 iOS。';

  @override
  String get prefSaved => '文件已保存。';

  @override
  String get prefNotEmpty => '只能恢复到空账本，现有账目未更改。';

  @override
  String prefConfirm(int count) {
    return '将从备份恢复 $count 笔账目，是否继续？';
  }

  @override
  String get prefRestored => '已恢复账目。';

  @override
  String get prefRefresh => '账目已恢复，暂时无法刷新，请重新打开应用。';

  @override
  String get prefInvalid => '无法识别此备份，请选择收支本导出的 JSON 文件。';

  @override
  String get prefLimit => '备份文件不能超过 16 MiB。';

  @override
  String get prefUnavailable => '此功能暂不可用，请检查设备设置。';

  @override
  String get prefError => '操作未完成，请稍后重试。';
}
