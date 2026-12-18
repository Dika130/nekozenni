import 'package:material_ui/material_ui.dart';

import '../../../domain/models/category_model.dart';
import '../../../domain/models/rank_status.dart';
import '../../../domain/models/transaction_model.dart';
import '../../core/theme/cyber_neko_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/icon_registry.dart';
import '../../core/widgets/cyber_card.dart';
import '../../core/widgets/mascot_avatar.dart';
import '../../state/nekozeni_controller.dart';
import '../quick_add/quick_add_sheet.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.controller,
    required this.onNavigateToTab,
  });

  final NekoZeniController controller;
  final ValueChanged<int> onNavigateToTab;

  @override
  Widget build(BuildContext context) {
    final rank = controller.currentRank;
    final streak = controller.streakSummary;
    final recentTx = controller.transactions.take(5).toList();
    final urgentBills = controller.upcomingUrgentBills;
    final budgetLimit = controller.settings.monthlyBudgetLimit;
    final usageClamped = rank.usageRatio.clamp(0.0, 1.0);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: CyberNekoColors.orange,
          backgroundColor: CyberNekoColors.surface,
          onRefresh: controller.init,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
            children: [
              // Top Brand Header
              Row(
                children: [
                  MascotAvatar(size: 46, rankTier: rank.tier),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'NEKO',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(letterSpacing: 1.0),
                            ),
                            Text(
                              'ZENI',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(
                                    color: CyberNekoColors.orange,
                                    letterSpacing: 1.0,
                                  ),
                            ),
                          ],
                        ),
                        Text(
                          'Cyber-Neko Finance • ${NekoFormatters.monthYear(DateTime.now())}',
                          style: const TextStyle(
                            color: CyberNekoColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Quick Streak Pill
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    decoration: BoxDecoration(
                      color: CyberNekoColors.orangeGlow,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: CyberNekoColors.orange.withValues(alpha: 0.7),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.local_fire_department_rounded,
                          color: CyberNekoColors.orange,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${streak.currentStreak}d',
                          style: const TextStyle(
                            color: CyberNekoColors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // HERO BALANCE CARD (Tactical Orange + Graphite HUD)
              CyberCard(
                glowOrange: true,
                padding: const EdgeInsets.all(20),
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF1E222B),
                    Color(0xFF151820),
                    Color(0xFF231912),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'TOTAL SALDO AKTIF',
                          style: TextStyle(
                            color: CyberNekoColors.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: CyberNekoColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: CyberNekoColors.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.psychology_rounded,
                                size: 12,
                                color: CyberNekoColors.orange,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'ML ${controller.mlVocabularySize} kata',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: CyberNekoColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      NekoFormatters.rupiah(controller.totalBalance),
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _FlowMetricTile(
                            label: 'Pemasukan',
                            value: NekoFormatters.compactRupiah(
                              controller.currentMonthIncome,
                            ),
                            icon: Icons.south_west_rounded,
                            color: CyberNekoColors.incomeAccent,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _FlowMetricTile(
                            label: 'Pengeluaran',
                            value: NekoFormatters.compactRupiah(
                              controller.currentMonthExpense,
                            ),
                            icon: Icons.north_east_rounded,
                            color: CyberNekoColors.orange,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Budget Energy Bar
                    Row(
                      children: [
                        const Text(
                          'ENERGI BUDGET BULANAN',
                          style: TextStyle(
                            color: CyberNekoColors.textSecondary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${rank.usagePercent}% dari ${NekoFormatters.compactRupiah(budgetLimit)}',
                          style: TextStyle(
                            color: rank.usageRatio > 1
                                ? CyberNekoColors.danger
                                : CyberNekoColors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: usageClamped,
                        minHeight: 9,
                        backgroundColor: CyberNekoColors.background,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          rank.usageRatio > 1
                              ? CyberNekoColors.danger
                              : (rank.usageRatio > 0.75
                                  ? CyberNekoColors.warning
                                  : CyberNekoColors.orange),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // CYBER-NEKO STATUS, RANK & DAILY STREAK CARD
              CyberCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MascotAvatar(size: 56, rankTier: rank.tier),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _rankBadgeColor(rank.tier),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'RANK ${rank.tier.code}',
                                      style: const TextStyle(
                                        color: CyberNekoColors.background,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      rank.title,
                                      style: const TextStyle(
                                        color: CyberNekoColors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                rank.nekoMessage,
                                style: const TextStyle(
                                  color: CyberNekoColors.textSecondary,
                                  fontSize: 12,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1),
                    ),
                    Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Daily Streak: ${streak.currentStreak} Hari',
                              style: const TextStyle(
                                color: CyberNekoColors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              'Rekor terbaik: ${streak.bestStreak} hari • Target: ${streak.nextMilestone} hari',
                              style: const TextStyle(
                                color: CyberNekoColors.textMuted,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        // Zero-Spend Day Check-in button
                        InkWell(
                          onTap: controller.toggleZeroSpendToday,
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: streak.zeroSpendToday
                                  ? CyberNekoColors.orange
                                  : CyberNekoColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: streak.zeroSpendToday
                                    ? CyberNekoColors.orange
                                    : CyberNekoColors.border,
                              ),
                            ),
                            child: Text(
                              streak.zeroSpendToday
                                  ? '✔ Zero-Spend'
                                  : 'Zero-Spend?',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: streak.zeroSpendToday
                                    ? CyberNekoColors.background
                                    : CyberNekoColors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // 7-day streak dots
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(7, (idx) {
                        final active = streak.lastSevenDaysActive[idx];
                        final day =
                            DateTime.now().subtract(Duration(days: 6 - idx));
                        final isToday = idx == 6;
                        return Column(
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: active
                                    ? CyberNekoColors.orange
                                    : CyberNekoColors.surfaceElevated,
                                border: Border.all(
                                  color: isToday
                                      ? CyberNekoColors.white
                                      : (active
                                          ? CyberNekoColors.orangeLight
                                          : CyberNekoColors.border),
                                  width: isToday ? 1.5 : 1,
                                ),
                              ),
                              child: Icon(
                                active
                                    ? Icons.bolt_rounded
                                    : Icons.circle_outlined,
                                size: 15,
                                color: active
                                    ? CyberNekoColors.background
                                    : CyberNekoColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isToday ? 'Kini' : '${day.day}',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight:
                                    isToday ? FontWeight.w700 : FontWeight.w500,
                                color: isToday
                                    ? CyberNekoColors.orange
                                    : CyberNekoColors.textMuted,
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                  ],
                ),
              ),

              // UPCOMING BILLS ALERT STRIP
              if (urgentBills.isNotEmpty) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text(
                      'Tagihan Terdekat',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => onNavigateToTab(3),
                      child: const Text(
                        'Kelola Semua',
                        style: TextStyle(
                          color: CyberNekoColors.orange,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                ...urgentBills.take(2).map((bill) {
                  final days = bill.daysUntilDue();
                  final accent = days <= 0
                      ? CyberNekoColors.danger
                      : CyberNekoColors.orange;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: CyberCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      borderColor: accent.withValues(alpha: 0.6),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.notifications_active_rounded,
                              color: accent,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  bill.title,
                                  style: const TextStyle(
                                    color: CyberNekoColors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                                Text(
                                  '${NekoFormatters.dueCountdown(days)} • ${NekoFormatters.rupiah(bill.amount)}',
                                  style: TextStyle(
                                    color: accent,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Preview Notifikasi',
                            onPressed: () =>
                                controller.previewBillNotification(bill),
                            icon: const Icon(
                              Icons.campaign_rounded,
                              color: CyberNekoColors.textSecondary,
                              size: 20,
                            ),
                          ),
                          ElevatedButton(
                            onPressed: () => controller.markBillAsPaid(bill.id),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Lunas',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],

              // RECENT TRANSACTIONS
              const SizedBox(height: 14),
              Row(
                children: [
                  Text(
                    'Transaksi Terbaru',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => onNavigateToTab(1),
                    child: const Text(
                      'Lihat Riwayat',
                      style: TextStyle(
                        color: CyberNekoColors.orange,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              if (recentTx.isEmpty)
                const CyberCard(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        'Belum ada transaksi. Tap + untuk mulai mencatat!',
                        style: TextStyle(color: CyberNekoColors.textSecondary),
                      ),
                    ),
                  ),
                )
              else
                ...recentTx.map((tx) {
                  final cat = controller.categoryById(tx.categoryId);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _RecentTransactionTile(
                      tx: tx,
                      category: cat,
                      onTap: () => QuickAddSheet.show(
                        context,
                        controller: controller,
                        existingTransaction: tx,
                      ),
                      onDelete: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final removed = await controller.deleteTransaction(tx.id);
                        if (removed != null) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text('${removed.type.label} dihapus'),
                              action: SnackBarAction(
                                label: 'Undo',
                                onPressed: () =>
                                    controller.restoreTransaction(removed),
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }

  Color _rankBadgeColor(NekoRankTier tier) {
    switch (tier) {
      case NekoRankTier.s:
        return CyberNekoColors.orange;
      case NekoRankTier.a:
        return CyberNekoColors.orangeLight;
      case NekoRankTier.b:
        return CyberNekoColors.white;
      case NekoRankTier.c:
        return CyberNekoColors.warning;
      case NekoRankTier.d:
        return CyberNekoColors.danger;
    }
  }
}

class _FlowMetricTile extends StatelessWidget {
  const _FlowMetricTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: CyberNekoColors.background.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CyberNekoColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: CyberNekoColors.textSecondary,
                    fontSize: 10.5,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    color: CyberNekoColors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentTransactionTile extends StatelessWidget {
  const _RecentTransactionTile({
    required this.tx,
    required this.category,
    required this.onTap,
    required this.onDelete,
  });

  final TransactionItem tx;
  final ExpenseCategory? category;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final color = category != null
        ? NekoIconRegistry.colorFromHex(category!.colorHex)
        : CyberNekoColors.orange;
    final isIncome = tx.type == TransactionType.income;

    return CyberCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color.withValues(alpha: 0.4)),
            ),
            child: Icon(
              NekoIconRegistry.iconFor(category?.iconKey ?? 'other'),
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        tx.note.isNotEmpty
                            ? tx.note
                            : (category?.name ?? 'Transaksi'),
                        style: const TextStyle(
                          color: CyberNekoColors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (tx.mlPredicted) ...[
                      const SizedBox(width: 5),
                      const Icon(
                        Icons.auto_awesome_rounded,
                        size: 12,
                        color: CyberNekoColors.orange,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${category?.name ?? "Lainnya"} • ${NekoFormatters.relativeDayHeader(tx.transactionDate)}',
                  style: const TextStyle(
                    color: CyberNekoColors.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '${isIncome ? '+' : '-'}${NekoFormatters.rupiah(tx.amount)}',
            style: TextStyle(
              color: isIncome
                  ? CyberNekoColors.incomeAccent
                  : CyberNekoColors.white,
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          IconButton(
            tooltip: 'Hapus Transaksi',
            visualDensity: VisualDensity.compact,
            onPressed: onDelete,
            icon: const Icon(
              Icons.delete_outline_rounded,
              size: 18,
              color: CyberNekoColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
