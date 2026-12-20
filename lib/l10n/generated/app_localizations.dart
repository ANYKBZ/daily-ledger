import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Daily Ledger'**
  String get appName;

  /// No description provided for @convertAmountsToCny.
  ///
  /// In en, this message translates to:
  /// **'Convert transaction amounts to Chinese yuan'**
  String get convertAmountsToCny;

  /// No description provided for @showAmountsInUsd.
  ///
  /// In en, this message translates to:
  /// **'Switch amounts back to US dollars'**
  String get showAmountsInUsd;

  /// No description provided for @rateError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load the latest rate. Check your connection and retry.'**
  String get rateError;

  /// No description provided for @recordTab.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get recordTab;

  /// No description provided for @transactionsTab.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get transactionsTab;

  /// No description provided for @statisticsTab.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get statisticsTab;

  /// No description provided for @expense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get expense;

  /// No description provided for @income.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get income;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get takePhoto;

  /// No description provided for @choosePhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose from library'**
  String get choosePhoto;

  /// No description provided for @photoRecord.
  ///
  /// In en, this message translates to:
  /// **'Receipt photo'**
  String get photoRecord;

  /// No description provided for @photoPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt selected'**
  String get photoPreviewTitle;

  /// No description provided for @photoPreviewMessage.
  ///
  /// In en, this message translates to:
  /// **'Automatic receipt recognition is coming next. You can enter this transaction manually now.'**
  String get photoPreviewMessage;

  /// No description provided for @continueManually.
  ///
  /// In en, this message translates to:
  /// **'Enter manually'**
  String get continueManually;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @cameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Camera or photo library is unavailable.'**
  String get cameraUnavailable;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @food.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get food;

  /// No description provided for @transport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get transport;

  /// No description provided for @shopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get shopping;

  /// No description provided for @housing.
  ///
  /// In en, this message translates to:
  /// **'Housing'**
  String get housing;

  /// No description provided for @other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get other;

  /// No description provided for @incomeCategory.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get incomeCategory;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get note;

  /// No description provided for @saveTransaction.
  ///
  /// In en, this message translates to:
  /// **'Save transaction'**
  String get saveTransaction;

  /// No description provided for @invalidAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount greater than \$0.'**
  String get invalidAmount;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Transaction saved'**
  String get saved;

  /// No description provided for @previousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get previousMonth;

  /// No description provided for @nextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get nextMonth;

  /// No description provided for @dailyIncome.
  ///
  /// In en, this message translates to:
  /// **'Income {amount}'**
  String dailyIncome(String amount);

  /// No description provided for @dailyExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense {amount}'**
  String dailyExpense(String amount);

  /// No description provided for @dailyBalance.
  ///
  /// In en, this message translates to:
  /// **'Net {amount}'**
  String dailyBalance(String amount);

  /// No description provided for @noTransactions.
  ///
  /// In en, this message translates to:
  /// **'No transactions this month'**
  String get noTransactions;

  /// No description provided for @noTransactionsHint.
  ///
  /// In en, this message translates to:
  /// **'Record your first transaction to see it here.'**
  String get noTransactionsHint;

  /// No description provided for @recordOne.
  ///
  /// In en, this message translates to:
  /// **'Record one'**
  String get recordOne;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Transaction deleted'**
  String get deleted;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @editTransaction.
  ///
  /// In en, this message translates to:
  /// **'Edit transaction'**
  String get editTransaction;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// No description provided for @monthlyOverview.
  ///
  /// In en, this message translates to:
  /// **'Monthly overview'**
  String get monthlyOverview;

  /// No description provided for @totalIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get totalIncome;

  /// No description provided for @totalExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get totalExpense;

  /// No description provided for @balance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get balance;

  /// No description provided for @expenseBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Expense breakdown'**
  String get expenseBreakdown;

  /// No description provided for @noExpenses.
  ///
  /// In en, this message translates to:
  /// **'No expenses this month'**
  String get noExpenses;

  /// No description provided for @noExpensesHint.
  ///
  /// In en, this message translates to:
  /// **'Expense categories will appear here after you record spending.'**
  String get noExpensesHint;

  /// No description provided for @chartSummary.
  ///
  /// In en, this message translates to:
  /// **'Expense breakdown: {summary}'**
  String chartSummary(String summary);

  /// No description provided for @percentage.
  ///
  /// In en, this message translates to:
  /// **'{value}%'**
  String percentage(String value);

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @lockReason.
  ///
  /// In en, this message translates to:
  /// **'Verify your identity to access Daily Ledger'**
  String get lockReason;

  /// No description provided for @unlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock Daily Ledger'**
  String get unlock;

  /// No description provided for @prefsError.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save settings. Try again.'**
  String get prefsError;

  /// No description provided for @openError.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t open the ledger on this device.'**
  String get openError;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @entryTitle.
  ///
  /// In en, this message translates to:
  /// **'New entry'**
  String get entryTitle;

  /// No description provided for @entryToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get entryToday;

  /// No description provided for @entryNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get entryNote;

  /// No description provided for @entryDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get entryDetails;

  /// No description provided for @entryBackspace.
  ///
  /// In en, this message translates to:
  /// **'Backspace'**
  String get entryBackspace;

  /// No description provided for @entrySaveError.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t confirm the save. Check your transactions before retrying.'**
  String get entrySaveError;

  /// No description provided for @museTitle.
  ///
  /// In en, this message translates to:
  /// **'Muse AI'**
  String get museTitle;

  /// No description provided for @museSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get museSettings;

  /// No description provided for @museInput.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get museInput;

  /// No description provided for @museSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get museSend;

  /// No description provided for @museActions.
  ///
  /// In en, this message translates to:
  /// **'Chat options'**
  String get museActions;

  /// No description provided for @museClear.
  ///
  /// In en, this message translates to:
  /// **'Clear chat'**
  String get museClear;

  /// No description provided for @museClearPrompt.
  ///
  /// In en, this message translates to:
  /// **'Remove this conversation and the proxy access token from this device? Your ledger won’t change.'**
  String get museClearPrompt;

  /// No description provided for @museRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get museRetry;

  /// No description provided for @museToday.
  ///
  /// In en, this message translates to:
  /// **'Today {time}'**
  String museToday(String time);

  /// No description provided for @museWelcome.
  ///
  /// In en, this message translates to:
  /// **'Ask Muse a question'**
  String get museWelcome;

  /// No description provided for @museLocalHint.
  ///
  /// In en, this message translates to:
  /// **'Monthly totals are calculated on this device. Online chat sends only online messages to Meta via your proxy.'**
  String get museLocalHint;

  /// No description provided for @musePrivateHint.
  ///
  /// In en, this message translates to:
  /// **'Ledger access is off. Enable Muse in Settings for on-device totals.'**
  String get musePrivateHint;

  /// No description provided for @museExample.
  ///
  /// In en, this message translates to:
  /// **'How much did I spend on food this month?'**
  String get museExample;

  /// No description provided for @museCompareExample.
  ///
  /// In en, this message translates to:
  /// **'How does that compare with last month?'**
  String get museCompareExample;

  /// No description provided for @museOffline.
  ///
  /// In en, this message translates to:
  /// **'Online chat isn’t configured. Tap + → Private proxy URL to set it up.'**
  String get museOffline;

  /// No description provided for @museProxy.
  ///
  /// In en, this message translates to:
  /// **'Private proxy URL'**
  String get museProxy;

  /// No description provided for @museProxyHint.
  ///
  /// In en, this message translates to:
  /// **'Use a trusted HTTPS URL without a token or key. Changing or removing it clears online messages and the temporary token on this device. Local answers stay here.'**
  String get museProxyHint;

  /// No description provided for @museProxyInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter an HTTPS proxy URL without credentials, query parameters or fragments.'**
  String get museProxyInvalid;

  /// No description provided for @museProxyRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove URL'**
  String get museProxyRemove;

  /// No description provided for @museConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect to Muse'**
  String get museConnect;

  /// No description provided for @museConsent.
  ///
  /// In en, this message translates to:
  /// **'Your message and recent online conversation will go to Meta via {host}. Local answers and ledger data are excluded. Use your proxy access token, never a Meta API key.'**
  String museConsent(String host);

  /// No description provided for @museToken.
  ///
  /// In en, this message translates to:
  /// **'Proxy access token'**
  String get museToken;

  /// No description provided for @museAuthError.
  ///
  /// In en, this message translates to:
  /// **'Proxy access denied. Retry with a valid access token.'**
  String get museAuthError;

  /// No description provided for @museRateError.
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Wait a minute and retry.'**
  String get museRateError;

  /// No description provided for @museNetworkError.
  ///
  /// In en, this message translates to:
  /// **'Muse couldn’t reply. Check your connection and retry.'**
  String get museNetworkError;

  /// No description provided for @museLocalError.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read the monthly totals. Please retry.'**
  String get museLocalError;

  /// No description provided for @museLocal.
  ///
  /// In en, this message translates to:
  /// **'On device'**
  String get museLocal;

  /// No description provided for @museOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get museOnline;

  /// No description provided for @museCurrentMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get museCurrentMonth;

  /// No description provided for @musePreviousMonth.
  ///
  /// In en, this message translates to:
  /// **'Last month'**
  String get musePreviousMonth;

  /// No description provided for @museTotal.
  ///
  /// In en, this message translates to:
  /// **'{period} · {label}: {amount}.'**
  String museTotal(String period, String label, String amount);

  /// No description provided for @museCategory.
  ///
  /// In en, this message translates to:
  /// **'{period} · {label}: {amount}, or {percent} of spending.'**
  String museCategory(
    String period,
    String label,
    String amount,
    String percent,
  );

  /// No description provided for @museCompare.
  ///
  /// In en, this message translates to:
  /// **'{label}: {previous} last month, {current} this month.'**
  String museCompare(String label, String previous, String current);

  /// No description provided for @museMore.
  ///
  /// In en, this message translates to:
  /// **'Up {amount}.'**
  String museMore(String amount);

  /// No description provided for @museLess.
  ///
  /// In en, this message translates to:
  /// **'Down {amount}.'**
  String museLess(String amount);

  /// No description provided for @museSame.
  ///
  /// In en, this message translates to:
  /// **'No change.'**
  String get museSame;

  /// No description provided for @museNoData.
  ///
  /// In en, this message translates to:
  /// **'{period}: no entries recorded.'**
  String museNoData(String period);

  /// No description provided for @reportTitle.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reportTitle;

  /// No description provided for @reportDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get reportDay;

  /// No description provided for @reportMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get reportMonth;

  /// No description provided for @reportYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get reportYear;

  /// No description provided for @reportDayBalance.
  ///
  /// In en, this message translates to:
  /// **'Daily balance'**
  String get reportDayBalance;

  /// No description provided for @reportMonthBalance.
  ///
  /// In en, this message translates to:
  /// **'Monthly balance'**
  String get reportMonthBalance;

  /// No description provided for @reportYearBalance.
  ///
  /// In en, this message translates to:
  /// **'Annual balance'**
  String get reportYearBalance;

  /// No description provided for @reportPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous period'**
  String get reportPrevious;

  /// No description provided for @reportNext.
  ///
  /// In en, this message translates to:
  /// **'Next period'**
  String get reportNext;

  /// No description provided for @reportCurrent.
  ///
  /// In en, this message translates to:
  /// **'Back to current'**
  String get reportCurrent;

  /// No description provided for @reportDailyExpenses.
  ///
  /// In en, this message translates to:
  /// **'Daily spending'**
  String get reportDailyExpenses;

  /// No description provided for @reportMonthlyExpenses.
  ///
  /// In en, this message translates to:
  /// **'Monthly spending'**
  String get reportMonthlyExpenses;

  /// No description provided for @reportDailyIncome.
  ///
  /// In en, this message translates to:
  /// **'Daily income'**
  String get reportDailyIncome;

  /// No description provided for @reportMonthlyIncome.
  ///
  /// In en, this message translates to:
  /// **'Monthly income'**
  String get reportMonthlyIncome;

  /// No description provided for @reportDetails.
  ///
  /// In en, this message translates to:
  /// **'View transactions'**
  String get reportDetails;

  /// No description provided for @reportCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 transaction} other{{count} transactions}}'**
  String reportCount(int count);

  /// No description provided for @reportEmpty.
  ///
  /// In en, this message translates to:
  /// **'No transactions in this period'**
  String get reportEmpty;

  /// No description provided for @reportNoExpenses.
  ///
  /// In en, this message translates to:
  /// **'No expenses in this period'**
  String get reportNoExpenses;

  /// No description provided for @reportNoIncome.
  ///
  /// In en, this message translates to:
  /// **'No income in this period'**
  String get reportNoIncome;

  /// No description provided for @reportError.
  ///
  /// In en, this message translates to:
  /// **'Could not load transactions'**
  String get reportError;

  /// No description provided for @reportRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get reportRetry;

  /// No description provided for @prefAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get prefAppearance;

  /// No description provided for @prefMode.
  ///
  /// In en, this message translates to:
  /// **'Appearance mode'**
  String get prefMode;

  /// No description provided for @prefSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get prefSystem;

  /// No description provided for @prefLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get prefLight;

  /// No description provided for @prefDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get prefDark;

  /// No description provided for @prefAccent.
  ///
  /// In en, this message translates to:
  /// **'Theme color'**
  String get prefAccent;

  /// No description provided for @prefBlue.
  ///
  /// In en, this message translates to:
  /// **'System blue'**
  String get prefBlue;

  /// No description provided for @prefTeal.
  ///
  /// In en, this message translates to:
  /// **'Teal'**
  String get prefTeal;

  /// No description provided for @prefGraphite.
  ///
  /// In en, this message translates to:
  /// **'Graphite'**
  String get prefGraphite;

  /// No description provided for @prefFont.
  ///
  /// In en, this message translates to:
  /// **'Font'**
  String get prefFont;

  /// No description provided for @prefDefault.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get prefDefault;

  /// No description provided for @prefSerif.
  ///
  /// In en, this message translates to:
  /// **'Serif'**
  String get prefSerif;

  /// No description provided for @prefScale.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get prefScale;

  /// No description provided for @prefGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get prefGeneral;

  /// No description provided for @prefLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get prefLanguage;

  /// No description provided for @prefChinese.
  ///
  /// In en, this message translates to:
  /// **'简体中文'**
  String get prefChinese;

  /// No description provided for @prefEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get prefEnglish;

  /// No description provided for @prefCurrency.
  ///
  /// In en, this message translates to:
  /// **'Detail currency'**
  String get prefCurrency;

  /// No description provided for @prefUsd.
  ///
  /// In en, this message translates to:
  /// **'USD'**
  String get prefUsd;

  /// No description provided for @prefCny.
  ///
  /// In en, this message translates to:
  /// **'CNY'**
  String get prefCny;

  /// No description provided for @prefCurrencyHint.
  ///
  /// In en, this message translates to:
  /// **'CNY conversions are estimates shown only in transaction details. Entries stay in USD.'**
  String get prefCurrencyHint;

  /// No description provided for @prefReminder.
  ///
  /// In en, this message translates to:
  /// **'Daily reminder'**
  String get prefReminder;

  /// No description provided for @prefTime.
  ///
  /// In en, this message translates to:
  /// **'Reminder time'**
  String get prefTime;

  /// No description provided for @prefNotification.
  ///
  /// In en, this message translates to:
  /// **'Take a moment to record today’s transactions.'**
  String get prefNotification;

  /// No description provided for @prefDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off. Allow them in system settings to receive reminders.'**
  String get prefDenied;

  /// No description provided for @prefPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy & data'**
  String get prefPrivacy;

  /// No description provided for @prefLock.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get prefLock;

  /// No description provided for @prefVerify.
  ///
  /// In en, this message translates to:
  /// **'Use Face ID, Touch ID, or your device passcode to change the app lock.'**
  String get prefVerify;

  /// No description provided for @prefSummary.
  ///
  /// In en, this message translates to:
  /// **'Muse local totals'**
  String get prefSummary;

  /// No description provided for @prefExport.
  ///
  /// In en, this message translates to:
  /// **'Export transactions'**
  String get prefExport;

  /// No description provided for @prefBackup.
  ///
  /// In en, this message translates to:
  /// **'Back up ledger'**
  String get prefBackup;

  /// No description provided for @prefRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore backup'**
  String get prefRestore;

  /// No description provided for @prefSummaryHint.
  ///
  /// In en, this message translates to:
  /// **'Local totals let Muse calculate income and spending on this device without uploading your transactions.'**
  String get prefSummaryHint;

  /// No description provided for @prefFilesHint.
  ///
  /// In en, this message translates to:
  /// **'Use CSV to view transactions and JSON to restore them. Both files contain all entries and notes without encryption. Keep them private.'**
  String get prefFilesHint;

  /// No description provided for @prefIos.
  ///
  /// In en, this message translates to:
  /// **'Reminders, app lock and file actions are available on iOS only.'**
  String get prefIos;

  /// No description provided for @prefSaved.
  ///
  /// In en, this message translates to:
  /// **'File saved.'**
  String get prefSaved;

  /// No description provided for @prefNotEmpty.
  ///
  /// In en, this message translates to:
  /// **'Restore requires an empty ledger. No entries were changed.'**
  String get prefNotEmpty;

  /// No description provided for @prefConfirm.
  ///
  /// In en, this message translates to:
  /// **'Transactions to restore: {count}. Continue?'**
  String prefConfirm(int count);

  /// No description provided for @prefRestored.
  ///
  /// In en, this message translates to:
  /// **'Transactions restored.'**
  String get prefRestored;

  /// No description provided for @prefRefresh.
  ///
  /// In en, this message translates to:
  /// **'Transactions were restored. Reopen the app to refresh the ledger.'**
  String get prefRefresh;

  /// No description provided for @prefInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid backup. Choose a JSON backup exported from Daily Ledger.'**
  String get prefInvalid;

  /// No description provided for @prefLimit.
  ///
  /// In en, this message translates to:
  /// **'Backups cannot exceed 16 MiB.'**
  String get prefLimit;

  /// No description provided for @prefUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This feature is unavailable. Check your device settings.'**
  String get prefUnavailable;

  /// No description provided for @prefError.
  ///
  /// In en, this message translates to:
  /// **'Could not complete the action. Try again later.'**
  String get prefError;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
