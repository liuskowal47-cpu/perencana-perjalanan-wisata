import '../models/activity.dart';
import '../models/checklist_item.dart';
import '../models/expense.dart';

class BudgetSummary {
  final int totalBudget;
  final int totalExpense;
  final int remainingBudget;
  final double usagePercentage;
  final int costPerParticipant;
  final bool isWarning;
  final bool isOverBudget;
  final int participantCount;

  const BudgetSummary({
    required this.totalBudget,
    required this.totalExpense,
    required this.remainingBudget,
    required this.usagePercentage,
    required this.costPerParticipant,
    required this.isWarning,
    required this.isOverBudget,
    required this.participantCount,
  });
}

class TripCalculator {
  // Konstanta aturan bisnis dipusatkan di sini agar mudah disesuaikan saat sesi demo.
  static const double budgetWarningThreshold = 0.90;
  static const int costPerParticipantRoundingUnit = 100;
  static const int minimumParticipants = 1;

  // Normalisasi ke UTC tengah malam agar selisih hari tidak terpengaruh DST.
  static DateTime normalizeDate(DateTime date) {
    return DateTime.utc(date.year, date.month, date.day);
  }

  static bool isSameDate(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  static String formatDateIso(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  static DateTime parseDateIso(String isoDate) {
    final parts = isoDate.split('-');
    if (parts.length != 3) {
      throw FormatException('Format tanggal tidak valid: $isoDate');
    }
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  static int parseTimeToMinutes(String hhmm) {
    final normalized = hhmm.trim().replaceAll('.', ':');
    final parts = normalized.split(':');
    if (parts.length != 2) {
      throw FormatException('Format waktu harus HH:mm: $hhmm');
    }
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null ||
        minute == null ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59) {
      throw FormatException('Jam atau menit tidak valid: $hhmm');
    }
    return hour * 60 + minute;
  }

  static String formatMinutesToTime(int totalMinutes) {
    if (totalMinutes < 0 || totalMinutes >= 24 * 60) {
      throw RangeError.range(totalMinutes, 0, 24 * 60 - 1, 'totalMinutes');
    }
    final hour = (totalMinutes ~/ 60).toString().padLeft(2, '0');
    final minute = (totalMinutes % 60).toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  static bool isValidTripDateRange(DateTime startDate, DateTime endDate) {
    return !normalizeDate(endDate).isBefore(normalizeDate(startDate));
  }

  static int calculateTripDays(DateTime startDate, DateTime endDate) {
    if (!isValidTripDateRange(startDate, endDate)) {
      throw ArgumentError(
        'Tanggal selesai tidak boleh lebih awal daripada tanggal mulai.',
      );
    }
    return normalizeDate(endDate).difference(normalizeDate(startDate)).inDays +
        1;
  }

  static bool isDateWithinTripRange(
    DateTime activityDate,
    DateTime tripStartDate,
    DateTime tripEndDate,
  ) {
    final target = normalizeDate(activityDate);
    final start = normalizeDate(tripStartDate);
    final end = normalizeDate(tripEndDate);
    return !target.isBefore(start) && !target.isAfter(end);
  }

  static bool isValidActivityTimeRange(String startTime, String endTime) {
    try {
      return parseTimeToMinutes(endTime) > parseTimeToMinutes(startTime);
    } on FormatException {
      return false;
    }
  }

  // Kegiatan yang bersambung tepat pada jam yang sama (misal 09:00-11:00 dan 11:00-12:00) diperbolehkan.
  static bool isTimeRangeOverlapping(
    String startA,
    String endA,
    String startB,
    String endB,
  ) {
    final aStart = parseTimeToMinutes(startA);
    final aEnd = parseTimeToMinutes(endA);
    final bStart = parseTimeToMinutes(startB);
    final bEnd = parseTimeToMinutes(endB);
    return aStart < bEnd && bStart < aEnd;
  }

  static Activity? findConflictingActivity({
    required DateTime date,
    required String startTime,
    required String endTime,
    required List<Activity> existingActivities,
    int? ignoreActivityId,
  }) {
    for (final activity in existingActivities) {
      if (ignoreActivityId != null && activity.id == ignoreActivityId) {
        continue;
      }
      if (!isSameDate(activity.date, date)) {
        continue;
      }
      if (isTimeRangeOverlapping(
        startTime,
        endTime,
        activity.startTime,
        activity.endTime,
      )) {
        return activity;
      }
    }
    return null;
  }

  static bool hasActivityConflict({
    required DateTime date,
    required String startTime,
    required String endTime,
    required List<Activity> existingActivities,
    int? ignoreActivityId,
  }) {
    return findConflictingActivity(
          date: date,
          startTime: startTime,
          endTime: endTime,
          existingActivities: existingActivities,
          ignoreActivityId: ignoreActivityId,
        ) !=
        null;
  }

  static Activity? findOutOfRangeActivity({
    required DateTime newStartDate,
    required DateTime newEndDate,
    required List<Activity> existingActivities,
  }) {
    for (final activity in existingActivities) {
      if (!isDateWithinTripRange(activity.date, newStartDate, newEndDate)) {
        return activity;
      }
    }
    return null;
  }

  static Map<DateTime, List<Activity>> groupActivitiesByDate(
    List<Activity> activities,
  ) {
    final grouped = <DateTime, List<Activity>>{};
    for (final activity in activities) {
      final dateKey = DateTime(
        activity.date.year,
        activity.date.month,
        activity.date.day,
      );
      grouped.putIfAbsent(dateKey, () => <Activity>[]).add(activity);
    }

    final sortedKeys = grouped.keys.toList()..sort();
    final result = <DateTime, List<Activity>>{};
    for (final key in sortedKeys) {
      final dayItems = List<Activity>.from(grouped[key]!)
        ..sort((a, b) {
          final cmp = parseTimeToMinutes(
            a.startTime,
          ).compareTo(parseTimeToMinutes(b.startTime));
          if (cmp != 0) return cmp;
          return parseTimeToMinutes(
            a.endTime,
          ).compareTo(parseTimeToMinutes(b.endTime));
        });
      result[key] = dayItems;
    }
    return result;
  }

  static int calculateTotalExpense(List<Expense> expenses) {
    var total = 0;
    for (final expense in expenses) {
      total += expense.amount;
    }
    return total;
  }

  static Map<String, int> calculateCategorySubtotals(List<Expense> expenses) {
    final subtotals = <String, int>{};
    for (final category in ExpenseCategories.all) {
      subtotals[category] = 0;
    }
    for (final expense in expenses) {
      subtotals[expense.category] =
          (subtotals[expense.category] ?? 0) + expense.amount;
    }
    subtotals.removeWhere((_, total) => total == 0);
    return subtotals;
  }

  static int calculateRemainingBudget(int budget, int totalExpense) {
    return budget - totalExpense;
  }

  static double calculateBudgetUsagePercentage(int totalExpense, int budget) {
    if (budget <= 0) return 0;
    return (totalExpense / budget) * 100.0;
  }

  // Gunakan skala basis poin agar perbandingan batas 90% bebas galat floating-point.
  static bool isBudgetWarningExceeded(
    int totalExpense,
    int budget, {
    double threshold = budgetWarningThreshold,
  }) {
    if (budget <= 0) return false;
    final thresholdBasisPoints = (threshold * 10000).round();
    return totalExpense * 10000 > budget * thresholdBasisPoints;
  }

  // Pembulatan ke atas menggunakan aritmetika integer agar hasil tepat pada kelipatan Rp100.
  static int calculateCostPerParticipant(
    int totalExpense,
    int participantCount, {
    int roundingUnit = costPerParticipantRoundingUnit,
  }) {
    if (participantCount < minimumParticipants) {
      throw ArgumentError(
        'Jumlah peserta minimal $minimumParticipants orang.',
      );
    }
    if (roundingUnit <= 0) {
      throw ArgumentError('Kelipatan pembulatan harus lebih besar dari 0.');
    }
    if (totalExpense <= 0) {
      return 0;
    }
    final denominator = participantCount * roundingUnit;
    final roundedUnits = (totalExpense + denominator - 1) ~/ denominator;
    return roundedUnits * roundingUnit;
  }

  static BudgetSummary calculateBudgetSummary({
    required int budget,
    required List<Expense> expenses,
    required int participantCount,
  }) {
    final totalExpense = calculateTotalExpense(expenses);
    final remaining = calculateRemainingBudget(budget, totalExpense);
    final usagePercentage = calculateBudgetUsagePercentage(
      totalExpense,
      budget,
    );
    final safeParticipants =
        participantCount >= minimumParticipants ? participantCount : 1;
    final costPerPerson = calculateCostPerParticipant(
      totalExpense,
      safeParticipants,
    );
    final warning = isBudgetWarningExceeded(totalExpense, budget);

    return BudgetSummary(
      totalBudget: budget,
      totalExpense: totalExpense,
      remainingBudget: remaining,
      usagePercentage: usagePercentage,
      costPerParticipant: costPerPerson,
      isWarning: warning,
      isOverBudget: remaining < 0,
      participantCount: safeParticipants,
    );
  }

  static double calculateChecklistProgress(List<ChecklistItem> items) {
    if (items.isEmpty) return 0;
    final doneCount = items.where((item) => item.isChecked).length;
    return doneCount / items.length;
  }

  static int? parsePositiveRupiah(String rawInput) {
    final cleaned = rawInput.replaceAll('.', '').replaceAll(',', '').trim();
    if (cleaned.isEmpty) return null;
    final value = int.tryParse(cleaned);
    if (value == null || value <= 0) return null;
    return value;
  }
}
