// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Daily Ledger';

  @override
  String get convertAmountsToCny =>
      'Convert transaction amounts to Chinese yuan';

  @override
  String get showAmountsInUsd => 'Switch amounts back to US dollars';

  @override
  String get rateError =>
      'Unable to load the latest rate. Check your connection and retry.';

  @override
  String get recordTab => 'Record';

  @override
  String get transactionsTab => 'Transactions';

  @override
  String get statisticsTab => 'Reports';

  @override
  String get expense => 'Expense';

  @override
  String get income => 'Income';

  @override
  String get amount => 'Amount';

  @override
  String get takePhoto => 'Take photo';

  @override
  String get choosePhoto => 'Choose from library';

  @override
  String get photoRecord => 'Receipt photo';

  @override
  String get photoPreviewTitle => 'Receipt selected';

  @override
  String get photoPreviewMessage =>
      'Automatic receipt recognition is coming next. You can enter this transaction manually now.';

  @override
  String get continueManually => 'Enter manually';

  @override
  String get close => 'Close';

  @override
  String get cameraUnavailable => 'Camera or photo library is unavailable.';

  @override
  String get category => 'Category';

  @override
  String get food => 'Food';

  @override
  String get transport => 'Transport';

  @override
  String get shopping => 'Shopping';

  @override
  String get housing => 'Housing';

  @override
  String get other => 'Other';

  @override
  String get incomeCategory => 'Income';

  @override
  String get date => 'Date';

  @override
  String get note => 'Note (optional)';

  @override
  String get saveTransaction => 'Save transaction';

  @override
  String get invalidAmount => 'Enter an amount greater than \$0.';

  @override
  String get saved => 'Transaction saved';

  @override
  String get previousMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String dailyIncome(String amount) {
    return 'Income $amount';
  }

  @override
  String dailyExpense(String amount) {
    return 'Expense $amount';
  }

  @override
  String dailyBalance(String amount) {
    return 'Net $amount';
  }

  @override
  String get noTransactions => 'No transactions this month';

  @override
  String get noTransactionsHint =>
      'Record your first transaction to see it here.';

  @override
  String get recordOne => 'Record one';

  @override
  String get delete => 'Delete';

  @override
  String get deleted => 'Transaction deleted';

  @override
  String get undo => 'Undo';

  @override
  String get editTransaction => 'Edit transaction';

  @override
  String get cancel => 'Cancel';

  @override
  String get saveChanges => 'Save changes';

  @override
  String get monthlyOverview => 'Monthly overview';

  @override
  String get totalIncome => 'Income';

  @override
  String get totalExpense => 'Expense';

  @override
  String get balance => 'Balance';

  @override
  String get expenseBreakdown => 'Expense breakdown';

  @override
  String get noExpenses => 'No expenses this month';

  @override
  String get noExpensesHint =>
      'Expense categories will appear here after you record spending.';

  @override
  String chartSummary(String summary) {
    return 'Expense breakdown: $summary';
  }

  @override
  String percentage(String value) {
    return '$value%';
  }

  @override
  String get loading => 'Loading…';

  @override
  String get settings => 'Settings';

  @override
  String get lockReason => 'Verify your identity to access Daily Ledger';

  @override
  String get unlock => 'Unlock Daily Ledger';

  @override
  String get prefsError => 'Couldn’t save settings. Try again.';

  @override
  String get openError => 'Couldn’t open the ledger on this device.';

  @override
  String get retry => 'Retry';

  @override
  String get entryTitle => 'New entry';

  @override
  String get entryToday => 'Today';

  @override
  String get entryNote => 'Note';

  @override
  String get entryDetails => 'Details';

  @override
  String get entryBackspace => 'Backspace';

  @override
  String get entrySaveError =>
      'Couldn’t confirm the save. Check your transactions before retrying.';

  @override
  String get museTitle => 'Muse AI';

  @override
  String get museSettings => 'Settings';

  @override
  String get museInput => 'Message';

  @override
  String get museSend => 'Send';

  @override
  String get museActions => 'Chat options';

  @override
  String get museClear => 'Clear chat';

  @override
  String get museClearPrompt =>
      'Remove this conversation and the proxy access token from this device? Your ledger won’t change.';

  @override
  String get museRetry => 'Retry';

  @override
  String museToday(String time) {
    return 'Today $time';
  }

  @override
  String get museWelcome => 'Ask Muse a question';

  @override
  String get museLocalHint =>
      'Monthly totals are calculated on this device. Online chat sends only online messages to Meta via your proxy.';

  @override
  String get musePrivateHint =>
      'Ledger access is off. Enable Muse in Settings for on-device totals.';

  @override
  String get museExample => 'How much did I spend on food this month?';

  @override
  String get museCompareExample => 'How does that compare with last month?';

  @override
  String get museOffline =>
      'Online chat isn’t configured. Tap + → Private proxy URL to set it up.';

  @override
  String get museProxy => 'Private proxy URL';

  @override
  String get museProxyHint =>
      'Use a trusted HTTPS URL without a token or key. Changing or removing it clears online messages and the temporary token on this device. Local answers stay here.';

  @override
  String get museProxyInvalid =>
      'Enter an HTTPS proxy URL without credentials, query parameters or fragments.';

  @override
  String get museProxyRemove => 'Remove URL';

  @override
  String get museConnect => 'Connect to Muse';

  @override
  String museConsent(String host) {
    return 'Your message and recent online conversation will go to Meta via $host. Local answers and ledger data are excluded. Use your proxy access token, never a Meta API key.';
  }

  @override
  String get museToken => 'Proxy access token';

  @override
  String get museAuthError =>
      'Proxy access denied. Retry with a valid access token.';

  @override
  String get museRateError => 'Too many requests. Wait a minute and retry.';

  @override
  String get museNetworkError =>
      'Muse couldn’t reply. Check your connection and retry.';

  @override
  String get museLocalError =>
      'Couldn’t read the monthly totals. Please retry.';

  @override
  String get museLocal => 'On device';

  @override
  String get museOnline => 'Online';

  @override
  String get museCurrentMonth => 'This month';

  @override
  String get musePreviousMonth => 'Last month';

  @override
  String museTotal(String period, String label, String amount) {
    return '$period · $label: $amount.';
  }

  @override
  String museCategory(
    String period,
    String label,
    String amount,
    String percent,
  ) {
    return '$period · $label: $amount, or $percent of spending.';
  }

  @override
  String museCompare(String label, String previous, String current) {
    return '$label: $previous last month, $current this month.';
  }

  @override
  String museMore(String amount) {
    return 'Up $amount.';
  }

  @override
  String museLess(String amount) {
    return 'Down $amount.';
  }

  @override
  String get museSame => 'No change.';

  @override
  String museNoData(String period) {
    return '$period: no entries recorded.';
  }

  @override
  String get reportTitle => 'Reports';

  @override
  String get reportDay => 'Day';

  @override
  String get reportMonth => 'Month';

  @override
  String get reportYear => 'Year';

  @override
  String get reportDayBalance => 'Daily balance';

  @override
  String get reportMonthBalance => 'Monthly balance';

  @override
  String get reportYearBalance => 'Annual balance';

  @override
  String get reportPrevious => 'Previous period';

  @override
  String get reportNext => 'Next period';

  @override
  String get reportCurrent => 'Back to current';

  @override
  String get reportDailyExpenses => 'Daily spending';

  @override
  String get reportMonthlyExpenses => 'Monthly spending';

  @override
  String get reportDailyIncome => 'Daily income';

  @override
  String get reportMonthlyIncome => 'Monthly income';

  @override
  String get reportDetails => 'View transactions';

  @override
  String reportCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions',
      one: '1 transaction',
    );
    return '$_temp0';
  }

  @override
  String get reportEmpty => 'No transactions in this period';

  @override
  String get reportNoExpenses => 'No expenses in this period';

  @override
  String get reportNoIncome => 'No income in this period';

  @override
  String get reportError => 'Could not load transactions';

  @override
  String get reportRetry => 'Retry';

  @override
  String get prefAppearance => 'Appearance';

  @override
  String get prefMode => 'Appearance mode';

  @override
  String get prefSystem => 'System';

  @override
  String get prefLight => 'Light';

  @override
  String get prefDark => 'Dark';

  @override
  String get prefAccent => 'Theme color';

  @override
  String get prefBlue => 'System blue';

  @override
  String get prefTeal => 'Teal';

  @override
  String get prefGraphite => 'Graphite';

  @override
  String get prefFont => 'Font';

  @override
  String get prefDefault => 'System default';

  @override
  String get prefSerif => 'Serif';

  @override
  String get prefScale => 'Text size';

  @override
  String get prefGeneral => 'General';

  @override
  String get prefLanguage => 'Language';

  @override
  String get prefChinese => '简体中文';

  @override
  String get prefEnglish => 'English';

  @override
  String get prefCurrency => 'Detail currency';

  @override
  String get prefUsd => 'USD';

  @override
  String get prefCny => 'CNY';

  @override
  String get prefCurrencyHint =>
      'CNY conversions are estimates shown only in transaction details. Entries stay in USD.';

  @override
  String get prefReminder => 'Daily reminder';

  @override
  String get prefTime => 'Reminder time';

  @override
  String get prefNotification =>
      'Take a moment to record today’s transactions.';

  @override
  String get prefDenied =>
      'Notifications are off. Allow them in system settings to receive reminders.';

  @override
  String get prefPrivacy => 'Privacy & data';

  @override
  String get prefLock => 'App lock';

  @override
  String get prefVerify =>
      'Use Face ID, Touch ID, or your device passcode to change the app lock.';

  @override
  String get prefSummary => 'Muse local totals';

  @override
  String get prefExport => 'Export transactions';

  @override
  String get prefBackup => 'Back up ledger';

  @override
  String get prefRestore => 'Restore backup';

  @override
  String get prefSummaryHint =>
      'Local totals let Muse calculate income and spending on this device without uploading your transactions.';

  @override
  String get prefFilesHint =>
      'Use CSV to view transactions and JSON to restore them. Both files contain all entries and notes without encryption. Keep them private.';

  @override
  String get prefIos =>
      'Reminders, app lock and file actions are available on iOS only.';

  @override
  String get prefSaved => 'File saved.';

  @override
  String get prefNotEmpty =>
      'Restore requires an empty ledger. No entries were changed.';

  @override
  String prefConfirm(int count) {
    return 'Transactions to restore: $count. Continue?';
  }

  @override
  String get prefRestored => 'Transactions restored.';

  @override
  String get prefRefresh =>
      'Transactions were restored. Reopen the app to refresh the ledger.';

  @override
  String get prefInvalid =>
      'Invalid backup. Choose a JSON backup exported from Daily Ledger.';

  @override
  String get prefLimit => 'Backups cannot exceed 16 MiB.';

  @override
  String get prefUnavailable =>
      'This feature is unavailable. Check your device settings.';

  @override
  String get prefError => 'Could not complete the action. Try again later.';
}
