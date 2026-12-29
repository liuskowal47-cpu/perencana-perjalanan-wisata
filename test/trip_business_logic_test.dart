import 'package:flutter_test/flutter_test.dart';
import 'package:perencana_perjalanan_wisata/models/activity.dart';
import 'package:perencana_perjalanan_wisata/models/checklist_item.dart';
import 'package:perencana_perjalanan_wisata/models/expense.dart';
import 'package:perencana_perjalanan_wisata/models/participant.dart';
import 'package:perencana_perjalanan_wisata/models/trip.dart';
import 'package:perencana_perjalanan_wisata/services/trip_calculator.dart';

void main() {
  group('5 Kasus Uji Wajib Aturan Bisnis (PRD Bab 10)', () {
    test('1. Hitung jumlah hari: 10 Desember sampai 12 Desember = 3 hari', () {
      final start = DateTime(2026, 12, 10);
      final end = DateTime(2026, 12, 12);

      expect(TripCalculator.calculateTripDays(start, end), equals(3));
    });

    test(
      '2. Deteksi bentrok jam: 09.00-11.00 dan 10.30-12.00 pada tanggal sama bentrok (true)',
      () {
        final date = DateTime(2026, 12, 10);
        final existing = [
          Activity(
            id: 1,
            tripId: 1,
            title: 'Kunjungan Pantai',
            date: date,
            startTime: '09:00',
            endTime: '11:00',
          ),
        ];

        final isConflict = TripCalculator.hasActivityConflict(
          date: date,
          startTime: '10:30',
          endTime: '12:00',
          existingActivities: existing,
        );

        expect(isConflict, isTrue);
      },
    );

    test(
      '3. Validasi rentang tanggal: kegiatan 13 Desember pada perjalanan 10-12 Desember ditolak (false)',
      () {
        final tripStart = DateTime(2026, 12, 10);
        final tripEnd = DateTime(2026, 12, 12);
        final outsideDate = DateTime(2026, 12, 13);

        expect(
          TripCalculator.isDateWithinTripRange(outsideDate, tripStart, tripEnd),
          isFalse,
        );
      },
    );

    test(
      '4. Peringatan anggaran (>90%): anggaran Rp3.000.000, pengeluaran Rp2.750.000 memunculkan peringatan (true)',
      () {
        expect(
          TripCalculator.isBudgetWarningExceeded(2750000, 3000000),
          isTrue,
        );
      },
    );

    test(
      '5. Biaya per peserta (pembulatan ke atas Rp100): Rp1.000.000 untuk 3 peserta = Rp333.400',
      () {
        expect(
          TripCalculator.calculateCostPerParticipant(1000000, 3),
          equals(333400),
        );
      },
    );
  });

  group('Kasus Tepi (Edge Cases) Aturan Bisnis', () {
    test('Perjalanan pada hari yang sama menghasilkan 1 hari', () {
      final date = DateTime(2026, 12, 10);
      expect(TripCalculator.calculateTripDays(date, date), equals(1));
    });

    test('Tanggal selesai lebih awal dari tanggal mulai ditolak', () {
      final start = DateTime(2026, 12, 12);
      final end = DateTime(2026, 12, 10);

      expect(TripCalculator.isValidTripDateRange(start, end), isFalse);
      expect(
        () => TripCalculator.calculateTripDays(start, end),
        throwsArgumentError,
      );
    });

    test(
      'Kegiatan bersambung tepat pada jam yang sama (09.00-11.00 dan 11.00-12.00) diperbolehkan',
      () {
        final date = DateTime(2026, 12, 10);
        final existing = [
          Activity(
            id: 1,
            tripId: 1,
            title: 'Sarapan',
            date: date,
            startTime: '09:00',
            endTime: '11:00',
          ),
        ];

        final isConflict = TripCalculator.hasActivityConflict(
          date: date,
          startTime: '11:00',
          endTime: '12:00',
          existingActivities: existing,
        );

        expect(isConflict, isFalse);
      },
    );

    test('Jam sama pada tanggal berbeda tidak dianggap bentrok', () {
      final existing = [
        Activity(
          id: 1,
          tripId: 1,
          title: 'Tur Kota',
          date: DateTime(2026, 12, 10),
          startTime: '09:00',
          endTime: '11:00',
        ),
      ];

      final isConflict = TripCalculator.hasActivityConflict(
        date: DateTime(2026, 12, 11),
        startTime: '09:00',
        endTime: '11:00',
        existingActivities: existing,
      );

      expect(isConflict, isFalse);
    });

    test('Mengedit kegiatan sendiri tidak bentrok dengan dirinya sendiri', () {
      final date = DateTime(2026, 12, 10);
      final existing = [
        Activity(
          id: 7,
          tripId: 1,
          title: 'Tur Kota',
          date: date,
          startTime: '09:00',
          endTime: '11:00',
        ),
      ];

      final isConflict = TripCalculator.hasActivityConflict(
        date: date,
        startTime: '09:30',
        endTime: '11:30',
        existingActivities: existing,
        ignoreActivityId: 7,
      );

      expect(isConflict, isFalse);
    });

    test('Jam selesai <= jam mulai ditolak', () {
      expect(TripCalculator.isValidActivityTimeRange('10:00', '10:00'), isFalse);
      expect(TripCalculator.isValidActivityTimeRange('11:00', '10:00'), isFalse);
      expect(TripCalculator.isValidActivityTimeRange('09:00', '11:00'), isTrue);
    });

    test('Batas peringatan tepat 90% belum memunculkan peringatan', () {
      expect(TripCalculator.isBudgetWarningExceeded(2700000, 3000000), isFalse);
      expect(TripCalculator.isBudgetWarningExceeded(2700001, 3000000), isTrue);
    });

    test('Pengeluaran melebihi anggaran menghasilkan sisa negatif (defisit)', () {
      final summary = TripCalculator.calculateBudgetSummary(
        budget: 2000000,
        expenses: [
          Expense(
            tripId: 1,
            category: ExpenseCategories.akomodasi,
            amount: 2300000,
            createdAt: DateTime(2026, 12, 10),
          ),
        ],
        participantCount: 2,
      );

      expect(summary.remainingBudget, equals(-300000));
      expect(summary.isOverBudget, isTrue);
      expect(summary.isWarning, isTrue);
      expect(summary.costPerParticipant, equals(1150000));
    });

    test('Pembulatan biaya per peserta tepat kelipatan Rp100 dan kasus Rp0', () {
      expect(TripCalculator.calculateCostPerParticipant(300000, 3), equals(100000));
      expect(TripCalculator.calculateCostPerParticipant(300001, 3), equals(100100));
      expect(TripCalculator.calculateCostPerParticipant(0, 3), equals(0));
      expect(
        () => TripCalculator.calculateCostPerParticipant(100000, 0),
        throwsArgumentError,
      );
    });

    test('Pengelompokan kegiatan per hari dan pengurutan berdasarkan jam mulai', () {
      final activities = [
        Activity(
          id: 1,
          tripId: 1,
          title: 'Makan Siang',
          date: DateTime(2026, 12, 11),
          startTime: '12:00',
          endTime: '13:00',
        ),
        Activity(
          id: 2,
          tripId: 1,
          title: 'Sarapan',
          date: DateTime(2026, 12, 10),
          startTime: '08:00',
          endTime: '09:00',
        ),
        Activity(
          id: 3,
          tripId: 1,
          title: 'Snorkeling',
          date: DateTime(2026, 12, 10),
          startTime: '10:00',
          endTime: '12:00',
        ),
        Activity(
          id: 4,
          tripId: 1,
          title: 'Check-in Hotel',
          date: DateTime(2026, 12, 10),
          startTime: '07:00',
          endTime: '08:00',
        ),
      ];

      final grouped = TripCalculator.groupActivitiesByDate(activities);
      final keys = grouped.keys.toList();

      expect(keys, equals([DateTime(2026, 12, 10), DateTime(2026, 12, 11)]));
      expect(
        grouped[DateTime(2026, 12, 10)]!.map((a) => a.title).toList(),
        equals(['Check-in Hotel', 'Sarapan', 'Snorkeling']),
      );
    });

    test('Subtotal pengeluaran per kategori dan progres checklist', () {
      final expenses = [
        Expense(
          tripId: 1,
          category: ExpenseCategories.transportasi,
          amount: 250000,
          createdAt: DateTime(2026, 12, 10),
        ),
        Expense(
          tripId: 1,
          category: ExpenseCategories.transportasi,
          amount: 150000,
          createdAt: DateTime(2026, 12, 10),
        ),
        Expense(
          tripId: 1,
          category: ExpenseCategories.konsumsi,
          amount: 120000,
          createdAt: DateTime(2026, 12, 10),
        ),
      ];

      final subtotals = TripCalculator.calculateCategorySubtotals(expenses);
      expect(subtotals[ExpenseCategories.transportasi], equals(400000));
      expect(subtotals[ExpenseCategories.konsumsi], equals(120000));
      expect(subtotals.containsKey(ExpenseCategories.belanja), isFalse);

      final items = [
        const ChecklistItem(tripId: 1, itemName: 'KTP', isChecked: true),
        const ChecklistItem(tripId: 1, itemName: 'Charger', isChecked: false),
      ];
      expect(TripCalculator.calculateChecklistProgress(items), equals(0.5));
    });

    test('Serialisasi fromMap dan toMap seluruh kelas model', () {
      final trip = Trip(
        id: 1,
        destination: 'Ubud, Bali',
        startDate: DateTime(2026, 12, 10),
        endDate: DateTime(2026, 12, 12),
        budget: 3000000,
        createdAt: DateTime(2026, 12, 2, 10, 0),
      );
      final restoredTrip = Trip.fromMap(trip.toMap());
      expect(restoredTrip.destination, equals('Ubud, Bali'));
      expect(restoredTrip.totalDays, equals(3));

      const participant = Participant(id: 2, tripId: 1, name: 'Raka');
      expect(Participant.fromMap(participant.toMap()).name, equals('Raka'));

      final activity = Activity(
        id: 3,
        tripId: 1,
        title: 'Tegallalang',
        date: DateTime(2026, 12, 10),
        startTime: '09:00',
        endTime: '11:00',
        location: 'Gianyar',
        latitude: -8.4312,
        longitude: 115.2793,
      );
      final restoredActivity = Activity.fromMap(activity.toMap());
      expect(restoredActivity.hasCoordinates, isTrue);
      expect(restoredActivity.location, equals('Gianyar'));

      final expense = Expense(
        id: 4,
        tripId: 1,
        category: ExpenseCategories.tiketWisata,
        note: 'Tiket masuk',
        amount: 50000,
        createdAt: DateTime(2026, 12, 10, 9, 30),
      );
      expect(Expense.fromMap(expense.toMap()).amount, equals(50000));

      const checklist = ChecklistItem(
        id: 5,
        tripId: 1,
        itemName: 'Jaket hujan',
        isChecked: true,
      );
      expect(checklist.toMap()['is_checked'], equals(1));
      expect(ChecklistItem.fromMap(checklist.toMap()).isChecked, isTrue);
    });
  });
}
