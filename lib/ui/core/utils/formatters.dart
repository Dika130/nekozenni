import 'package:intl/intl.dart';

class NekoFormatters {
  NekoFormatters._();

  static final NumberFormat _rupiahFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static final NumberFormat _plainNumber = NumberFormat.decimalPattern('id_ID');

  static const List<String> _monthsShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const List<String> _monthsFull = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static String rupiah(double amount) {
    return _rupiahFormat.format(amount.round());
  }

  static String plainAmount(double amount) {
    return _plainNumber.format(amount.round());
  }

  static String compactRupiah(double amount) {
    final abs = amount.abs();
    final sign = amount < 0 ? '-' : '';
    if (abs >= 1000000000) {
      return '${sign}Rp ${(abs / 1000000000).toStringAsFixed(1)} M';
    }
    if (abs >= 1000000) {
      return '${sign}Rp ${(abs / 1000000).toStringAsFixed(1)} jt';
    }
    if (abs >= 1000) {
      return '${sign}Rp ${(abs / 1000).toStringAsFixed(0)} rb';
    }
    return '${sign}Rp ${abs.round()}';
  }

  static String monthYear(DateTime date) {
    return '${_monthsFull[date.month - 1]} ${date.year}';
  }

  static String shortDate(DateTime date) {
    return '${date.day} ${_monthsShort[date.month - 1]} ${date.year}';
  }

  static String timeHm(DateTime date) {
    final hh = date.hour.toString().padLeft(2, '0');
    final mm = date.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  static String relativeDayHeader(DateTime date, [DateTime? nowOverride]) {
    final now = nowOverride ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'Hari Ini';
    if (diff == 1) return 'Kemarin';
    return shortDate(date);
  }

  static String dueCountdown(int daysUntilDue) {
    if (daysUntilDue < 0) return 'Terlambat ${daysUntilDue.abs()} hari';
    if (daysUntilDue == 0) return 'Jatuh Tempo Hari Ini';
    if (daysUntilDue == 1) return 'Besok (H-1)';
    return 'H-$daysUntilDue';
  }
}
