# Rencana Wisata (Aplikasi Perencana Perjalanan Wisata)

Aplikasi mobile berbasis Flutter dan Dart 3 yang berjalan secara offline-first dengan SQLite lokal untuk mengelola rencana perjalanan wisata, jadwal kegiatan harian anti-bentrok, pencatatan pengeluaran per kategori, ringkasan anggaran dengan peringatan 90% dan pembagian biaya per peserta, serta checklist barang bawaan.

## Identitas Pengumpul UAS

- **Nama:** Julius Freedrich Kowal
- **NIM:** 2401020069
- **Mata Kuliah:** Pemrograman Mobile (IF23P1903) - TI PAGI3 (Jumat, 08.00-12.05)
- **Dosen Pengampu:** Ida Bagus Kresna Sudiatmika, S.Kom., M.T.
- **Judul Aplikasi:** Aplikasi Perencana Perjalanan Wisata

## Fitur Utama

1. **Splash Screen & Identitas Aplikasi:** Menampilkan logo vektor **Rencana Wisata** saat inisialisasi penyimpanan lokal dan ikon launcher Android lengkap (`mipmap-mdpi` sampai `mipmap-xxxhdpi`).
2. **Data Perjalanan (CRUD):** Tujuan, tanggal mulai dan tanggal selesai, perhitungan otomatis jumlah hari (`tanggal selesai - tanggal mulai + 1`), anggaran, cover destinasi offline berbasis `CustomPainter`, serta daftar peserta minimal 1 orang. Perubahan tanggal perjalanan divalidasi terhadap kegiatan tersimpan. Penghapusan dilengkapi dialog konfirmasi dan menghapus data terkait otomatis (`ON DELETE CASCADE`).
3. **Jadwal Kegiatan per Hari (CRUD):** Filter horizontal per hari (`Day-Selector Strip`) dan pengelompokan otomatis berdasarkan tanggal serta jam mulai. Menolak kegiatan di luar rentang perjalanan, menolak `jam selesai <= jam mulai`, dan menampilkan kartu peringatan bentrok jam (`startA < endB && startB < endA`, jadwal bersambung tepat seperti `09.00-11.00` dan `11.00-12.00` diperbolehkan).
4. **Pencatatan Pengeluaran (CRUD):** Input nominal utama, grid kategori 2x3 untuk 6 kategori baku (Transportasi, Akomodasi, Konsumsi, Tiket & Wisata, Belanja, Lainnya), catatan opsional, dan subtotal otomatis.
5. **Ringkasan Anggaran:** Kartu Midnight Harbor dengan `DonutRingGauge`, total anggaran, total pengeluaran, sisa anggaran (termasuk defisit/negatif), biaya per peserta dibulatkan ke atas ke kelipatan Rp100, grafik batang proporsi kategori 100% bertajuk temuan utama, serta peringatan otomatis saat pengeluaran melebihi 90%.
6. **Checklist Barang Bawaan (CRUD):** Ring progres kesiapan, tambah cepat inline tunggal (tanpa FAB ganda), ubah nama, centang/batal centang, dan hapus item bawaan yang terisolasi per perjalanan.
7. **Fitur Bonus (Peta Lokasi Kegiatan):** Setiap kegiatan dapat dilengkapi nama lokasi dan titik koordinat OpenStreetMap (`flutter_map` + `latlong2`, tanpa API key berbayar), lengkap dengan rute `PolylineLayer`, pin `44x44 px`, dan kartu titik mengambang.
8. **Kondisi Aplikasi & Tema:** Menyediakan tampilan kosong (`Empty State`), memuat data (`Loading State`), kendala penyimpanan (`Error State` + tombol `Muat Ulang Perjalanan`), serta toggle Mode Terang (Warm Limestone) dan Mode Gelap (Deep Harbor) yang tersimpan di database lokal.

## Screenshot Layar Aplikasi (Android 15)

| Beranda Daftar Perjalanan | Jadwal Kegiatan Harian | Validasi Anti-Bentrok Jam |
| :---: | :---: | :---: |
| ![Beranda Daftar Perjalanan](screenshots/01_beranda_perjalanan.png) | ![Jadwal Kegiatan Harian](screenshots/02_jadwal_kegiatan.png) | ![Validasi Anti-Bentrok Jam](screenshots/03_validasi_bentrok.png) |

