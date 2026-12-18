import 'dart:typed_data';

import 'package:excel/excel.dart';

import '../../domain/models/category_model.dart';
import '../../domain/models/rank_status.dart';
import '../../domain/models/recurring_bill_model.dart';
import '../../domain/models/transaction_model.dart';
import '../../ui/core/utils/formatters.dart';
import 'file_saver.dart';

class ExcelExportService {
  /// Builds a styled 3-worksheet `.xlsx` workbook:
  /// 1. Ringkasan (Summary + Per-Category Breakdown)
  /// 2. Detail Transaksi (Full chronological transaction ledger)
  /// 3. Tagihan Rutin (Recurring bills & subscriptions)
  Uint8List generateWorkbookBytes({
    required String periodLabel,
    required List<TransactionItem> transactions,
    required List<ExpenseCategory> categories,
    required List<RecurringBill> bills,
    required CyberNekoRank rank,
    required double monthlyBudgetLimit,
  }) {
    final excel = Excel.createExcel();
    final catMap = {for (final c in categories) c.id: c};

    final totalIncome = transactions
        .where((t) => t.type == TransactionType.income)
        .fold<double>(0, (sum, t) => sum + t.amount);
    final totalExpense = transactions
        .where((t) => t.type == TransactionType.expense)
        .fold<double>(0, (sum, t) => sum + t.amount);
    final netBalance = totalIncome - totalExpense;

    final headerStyle = CellStyle(
      bold: true,
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      backgroundColorHex: ExcelColor.fromHexString('#1A1D24'),
      horizontalAlign: HorizontalAlign.Center,
    );

    final accentStyle = CellStyle(
      bold: true,
      fontColorHex: ExcelColor.fromHexString('#111318'),
      backgroundColorHex: ExcelColor.fromHexString('#FF7A00'),
    );

    // ===== SHEET 1: RINGKASAN =====
    final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
    excel.rename(defaultSheet, 'Ringkasan');
    final summarySheet = excel['Ringkasan'];

    summarySheet.appendRow([
      TextCellValue('LAPORAN KEUANGAN NEKOZENI'),
      TextCellValue(periodLabel),
    ]);
    summarySheet.cell(CellIndex.indexByString('A1')).cellStyle = accentStyle;
    summarySheet.cell(CellIndex.indexByString('B1')).cellStyle = accentStyle;

    summarySheet.appendRow([TextCellValue('')]);
    summarySheet.appendRow([TextCellValue('Metrik'), TextCellValue('Nilai')]);
    summarySheet.cell(CellIndex.indexByString('A3')).cellStyle = headerStyle;
    summarySheet.cell(CellIndex.indexByString('B3')).cellStyle = headerStyle;

    summarySheet.appendRow([
      TextCellValue('Total Pemasukan'),
      DoubleCellValue(totalIncome),
    ]);
    summarySheet.appendRow([
      TextCellValue('Total Pengeluaran'),
      DoubleCellValue(totalExpense),
    ]);
    summarySheet.appendRow([
      TextCellValue('Saldo Bersih (Nett)'),
      DoubleCellValue(netBalance),
    ]);
    summarySheet.appendRow([
      TextCellValue('Batas Budget Bulanan'),
      DoubleCellValue(monthlyBudgetLimit),
    ]);
    summarySheet.appendRow([
      TextCellValue('Cyber-Neko Rank'),
      TextCellValue('Rank ${rank.tier.code} - ${rank.title} (${rank.usagePercent}%)'),
    ]);

    summarySheet.appendRow([TextCellValue('')]);
    summarySheet.appendRow([
      TextCellValue('Kategori'),
      TextCellValue('Tipe'),
      TextCellValue('Jumlah Transaksi'),
      TextCellValue('Total (Rp)'),
    ]);
    for (final col in ['A10', 'B10', 'C10', 'D10']) {
      summarySheet.cell(CellIndex.indexByString(col)).cellStyle = headerStyle;
    }

    final byCategory = <int, List<TransactionItem>>{};
    for (final tx in transactions) {
      byCategory.putIfAbsent(tx.categoryId, () => []).add(tx);
    }
    final sortedEntries = byCategory.entries.toList()
      ..sort((a, b) {
        final sumA = a.value.fold<double>(0, (s, t) => s + t.amount);
        final sumB = b.value.fold<double>(0, (s, t) => s + t.amount);
        return sumB.compareTo(sumA);
      });

    for (final entry in sortedEntries) {
      final cat = catMap[entry.key];
      final sum = entry.value.fold<double>(0, (s, t) => s + t.amount);
      summarySheet.appendRow([
        TextCellValue(cat?.name ?? 'Lainnya'),
        TextCellValue(cat?.type.label ?? 'Pengeluaran'),
        IntCellValue(entry.value.length),
        DoubleCellValue(sum),
      ]);
    }

    // ===== SHEET 2: DETAIL TRANSAKSI =====
    final txSheet = excel['Detail Transaksi'];
    txSheet.appendRow([
      TextCellValue('No'),
      TextCellValue('Tanggal'),
      TextCellValue('Waktu'),
      TextCellValue('Tipe'),
      TextCellValue('Kategori'),
      TextCellValue('Nominal (Rp)'),
      TextCellValue('Catatan'),
      TextCellValue('Klasifikasi'),
    ]);
    for (final col in ['A1', 'B1', 'C1', 'D1', 'E1', 'F1', 'G1', 'H1']) {
      txSheet.cell(CellIndex.indexByString(col)).cellStyle = headerStyle;
    }

    final sortedTx = [...transactions]
      ..sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    for (var i = 0; i < sortedTx.length; i++) {
      final tx = sortedTx[i];
      final cat = catMap[tx.categoryId];
      txSheet.appendRow([
        IntCellValue(i + 1),
        TextCellValue(NekoFormatters.shortDate(tx.transactionDate)),
        TextCellValue(NekoFormatters.timeHm(tx.transactionDate)),
        TextCellValue(tx.type.label),
        TextCellValue(cat?.name ?? 'Lainnya'),
        DoubleCellValue(tx.amount),
        TextCellValue(tx.note),
        TextCellValue(tx.mlPredicted ? 'ML Auto' : 'Manual'),
      ]);
    }

    // ===== SHEET 3: TAGIHAN RUTIN =====
    final billSheet = excel['Tagihan Rutin'];
    billSheet.appendRow([
      TextCellValue('No'),
      TextCellValue('Nama Tagihan'),
      TextCellValue('Kategori'),
      TextCellValue('Nominal (Rp)'),
      TextCellValue('Siklus'),
      TextCellValue('Jatuh Tempo Berikutnya'),
      TextCellValue('Pengingat'),
      TextCellValue('Status'),
    ]);
    for (final col in ['A1', 'B1', 'C1', 'D1', 'E1', 'F1', 'G1', 'H1']) {
      billSheet.cell(CellIndex.indexByString(col)).cellStyle = headerStyle;
    }

    for (var i = 0; i < bills.length; i++) {
      final bill = bills[i];
      final cat = catMap[bill.categoryId];
      billSheet.appendRow([
        IntCellValue(i + 1),
        TextCellValue(bill.title),
        TextCellValue(cat?.name ?? 'Tagihan'),
        DoubleCellValue(bill.amount),
        TextCellValue(bill.frequency.label),
        TextCellValue(NekoFormatters.shortDate(bill.nextDueDate)),
        TextCellValue(
          '${bill.remindOffsets.map((o) => 'H-$o').join(', ')} (${bill.remindTime})',
        ),
        TextCellValue(bill.isActive ? NekoFormatters.dueCountdown(bill.daysUntilDue()) : 'Dijeda'),
      ]);
    }

    final encoded = excel.encode();
    if (encoded == null) {
      throw StateError('Gagal membuat workbook Excel.');
    }
    return Uint8List.fromList(encoded);
  }

  Future<String> exportAndShare({
    required String periodLabel,
    required List<TransactionItem> transactions,
    required List<ExpenseCategory> categories,
    required List<RecurringBill> bills,
    required CyberNekoRank rank,
    required double monthlyBudgetLimit,
  }) async {
    final bytes = generateWorkbookBytes(
      periodLabel: periodLabel,
      transactions: transactions,
      categories: categories,
      bills: bills,
      rank: rank,
      monthlyBudgetLimit: monthlyBudgetLimit,
    );

    final safeSlug = periodLabel
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    final fileName = 'nekozeni_laporan_$safeSlug.xlsx';

    return saveAndShareExcelFile(bytes: bytes, fileName: fileName);
  }
}
