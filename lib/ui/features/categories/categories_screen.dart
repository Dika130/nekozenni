import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../domain/models/category_model.dart';
import '../../core/theme/cyber_neko_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/icon_registry.dart';
import '../../core/widgets/cyber_card.dart';
import '../../state/nekozeni_controller.dart';

class CategoriesAndSettingsScreen extends StatefulWidget {
  const CategoriesAndSettingsScreen({super.key, required this.controller});

  final NekoZeniController controller;

  @override
  State<CategoriesAndSettingsScreen> createState() =>
      _CategoriesAndSettingsScreenState();
}

class _CategoriesAndSettingsScreenState
    extends State<CategoriesAndSettingsScreen> {
  TransactionType _selectedTab = TransactionType.expense;

  Future<void> _editBudgetLimit() async {
    final ctrl = TextEditingController(
      text: widget.controller.settings.monthlyBudgetLimit.round().toString(),
    );
    final updated = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: CyberNekoColors.surface,
        title: const Text('Atur Budget Bulanan'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            prefixText: 'Rp ',
            labelText: 'Batas Pengeluaran Bulanan',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final val = double.tryParse(ctrl.text) ?? 0;
              Navigator.pop(ctx, val);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (updated != null && updated > 0) {
      await widget.controller.updateMonthlyBudgetLimit(updated);
    }
  }

  Future<void> _confirmDeleteCategory(ExpenseCategory cat) async {
    if (!widget.controller.canDeleteCategory(cat.id)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Minimal harus tersisa 1 kategori ${cat.type.label.toLowerCase()}.',
          ),
        ),
      );
      return;
    }

    final txCount = widget.controller.transactionCountForCategory(cat.id);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: CyberNekoColors.surface,
        title: Text('Hapus Kategori "${cat.name}"?'),
        content: Text(
          txCount > 0
              ? 'Ada $txCount transaksi di kategori ini. Transaksi tersebut akan otomatis dipindahkan ke kategori pengganti agar data tetap aman.'
              : 'Kategori "${cat.name}" akan dihapus permanen dari daftar.',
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

    if (confirmed == true) {
      final deleted = await widget.controller.deleteCategory(cat.id);
      if (deleted && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Kategori "${cat.name}" berhasil dihapus')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final cats = widget.controller.categoriesByType(_selectedTab);
        return Scaffold(
          appBar: AppBar(
            title: const Text('Kategori & Pengaturan'),
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: CyberNekoColors.orange,
            foregroundColor: CyberNekoColors.background,
            onPressed: () => CategoryEditorDialog.show(
              context,
              controller: widget.controller,
              initialType: _selectedTab,
            ),
            icon: const Icon(Icons.add_rounded),
            label: const Text(
              'Kategori Baru',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            children: [
              // Monthly Budget & ML Info Card
              CyberCard(
                glowOrange: true,
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.shield_rounded,
                          color: CyberNekoColors.orange,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Batas Budget Bulanan',
                                style: TextStyle(
                                  color: CyberNekoColors.textSecondary,
                                  fontSize: 11.5,
                                ),
                              ),
                              Text(
                                NekoFormatters.rupiah(
                                  widget.controller.settings.monthlyBudgetLimit,
                                ),
                                style: Theme.of(context).textTheme.headlineSmall,
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton(
                          onPressed: _editBudgetLimit,
                          child: const Text('Ubah'),
                        ),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1),
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.psychology_rounded,
                          color: CyberNekoColors.orangeLight,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Engine ML On-Device: ${widget.controller.mlVocabularySize} kosakata aktif • ${widget.controller.mlTrainedSamples} pola terlatih',
                            style: const TextStyle(
                              color: CyberNekoColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Filter Expense / Income Categories
              SegmentedButton<TransactionType>(
                segments: const [
                  ButtonSegment(
                    value: TransactionType.expense,
                    label: Text('Pengeluaran'),
                    icon: Icon(Icons.north_east_rounded, size: 16),
                  ),
                  ButtonSegment(
                    value: TransactionType.income,
                    label: Text('Pemasukan'),
                    icon: Icon(Icons.south_west_rounded, size: 16),
                  ),
                ],
                selected: {_selectedTab},
                onSelectionChanged: (set) =>
                    setState(() => _selectedTab = set.first),
              ),
              const SizedBox(height: 12),

              ...cats.map((cat) {
                final color = NekoIconRegistry.colorFromHex(cat.colorHex);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: CyberCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            NekoIconRegistry.iconFor(cat.iconKey),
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
                                  Text(
                                    cat.name,
                                    style: const TextStyle(
                                      color: CyberNekoColors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                  if (!cat.isDefault) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: CyberNekoColors.orangeGlow,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        'Kustom',
                                        style: TextStyle(
                                          color: CyberNekoColors.orange,
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (cat.mlKeywords.isNotEmpty)
                                Text(
                                  'ML: ${cat.mlKeywords.take(5).join(', ')}',
                                  style: const TextStyle(
                                    color: CyberNekoColors.textMuted,
                                    fontSize: 11,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Edit Kategori',
                          onPressed: () => CategoryEditorDialog.show(
                            context,
                            controller: widget.controller,
                            initialType: cat.type,
                            existing: cat,
                          ),
                          icon: const Icon(
                            Icons.edit_outlined,
                            size: 19,
                            color: CyberNekoColors.textSecondary,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Hapus Kategori',
                          onPressed: () => _confirmDeleteCategory(cat),
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 19,
                            color: widget.controller.canDeleteCategory(cat.id)
                                ? CyberNekoColors.danger
                                : CyberNekoColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}

class CategoryEditorDialog extends StatefulWidget {
  const CategoryEditorDialog({
    super.key,
    required this.controller,
    required this.initialType,
    this.existing,
  });

  final NekoZeniController controller;
  final TransactionType initialType;
  final ExpenseCategory? existing;

  static Future<ExpenseCategory?> show(
    BuildContext context, {
    required NekoZeniController controller,
    required TransactionType initialType,
    ExpenseCategory? existing,
  }) {
    return showModalBottomSheet<ExpenseCategory>(
      context: context,
      isScrollControlled: true,
      backgroundColor: CyberNekoColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => CategoryEditorDialog(
        controller: controller,
        initialType: initialType,
        existing: existing,
      ),
    );
  }

  @override
  State<CategoryEditorDialog> createState() => _CategoryEditorDialogState();
}

class _CategoryEditorDialogState extends State<CategoryEditorDialog> {
  late TextEditingController _nameCtrl;
  late TextEditingController _keywordsCtrl;
  late TransactionType _type;
  late String _iconKey;
  late String _colorHex;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _keywordsCtrl = TextEditingController(text: e?.mlKeywords.join(', ') ?? '');
    _type = e?.type ?? widget.initialType;
    _iconKey = e?.iconKey ?? 'pet';
    _colorHex = e?.colorHex ?? '#FF7A00';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _keywordsCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama kategori tidak boleh kosong')),
      );
      return;
    }

    final keywords = _keywordsCtrl.text
        .split(',')
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toList();

    if (widget.existing != null) {
      final updated = widget.existing!.copyWith(
        name: name,
        type: _type,
        iconKey: _iconKey,
        colorHex: _colorHex,
        mlKeywords: keywords,
      );
      await widget.controller.updateCategory(updated);
      if (mounted) Navigator.of(context).pop(updated);
    } else {
      final created = await widget.controller.createCategory(
        name: name,
        type: _type,
        iconKey: _iconKey,
        colorHex: _colorHex,
        mlKeywords: keywords,
      );
      if (mounted) Navigator.of(context).pop(created);
    }
  }

  Future<void> _confirmDeleteCategory(ExpenseCategory cat) async {
    if (!widget.controller.canDeleteCategory(cat.id)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Minimal harus tersisa 1 kategori ${cat.type.label.toLowerCase()}.',
          ),
        ),
      );
      return;
    }

    final txCount = widget.controller.transactionCountForCategory(cat.id);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: CyberNekoColors.surface,
        title: Text('Hapus Kategori "${cat.name}"?'),
        content: Text(
          txCount > 0
              ? 'Ada $txCount transaksi di kategori ini. Transaksi tersebut akan otomatis dipindahkan ke kategori pengganti agar data tetap aman.'
              : 'Kategori "${cat.name}" akan dihapus permanen dari daftar.',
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

    if (confirmed == true) {
      final deleted = await widget.controller.deleteCategory(cat.id);
      if (deleted && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Kategori "${cat.name}" berhasil dihapus')),
        );
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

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
              widget.existing == null ? 'Buat Kategori Baru' : 'Edit Kategori',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Kategori',
                hintText: 'cth: Ngopi, Kucing Peliharaan, Top-up Game',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _keywordsCtrl,
              decoration: const InputDecoration(
                labelText: 'Kata Kunci ML (pisahkan koma, opsional)',
                hintText: 'cth: whiskas, pasir kucing, petshop',
                prefixIcon: Icon(
                  Icons.psychology_rounded,
                  color: CyberNekoColors.orange,
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Pilih Ikon',
              style: TextStyle(
                color: CyberNekoColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: NekoIconRegistry.options.map((opt) {
                final selected = _iconKey == opt.key;
                return InkWell(
                  onTap: () => setState(() => _iconKey = opt.key),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: selected
                          ? CyberNekoColors.orange
                          : CyberNekoColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected
                            ? CyberNekoColors.orange
                            : CyberNekoColors.border,
                      ),
                    ),
                    child: Icon(
                      opt.icon,
                      size: 20,
                      color: selected
                          ? CyberNekoColors.background
                          : CyberNekoColors.white,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            const Text(
              'Pilih Warna Aksen',
              style: TextStyle(
                color: CyberNekoColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: NekoIconRegistry.colorPaletteHex.map((hex) {
                final c = NekoIconRegistry.colorFromHex(hex);
                final selected = _colorHex == hex;
                return InkWell(
                  onTap: () => setState(() => _colorHex = hex),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? CyberNekoColors.white
                            : CyberNekoColors.border,
                        width: selected ? 3 : 1,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                if (widget.existing != null) ...[
                  OutlinedButton.icon(
                    onPressed: widget.controller
                            .canDeleteCategory(widget.existing!.id)
                        ? () => _confirmDeleteCategory(widget.existing!)
                        : null,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: CyberNekoColors.danger,
                    ),
                    label: const Text(
                      'Hapus',
                      style: TextStyle(color: CyberNekoColors.danger),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: CyberNekoColors.danger),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.check_rounded),
                    label: Text(
                      widget.existing == null
                          ? 'Simpan Kategori'
                          : 'Perbarui Kategori',
                    ),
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