| Ringkasan Anggaran & Biaya/Peserta | Checklist Barang Bawaan | Peta Lokasi OpenStreetMap (Bonus) |
| :---: | :---: | :---: |
| ![Ringkasan Anggaran](screenshots/04_ringkasan_anggaran.png) | ![Checklist Barang Bawaan](screenshots/05_checklist_barang.png) | ![Peta Lokasi OpenStreetMap](screenshots/06_peta_openstreetmap.png) |

<details>
<summary>Lihat tampilan Mode Gelap (Deep Harbor)</summary>

![Mode Gelap Deep Harbor](screenshots/07_mode_gelap.png)

</details>

## Arsitektur Folder

```text
.vscode/
├── extensions.json     # Rekomendasi ekstensi Flutter & Dart
├── launch.json         # Profil Run & Debug (Debug, Profile, Release, Test)
├── settings.json       # Konfigurasi Flutter SDK (C:\src\flutter) & format on save
└── tasks.json          # Task Pub Get, Analyze, Test, dan Build APK Release
assets/
├── fonts/              # Font offline Poppins & Open Sans (400-700) + lisensi OFL
└── icon/               # Master ikon aplikasi 1024x1024 (app_icon.png)
screenshots/            # Tangkapan layar aplikasi di Android 15 (7 layar)
lib/
├── main.dart
├── models/             # Trip, Participant, Activity, Expense, ChecklistItem (fromMap/toMap)
├── providers/          # TripProvider, ThemeProvider (ChangeNotifier)
├── screens/            # SplashScreen, TripListScreen, TripFormScreen, TripDetailScreen, ActivityFormScreen, ExpenseFormScreen, TripMapScreen
├── services/           # DatabaseHelper (sqflite), TripCalculator (pure Dart), AppFormatters
├── theme/              # AppTheme & AppSemanticColors (Light & Dark, WCAG AA)
└── widgets/            # AppBrandLogo, ScenicDestinationCover, DonutRingGauge, BudgetSummaryCard, TripCard, ActivityTimelineTile, StateViews
test/
├── trip_business_logic_test.dart   # 5 kasus uji wajib + kasus tepi aturan bisnis
└── widget_test.dart                # Integrasi SQLite, Splash, UI states, tema, alur E2E & skala teks 200%
```

Konstanta aturan bisnis untuk demo *live-edit* tersedia di bagian atas kelas `TripCalculator` pada `lib/services/trip_calculator.dart`:

- `TripCalculator.budgetWarningThreshold = 0.90`
- `TripCalculator.costPerParticipantRoundingUnit = 100`
- `TripCalculator.minimumParticipants = 1`

## Cara Membuka & Menjalankan di VS Code

1. Buka folder proyek `perencana_perjalanan_wisata` di **Visual Studio Code**.
2. Pastikan ekstensi **Flutter** (`Dart-Code.flutter`) dan **Dart** (`Dart-Code.dart-code`) aktif. Lokasi SDK `C:\src\flutter` sudah terkonfigurasi otomatis pada `.vscode/settings.json`.
3. Pilih perangkat tujuan di kanan bawah status bar VS Code (Emulator Android atau HP Android via USB Debugging), lalu tekan **F5** untuk menjalankan profil `Rencana Wisata (Debug)`.
4. Untuk menjalankan analisis atau seluruh tes dari VS Code, buka **Terminal > Run Task...** dan pilih `Flutter: Analyze` atau `Flutter: Test (All)`.

Atau melalui terminal:

```bash
flutter pub get
flutter analyze
flutter test -r expanded
flutter run
```

Membangun Android APK Release (memerlukan Android SDK & JDK terkonfigurasi):

```bash
flutter build apk --release
```

Hasil APK berada di `build/app/outputs/flutter-apk/app-release.apk`.

## Pratinjau Desain UI (FigCraft)

1. [Alur Aplikasi Terang (10 layar)](design/previews/01_mobile_screens_light.png)
2. [Mode Gelap & Kondisi Aplikasi](design/previews/02_dark_mode_and_states.png)
3. [Logo & Sistem Desain](design/previews/03_design_system_components.png)
