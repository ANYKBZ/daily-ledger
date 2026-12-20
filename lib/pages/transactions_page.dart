import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../core/formatters.dart';
import '../l10n/localization_extensions.dart';
import '../models/ledger_transaction.dart';
import '../services/exchange_rate_service.dart';
import '../state/ledger_controller.dart';
import '../widgets/edit_transaction_sheet.dart';
import '../widgets/month_switcher.dart';

typedef _AmountFormatter = String Function(int cents, {bool signed});
typedef _Groups = Map<DateTime, List<LedgerTransaction>>;

class TransactionsPage extends StatefulWidget {
  const TransactionsPage({
    super.key,
    required this.controller,
    required this.exchangeRateProvider,
    required this.onRecordRequested,
    this.preferCny = false,
    this.start,
    this.end,
    this.category,
  });

  final LedgerController controller;
  final ExchangeRateProvider exchangeRateProvider;
  final VoidCallback onRecordRequested;
  final bool preferCny;
  final DateTime? start;

  /// Exclusive local calendar date.
  final DateTime? end;
  final ExpenseCategory? category;

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  bool _showCny = false;
  bool _isLoadingRate = false;
  double? _usdToCnyRate;
  Future<_Groups>? _filtered;
  final _deleting = <int>{};

  bool get _hasRange => widget.start != null && widget.end != null;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
    if (_hasRange) _filtered = _loadRange();
    if (widget.preferCny) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_toggleCurrency());
      });
    }
  }

  @override
  void didUpdateWidget(TransactionsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
    }
    if (oldWidget.controller != widget.controller ||
        oldWidget.start != widget.start ||
        oldWidget.end != widget.end ||
        oldWidget.category != widget.category) {
      _filtered = _hasRange ? _loadRange() : null;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    setState(() {
      if (_hasRange && !widget.controller.isLoading && _deleting.isEmpty) {
        _filtered = _loadRange();
      }
    });
  }

  Future<_Groups> _loadRange() async {
    final start = widget.start!;
    final end = widget.end!;
    final category = widget.category;
    final repository = widget.controller.repository;
    final groups = <DateTime, List<LedgerTransaction>>{};
    for (
      var month = DateTools.monthOnly(start);
      month.isBefore(end);
      month = DateTime(month.year, month.month + 1)
    ) {
      final rows = await repository.transactionsForMonth(month);
      for (final row in rows) {
        final date = DateTools.dateOnly(row.date);
        if (date.isBefore(start) ||
            !date.isBefore(end) ||
            (category != null && row.category != category)) {
          continue;
        }
        (groups[date] ??= []).add(row);
      }
    }
    return groups;
  }

  Future<void> _delete(LedgerTransaction row) async {
    final controller = widget.controller;
    final messenger = ScaffoldMessenger.of(context);
    final l = context.l10n;
    // The controller notifies before the database write. Suppress the row in
    // the independent report snapshot until the write finishes.
    setState(() => _deleting.add(row.id!));
    try {
      await controller.deleteTransaction(row);
      if (messenger.mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(l.deleted),
            action: SnackBarAction(
              label: l.undo,
              onPressed: () async {
                try {
                  await controller.restoreTransaction(row);
                } catch (_) {
                  if (messenger.mounted) {
                    messenger.showSnackBar(
                      SnackBar(content: Text(l.prefError)),
                    );
                  }
                }
              },
            ),
          ),
        );
      }
    } catch (_) {
      if (messenger.mounted) {
        messenger.showSnackBar(SnackBar(content: Text(l.reportError)));
      }
    } finally {
      _deleting.remove(row.id);
      if (mounted) {
        setState(() {
          if (_hasRange) _filtered = _loadRange();
        });
      }
    }
  }

  Future<void> _toggleCurrency() async {
    if (_showCny) {
      setState(() => _showCny = false);
      return;
    }

    setState(() => _isLoadingRate = true);
    try {
      final quote = await widget.exchangeRateProvider.latest(
        baseCode: 'USD',
        quoteCode: 'CNY',
      );
      if (!mounted) return;
      setState(() {
        _usdToCnyRate = quote.rate;
        _showCny = true;
      });
    } on ExchangeRateException {
      if (!mounted) return;
      _showRateError();
    } catch (_) {
      if (!mounted) return;
      _showRateError();
    } finally {
      if (mounted) setState(() => _isLoadingRate = false);
    }
  }

  void _showRateError() {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l10n.rateError)));
  }

  String _formatAmount(int cents, {bool signed = false}) {
    final rate = _usdToCnyRate;
    if (!_showCny || rate == null) {
      return MoneyFormatter.currency(cents, signed: signed);
    }
    return MoneyFormatter.convertedCurrency(cents, rate: rate, signed: signed);
  }

  Future<void> _edit(
    BuildContext context,
    LedgerTransaction transaction,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => EditTransactionSheet(
        transaction: transaction,
        controller: widget.controller,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: colors.surface,
        title: Text(l.transactionsTab),
        actions: [
          IconButton(
            key: const Key('currency-converter-button'),
            tooltip: _showCny ? l.showAmountsInUsd : l.convertAmountsToCny,
            onPressed: _isLoadingRate ? null : _toggleCurrency,
            color: colors.primary,
            icon: _isLoadingRate
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.currency_exchange_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            if (_hasRange)
              _rangeHeader()
            else
              MonthSwitcher(
                month: widget.controller.selectedMonth,
                onPrevious: () => unawaited(widget.controller.previousMonth()),
                onNext: () => unawaited(widget.controller.nextMonth()),
              ),
            const SizedBox(height: 6),
            Expanded(child: _body()),
          ],
        ),
      ),
    );
  }

  Widget _rangeHeader() {
    final l = context.l10n;
    final start = widget.start!;
    final end = widget.end!;
    final last = DateTime(end.year, end.month, end.day - 1);
    final formatter = DateFormat.yMMMd(l.localeName);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Text(
        [
          if (widget.category != null) widget.category!.label(l),
          [
            formatter.format(start),
            if (last != start) formatter.format(last),
          ].join(' – '),
        ].join(' · '),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _body() {
    final l = context.l10n;
    final loading = Center(
      child: CircularProgressIndicator(semanticsLabel: l.loading),
    );
    if (!_hasRange) {
      if (widget.controller.isLoading) return loading;
      if (widget.controller.loadFailed) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l.reportError),
              TextButton(
                onPressed: () => widget.controller.load(),
                child: Text(l.reportRetry),
              ),
            ],
          ),
        );
      }
      return _list(widget.controller.groupedTransactions);
    }
    return FutureBuilder<_Groups>(
      future: _filtered,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) return loading;
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l.reportError),
                TextButton(onPressed: _changed, child: Text(l.reportRetry)),
              ],
            ),
          );
        }
        return _list(snapshot.requireData);
      },
    );
  }

  Widget _list(_Groups source) {
    final groups = [
      for (final entry in source.entries)
        MapEntry(
          entry.key,
          entry.value.where((row) => !_deleting.contains(row.id)).toList(),
        ),
    ]..removeWhere((entry) => entry.value.isEmpty);
    if (groups.isEmpty) {
      return _hasRange
          ? Center(child: Text(context.l10n.reportEmpty))
          : _EmptyTransactions(onRecordRequested: widget.onRecordRequested);
    }
    groups.sort((a, b) => b.key.compareTo(a.key));
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      itemCount: groups.length,
      itemBuilder: (context, index) {
        final entry = groups[index];
        return _DayGroup(
          date: entry.key,
          transactions: entry.value,
          onDelete: _delete,
          formatAmount: _formatAmount,
          onEdit: (transaction) => _edit(context, transaction),
        );
      },
    );
  }
}

