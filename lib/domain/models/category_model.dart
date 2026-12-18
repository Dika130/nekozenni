enum TransactionType {
  expense,
  income;

  String get label => this == TransactionType.expense ? 'Pengeluaran' : 'Pemasukan';
  String get dbValue => name;

  static TransactionType fromString(String value) {
    return value == 'income' ? TransactionType.income : TransactionType.expense;
  }
}

class ExpenseCategory {
  const ExpenseCategory({
    required this.id,
    required this.name,
    required this.type,
    required this.iconKey,
    required this.colorHex,
    this.monthlyBudget,
    this.isDefault = false,
    this.mlKeywords = const [],
    required this.createdAt,
  });

  final int id;
  final String name;
  final TransactionType type;
  final String iconKey;
  final String colorHex;
  final double? monthlyBudget;
  final bool isDefault;
  final List<String> mlKeywords;
  final DateTime createdAt;

  ExpenseCategory copyWith({
    int? id,
    String? name,
    TransactionType? type,
    String? iconKey,
    String? colorHex,
    double? monthlyBudget,
    bool clearMonthlyBudget = false,
    bool? isDefault,
    List<String>? mlKeywords,
    DateTime? createdAt,
  }) {
    return ExpenseCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      iconKey: iconKey ?? this.iconKey,
      colorHex: colorHex ?? this.colorHex,
      monthlyBudget: clearMonthlyBudget ? null : (monthlyBudget ?? this.monthlyBudget),
      isDefault: isDefault ?? this.isDefault,
      mlKeywords: mlKeywords ?? this.mlKeywords,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type.dbValue,
      'icon_key': iconKey,
      'color_hex': colorHex,
      'monthly_budget': monthlyBudget,
      'is_default': isDefault ? 1 : 0,
      'ml_keywords': mlKeywords.join(','),
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory ExpenseCategory.fromMap(Map<String, dynamic> map) {
    final rawKeywords = (map['ml_keywords'] as String?) ?? '';
    return ExpenseCategory(
      id: map['id'] as int,
      name: map['name'] as String,
      type: TransactionType.fromString(map['type'] as String),
      iconKey: map['icon_key'] as String,
      colorHex: map['color_hex'] as String,
      monthlyBudget: (map['monthly_budget'] as num?)?.toDouble(),
      isDefault: (map['is_default'] == 1 || map['is_default'] == true),
      mlKeywords: rawKeywords
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList(),
      createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ?? DateTime.now(),
    );
  }
}
