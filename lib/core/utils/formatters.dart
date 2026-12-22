import 'package:intl/intl.dart';

/// Indonesian currency & date formatting helpers with tabular figure alignment.
abstract final class ZetraxFormat {
  static final NumberFormat _idDecimal = NumberFormat('#,##0', 'id_ID');

  /// Formats integer Rupiah amount: e.g., `Rp 12.840.500`.
  static String rupiah(int amount, {String symbol = 'Rp'}) {
    final absFormatted = _idDecimal.format(amount.abs());
    final sign = amount < 0 ? '−' : '';
    return '$sign$symbol $absFormatted';
  }

  /// Formats signed Rupiah amount with explicit `+` or `−`: e.g., `+Rp 1.250.000`, `−Rp 28.000`.
  static String signedRupiah(int amount, {String symbol = 'Rp'}) {
    final absFormatted = _idDecimal.format(amount.abs());
    final sign = amount >= 0 ? '+' : '−';
    return '$sign$symbol $absFormatted';
  }

  /// Formats compact Rupiah for chart axes: `20 jt`, `1,5 jt`, `750 rb`.
  static String compactRupiah(num amount) {
    final abs = amount.abs();
    if (abs >= 1000000) {
      final jt = abs / 1000000;
      final str = jt == jt.roundToDouble()
          ? jt.toInt().toString()
          : jt.toStringAsFixed(1).replaceAll('.', ',');
      return '$str jt';
    }
    if (abs >= 1000) {
      return '${(abs / 1000).round()} rb';
    }
    return abs.toInt().toString();
  }

  static const _monthsFull = [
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

  static const _monthsShort = [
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

  static const _daysFull = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static String fullDate(DateTime date) {
    return '${date.day} ${_monthsFull[date.month - 1]} ${date.year}';
  }

  static String shortDate(DateTime date) {
    return '${date.day} ${_monthsShort[date.month - 1]} ${date.year}';
  }

  static String dayMonth(DateTime date) {
    return '${date.day} ${_monthsShort[date.month - 1]}';
  }

  static String timeHm(DateTime date) {
    final hh = date.hour.toString().padLeft(2, '0');
    final mm = date.minute.toString().padLeft(2, '0');
    return '$hh.$mm';
  }

  static String dayGroupLabel(DateTime date, DateTime referenceNow) {
    final d = DateTime(date.year, date.month, date.day);
    final today = DateTime(referenceNow.year, referenceNow.month, referenceNow.day);
    final diff = today.difference(d).inDays;
    if (diff == 0) return 'Hari ini · ${dayMonth(date)}';
    if (diff == 1) return 'Kemarin · ${dayMonth(date)}';
    return '${_daysFull[date.weekday - 1]} · ${dayMonth(date)}';
  }
}
