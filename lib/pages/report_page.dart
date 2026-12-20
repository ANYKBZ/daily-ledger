import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../core/formatters.dart';
import '../l10n/localization_extensions.dart';
import '../models/ledger_transaction.dart';
import '../models/period_report.dart';
import '../state/ledger_controller.dart';
import '../widgets/page_header.dart';

class ReportPage extends StatefulWidget {
  const ReportPage({
    super.key,
    required this.controller,
    required this.onSettings,
    required this.onDetails,
  });

  final LedgerController controller;
  final VoidCallback onSettings;
  final void Function(DateTime start, DateTime end, ExpenseCategory? category)
  onDetails;

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  ReportPeriod _period = ReportPeriod.month;
  DateTime _date = DateTools.dateOnly(DateTime.now());
  late Future<PeriodReport> _report;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_refresh);
    _report = _load();
  }

  @override
  void didUpdateWidget(ReportPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller.removeListener(_refresh);
      widget.controller.addListener(_refresh);
      _report = _load();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_refresh);
    super.dispose();
  }

  Future<PeriodReport> _load() =>
      PeriodReport.load(widget.controller.repository, _period, _date);

  void _refresh() {
    if (widget.controller.isLoading) return;
    setState(() {
      _report = _load();
    });
  }

  void _select(ReportPeriod period, DateTime date) {
    setState(() {
      _period = period;
      _date = DateTools.dateOnly(date);
      _report = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final now = DateTime.now();
    final isCurrent = _period.start(now) == _period.start(_date);
    final locale = l10n.localeName;
    final label = switch (_period) {
      ReportPeriod.day => DateFormat.yMMMd(locale).format(_date),
      ReportPeriod.month => DateTools.monthLabel(_date, locale),
      ReportPeriod.year => DateFormat.y(locale).format(_date),
    };
    final primary = Theme.of(context).colorScheme.primary;

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(title: l10n.reportTitle, onSettings: widget.onSettings),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: _PeriodSelector(
                period: _period,
                onChanged: (period) => _select(period, _date),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  IconButton(
                    tooltip: l10n.reportPrevious,
                    color: primary,
                    onPressed: () => _select(_period, _period.shift(_date, -1)),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.reportNext,
                    color: primary,
                    onPressed: () => _select(_period, _period.shift(_date, 1)),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
            ),
            if (!isCurrent)
              TextButton(
                onPressed: () => _select(_period, DateTime.now()),
                child: Text(l10n.reportCurrent),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
              child: FutureBuilder<PeriodReport>(
                future: _report,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: l10n.loading,
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    return Column(
                      children: [
                        Text(l10n.reportError),
                        TextButton(
                          onPressed: _refresh,
                          child: Text(l10n.reportRetry),
                        ),
                      ],
                    );
                  }
                  final report = snapshot.requireData;
                  void details([ExpenseCategory? category]) =>
                      widget.onDetails(report.start, report.end, category);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [
                      _Overview(report: report, onDetails: details),
                      if (report.transactions.isEmpty)
                        _Panel(child: Center(child: Text(l10n.reportEmpty)))
                      else ...[
                        if (_period != ReportPeriod.day)
                          _Trend(
                            report: report,
                            onSelected: (date) => _select(
                              _period == ReportPeriod.year
                                  ? ReportPeriod.month
                                  : ReportPeriod.day,
                              date,
                            ),
                          ),
                        _Breakdown(report: report, onSelected: details),
                        OutlinedButton(
                          onPressed: details,
                          child: Text(
                            '${l10n.reportDetails} · ${l10n.reportCount(report.transactions.length)}',
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodSelector extends StatelessWidget {
  const _PeriodSelector({required this.period, required this.onChanged});

  final ReportPeriod period;
  final ValueChanged<ReportPeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    return Material(
      shape: shape.copyWith(side: BorderSide(color: colors.outlineVariant)),
      color: colors.surfaceContainerLow,
      child: Row(
        children: [
          for (final option in ReportPeriod.values)
            Expanded(
              child: Semantics(
                selected: option == period,
                child: TextButton(
                  onPressed: () => onChanged(option),
                  style: TextButton.styleFrom(
                    foregroundColor: option == period
                        ? colors.onPrimary
                        : colors.onSurface,
                    backgroundColor: option == period ? colors.primary : null,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    minimumSize: const Size(0, 40),
                    shape: shape,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      switch (option) {
                        ReportPeriod.day => l10n.reportDay,
                        ReportPeriod.month => l10n.reportMonth,
                        ReportPeriod.year => l10n.reportYear,
                      },
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: child,
        ),
      ),
    );
  }
}

const _heading = TextStyle(fontSize: 19, fontWeight: FontWeight.w800);

String _amount(int cents) => MoneyFormatter.currency(
  cents,
  signed: cents < 0,
).replaceFirst(RegExp(r'\.00$'), '');

class _Overview extends StatelessWidget {
  const _Overview({required this.report, required this.onDetails});

  final PeriodReport report;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final totals = report.totals;
    final l10n = context.l10n;
    final balance = totals.balanceCents;
    Widget metric(String label, int cents) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 16)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _amount(cents),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    return _Panel(
      onTap: report.transactions.isEmpty ? null : onDetails,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(switch (report.period) {
            ReportPeriod.day => l10n.reportDayBalance,
            ReportPeriod.month => l10n.reportMonthBalance,
            ReportPeriod.year => l10n.reportYearBalance,
          }, style: _heading),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              MoneyFormatter.currency(balance, signed: balance < 0),
              style: const TextStyle(
                fontSize: 44,
                fontWeight: FontWeight.w800,
                height: 1.15,
              ),
            ),
          ),
          const Divider(height: 16),
          IntrinsicHeight(
            child: Row(
              children: [
                metric(l10n.totalIncome, totals.incomeCents),
                const VerticalDivider(width: 32, indent: 4, endIndent: 4),
                metric(l10n.totalExpense, totals.expenseCents),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Trend extends StatefulWidget {
  const _Trend({required this.report, required this.onSelected});

  final PeriodReport report;
  final ValueChanged<DateTime> onSelected;

  @override
  State<_Trend> createState() => _TrendState();
}

class _TrendState extends State<_Trend> {
  late bool _income = widget.report.totals.expenseCents == 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final yearly = widget.report.period == ReportPeriod.year;
    final spending = yearly
        ? l10n.reportMonthlyExpenses
        : l10n.reportDailyExpenses;
    final income = yearly ? l10n.reportMonthlyIncome : l10n.reportDailyIncome;
    final values = [
      for (final bucket in widget.report.trend)
        _income ? bucket.totals.incomeCents : bucket.totals.expenseCents,
    ];
    final formatter = yearly
        ? DateFormat.MMM(l10n.localeName)
        : DateFormat('M/d', l10n.localeName);

    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          PopupMenuButton<bool>(
            initialValue: _income,
            onSelected: (value) => setState(() => _income = value),
            itemBuilder: (context) => [
              PopupMenuItem(value: false, child: Text(spending)),
              PopupMenuItem(value: true, child: Text(income)),
            ],
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(_income ? income : spending, style: _heading),
                ),
                const Icon(Icons.expand_more_rounded),
              ],
            ),
          ),
          if (values.every((value) => value == 0))
            Text(_income ? l10n.reportNoIncome : l10n.reportNoExpenses)
          else
            _Bars(
              values: values,
              labels: [
                for (final bucket in widget.report.trend)
                  formatter.format(bucket.start),
              ],
              onSelected: (index) =>
                  widget.onSelected(widget.report.trend[index].start),
            ),
        ],
      ),
    );
  }
}

class _Bars extends StatelessWidget {
  const _Bars({
    required this.values,
    required this.labels,
    required this.onSelected,
  });

  final List<int> values;
  final List<String> labels;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tick = (values.reduce(math.max) / 4).ceil();
    final compact = NumberFormat.compact(locale: context.l10n.localeName);
    final scale = MediaQuery.textScalerOf(context).scale(12);
    final labelStyle = TextStyle(fontSize: 12, color: colors.onSurfaceVariant);
    String axisLabel(int cents) => cents >= 100000
        ? compact.format(cents / 100)
        : (cents / 100).toStringAsFixed(cents % 100 == 0 ? 0 : 2);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final axisWidth = math.min(4 * scale, width * 0.24);
        final count = (width - axisWidth) / scale < 20 ? 3 : 5;
        final height = math.max(94.0, 7 * scale);

        return Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                SizedBox(
                  width: axisWidth,
                  height: height + scale,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (var i = 4; i >= 0; i--)
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(axisLabel(i * tick), style: labelStyle),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: scale / 2),
                    child: SizedBox(
                      height: height,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          BarChart(
                            BarChartData(
                              minY: 0,
                              maxY: tick * 4.0,
                              gridData: const FlGridData(show: false),
                              titlesData: const FlTitlesData(show: false),
                              borderData: FlBorderData(show: false),
                              barTouchData: const BarTouchData(enabled: false),
                              alignment: BarChartAlignment.spaceAround,
                              barGroups: [
                                for (var i = 0; i < values.length; i++)
                                  BarChartGroupData(
                                    x: i,
                                    barRods: [
                                      BarChartRodData(
                                        color: colors.primary,
                                        toY: values[i].toDouble(),
                                        width: math.min(
                                          16.0,
                                          (width - axisWidth - 6) *
                                              0.7 /
                                              values.length,
                                        ),
                                        borderRadius:
                                            const BorderRadius.vertical(
                                              top: Radius.circular(4),
                                            ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                            duration: Duration.zero,
                          ),
                          // Each date has a full-height target, even with no spending.
                          Row(
                            children: [
                              for (var i = 0; i < values.length; i++)
                                Expanded(
                                  child: Semantics(
                                    label:
                                        '${labels[i]}: ${MoneyFormatter.currency(values[i])}',
                                    button: true,
                                    child: GestureDetector(
                                      key: ValueKey('report-bar-$i'),
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () => onSelected(i),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: EdgeInsets.only(left: axisWidth),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < count; i++)
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          labels[(i * (labels.length - 1) / (count - 1))
                              .round()],
                          style: labelStyle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Breakdown extends StatelessWidget {
  const _Breakdown({required this.report, required this.onSelected});

  final PeriodReport report;
  final ValueChanged<ExpenseCategory> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final categories = report.categories;
    final total = report.totals.expenseCents;
    final colors = Theme.of(context).colorScheme;
    Color color(int index) => index == 0
        ? colors.primary
        : Color.lerp(colors.onSurface, colors.surface, 0.25 + index * 0.15)!;

    Widget legendRow(int i) {
      final entry = categories[i];
      final share = entry.value * 100 / total;
      final percent = share < 0.5 ? '<1' : share.toStringAsFixed(0);
      return InkWell(
        onTap: () => onSelected(entry.key),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              CircleAvatar(radius: 6, backgroundColor: color(i)),
              const SizedBox(width: 8),
              Expanded(
                flex: 4,
                child: FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown,
                  child: Text(
                    entry.key.label(l10n),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: FittedBox(
                  alignment: Alignment.centerRight,
                  fit: BoxFit.scaleDown,
                  child: Text(l10n.percentage(percent)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 4,
                child: FittedBox(
                  alignment: Alignment.centerRight,
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _amount(entry.value),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(l10n.expenseBreakdown, style: _heading),
          if (total == 0)
            Text(l10n.reportNoExpenses)
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final stacked =
                    constraints.maxWidth <
                    MediaQuery.textScalerOf(context).scale(320);
                final legend = Column(
                  children: [
                    for (var i = 0; i < categories.length; i++) legendRow(i),
                  ],
                );
                final ring = ExcludeSemantics(
                  child: SizedBox.square(
                    dimension: 114,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        PieChart(
                          PieChartData(
                            centerSpaceRadius: 39,
                            sectionsSpace: 0,
                            startDegreeOffset: -90,
                            pieTouchData: PieTouchData(enabled: false),
                            sections: [
                              for (var i = 0; i < categories.length; i++)
                                PieChartSectionData(
                                  value: categories[i].value.toDouble(),
                                  color: color(i),
                                  radius: 17,
                                  showTitle: false,
                                ),
                            ],
                          ),
                          duration: Duration.zero,
                        ),
                        SizedBox.square(
                          dimension: 66,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _amount(total),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(l10n.totalExpense),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
                return stacked
                    ? Column(children: [ring, legend])
                    : Row(
                        spacing: 18,
                        children: [
                          ring,
                          Expanded(child: legend),
                        ],
                      );
              },
            ),
        ],
      ),
    );
  }
}
