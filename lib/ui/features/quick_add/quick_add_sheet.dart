import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../domain/models/category_model.dart';
import '../../../domain/models/ml_prediction.dart';
import '../../../domain/models/transaction_model.dart';
import '../../core/theme/cyber_neko_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/icon_registry.dart';
import '../../state/nekozeni_controller.dart';
import '../categories/categories_screen.dart';

class QuickAddSheet extends StatefulWidget {
  const QuickAddSheet({
    super.key,
    required this.controller,
    this.existingTransaction,
  });

  final NekoZeniController controller;
  final TransactionItem? existingTransaction;

  static Future<void> show(
    BuildContext context, {
    required NekoZeniController controller,
    TransactionItem? existingTransaction,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: CyberNekoColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => QuickAddSheet(
        controller: controller,
        existingTransaction: existingTransaction,
      ),
    );
  }

  @override
  State<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends State<QuickAddSheet> {
  late TransactionType _type;
  late TextEditingController _amountCtrl;
  late TextEditingController _noteCtrl;
  late DateTime _selectedDate;
  int? _selectedCategoryId;
  MlPrediction? _mlPrediction;
  bool _userManuallyPickedCategory = false;

  bool get _isEditing => widget.existingTransaction != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTransaction;
    _type = existing?.type ?? TransactionType.expense;
    _amountCtrl = TextEditingController(
      text: existing != null ? existing.amount.round().toString() : '',
    );
    _noteCtrl = TextEditingController(text: existing?.note ?? '');
    _selectedDate = existing?.transactionDate ?? DateTime.now();
    _selectedCategoryId = existing?.categoryId;
    _userManuallyPickedCategory = existing != null;

    if (_selectedCategoryId == null) {
      final cats = widget.controller.categoriesByType(_type);
      if (cats.isNotEmpty) {
        _selectedCategoryId = cats.first.id;
      }
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _onNoteChanged(String value) {
    if (value.trim().length < 2) {
      setState(() => _mlPrediction = null);
      return;
    }

    final prediction = widget.controller.predictCategory(
      value,
      preferredType: _type,
    );

    setState(() {
      _mlPrediction = prediction;
      if (prediction != null && !_userManuallyPickedCategory) {
        // Automatically align type if ML is strongly confident (e.g., "Gaji bulanan")
        if (prediction.confidence >= 0.72 && prediction.predictedType != _type) {
          _type = prediction.predictedType;
        }
        if (prediction.predictedType == _type) {
          _selectedCategoryId = prediction.categoryId;
        }
      }
    });
  }

  void _addQuickAmount(int delta) {
    final current =
        double.tryParse(_amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    final next = (current + delta).round();
    setState(() {
      _amountCtrl.text = next.toString();
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: CyberNekoColors.orange,
            onPrimary: CyberNekoColors.background,
            surface: CyberNekoColors.surface,
            onSurface: CyberNekoColors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _selectedDate.hour,
          _selectedDate.minute,
        );
      });
    }
  }

  Future<void> _deleteCurrent() async {
    final existing = widget.existingTransaction;
    if (existing == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: CyberNekoColors.surface,
        title: Text('Hapus ${existing.type.label}?'),
        content: Text(
          'Hapus "${existing.note.isNotEmpty ? existing.note : existing.type.label}" sebesar ${NekoFormatters.rupiah(existing.amount)}?',
          style: const TextStyle(color: CyberNekoColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: CyberNekoColors.danger,
              foregroundColor: CyberNekoColors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final removed = await widget.controller.deleteTransaction(existing.id);
    if (mounted) Navigator.of(context).pop();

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

  Future<void> _save() async {
    final amount =
        double.tryParse(_amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan nominal lebih dari Rp 0')),
      );
      return;
    }

    final cats = widget.controller.categoriesByType(_type);
    final categoryId = _selectedCategoryId ?? (cats.isNotEmpty ? cats.first.id : 1);
    final wasMlPredicted =
        _mlPrediction != null && _mlPrediction!.categoryId == categoryId;

    if (_isEditing) {
      await widget.controller.updateTransaction(
        widget.existingTransaction!.copyWith(
          type: _type,
          amount: amount,
          categoryId: categoryId,
          note: _noteCtrl.text.trim(),
          transactionDate: _selectedDate,
          mlPredicted: wasMlPredicted,
        ),
      );
    } else {
      await widget.controller.addTransaction(
        type: _type,
        amount: amount,
        categoryId: categoryId,
        note: _noteCtrl.text.trim(),
        date: _selectedDate,
        mlPredicted: wasMlPredicted,
      );
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final categories = widget.controller.categoriesByType(_type);
    final parsedAmount =
        double.tryParse(_amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: bottomInset + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: CyberNekoColors.border,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  _isEditing ? 'Edit Transaksi' : 'Catat Cepat',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const Spacer(),
                if (_isEditing)
                  IconButton(
                    tooltip: 'Hapus Transaksi',
                    onPressed: _deleteCurrent,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: CyberNekoColors.danger,
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: CyberNekoColors.orangeGlow,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: CyberNekoColors.orange.withValues(alpha: 0.5),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 13,
                        color: CyberNekoColors.orange,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'ML Aktif',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: CyberNekoColors.orange,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Toggle Pengeluaran / Pemasukan
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: CyberNekoColors.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: CyberNekoColors.border),
              ),
              child: Row(
                children: [
                  _TypeToggleTab(
                    label: 'Pengeluaran',
                    selected: _type == TransactionType.expense,
                    activeColor: CyberNekoColors.orange,
                    onTap: () {
                      setState(() {
                        _type = TransactionType.expense;
                        final list = widget.controller.categoriesByType(_type);
                        _selectedCategoryId = list.isNotEmpty ? list.first.id : null;
                      });
                    },
                  ),
                  _TypeToggleTab(
                    label: 'Pemasukan',
                    selected: _type == TransactionType.income,
                    activeColor: CyberNekoColors.incomeAccent,
                    onTap: () {
                      setState(() {
                        _type = TransactionType.income;
                        final list = widget.controller.categoriesByType(_type);
                        _selectedCategoryId = list.isNotEmpty ? list.first.id : null;
                      });
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Nominal Field
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: CyberNekoColors.white,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
              decoration: InputDecoration(
                prefixText: 'Rp ',
                prefixStyle: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: CyberNekoColors.orange,
                ),
                hintText: '0',
                suffixText:
                    parsedAmount > 0 ? NekoFormatters.plainAmount(parsedAmount) : null,
                suffixStyle: const TextStyle(
                  fontSize: 12,
                  color: CyberNekoColors.textSecondary,
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),

            // Quick amount chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final preset in const [10000, 25000, 50000, 100000, 250000])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        label: Text('+${preset ~/ 1000}rb'),
                        onPressed: () => _addQuickAmount(preset),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Note Field (triggers live On-Device ML Classification)
            TextField(
              controller: _noteCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Catatan (ketik agar ML menebak kategori otomatis)',
                hintText: 'cth: Kopi Kenangan, Gojek kantor, Bayar Wi-Fi...',
                prefixIcon: Icon(
                  Icons.edit_note_rounded,
                  color: CyberNekoColors.orange,
                ),
              ),
              onChanged: _onNoteChanged,
            ),

            // Live ML Prediction Badge
            if (_mlPrediction != null) ...[
              const SizedBox(height: 10),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  setState(() {
                    _type = _mlPrediction!.predictedType;
                    _selectedCategoryId = _mlPrediction!.categoryId;
                    _userManuallyPickedCategory = false;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: CyberNekoColors.orangeGlow,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: CyberNekoColors.orange.withValues(alpha: 0.7),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.psychology_rounded,
                        color: CyberNekoColors.orange,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'ML Klasifikasi: ${_mlPrediction!.categoryName} (${_mlPrediction!.confidencePercent}%)',
                          style: const TextStyle(
                            color: CyberNekoColors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        _mlPrediction!.predictedType.label,
                        style: const TextStyle(
                          color: CyberNekoColors.orangeLight,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),

            // Category Selector Header
            Row(
              children: [
                Text(
                  'Kategori',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () async {
                    final created = await CategoryEditorDialog.show(
                      context,
                      controller: widget.controller,
                      initialType: _type,
                    );
                    if (created != null && mounted) {
                      setState(() {
                        _type = created.type;
                        _selectedCategoryId = created.id;
                        _userManuallyPickedCategory = true;
                      });
                    }
                  },
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Buat Kategori'),
                  style: TextButton.styleFrom(
                    foregroundColor: CyberNekoColors.orange,
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),

            // Category Grid Chips
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: categories.map((cat) {
                final selected = _selectedCategoryId == cat.id;
                final color = NekoIconRegistry.colorFromHex(cat.colorHex);
                return InkWell(
                  onTap: () {
                    setState(() {
                      _selectedCategoryId = cat.id;
                      _userManuallyPickedCategory = true;
                    });
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? CyberNekoColors.orange
                          : CyberNekoColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected
                            ? CyberNekoColors.orange
                            : CyberNekoColors.border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          NekoIconRegistry.iconFor(cat.iconKey),
                          size: 16,
                          color: selected ? CyberNekoColors.background : color,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          cat.name,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? CyberNekoColors.background
                                : CyberNekoColors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Date + Delete (when editing) + Save CTA
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today_rounded, size: 15),
                  label: Text(NekoFormatters.shortDate(_selectedDate)),
                ),
                const SizedBox(width: 10),
                if (_isEditing) ...[
                  OutlinedButton(
                    onPressed: _deleteCurrent,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: CyberNekoColors.danger,
                      side: const BorderSide(color: CyberNekoColors.danger),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 14,
                      ),
                    ),
                    child: const Icon(Icons.delete_outline_rounded, size: 18),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.bolt_rounded, size: 18),
                    label: Text(_isEditing ? 'Simpan' : 'Simpan Transaksi'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeToggleTab extends StatelessWidget {
  const _TypeToggleTab({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? activeColor : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: selected
                  ? CyberNekoColors.background
                  : CyberNekoColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
