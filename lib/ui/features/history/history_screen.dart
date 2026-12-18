import 'package:material_ui/material_ui.dart';

import '../../../domain/models/category_model.dart';
import '../../../domain/models/transaction_model.dart';
import '../../core/theme/cyber_neko_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/icon_registry.dart';
import '../../core/widgets/cyber_card.dart';
import '../../state/nekozeni_controller.dart';
import '../quick_add/quick_add_sheet.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.controller});

  final NekoZeniController controller;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _searchQuery = '';
  TransactionType? _typeFilter;
  int? _categoryFilterId;
  bool _isExporting = false;

  Future<void> _exportExcel() async {
    setState(() => _isExporting = true);
    try {
      final result = await widget.controller.exportExcelReport(
        month: widget.controller.selectedMonth,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Excel berhasil dibuat! ($result)')),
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

  Future<void> _deleteWithUndo(TransactionItem tx) async {
    final messenger = ScaffoldMessenger.of(context);
    final removed = await widget.controller.deleteTransaction(tx.id);
    if (removed != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('${removed.type.label} dihapus'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => widget.controller.restoreTransaction(removed),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final month = widget.controller.selectedMonth;
    final monthTx = widget.controller.transactionsForMonth(month);

    final filtered = monthTx.where((tx) {
      if (_typeFilter != null && tx.type != _typeFilter) return false;
      if (_categoryFilterId != null && tx.categoryId != _categoryFilterId) {
        return false;
      }
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final catName =
            widget.controller.categoryById(tx.categoryId)?.name.toLowerCase() ??
                '';
        if (!tx.note.toLowerCase().contains(q) && !catName.contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();

    // Group by calendar day
    final grouped = <String, List<TransactionItem>>{};
    for (final tx in filtered) {
      final key = NekoFormatters.relativeDayHeader(tx.transactionDate);
      grouped.putIfAbsent(key, () => []).add(tx);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Transaksi'),
        actions: [
          IconButton(
            tooltip: 'Export ke Excel (.xlsx)',
            onPressed: _isExporting ? null : _exportExcel,
            icon: _isExporting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: CyberNekoColors.orange,
                    ),
                  )
                : const Icon(
                    Icons.table_view_rounded,
                    color: CyberNekoColors.orange,
                  ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Month Switcher
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: CyberCard(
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
          ),

          // Search + Type Filter
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Cari catatan atau kategori...',
                prefixIcon: Icon(Icons.search_rounded),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _searchQuery = v),
            ),
          ),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: _typeFilter == null,
                  onSelected: (_) => setState(() {
                    _typeFilter = null;
                    _categoryFilterId = null;
                  }),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Pengeluaran'),
                  selected: _typeFilter == TransactionType.expense,
                  onSelected: (_) => setState(() {
                    _typeFilter = TransactionType.expense;
                    _categoryFilterId = null;
                  }),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Pemasukan'),
                  selected: _typeFilter == TransactionType.income,
                  onSelected: (_) => setState(() {
                    _typeFilter = TransactionType.income;
                    _categoryFilterId = null;
                  }),
                ),
                const SizedBox(width: 8),
                ...widget.controller.categories
                    .where((c) => _typeFilter == null || c.type == _typeFilter)
                    .map(
                      (cat) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(cat.name),
                          selected: _categoryFilterId == cat.id,
                          onSelected: (selected) => setState(
                            () => _categoryFilterId = selected ? cat.id : null,
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),

          // Grouped list
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Text(
                      'Tidak ada transaksi pada filter ini.',
                      style: TextStyle(color: CyberNekoColors.textSecondary),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                    itemCount: grouped.length,
                    itemBuilder: (context, groupIdx) {
                      final dayLabel = grouped.keys.elementAt(groupIdx);
                      final items = grouped[dayLabel]!;
                      final dayNet = items.fold<double>(
                        0,
                        (sum, tx) => sum +
                            (tx.type == TransactionType.income
                                ? tx.amount
                                : -tx.amount),
                      );

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 10, bottom: 6),
                            child: Row(
                              children: [
                                Text(
                                  dayLabel,
                                  style: const TextStyle(
                                    color: CyberNekoColors.textSecondary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '${dayNet >= 0 ? '+' : '-'}${NekoFormatters.rupiah(dayNet.abs())}',
                                  style: TextStyle(
                                    color: dayNet >= 0
                                        ? CyberNekoColors.incomeAccent
                                        : CyberNekoColors.orangeLight,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ...items.map((tx) {
                            final cat =
                                widget.controller.categoryById(tx.categoryId);
                            final color = cat != null
                                ? NekoIconRegistry.colorFromHex(cat.colorHex)
                                : CyberNekoColors.orange;
                            final isIncome = tx.type == TransactionType.income;

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Dismissible(
                                key: ValueKey('tx_${tx.id}'),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 20),
                                  decoration: BoxDecoration(
                                    color: CyberNekoColors.danger
                                        .withValues(alpha: 0.25),
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: CyberNekoColors.danger,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: CyberNekoColors.danger,
                                  ),
                                ),
                                onDismissed: (_) => _deleteWithUndo(tx),
                                child: CyberCard(
                                  padding: const EdgeInsets.fromLTRB(13, 12, 6, 12),
                                  onTap: () => QuickAddSheet.show(
                                    context,
                                    controller: widget.controller,
                                    existingTransaction: tx,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: color.withValues(alpha: 0.16),
                                          borderRadius:
                                              BorderRadius.circular(11),
                                        ),
                                        child: Icon(
                                          NekoIconRegistry.iconFor(
                                            cat?.iconKey ?? 'other',
                                          ),
                                          color: color,
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    tx.note.isNotEmpty
                                                        ? tx.note
                                                        : (cat?.name ??
                                                            'Transaksi'),
                                                    style: const TextStyle(
                                                      color:
                                                          CyberNekoColors.white,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontSize: 13.5,
                                                    ),
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                if (tx.mlPredicted) ...[
                                                  const SizedBox(width: 5),
                                                  const Tooltip(
                                                    message:
                                                        'Diklasifikasikan oleh ML',
                                                    child: Icon(
                                                      Icons
                                                          .auto_awesome_rounded,
                                                      size: 13,
                                                      color: CyberNekoColors
                                                          .orange,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            Text(
                                              '${cat?.name ?? "Lainnya"} • ${NekoFormatters.timeHm(tx.transactionDate)}',
                                              style: const TextStyle(
                                                color: CyberNekoColors
                                                    .textSecondary,
                                                fontSize: 11.5,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        '${isIncome ? '+' : '-'}${NekoFormatters.rupiah(tx.amount)}',
                                        style: TextStyle(
                                          color: isIncome
                                              ? CyberNekoColors.incomeAccent
                                              : CyberNekoColors.white,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13.5,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Hapus Transaksi',
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => _deleteWithUndo(tx),
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 18,
                                          color: CyberNekoColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
