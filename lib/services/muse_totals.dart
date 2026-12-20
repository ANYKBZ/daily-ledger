import '../core/formatters.dart';
import '../data/ledger_repository.dart';
import '../l10n/generated/app_localizations.dart';
import '../l10n/localization_extensions.dart';
import '../models/ledger_transaction.dart';
import '../models/monthly_summary.dart';

enum _Metric {
  spending,
  income,
  balance,
  food(ExpenseCategory.food),
  transport(ExpenseCategory.transport),
  shopping(ExpenseCategory.shopping),
  housing(ExpenseCategory.housing),
  other(ExpenseCategory.other);

  const _Metric([this.category]);
  final ExpenseCategory? category;
}

class MuseTotals {
  const MuseTotals._(this._metric, this._previous, this._compare);

  final _Metric _metric;
  final bool _previous;
  final bool _compare;

  // Recognize only a small set of monthly questions. Never interpret a day,
  // year, or named month as "this month".
  static MuseTotals? parse(String question, {MuseTotals? followUpTo}) {
    final text = question.toLowerCase().trim();
    bool matches(String pattern) => RegExp(pattern).hasMatch(text);
    if (matches(
      r'\d|天|日|年|周|星期|季度|上上个?月|下个?月|[一二三四五六七八九十]月|'
      r'\b(days?|today|yesterday|years?|weeks?|quarters?|months|next|jan\w*|feb\w*|mar\w*|apr\w*|may|jun\w*|jul\w*|aug\w*|sep\w*|oct\w*|nov\w*|dec\w*)\b',
    )) {
      return null;
    }
    final previous = matches(r'上个?月|(?:last|previous) month');
    final current = matches(r'本月|这个?月|this month');
    final compare = matches(
      r'对比|相比|比(呢|上|本|这|较|多|少)|月比[？?]?$|\b(compare\w*|vs|versus|difference)\b',
    );
    final categories = [
      if (matches(r'餐饮|吃饭|伙食|\b(food|dining|meals?)\b')) _Metric.food,
      if (matches(r'交通|出行|\b(transportation|transport|transit)\b'))
        _Metric.transport,
      if (matches(r'购物|\bshopping\b')) _Metric.shopping,
      if (matches(r'住房|房租|\b(housing|rent)\b')) _Metric.housing,
      if (matches(r'其他|其它|\bother\b')) _Metric.other,
      if (matches(r'收入|赚|\b(income|earned)\b')) _Metric.income,
      if (matches(r'结余|结存|余额|\b(balance|net)\b')) _Metric.balance,
    ];
    if (categories.length > 1) return null;
    final spending = matches(
      r'支出|花了|开销|花费|\b(spend|spent|spending|expenses?)\b',
    );
    final followUp =
        followUpTo != null &&
        (previous ||
            current ||
            compare ||
            matches(r'呢[？?]?$|what about|how about|占比'));
    if (!followUp &&
        !matches(r'多少|合计|总|占比|how much|total|share') &&
        !previous &&
        !current &&
        !compare) {
      return null;
    }
    final metric =
        categories.firstOrNull ??
        (spending ? _Metric.spending : (followUp ? followUpTo._metric : null));
    if (metric == null) return null;
    final carryPrevious =
        !current && followUp && followUpTo._previous && !followUpTo._compare;
    return MuseTotals._(
      metric,
      previous || carryPrevious,
      compare || (previous && current),
    );
  }

  int _amount(MonthlySummary summary) => switch (_metric) {
    _Metric.spending => summary.expenseCents,
    _Metric.income => summary.incomeCents,
    _Metric.balance => summary.balanceCents,
    _ => summary.expensesByCategory[_metric.category] ?? 0,
  };

  Future<String> answer(
    LedgerRepository repository,
    AppLocalizations l10n,
    DateTime now,
  ) async {
    String money(int cents) =>
        MoneyFormatter.currency(cents, signed: cents < 0);
    final label = switch (_metric) {
      _Metric.spending => l10n.expense,
      _Metric.income => l10n.income,
      _Metric.balance => l10n.balance,
      _ => _metric.category!.label(l10n),
    };
    final current = l10n.museCurrentMonth;
    final previous = l10n.musePreviousMonth;
    final month = DateTime(now.year, now.month);
    final last = DateTime(now.year, now.month - 1);
    if (_compare) {
      final rows = await Future.wait([
        repository.transactionsForMonth(month),
        repository.transactionsForMonth(last),
      ]);
      if (rows.first.isEmpty) return l10n.museNoData(current);
      if (rows.last.isEmpty) return l10n.museNoData(previous);
      final a = _amount(MonthlySummary.fromTransactions(rows.first));
      final b = _amount(MonthlySummary.fromTransactions(rows.last));
      final delta = a - b;
      final change = switch (delta) {
        > 0 => l10n.museMore(money(delta)),
        < 0 => l10n.museLess(money(-delta)),
        _ => l10n.museSame,
      };
      return [
        l10n.museCompare(label, money(b), money(a)),
        change,
      ].join(l10n.localeName.startsWith('zh') ? '' : ' ');
    }

    final period = _previous ? previous : current;
    final rows = await repository.transactionsForMonth(
      _previous ? last : month,
    );
    if (rows.isEmpty) return l10n.museNoData(period);
    final totals = MonthlySummary.fromTransactions(rows);
    final amount = _amount(totals);
    if (totals.expenseCents > 0 && _metric.category != null) {
      final share = (100 * amount / totals.expenseCents)
          .toStringAsFixed(1)
          .replaceFirst(RegExp(r'\.0$'), '');
      return l10n.museCategory(
        period,
        label,
        money(amount),
        l10n.percentage(share),
      );
    }
    return l10n.museTotal(period, label, money(amount));
  }
}
