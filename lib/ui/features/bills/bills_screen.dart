import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../domain/models/category_model.dart';
import '../../../domain/models/recurring_bill_model.dart';
import '../../core/theme/cyber_neko_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/icon_registry.dart';
import '../../core/widgets/cyber_card.dart';
import '../../state/nekozeni_controller.dart';
import '../categories/categories_screen.dart';

class BillsAndMenuScreen extends StatelessWidget {
  const BillsAndMenuScreen({super.key, required this.controller});

  final NekoZeniController controller;

  @override
  Widget build(BuildContext context) {
    final bills = controller.bills;
    final activeMonthlyTotal = bills.where((b) => b.isActive).fold<double>(
      0,
      (sum, b) {
        switch (b.frequency) {
          case BillFrequency.weekly:
            return sum + (b.amount * 4);
          case BillFrequency.monthly:
            return sum + b.amount;
          case BillFrequency.yearly:
            return sum + (b.amount / 12);
        }
      },
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tagihan Rutin & Menu'),
        actions: [
          IconButton(
            tooltip: 'Kelola Kategori & Pengaturan',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      CategoriesAndSettingsScreen(controller: controller),
                ),
              );
            },
            icon: const Icon(
              Icons.tune_rounded,
              color: CyberNekoColors.orange,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          // Quick Access Cards (Kategori Kustom & Export Excel)
          Row(
            children: [
              Expanded(
                child: CyberCard(
                  padding: const EdgeInsets.all(14),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            CategoriesAndSettingsScreen(controller: controller),
                      ),
                    );
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.category_rounded,
                        color: CyberNekoColors.orange,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Kategori & Budget',
                        style: TextStyle(
                          color: CyberNekoColors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        '${controller.categories.length} kategori (+ML)',
                        style: const TextStyle(
                          color: CyberNekoColors.textSecondary,
                          fontSize: 11,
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
                  onTap: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      final msg = await controller.exportExcelReport();
                      messenger.showSnackBar(
                        SnackBar(content: Text('Excel Semua Data siap! ($msg)')),
                      );
                    } catch (e) {
                      messenger.showSnackBar(
                        SnackBar(content: Text('Gagal export Excel: $e')),
                      );
                    }
                  },
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.table_chart_rounded,
                        color: CyberNekoColors.orangeLight,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Export Excel',
                        style: TextStyle(
                          color: CyberNekoColors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        'Multi-sheet .xlsx',
                        style: TextStyle(
                          color: CyberNekoColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Recurring Bills Header & Summary
          CyberCard(
            glowOrange: true,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ESTIMASI TAGIHAN RUTIN / BULAN',
                        style: TextStyle(
                          color: CyberNekoColors.textSecondary,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        NekoFormatters.rupiah(activeMonthlyTotal),
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Notifikasi Cyber-Neko aktif otomatis sebelum jatuh tempo',
                        style: TextStyle(
                          color: CyberNekoColors.textSecondary,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () =>
                      _BillEditorDialog.show(context, controller: controller),
                  icon: const Icon(Icons.add_alarm_rounded, size: 18),
                  label: const Text('Tambah'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          if (bills.isEmpty)
            const CyberCard(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'Belum ada tagihan rutin. Tambahkan Netflix, Spotify, Wi-Fi, atau Kos!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: CyberNekoColors.textSecondary),
                  ),
                ),
              ),
            )
          else
            ...bills.map((bill) {
              final cat = controller.categoryById(bill.categoryId);
              final days = bill.daysUntilDue();
              final urgency = bill.urgency();
              final accent = _urgencyColor(urgency);

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: CyberCard(
                  padding: const EdgeInsets.all(14),
                  borderColor: accent.withValues(alpha: 0.55),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              NekoIconRegistry.iconFor(cat?.iconKey ?? 'bill'),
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
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14.5,
                                  ),
                                ),
                                Text(
                                  '${bill.frequency.label} • Jatuh tempo ${NekoFormatters.shortDate(bill.nextDueDate)}',
                                  style: const TextStyle(
                                    color: CyberNekoColors.textSecondary,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                NekoFormatters.rupiah(bill.amount),
                                style: const TextStyle(
                                  color: CyberNekoColors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              const SizedBox(height: 3),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  bill.isActive
                                      ? NekoFormatters.dueCountdown(days)
                                      : 'Dijeda',
                                  style: TextStyle(
                                    color: accent,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(
                            Icons.notifications_active_outlined,
                            size: 14,
                            color: CyberNekoColors.textSecondary,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              'Pengingat: ${bill.remindOffsets.map((o) => o == 0 ? 'Hari-H' : 'H-$o').join(', ')} pukul ${bill.remindTime}',
                              style: const TextStyle(
                                color: CyberNekoColors.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: () =>
                                controller.previewBillNotification(bill),
                            icon: const Icon(
                              Icons.campaign_rounded,
                              size: 15,
                              color: CyberNekoColors.orange,
                            ),
                            label: const Text(
                              'Tes Notif',
                              style: TextStyle(fontSize: 12),
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                final messenger = ScaffoldMessenger.of(context);
                                await controller.markBillAsPaid(bill.id);
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '${bill.title} ditandai lunas & dicatat ke pengeluaran!',
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(
                                Icons.check_circle_rounded,
                                size: 16,
                              ),
                              label: const Text(
                                'Tandai Lunas',
                                style: TextStyle(fontSize: 12),
                              ),
                              style: ElevatedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          PopupMenuButton<String>(
                            color: CyberNekoColors.surfaceElevated,
                            onSelected: (action) {
                              if (action == 'edit') {
                                _BillEditorDialog.show(
                                  context,
                                  controller: controller,
                                  existing: bill,
                                );
                              } else if (action == 'toggle') {
                                controller.updateRecurringBill(
                                  bill.copyWith(isActive: !bill.isActive),
                                );
                              } else if (action == 'delete') {
                                controller.deleteRecurringBill(bill.id);
                              }
                            },
                            itemBuilder: (_) => [
                              const PopupMenuItem(
                                value: 'edit',
                                child: Text('Edit Tagihan'),
                              ),
                              PopupMenuItem(
                                value: 'toggle',
                                child: Text(
                                  bill.isActive ? 'Jeda Pengingat' : 'Aktifkan',
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Text(
                                  'Hapus',
                                  style:
                                      TextStyle(color: CyberNekoColors.danger),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Color _urgencyColor(BillUrgency urgency) {
    switch (urgency) {
      case BillUrgency.overdue:
        return CyberNekoColors.danger;
      case BillUrgency.dueToday:
        return CyberNekoColors.orange;
      case BillUrgency.dueSoon:
        return CyberNekoColors.orangeLight;
      case BillUrgency.upcoming:
        return CyberNekoColors.textSecondary;
      case BillUrgency.paused:
        return CyberNekoColors.textMuted;
    }
  }
}

class _BillEditorDialog extends StatefulWidget {
  const _BillEditorDialog({required this.controller, this.existing});

  final NekoZeniController controller;
  final RecurringBill? existing;

  static Future<void> show(
    BuildContext context, {
    required NekoZeniController controller,
    RecurringBill? existing,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: CyberNekoColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _BillEditorDialog(
        controller: controller,
        existing: existing,
      ),
    );
  }

  @override
  State<_BillEditorDialog> createState() => _BillEditorDialogState();
}

class _BillEditorDialogState extends State<_BillEditorDialog> {
  late TextEditingController _titleCtrl;
  late TextEditingController _amountCtrl;
  late TextEditingController _noteCtrl;
  late BillFrequency _frequency;
  late DateTime _dueDate;
  late TimeOfDay _remindTime;
  late Set<int> _offsets;
  late int _categoryId;

  @override
  void initState() {
    super.initState();
    final b = widget.existing;
    _titleCtrl = TextEditingController(text: b?.title ?? '');
    _amountCtrl = TextEditingController(
      text: b != null ? b.amount.round().toString() : '',
    );
    _noteCtrl = TextEditingController(text: b?.note ?? '');
    _frequency = b?.frequency ?? BillFrequency.monthly;
    _dueDate = b?.nextDueDate ?? DateTime.now().add(const Duration(days: 3));
    _offsets = {...(b?.remindOffsets ?? [3, 1, 0])};

    final parts = (b?.remindTime ?? '09:00').split(':');
    _remindTime = TimeOfDay(
      hour: int.tryParse(parts.first) ?? 9,
      minute: parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0,
    );

    final expenseCats =
        widget.controller.categoriesByType(TransactionType.expense);
    _categoryId = b?.categoryId ??
        (expenseCats.isNotEmpty ? expenseCats.first.id : 1);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    final amount =
        double.tryParse(_amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    if (title.isEmpty || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Isi nama tagihan dan nominal yang valid')),
      );
      return;
    }

    final timeStr =
        '${_remindTime.hour.toString().padLeft(2, '0')}:${_remindTime.minute.toString().padLeft(2, '0')}';
    final offsets = _offsets.isEmpty ? [1, 0] : (_offsets.toList()..sort((a, b) => b.compareTo(a)));

    if (widget.existing != null) {
      await widget.controller.updateRecurringBill(
        widget.existing!.copyWith(
          title: title,
          amount: amount,
          categoryId: _categoryId,
          frequency: _frequency,
          dueDay: _dueDate.day,
          nextDueDate: _dueDate,
          remindOffsets: offsets,
          remindTime: timeStr,
          note: _noteCtrl.text.trim(),
        ),
      );
    } else {
      await widget.controller.addRecurringBill(
        title: title,
        amount: amount,
        categoryId: _categoryId,
        frequency: _frequency,
        nextDueDate: _dueDate,
        remindOffsets: offsets,
        remindTime: timeStr,
        note: _noteCtrl.text.trim(),
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final expenseCats =
        widget.controller.categoriesByType(TransactionType.expense);

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: bottomInset + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.existing == null
                  ? 'Tambah Tagihan Rutin'
                  : 'Edit Tagihan Rutin',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Tagihan / Langganan',
                hintText: 'cth: Netflix, Spotify, Wi-Fi, Kos',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Nominal (Rp)',
                prefixText: 'Rp ',
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              initialValue: _categoryId,
              dropdownColor: CyberNekoColors.surfaceElevated,
              decoration: const InputDecoration(labelText: 'Kategori'),
              items: expenseCats
                  .map(
                    (c) => DropdownMenuItem(value: c.id, child: Text(c.name)),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _categoryId = v);
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<BillFrequency>(
                    initialValue: _frequency,
                    dropdownColor: CyberNekoColors.surfaceElevated,
                    decoration: const InputDecoration(labelText: 'Siklus'),
                    items: BillFrequency.values
                        .map(
                          (f) => DropdownMenuItem(
                            value: f,
                            child: Text(f.label),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _frequency = v);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _dueDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (picked != null) setState(() => _dueDate = picked);
                    },
                    icon: const Icon(Icons.event_rounded, size: 16),
                    label: Text(
                      NekoFormatters.shortDate(_dueDate),
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Jadwal Notifikasi Cyber-Neko',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final offset in const [7, 3, 1, 0])
                  FilterChip(
                    label: Text(offset == 0 ? 'Hari-H' : 'H-$offset'),
                    selected: _offsets.contains(offset),
                    onSelected: (sel) => setState(() {
                      if (sel) {
                        _offsets.add(offset);
                      } else {
                        _offsets.remove(offset);
                      }
                    }),
                  ),
                ActionChip(
                  avatar: const Icon(
                    Icons.access_time_rounded,
                    size: 16,
                    color: CyberNekoColors.orange,
                  ),
                  label: Text(
                    'Jam ${_remindTime.hour.toString().padLeft(2, '0')}:${_remindTime.minute.toString().padLeft(2, '0')}',
                  ),
                  onPressed: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: _remindTime,
                    );
                    if (picked != null) setState(() => _remindTime = picked);
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.notifications_active_rounded, size: 18),
                label: const Text('Simpan & Jadwalkan Notifikasi'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
