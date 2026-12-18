import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/models/category_model.dart';
import '../../core/theme/cyber_neko_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/icon_registry.dart';
import '../../core/widgets/cyber_card.dart';
import '../../core/widgets/mascot_avatar.dart';
import '../../state/nekozeni_controller.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key, required this.controller});

  final NekoZeniController controller;

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  int _touchedPieIndex = -1;
  bool _isExporting = false;

  Future<void> _exportExcel() async {
    setState(() => _isExporting = true);
    try {
      final result = await widget.controller.exportExcelReport(
        month: widget.controller.selectedMonth,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Laporan Excel siap! ($result)')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal ekspor Excel: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final month = widget.controller.selectedMonth;
    final monthTx = widget.controller.transactionsForMonth(month);
    final totalIncome = widget.controller.incomeForMonth(month);
    final totalExpense = widget.controller.expenseForMonth(month);
    final forecast = widget.controller.forecastForMonth(month);
    final rank = widget.controller.rankForMonth(month);

    // Aggregate expenses by category
    final expenseByCat = <int, double>{};
    for (final tx in monthTx) {
      if (tx.type == TransactionType.expense) {
        expenseByCat[tx.categoryId] =
            (expenseByCat[tx.categoryId] ?? 0) + tx.amount;
      }
    }
    final sortedExpenseEntries = expenseByCat.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Weekly breakdown (4 buckets: days 1-7, 8-14, 15-21, 22-31)
    final weeklyIncome = List<double>.filled(4, 0);
    final weeklyExpense = List<double>.filled(4, 0);
    for (final tx in monthTx) {
      final bucket = ((tx.transactionDate.day - 1) ~/ 7).clamp(0, 3);
      if (tx.type == TransactionType.income) {
        weeklyIncome[bucket] += tx.amount;
      } else {
        weeklyExpense[bucket] += tx.amount;
      }
    }
    final maxWeekly = [
      ...weeklyIncome,
      ...weeklyExpense,
      100000.0,
    ].reduce((a, b) => a > b ? a : b);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistik & ML Insight'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: _isExporting ? null : _exportExcel,
              icon: _isExporting
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: CyberNekoColors.orange,
                      ),
                    )
                  : const Icon(
                      Icons.download_rounded,
                      size: 18,
                      color: CyberNekoColors.orange,
                    ),
              label: const Text(
                'Excel',
                style: TextStyle(
                  color: CyberNekoColors.orange,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          // Month Switcher
          CyberCard(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            borderRadius: 14,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () => widget.controller.shiftSelectedMonth(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text(
                  NekoFormatters.monthYear(month),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                IconButton(
                  onPressed: () => widget.controller.shiftSelectedMonth(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Summary Row
          Row(
            children: [
              Expanded(
                child: CyberCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'PEMASUKAN',
                        style: TextStyle(
                          color: CyberNekoColors.textSecondary,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        NekoFormatters.rupiah(totalIncome),
                        style: const TextStyle(
                          color: CyberNekoColors.incomeAccent,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: CyberCard(
                  padding: const EdgeInsets.all(14),
                  borderColor: CyberNekoColors.orange.withValues(alpha: 0.5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'PENGELUARAN',
                        style: TextStyle(
                          color: CyberNekoColors.textSecondary,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        NekoFormatters.rupiah(totalExpense),
                        style: const TextStyle(
                          color: CyberNekoColors.orange,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // SMART ML FORECAST & ANOMALY INSIGHT CARD
          CyberCard(
            glowOrange: true,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    MascotAvatar(size: 42, rankTier: rank.tier),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.psychology_rounded,
                                size: 16,
                                color: CyberNekoColors.orange,
                              ),
                              SizedBox(width: 5),
                              Text(
                                'ML Smart Forecast',
                                style: TextStyle(
                                  color: CyberNekoColors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            'Rata-rata ${NekoFormatters.rupiah(forecast.dailyAverageExpense)}/hari • Rank ${rank.tier.code}',
                            style: const TextStyle(
                              color: CyberNekoColors.textSecondary,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: CyberNekoColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: forecast.willExceedBudget
                          ? CyberNekoColors.danger.withValues(alpha: 0.7)
                          : CyberNekoColors.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        forecast.willExceedBudget
                            ? Icons.warning_amber_rounded
                            : Icons.verified_rounded,
                        color: forecast.willExceedBudget
                            ? CyberNekoColors.danger
                            : CyberNekoColors.orange,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Proyeksi Akhir Bulan: ${NekoFormatters.rupiah(forecast.projectedMonthEndExpense)}',
                              style: const TextStyle(
                                color: CyberNekoColors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              forecast.willExceedBudget
                                  ? 'Berpotensi melewati budget sebesar ${NekoFormatters.rupiah(forecast.projectedDeltaVsBudget.abs())}.'
                                  : 'Aman! Diproyeksikan masih menyisakan ${NekoFormatters.rupiah(forecast.projectedDeltaVsBudget.abs())} dari budget.',
                              style: TextStyle(
                                color: forecast.willExceedBudget
                                    ? CyberNekoColors.danger
                                    : CyberNekoColors.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (forecast.anomalies.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ...forecast.anomalies.take(2).map(
                        (a) => Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.trending_up_rounded,
                                size: 16,
                                color: CyberNekoColors.warning,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Anomali ML: ${a.categoryName} naik +${a.increasePercent.round()}% dari rata-rata bulanan.',
                                  style: const TextStyle(
                                    color: CyberNekoColors.warning,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // DONUT CHART: EXPENSE BY CATEGORY
          CyberCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Distribusi Pengeluaran per Kategori',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 14),
                if (sortedExpenseEntries.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: Text(
                        'Belum ada pengeluaran di bulan ini.',
                        style: TextStyle(color: CyberNekoColors.textSecondary),
                      ),
                    ),
                  )
                else ...[
                  SizedBox(
                    height: 210,
                    child: PieChart(
                      PieChartData(
                        pieTouchData: PieTouchData(
                          touchCallback: (event, response) {
                            setState(() {
                              if (!event.isInterestedForInteractions ||
                                  response?.touchedSection == null) {
                                _touchedPieIndex = -1;
                              } else {
                                _touchedPieIndex = response!
                                    .touchedSection!.touchedSectionIndex;
                              }
                            });
                          },
                        ),
                        centerSpaceRadius: 54,
                        sectionsSpace: 3,
                        sections: List.generate(sortedExpenseEntries.length, (i) {
                          final entry = sortedExpenseEntries[i];
                          final cat = widget.controller.categoryById(entry.key);
                          final color = cat != null
                              ? NekoIconRegistry.colorFromHex(cat.colorHex)
                              : CyberNekoColors.orange;
                          final pct = totalExpense == 0
                              ? 0
                              : (entry.value / totalExpense) * 100;
                          final isTouched = i == _touchedPieIndex;
                          return PieChartSectionData(
                            color: color,
                            value: entry.value,
                            radius: isTouched ? 58 : 48,
                            title: pct >= 8 ? '${pct.round()}%' : '',
                            titleStyle: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: CyberNekoColors.background,
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ...sortedExpenseEntries.map((entry) {
                    final cat = widget.controller.categoryById(entry.key);
                    final color = cat != null
                        ? NekoIconRegistry.colorFromHex(cat.colorHex)
                        : CyberNekoColors.orange;
                    final pct = totalExpense == 0
                        ? 0.0
                        : (entry.value / totalExpense) * 100;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              cat?.name ?? 'Lainnya',
                              style: const TextStyle(
                                color: CyberNekoColors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            '${pct.toStringAsFixed(1)}%',
                            style: const TextStyle(
                              color: CyberNekoColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            NekoFormatters.rupiah(entry.value),
                            style: const TextStyle(
                              color: CyberNekoColors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // BAR CHART: WEEKLY INCOME VS EXPENSE
          CyberCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Arus Kas Mingguan',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const Spacer(),
                    const _LegendDot(
                      color: CyberNekoColors.incomeAccent,
                      label: 'Masuk',
                    ),
                    const SizedBox(width: 10),
                    const _LegendDot(
                      color: CyberNekoColors.orange,
                      label: 'Keluar',
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 190,
                  child: BarChart(
                    BarChartData(
                      maxY: maxWeekly * 1.2,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (_) => const FlLine(
                          color: CyberNekoColors.border,
                          strokeWidth: 0.7,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 52,
                            getTitlesWidget: (val, _) => Text(
                              NekoFormatters.compactRupiah(val)
                                  .replaceAll('Rp ', ''),
                              style: const TextStyle(
                                color: CyberNekoColors.textMuted,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (val, _) => Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                'M${val.toInt() + 1}',
                                style: const TextStyle(
                                  color: CyberNekoColors.textSecondary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      barGroups: List.generate(4, (i) {
                        return BarChartGroupData(
                          x: i,
                          barsSpace: 6,
                          barRods: [
                            BarChartRodData(
                              toY: weeklyIncome[i],
                              width: 12,
                              borderRadius: BorderRadius.circular(5),
                              color: CyberNekoColors.incomeAccent,
                            ),
                            BarChartRodData(
                              toY: weeklyExpense[i],
                              width: 12,
                              borderRadius: BorderRadius.circular(5),
                              color: CyberNekoColors.orange,
                            ),
                          ],
                        );
                      }),
                    ),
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

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            color: CyberNekoColors.textSecondary,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}
