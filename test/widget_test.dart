import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perencana_perjalanan_wisata/main.dart';
import 'package:perencana_perjalanan_wisata/models/trip.dart';
import 'package:perencana_perjalanan_wisata/providers/trip_provider.dart';
import 'package:perencana_perjalanan_wisata/services/database_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FailingDatabaseHelper extends DatabaseHelper {
  _FailingDatabaseHelper()
      : super.custom(
          databaseFactory: databaseFactoryFfiNoIsolate,
          databasePath: inMemoryDatabasePath,
        );

  @override
  Future<List<TripOverview>> getTripOverviews() async {
    throw Exception('Simulasi kegagalan membaca database lokal');
  }
}

void main() {
  sqfliteFfiInit();

  Future<DatabaseHelper> createTestDb(String name) async {
    return DatabaseHelper.custom(
      databaseFactory: databaseFactoryFfiNoIsolate,
      databasePath: inMemoryDatabasePath,
    );
  }

  group('Integrasi Database SQLite (sqflite) & Provider', () {
    test('CRUD lengkap, isolasi checklist per perjalanan, dan ON DELETE CASCADE',
        () async {
      final db = await createTestDb('cascade_test');
      addTearDown(db.close);

      final provider = TripProvider(db: db);

      final createErr1 = await provider.createTrip(
        destination: 'Bali',
        startDate: DateTime(2026, 12, 10),
        endDate: DateTime(2026, 12, 12),
        budget: 3000000,
        participantNames: ['Andi', 'Budi', 'Citra'],
      );
      expect(createErr1, isNull);

      final createErr2 = await provider.createTrip(
        destination: 'Yogyakarta',
        startDate: DateTime(2026, 12, 20),
        endDate: DateTime(2026, 12, 22),
        budget: 2000000,
        participantNames: ['Andi'],
      );
      expect(createErr2, isNull);

      expect(provider.trips.length, equals(2));
      final baliId = provider.trips
          .firstWhere((t) => t.trip.destination == 'Bali')
          .trip
          .id!;
      final jogjaId = provider.trips
          .firstWhere((t) => t.trip.destination == 'Yogyakarta')
          .trip
          .id!;

      await provider.loadTripDetail(baliId);
      expect(provider.participants.length, equals(3));

      // Kegiatan valid tersimpan
      final actOk = await provider.saveActivity(
        tripId: baliId,
        title: 'Kunjungan Pantai',
        date: DateTime(2026, 12, 10),
        startTime: '09:00',
        endTime: '11:00',
        location: 'Pantai Sanur',
        latitude: -8.6783,
        longitude: 115.2618,
      );
      expect(actOk, isNull);

      // Kegiatan di luar rentang tanggal ditolak (SCH-3)
      final actOutRange = await provider.saveActivity(
        tripId: baliId,
        title: 'Belanja Oleh-Oleh',
        date: DateTime(2026, 12, 13),
        startTime: '09:00',
        endTime: '11:00',
      );
      expect(actOutRange, isNotNull);
      expect(actOutRange, contains('di luar rentang perjalanan'));

      // Kegiatan bentrok ditolak (SCH-4)
      final actOverlap = await provider.saveActivity(
        tripId: baliId,
        title: 'Snorkeling',
        date: DateTime(2026, 12, 10),
        startTime: '10:30',
        endTime: '12:00',
      );
      expect(actOverlap, isNotNull);
      expect(actOverlap, contains('bentrok'));

      // Kegiatan bersambung tepat 11:00-12:00 diperbolehkan (SCH-4)
      final actBackToBack = await provider.saveActivity(
        tripId: baliId,
        title: 'Makan Siang',
        date: DateTime(2026, 12, 10),
        startTime: '11:00',
        endTime: '12:00',
      );
      expect(actBackToBack, isNull);
      expect(provider.activities.length, equals(2));

      // Mengubah tanggal perjalanan yang memutus kegiatan lama ditolak (TRIP-5)
      final shrinkErr = await provider.updateTrip(
        trip: Trip(
          id: baliId,
          destination: 'Bali',
          startDate: DateTime(2026, 12, 11),
          endDate: DateTime(2026, 12, 12),
          budget: 3000000,
          createdAt: provider.selectedTrip!.createdAt,
        ),
        participantNames: ['Andi', 'Budi', 'Citra'],
      );
      expect(shrinkErr, isNotNull);
      expect(shrinkErr, contains('berada di luar rentang baru'));

      // Pengeluaran dan perhitungan ringkasan anggaran (BDG-1..BDG-4)
      final expErr = await provider.saveExpense(
        tripId: baliId,
        category: 'Akomodasi',
        amount: 2750000,
        note: 'Hotel 2 malam',
      );
      expect(expErr, isNull);
      expect(provider.selectedBudgetSummary!.isWarning, isTrue);
      expect(provider.selectedBudgetSummary!.remainingBudget, equals(250000));
      expect(provider.selectedBudgetSummary!.costPerParticipant, equals(916700));

      // Checklist terisolasi per perjalanan (CHK-2)
      await provider.addChecklistItem(baliId, 'Sunscreen');
      await provider.addChecklistItem(jogjaId, 'Jaket Tebal');
      expect(
        (await db.getChecklistByTrip(baliId)).map((e) => e.itemName),
        equals(['Sunscreen']),
      );
      expect(
        (await db.getChecklistByTrip(jogjaId)).map((e) => e.itemName),
        equals(['Jaket Tebal']),
      );

      // Menghapus perjalanan menghapus seluruh entitas terkait via CASCADE (TRIP-6)
      await provider.deleteTrip(baliId);
      expect(await db.getParticipantsByTrip(baliId), isEmpty);
      expect(await db.getActivitiesByTrip(baliId), isEmpty);
      expect(await db.getExpensesByTrip(baliId), isEmpty);
      expect(await db.getChecklistByTrip(baliId), isEmpty);
      expect(provider.trips.length, equals(1));
    });
  });

  group('Pengujian UI, State Wajib, Tema, dan Alur Interaktif', () {
    testWidgets(
        'Splash screen menampilkan logo dan berpindah ke Beranda setelah inisialisasi lokal',
        (tester) async {
      final db = await createTestDb('splash_test');
      addTearDown(db.close);

      await tester.pumpWidget(
        TravelPlannerApp(
          databaseHelper: db,
          showSplash: true,
          splashDuration: const Duration(milliseconds: 200),
        ),
      );
      await tester.pump();

      expect(find.text('Rencana Wisata'), findsOneWidget);
      expect(find.text('Menyiapkan penyimpanan lokal...'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada rencana perjalanan'), findsOneWidget);
    });

    testWidgets(
        'Error state tampil dengan tombol Muat Ulang Perjalanan saat database gagal',
        (tester) async {
      final failingDb = _FailingDatabaseHelper();

      await tester.pumpWidget(TravelPlannerApp(databaseHelper: failingDb));
      await tester.pumpAndSettle();

      expect(find.text('Daftar perjalanan gagal dimuat'), findsOneWidget);
      expect(find.text('Muat Ulang Perjalanan'), findsOneWidget);

      await tester.tap(find.text('Muat Ulang Perjalanan'));
      await tester.pumpAndSettle();
      expect(find.text('Daftar perjalanan gagal dimuat'), findsOneWidget);
    });

    testWidgets(
      'Alur end-to-end lengkap: Empty State, Theme Toggle, CRUD Trip, Jadwal, Anggaran (>90% + Grafik Temuan), Checklist tanpa FAB ganda, Peta, dan Hapus',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final db = await createTestDb('e2e_flow_test');
        addTearDown(db.close);

        await tester.pumpWidget(TravelPlannerApp(databaseHelper: db));
        await tester.pumpAndSettle();

        // 1. Empty State pada layar beranda (tanpa FAB ganda)
        expect(find.text('Belum ada rencana perjalanan'), findsOneWidget);
        expect(find.text('Buat Perjalanan Pertama'), findsOneWidget);
        expect(find.byType(FloatingActionButton), findsNothing);

        // 2. Uji toggle tema Terang -> Gelap -> Terang
        await tester.tap(find.byTooltip('Ganti ke Mode Gelap'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Ganti ke Mode Terang'), findsOneWidget);
        await tester.tap(find.byTooltip('Ganti ke Mode Terang'));
        await tester.pumpAndSettle();

        // 3. Buka form perjalanan & uji validasi form kosong
        await tester.tap(find.text('Buat Perjalanan Pertama'));
        await tester.pumpAndSettle();
        expect(find.text('Buat Perjalanan'), findsOneWidget);

        await tester.ensureVisible(find.text('Simpan Perjalanan'));
        await tester.tap(find.text('Simpan Perjalanan'));
        await tester.pumpAndSettle();
        expect(find.text('Tujuan perjalanan wajib diisi.'), findsOneWidget);
        expect(find.text('Anggaran perjalanan wajib diisi.'), findsOneWidget);

        // 4. Isi data perjalanan valid dengan 3 peserta
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Tujuan Perjalanan'),
          'Ubud & Nusa Penida',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Anggaran Perjalanan (IDR)'),
          '3000000',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Peserta 1'),
          'Andi',
        );
        await tester.ensureVisible(find.text('Tambah'));
        await tester.tap(find.text('Tambah'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Peserta 2'),
          'Budi',
        );
        await tester.ensureVisible(find.text('Tambah'));
        await tester.tap(find.text('Tambah'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Peserta 3'),
          'Citra',
        );

        await tester.ensureVisible(find.text('Simpan Perjalanan'));
        await tester.tap(find.text('Simpan Perjalanan'));
        await tester.pumpAndSettle();

        // Kembali ke daftar: perjalanan tampil dengan Scenic Cover & FAB tunggal
        expect(find.text('Ubud & Nusa Penida'), findsOneWidget);
        expect(find.textContaining('3 hari'), findsOneWidget);
        expect(find.textContaining('3 peserta'), findsOneWidget);
        expect(find.byType(FloatingActionButton), findsOneWidget);

        // 5. Buka detail perjalanan
        await tester.tap(find.text('Ubud & Nusa Penida'));
        await tester.pumpAndSettle();
        expect(find.text('Jadwal kegiatan masih kosong'), findsOneWidget);

        // 6. Tambah kegiatan valid
        await tester.tap(find.text('Tambah Kegiatan').first);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nama Kegiatan'),
          'Kunjungan Tegallalang',
        );
        await tester.ensureVisible(find.text('Simpan Kegiatan'));
        await tester.tap(find.text('Simpan Kegiatan'));
        await tester.pumpAndSettle();

        expect(find.text('Kunjungan Tegallalang'), findsOneWidget);

        // 7. Buka form kegiatan kedua di jam sama -> peringatan visual bentrok langsung muncul
        await tester.tap(find.text('Tambah Kegiatan'));
        await tester.pumpAndSettle();
        expect(
          find.text('Bentrok jadwal dengan Kunjungan Tegallalang'),
          findsOneWidget,
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nama Kegiatan'),
          'Tur Kopi',
        );
        await tester.ensureVisible(find.text('Simpan Kegiatan'));
        await tester.tap(find.text('Simpan Kegiatan'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Jam bentrok dengan kegiatan'), findsWidgets);

        // Kembali ke detail perjalanan
        await tester.pageBack();
        await tester.pumpAndSettle();

        // 8. Pindah ke tab Anggaran dan catat pengeluaran > 90% lewat grid kategori 2x3
        await tester.tap(find.text('Anggaran'));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Akomodasi'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nominal Pengeluaran (IDR)'),
          '2750000',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Catatan (Opsional)'),
          'Villa Ubud 2 malam',
        );
        await tester.ensureVisible(find.text('Simpan Pengeluaran'));
        await tester.tap(find.text('Simpan Pengeluaran'));
        await tester.pumpAndSettle();

        expect(find.textContaining('Peringatan >90%'), findsOneWidget);
        expect(find.text('Rp250.000'), findsOneWidget);
        expect(find.text('Rp916.700'), findsOneWidget);
        expect(
          find.text('Pengeluaran terbesar: Akomodasi (100%)'),
          findsOneWidget,
        );

        // 9. Pindah ke tab Checklist: tidak ada FAB ganda, tambah dan centang item
        await tester.tap(find.text('Checklist'));
        await tester.pumpAndSettle();
        expect(find.byType(FloatingActionButton), findsNothing);

        await tester.enterText(
          find.widgetWithText(TextField, 'Tambah barang bawaan'),
          'KTP dan SIM',
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Tambah'));
        await tester.pumpAndSettle();

        expect(find.text('KTP dan SIM'), findsOneWidget);
        await tester.tap(find.byType(Checkbox).first);
        await tester.pumpAndSettle();
        expect(find.text('1 dari 1 barang siap'), findsOneWidget);

        // 10. Buka layar peta bonus (empty state karena belum ada koordinat)
        await tester.tap(find.byTooltip('Peta Lokasi Kegiatan'));
        await tester.pumpAndSettle();
        expect(find.text('Belum ada titik lokasi kegiatan'), findsOneWidget);
        await tester.tap(find.text('Kembali ke Jadwal'));
        await tester.pumpAndSettle();

        // 11. Hapus perjalanan dengan dialog konfirmasi
        await tester.tap(find.byTooltip('Hapus Perjalanan'));
        await tester.pumpAndSettle();
        expect(find.text('Hapus Perjalanan?'), findsOneWidget);
        await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
        await tester.pumpAndSettle();

        expect(find.text('Belum ada rencana perjalanan'), findsOneWidget);
      },
    );

    testWidgets(
      'Tata letak tetap aman tanpa overflow pada layar sempit (360px) dan skala teks 200%',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final db = await createTestDb('zoom_test');
        addTearDown(db.close);

        await db.insertTripWithParticipants(
          Trip(
            destination: 'Labuan Bajo & Taman Nasional Komodo',
            startDate: DateTime(2026, 12, 10),
            endDate: DateTime(2026, 12, 12),
            budget: 3000000,
            createdAt: DateTime(2026, 12, 1),
          ),
          ['Andi', 'Budi', 'Citra'],
        );

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 640),
              textScaler: TextScaler.linear(2.0),
            ),
            child: TravelPlannerApp(databaseHelper: db),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Labuan Bajo & Taman Nasional Komodo'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
