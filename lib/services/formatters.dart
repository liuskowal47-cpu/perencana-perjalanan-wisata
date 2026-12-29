import 'trip_calculator.dart';

class AppFormatters {
  static const List<String> _monthShort = [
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

  static const List<String> _monthFull = [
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

  static const List<String> _dayNames = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static String formatRupiah(int amount) {
    final isNegative = amount < 0;
    final digits = amount.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final fromRight = digits.length - i;
      buffer.write(digits[i]);
      if (fromRight > 1 && fromRight % 3 == 1) {
        buffer.write('.');
      }
    }
    return isNegative ? '-Rp${buffer.toString()}' : 'Rp${buffer.toString()}';
  }

  static String formatDateShort(DateTime date) {
    return '${date.day} ${_monthShort[date.month - 1]} ${date.year}';
  }

  static String formatDateFull(DateTime date) {
    final dayName = _dayNames[date.weekday - 1];
    return '$dayName, ${date.day} ${_monthFull[date.month - 1]} ${date.year}';
  }

  static String formatDateRange(DateTime start, DateTime end) {
    if (TripCalculator.isSameDate(start, end)) {
      return formatDateShort(start);
    }
    if (start.year == end.year && start.month == end.month) {
      return '${start.day} - ${end.day} ${_monthShort[end.month - 1]} ${end.year}';
    }
    if (start.year == end.year) {
      return '${start.day} ${_monthShort[start.month - 1]} - ${end.day} ${_monthShort[end.month - 1]} ${end.year}';
    }
    return '${formatDateShort(start)} - ${formatDateShort(end)}';
  }

  static String formatTimeDot(String hhmm) {
    return hhmm.replaceAll(':', '.');
  }

  static String formatPercentage(double value) {
    if (value == value.roundToDouble()) {
      return '${value.round()}%';
    }
    return '${value.toStringAsFixed(1)}%';
  }
}
