import 'category_model.dart';

class TransactionItem {
  const TransactionItem({
    required this.id,
    required this.type,
    required this.amount,
    required this.categoryId,
    this.recurringBillId,
    required this.note,
    this.mlPredicted = false,
    required this.transactionDate,
    required this.createdAt,
  });

  final int id;
  final TransactionType type;
  final double amount;
  final int categoryId;
  final int? recurringBillId;
  final String note;
  final bool mlPredicted;
  final DateTime transactionDate;
  final DateTime createdAt;

  TransactionItem copyWith({
    int? id,
    TransactionType? type,
    double? amount,
    int? categoryId,
    int? recurringBillId,
    String? note,
    bool? mlPredicted,
    DateTime? transactionDate,
    DateTime? createdAt,
  }) {
    return TransactionItem(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      recurringBillId: recurringBillId ?? this.recurringBillId,
      note: note ?? this.note,
      mlPredicted: mlPredicted ?? this.mlPredicted,
      transactionDate: transactionDate ?? this.transactionDate,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.dbValue,
      'amount': amount,
      'category_id': categoryId,
      'recurring_bill_id': recurringBillId,
      'note': note,
      'ml_predicted': mlPredicted ? 1 : 0,
      'transaction_date': transactionDate.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory TransactionItem.fromMap(Map<String, dynamic> map) {
    return TransactionItem(
      id: map['id'] as int,
      type: TransactionType.fromString(map['type'] as String),
      amount: (map['amount'] as num).toDouble(),
      categoryId: map['category_id'] as int,
      recurringBillId: map['recurring_bill_id'] as int?,
      note: (map['note'] as String?) ?? '',
      mlPredicted: (map['ml_predicted'] == 1 || map['ml_predicted'] == true),
      transactionDate:
          DateTime.tryParse((map['transaction_date'] as String?) ?? '') ?? DateTime.now(),
      createdAt:
          DateTime.tryParse((map['created_at'] as String?) ?? '') ?? DateTime.now(),
    );
  }
}
