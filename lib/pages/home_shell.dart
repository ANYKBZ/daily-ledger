import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

import '../l10n/localization_extensions.dart';
import '../models/ledger_transaction.dart';
import '../services/exchange_rate_service.dart';
import '../state/app_preferences.dart';
import '../state/ledger_controller.dart';
import 'entry_page.dart';
import 'muse_page.dart';
import 'report_page.dart';
import 'settings_page.dart';
import 'transactions_page.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.controller,
    required this.exchangeRateProvider,
    required this.preferences,
  });
  final LedgerController controller;
  final ExchangeRateProvider exchangeRateProvider;
  final AppPreferences preferences;
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  void _settings() {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => SettingsPage(
          preferences: widget.preferences,
          controller: widget.controller,
        ),
      ),
    );
  }

  void _details([DateTime? start, DateTime? end, ExpenseCategory? category]) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => TransactionsPage(
          controller: widget.controller,
          exchangeRateProvider: widget.exchangeRateProvider,
          preferCny: widget.preferences.preferCny,
          start: start,
          end: end,
          category: category,
          onRecordRequested: () {
            Navigator.pop(context);
            setState(() => _index = 0);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final tabs = [
      (CupertinoIcons.square_pencil, l.recordTab),
      (CupertinoIcons.chat_bubble_text, 'Muse'),
      (CupertinoIcons.chart_bar, l.statisticsTab),
    ];
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          EntryPage(
            controller: widget.controller,
            onSettings: _settings,
            onDetails: _details,
          ),
          MusePage(
            preferences: widget.preferences,
            controller: widget.controller,
            onSettings: _settings,
            allowSummary: widget.preferences.allowSummary,
          ),
          ReportPage(
            controller: widget.controller,
            onSettings: _settings,
            onDetails: _details,
          ),
        ],
      ),
      bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
          ? null
          : SafeArea(
              top: false,
              child: Container(
                margin: const EdgeInsets.fromLTRB(12, 3, 12, 5),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(44),
                  border: Border.all(color: colors.outlineVariant, width: .5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: .08),
                      blurRadius: 16,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    for (var i = 0; i < tabs.length; i++)
                      Expanded(
                        child: Builder(
                          builder: (context) {
                            final selected = i == _index;
                            final color = selected
                                ? colors.primary
                                : colors.onSurfaceVariant;
                            return Semantics(
                              selected: selected,
                              button: true,
                              child: Material(
                                color: selected
                                    ? colors.primaryContainer
                                    : Colors.transparent,
                                shape: const StadiumBorder(),
                                child: InkWell(
                                  key: Key('tab-$i'),
                                  customBorder: const StadiumBorder(),
                                  onTap: () {
                                    FocusManager.instance.primaryFocus
                                        ?.unfocus();
                                    setState(() => _index = i);
                                  },
                                  child: SizedBox(
                                    height: 56,
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          tabs[i].$1,
                                          size: 24,
                                          color: color,
                                        ),
                                        const SizedBox(height: 2),
                                        Flexible(
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              tabs[i].$2,
                                              style: TextStyle(
                                                fontWeight: selected
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                fontSize: 13,
                                                color: color,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}
