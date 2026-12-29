import 'package:flutter/foundation.dart';

import '../models/activity.dart';
import '../models/checklist_item.dart';
import '../models/expense.dart';
import '../models/participant.dart';
import '../models/trip.dart';
import '../services/database_helper.dart';
import '../services/formatters.dart';
import '../services/trip_calculator.dart';

class TripProvider extends ChangeNotifier {
  final DatabaseHelper _db;

  TripProvider({DatabaseHelper? db}) : _db = db ?? DatabaseHelper.instance;

  List<TripOverview> _trips = [];
  bool _isLoadingTrips = false;
  String? _tripsError;

  Trip? _selectedTrip;
  List<Participant> _participants = [];
  List<Activity> _activities = [];
  List<Expense> _expenses = [];
  List<ChecklistItem> _checklistItems = [];
  bool _isLoadingDetail = false;
  String? _detailError;

  List<TripOverview> get trips => List.unmodifiable(_trips);
  bool get isLoadingTrips => _isLoadingTrips;
  String? get tripsError => _tripsError;

  Trip? get selectedTrip => _selectedTrip;
  List<Participant> get participants => List.unmodifiable(_participants);
  List<Activity> get activities => List.unmodifiable(_activities);
  List<Expense> get expenses => List.unmodifiable(_expenses);
  List<ChecklistItem> get checklistItems => List.unmodifiable(_checklistItems);
  bool get isLoadingDetail => _isLoadingDetail;
  String? get detailError => _detailError;

  BudgetSummary? get selectedBudgetSummary {
    final trip = _selectedTrip;
    if (trip == null) return null;
    return TripCalculator.calculateBudgetSummary(
      budget: trip.budget,
      expenses: _expenses,
      participantCount: _participants.length,
    );
  }

  Map<DateTime, List<Activity>> get groupedActivities =>
      TripCalculator.groupActivitiesByDate(_activities);

  Map<String, int> get categorySubtotals =>
      TripCalculator.calculateCategorySubtotals(_expenses);

  double get checklistProgress =>
      TripCalculator.calculateChecklistProgress(_checklistItems);

  int get checklistDoneCount =>
      _checklistItems.where((item) => item.isChecked).length;

  List<Activity> get mappedActivities =>
      _activities.where((item) => item.hasCoordinates).toList();

  Future<void> loadTrips() async {
    _isLoadingTrips = true;
    _tripsError = null;
    notifyListeners();
    try {
      _trips = await _db.getTripOverviews();
    } catch (error) {
      _tripsError = 'Gagal memuat daftar perjalanan dari penyimpanan lokal.';
    } finally {
      _isLoadingTrips = false;
      notifyListeners();
    }
  }

  Future<void> loadTripDetail(int tripId) async {
    _isLoadingDetail = true;
    _detailError = null;
    notifyListeners();
    try {
      final trip = await _db.getTripById(tripId);
      if (trip == null) {
        _selectedTrip = null;
        _detailError = 'Data perjalanan tidak ditemukan.';
      } else {
        final results = await Future.wait([
          _db.getParticipantsByTrip(tripId),
          _db.getActivitiesByTrip(tripId),
          _db.getExpensesByTrip(tripId),
          _db.getChecklistByTrip(tripId),
        ]);
        _selectedTrip = trip;
        _participants = results[0] as List<Participant>;
        _activities = results[1] as List<Activity>;
        _expenses = results[2] as List<Expense>;
        _checklistItems = results[3] as List<ChecklistItem>;
      }
    } catch (error) {
      _detailError = 'Gagal memuat detail perjalanan. Silakan coba lagi.';
    } finally {
      _isLoadingDetail = false;
      notifyListeners();
    }
  }

  Future<String?> createTrip({
    required String destination,
    required DateTime startDate,
    required DateTime endDate,
    required int budget,
    required List<String> participantNames,
  }) async {
    final cleanedDestination = destination.trim();
    final cleanedParticipants = participantNames
        .map((name) => name.trim())
        .where((name) => name.isNotEmpty)
        .toList();

    if (cleanedDestination.isEmpty) {
      return 'Tujuan perjalanan wajib diisi.';
    }
    if (!TripCalculator.isValidTripDateRange(startDate, endDate)) {
      return 'Tanggal selesai tidak boleh lebih awal daripada tanggal mulai.';
    }
    if (budget <= 0) {
      return 'Anggaran harus lebih besar dari Rp0.';
    }
    if (cleanedParticipants.length < TripCalculator.minimumParticipants) {
      return 'Minimal harus ada 1 peserta perjalanan.';
    }

    try {
      final trip = Trip(
        destination: cleanedDestination,
        startDate: DateTime(startDate.year, startDate.month, startDate.day),
        endDate: DateTime(endDate.year, endDate.month, endDate.day),
        budget: budget,
        createdAt: DateTime.now(),
      );
      await _db.insertTripWithParticipants(trip, cleanedParticipants);
      await loadTrips();
      return null;
    } catch (error) {
      return 'Gagal menyimpan perjalanan baru. Silakan coba lagi.';
    }
  }

