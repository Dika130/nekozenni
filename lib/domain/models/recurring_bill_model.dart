enum BillFrequency {
  weekly,
  monthly,
  yearly;

  String get label {
    switch (this) {
      case BillFrequency.weekly:
        return 'Mingguan';
      case BillFrequency.monthly:
        return 'Bulanan';
      case BillFrequency.yearly:
        return 'Tahunan';
    }
  }

  static BillFrequency fromString(String value) {
    switch (value) {
      case 'weekly':
        return BillFrequency.weekly;
      case 'yearly':
        return BillFrequency.yearly;
      default:
        return BillFrequency.monthly;
    }
  }
}

enum BillUrgency {
  overdue,
  dueToday,
  dueSoon,
  upcoming,
  paused,
}

class RecurringBill {
  const RecurringBill({
    required this.id,
    required this.title,
    required this.amount,
    required this.categoryId,
    required this.frequency,
    required this.dueDay,
    required this.nextDueDate,
    this.remindOffsets = const [3, 1, 0],
    this.remindTime = '09:00',
    this.note = '',
    this.isActive = true,
    this.lastPaidAt,
  });

  final int id;
  final String title;
  final double amount;
  final int categoryId;
  final BillFrequency frequency;
  final int dueDay;
  final DateTime nextDueDate;
  final List<int> remindOffsets;
  final String remindTime;
  final String note;
  final bool isActive;
  final DateTime? lastPaidAt;

  int daysUntilDue([DateTime? now]) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final due = DateTime(nextDueDate.year, nextDueDate.month, nextDueDate.day);
    return due.difference(today).inDays;
  }

  BillUrgency urgency([DateTime? now]) {
    if (!isActive) return BillUrgency.paused;
    final days = daysUntilDue(now);
    if (days < 0) return BillUrgency.overdue;
    if (days == 0) return BillUrgency.dueToday;
    if (days <= 3) return BillUrgency.dueSoon;
    return BillUrgency.upcoming;
  }

  DateTime computeNextCycleDate() {
    switch (frequency) {
      case BillFrequency.weekly:
        return nextDueDate.add(const Duration(days: 7));
      case BillFrequency.monthly:
        final nextMonth = nextDueDate.month == 12 ? 1 : nextDueDate.month + 1;
        final nextYear = nextDueDate.month == 12 ? nextDueDate.year + 1 : nextDueDate.year;
        final daysInNextMonth = DateTime(nextYear, nextMonth + 1, 0).day;
        final clampedDay = dueDay.clamp(1, daysInNextMonth);
        return DateTime(nextYear, nextMonth, clampedDay);
      case BillFrequency.yearly:
        final nextYear = nextDueDate.year + 1;
        final daysInMonth = DateTime(nextYear, nextDueDate.month + 1, 0).day;
        final clampedDay = dueDay.clamp(1, daysInMonth);
        return DateTime(nextYear, nextDueDate.month, clampedDay);
    }
  }

  RecurringBill copyWith({
    int? id,
    String? title,
    double? amount,
    int? categoryId,
    BillFrequency? frequency,
    int? dueDay,
    DateTime? nextDueDate,
    List<int>? remindOffsets,
    String? remindTime,
    String? note,
    bool? isActive,
    DateTime? lastPaidAt,
  }) {
    return RecurringBill(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      frequency: frequency ?? this.frequency,
      dueDay: dueDay ?? this.dueDay,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      remindOffsets: remindOffsets ?? this.remindOffsets,
      remindTime: remindTime ?? this.remindTime,
      note: note ?? this.note,
      isActive: isActive ?? this.isActive,
      lastPaidAt: lastPaidAt ?? this.lastPaidAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'category_id': categoryId,
      'frequency': frequency.name,
      'due_day': dueDay,
      'next_due_date': nextDueDate.toIso8601String(),
      'remind_offsets': remindOffsets.join(','),
      'remind_time': remindTime,
      'note': note,
      'is_active': isActive ? 1 : 0,
      'last_paid_at': lastPaidAt?.toIso8601String(),
    };
  }

  factory RecurringBill.fromMap(Map<String, dynamic> map) {
    final rawOffsets = (map['remind_offsets'] as String?) ?? '3,1,0';
    final offsets = rawOffsets
        .split(',')
        .map((e) => int.tryParse(e.trim()))
        .whereType<int>()
        .toList();
    return RecurringBill(
      id: map['id'] as int,
      title: map['title'] as String,
      amount: (map['amount'] as num).toDouble(),
      categoryId: map['category_id'] as int,
      frequency: BillFrequency.fromString((map['frequency'] as String?) ?? 'monthly'),
      dueDay: (map['due_day'] as int?) ?? 1,
      nextDueDate: DateTime.tryParse((map['next_due_date'] as String?) ?? '') ??
          DateTime.now().add(const Duration(days: 3)),
      remindOffsets: offsets.isEmpty ? const [3, 1, 0] : offsets,
      remindTime: (map['remind_time'] as String?) ?? '09:00',
      note: (map['note'] as String?) ?? '',
      isActive: (map['is_active'] == 1 || map['is_active'] == true),
      lastPaidAt: map['last_paid_at'] != null
          ? DateTime.tryParse(map['last_paid_at'] as String)
          : null,
    );
  }
}