class _DayGroup extends StatelessWidget {
  const _DayGroup({
    required this.date,
    required this.transactions,
    required this.onDelete,
    required this.formatAmount,
    required this.onEdit,
  });

  final DateTime date;
  final List<LedgerTransaction> transactions;
  final ValueChanged<LedgerTransaction> onDelete;
  final _AmountFormatter formatAmount;
  final ValueChanged<LedgerTransaction> onEdit;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final income = transactions
        .where((item) => item.type == TransactionType.income)
        .fold<int>(0, (sum, item) => sum + item.amountCents);
    final expense = transactions
        .where((item) => item.type == TransactionType.expense)
        .fold<int>(0, (sum, item) => sum + item.amountCents);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 4,
              children: [
                Text(
                  DateTools.dayLabel(date, locale),
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  context.l10n.dailyBalance(
                    formatAmount(income - expense, signed: true),
                  ),
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
            ),
          ),
          Card(
            elevation: 0,
            margin: EdgeInsets.zero,
            color: colors.surfaceContainerLow,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var index = 0; index < transactions.length; index++) ...[
                  _TransactionRow(
                    key: ValueKey('row-${transactions[index].id ?? index}'),
                    transaction: transactions[index],
                    onDelete: () => onDelete(transactions[index]),
                    formatAmount: formatAmount,
                    onTap: () => onEdit(transactions[index]),
                  ),
                  if (index < transactions.length - 1)
                    const Divider(height: 1, indent: 68),
                ],
              ],
            ),
          ),
          const SizedBox(height: 7),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 12,
              children: [
                Text(
                  context.l10n.dailyIncome(formatAmount(income)),
                  style: TextStyle(
                    color: colors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  context.l10n.dailyExpense(formatAmount(expense)),
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({
    super.key,
    required this.transaction,
    required this.onDelete,
    required this.formatAmount,
    required this.onTap,
  });

  final LedgerTransaction transaction;
  final VoidCallback onDelete;
  final _AmountFormatter formatAmount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final amountColor = transaction.type == TransactionType.income
        ? colors.primary
        : colors.onSurface;
    return Dismissible(
      key: ValueKey(transaction.id),
      direction: transaction.id == null
          ? DismissDirection.none
          : DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        color: colors.error,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.delete_rounded, color: colors.onError),
            Text(context.l10n.delete, style: TextStyle(color: colors.onError)),
          ],
        ),
      ),
      onDismissed: (_) => onDelete(),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: colors.primary.withValues(alpha: .1),
          foregroundColor: colors.primary,
          child: Icon(transaction.category.icon),
        ),
        title: Text(
          transaction.category.label(context.l10n),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: transaction.note == null
            ? null
            : Text(
                transaction.note!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
        trailing: Text(
          formatAmount(transaction.signedCents, signed: true),
          key: ValueKey('transaction-amount-${transaction.id}'),
          style: TextStyle(color: amountColor, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}

class _EmptyTransactions extends StatelessWidget {
  const _EmptyTransactions({required this.onRecordRequested});

  final VoidCallback onRecordRequested;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.receipt_long_rounded,
              size: 56,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              context.l10n.noTransactions,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.noTransactionsHint,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onRecordRequested,
              icon: const Icon(Icons.add_rounded),
              label: Text(context.l10n.recordOne),
            ),
          ],
        ),
      ),
    );
  }
}