  Future<String?> updateTrip({
    required Trip trip,
    required List<String> participantNames,
  }) async {
    final cleanedDestination = trip.destination.trim();
    final cleanedParticipants = participantNames
        .map((name) => name.trim())
        .where((name) => name.isNotEmpty)
        .toList();

    if (trip.id == null) {
      return 'ID perjalanan tidak ditemukan.';
    }
    if (cleanedDestination.isEmpty) {
      return 'Tujuan perjalanan wajib diisi.';
    }
    if (!TripCalculator.isValidTripDateRange(trip.startDate, trip.endDate)) {
      return 'Tanggal selesai tidak boleh lebih awal daripada tanggal mulai.';
    }
    if (trip.budget <= 0) {
      return 'Anggaran harus lebih besar dari Rp0.';
    }
    if (cleanedParticipants.length < TripCalculator.minimumParticipants) {
      return 'Minimal harus ada 1 peserta perjalanan.';
    }

    try {
      final existingActivities = await _db.getActivitiesByTrip(trip.id!);
      final conflictActivity = TripCalculator.findOutOfRangeActivity(
        newStartDate: trip.startDate,
        newEndDate: trip.endDate,
        existingActivities: existingActivities,
      );
      if (conflictActivity != null) {
        return 'Tanggal perjalanan tidak bisa diubah karena kegiatan '
            '"${conflictActivity.title}" pada '
            '${AppFormatters.formatDateShort(conflictActivity.date)} '
            'berada di luar rentang baru.';
      }

      final updated = trip.copyWith(
        destination: cleanedDestination,
        startDate: DateTime(
          trip.startDate.year,
          trip.startDate.month,
          trip.startDate.day,
        ),
        endDate: DateTime(
          trip.endDate.year,
          trip.endDate.month,
          trip.endDate.day,
        ),
      );
      await _db.updateTripWithParticipants(updated, cleanedParticipants);
      await loadTrips();
      if (_selectedTrip?.id == trip.id) {
        await loadTripDetail(trip.id!);
      }
      return null;
    } catch (error) {
      return 'Gagal memperbarui data perjalanan. Silakan coba lagi.';
    }
  }

  Future<String?> deleteTrip(int tripId) async {
    try {
      await _db.deleteTrip(tripId);
      if (_selectedTrip?.id == tripId) {
        _selectedTrip = null;
        _participants = [];
        _activities = [];
        _expenses = [];
        _checklistItems = [];
      }
      await loadTrips();
      return null;
    } catch (error) {
      return 'Gagal menghapus perjalanan. Silakan coba lagi.';
    }
  }

  Future<String?> saveActivity({
    int? id,
    required int tripId,
    required String title,
    required DateTime date,
    required String startTime,
    required String endTime,
    String? location,
    double? latitude,
    double? longitude,
  }) async {
    final cleanedTitle = title.trim();
    if (cleanedTitle.isEmpty) {
      return 'Nama kegiatan wajib diisi.';
    }

    try {
      final trip = (_selectedTrip?.id == tripId)
          ? _selectedTrip
          : await _db.getTripById(tripId);
      if (trip == null) {
        return 'Data perjalanan tidak ditemukan.';
      }

      if (!TripCalculator.isDateWithinTripRange(
        date,
        trip.startDate,
        trip.endDate,
      )) {
        return 'Tanggal kegiatan (${AppFormatters.formatDateShort(date)}) '
            'berada di luar rentang perjalanan '
            '(${AppFormatters.formatDateRange(trip.startDate, trip.endDate)}).';
      }

      if (!TripCalculator.isValidActivityTimeRange(startTime, endTime)) {
        return 'Jam selesai harus lebih besar daripada jam mulai.';
      }

      final existingActivities = (_selectedTrip?.id == tripId)
          ? _activities
          : await _db.getActivitiesByTrip(tripId);

      final conflicting = TripCalculator.findConflictingActivity(
        date: date,
        startTime: startTime,
        endTime: endTime,
        existingActivities: existingActivities,
        ignoreActivityId: id,
      );
      if (conflicting != null) {
        return 'Jam bentrok dengan kegiatan "${conflicting.title}" '
            '(${AppFormatters.formatTimeDot(conflicting.startTime)} - '
            '${AppFormatters.formatTimeDot(conflicting.endTime)}) '
            'pada tanggal yang sama.';
      }

      final cleanedLocation =
          (location != null && location.trim().isNotEmpty)
              ? location.trim()
              : null;

      final activity = Activity(
        id: id,
        tripId: tripId,
        title: cleanedTitle,
        date: DateTime(date.year, date.month, date.day),
        startTime: startTime,
        endTime: endTime,
        location: cleanedLocation,
        latitude: latitude,
        longitude: longitude,
      );

      if (id == null) {
        await _db.insertActivity(activity);
      } else {
        await _db.updateActivity(activity);
      }

      await loadTripDetail(tripId);
      await loadTrips();
      return null;
    } catch (error) {
      return 'Gagal menyimpan kegiatan. Silakan coba lagi.';
    }
  }

  Future<String?> deleteActivity(int activityId, int tripId) async {
    try {
      await _db.deleteActivity(activityId);
      await loadTripDetail(tripId);
      await loadTrips();
      return null;
    } catch (error) {
      return 'Gagal menghapus kegiatan. Silakan coba lagi.';
    }
  }

  Future<String?> saveExpense({
    int? id,
    required int tripId,
    required String category,
    required int amount,
    String? note,
    DateTime? createdAt,
  }) async {
    if (!ExpenseCategories.all.contains(category)) {
      return 'Kategori pengeluaran tidak valid.';
    }
    if (amount <= 0) {
      return 'Nominal pengeluaran harus lebih besar dari Rp0.';
    }

    try {
      final cleanedNote =
          (note != null && note.trim().isNotEmpty) ? note.trim() : null;
      final expense = Expense(
        id: id,
        tripId: tripId,
        category: category,
        note: cleanedNote,
        amount: amount,
        createdAt: createdAt ?? DateTime.now(),
      );

      if (id == null) {
        await _db.insertExpense(expense);
      } else {
        await _db.updateExpense(expense);
      }

      await loadTripDetail(tripId);
      await loadTrips();
      return null;
    } catch (error) {
      return 'Gagal menyimpan pengeluaran. Silakan coba lagi.';
    }
  }

  Future<String?> deleteExpense(int expenseId, int tripId) async {
    try {
      await _db.deleteExpense(expenseId);
      await loadTripDetail(tripId);
      await loadTrips();
      return null;
    } catch (error) {
      return 'Gagal menghapus pengeluaran. Silakan coba lagi.';
    }
  }

  Future<String?> addChecklistItem(int tripId, String itemName) async {
    final cleaned = itemName.trim();
    if (cleaned.isEmpty) {
      return 'Nama barang bawaan wajib diisi.';
    }
    try {
      await _db.insertChecklistItem(
        ChecklistItem(tripId: tripId, itemName: cleaned, isChecked: false),
      );
      await loadTripDetail(tripId);
      await loadTrips();
      return null;
    } catch (error) {
      return 'Gagal menambahkan barang bawaan.';
    }
  }

  Future<String?> updateChecklistItemName(
    ChecklistItem item,
    String newName,
  ) async {
    final cleaned = newName.trim();
    if (cleaned.isEmpty) {
      return 'Nama barang bawaan tidak boleh kosong.';
    }
    try {
      await _db.updateChecklistItem(item.copyWith(itemName: cleaned));
      await loadTripDetail(item.tripId);
      return null;
    } catch (error) {
      return 'Gagal mengubah nama barang bawaan.';
    }
  }

  Future<String?> toggleChecklistItem(ChecklistItem item) async {
    try {
      await _db.updateChecklistItem(
        item.copyWith(isChecked: !item.isChecked),
      );
      await loadTripDetail(item.tripId);
      await loadTrips();
      return null;
    } catch (error) {
      return 'Gagal memperbarui status checklist.';
    }
  }

  Future<String?> deleteChecklistItem(int itemId, int tripId) async {
    try {
      await _db.deleteChecklistItem(itemId);
      await loadTripDetail(tripId);
      await loadTrips();
      return null;
    } catch (error) {
      return 'Gagal menghapus item checklist.';
    }
  }
}
