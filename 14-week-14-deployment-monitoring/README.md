# Week 14 - Deployment & Monitoring

## Tujuan Pembelajaran

- Memahami alur kerja rilis aplikasi mobile (Release Workflow) dari build lokal, verifikasi, hingga distribusi beta.
- Mengonfigurasi versioning aplikasi berbasis Semantic Versioning (`version: 1.1.0+3`) di `pubspec.yaml`.
- Mengimplementasikan sistem telemetri, crash reporting, dan monitoring performa aplikasi secara *privacy-first*.
- Menangkap error fatal dan non-fatal menggunakan `FlutterError.onError` dan `PlatformDispatcher.instance.onError`.
- Menerapkan pengumpulan event analitik non-sensitif (tanpa data pribadi / PII / konten catatan pengguna).
- Menyusun dokumen laporan rilis (*Release Report*), matriks triase masalah (*Triage Rubric*), serta skenario *Rollback Plan*.

---

## Arsitektur Telemetri & Monitoring

Sistem telemetri diimplementasikan dengan memisahkan abstraksi domain (`TelemetryServiceInterface`) dari detail implementasi data (`TelemetryService`). Hal ini memastikan arsitektur *Clean Architecture* tetap terjaga serta mendukung pengujian unit independen.

```
lib/
├── domain/
│   └── telemetry_service_interface.dart   <- Kontrak layanan telemetri & sanitasi
├── data/
│   └── telemetry/
│       └── telemetry_service.dart         <- Implementasi tracking, error capturing & logger
└── main.dart                              <- Inisialisasi error dispatcher Flutter & Platform
```

### 1. Penanganan Fatal Crash (`main.dart`)

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi layanan telemetri
  final telemetry = TelemetryService.instance;
  await telemetry.initialize();

  // Menangkap error fatal pada framework Flutter
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    telemetry.recordFlutterFatalError(details);
  };

  // Menangkap error uncaught pada async/platform dispatcher
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    telemetry.recordError(
      error,
      stack,
      fatal: true,
      reason: 'Uncaught platform dispatcher error',
    );
    return true;
  };

  // ... Inisialisasi basis data lokal dan aplikasi
  runApp(const ProviderScope(child: MyApp()));
}
```

### 2. Kebijakan Privasi & Sanitasi Data (PII Scrubbing)

Aplikasi menerapkan penyaringan ketat pada seluruh parameter analitik sebelum dicatat:
- Kunci yang mengandung kata sensitif (`body`, `content`, `password`, `token`, `secret`, `apikey`, `api_key`, `email`, `phone`, `prompt`) disaring secara otomatis.
- Teks catatan pengguna **tidak pernah dikirim**. Sebagai gantinya, hanya metrik struktural non-sensitif yang dicatat (misal: `body_length: 450` dan `has_title: true`).
- ID pengguna anonim di-hash sehingga tidak memuat alamat email asli.

### 3. Event Analitik Non-Sensitif

1. `app_open`: Mengukur pembukaan aplikasi dan versi rilis aktif.
2. `note_created`: Mengetahui sumber pembuatan catatan (`fab_button`).
3. `note_summarized`: Mengukur latensi proses ringkasan AI Gemini (`duration_ms`), status keberhasilan (`success: true`), dan ukuran teks tanpa menyalin teks asli.

### 4. Tombol Diagnostik Rilis Beta

Pada halaman `SettingsPage`, terdapat menu khusus saluran beta untuk mempermudah tester melakukan verifikasi pengiriman telemetri:
- **Release Candidate Version**: Menampilkan versi aktif `v1.1.0+3 (Internal Beta Track)`.
- **Simulate Non-Fatal Error**: Memicu error uji coba yang dikirim ke **Firebase Crashlytics**.
- **Send Beta Feedback Event**: Mengirim event Analytics non-sensitif `beta_feedback_sent` (`screen_name: settings`).

### 5. Integrasi Firebase Crashlytics & Analytics

Selain `TelemetryService` lokal, aplikasi terhubung ke Firebase (project `offline-notes-244107020028`):

- `firebase_core`, `firebase_crashlytics`, dan `firebase_analytics` diinisialisasi di `main.dart` melalui `TelemetryService.initializeFirebase()` (hanya pada Android/iOS; aman/no-op di desktop dan unit test).
- Error fatal dari `FlutterError.onError` dan `PlatformDispatcher.instance.onError`, serta error non-fatal, diteruskan ke Crashlytics.
- Event analitik non-sensitif diteruskan ke Firebase Analytics setelah disanitasi (tanpa PII/isi catatan).
- Distribusi beta dilakukan melalui **Firebase App Distribution** (release `1.1.0 (3)`, grup `testers`).

---

## Verifikasi & Kualitas Kode

Implementasi telah diverifikasi menggunakan pengujian otomatis dan analisis statis:
- **`dart format`**: Format kode konsisten dengan standar Dart.
- **`flutter analyze`**: Lulus dengan 0 peringatan/kesalahan (`No issues found!`).
- **`flutter test`**: Seluruh 35 unit dan widget test lulus:
  - 6 unit test baru untuk `TelemetryService` (`test/unit/telemetry_service_test.dart`).
  - 29 unit & widget test yang sudah ada sebelumnya tetap lulus.

---

## Laporan Rilis & Rencana Rollback

Dokumentasi lengkap mengenai evaluasi release candidate, saluran distribusi internal testing, matriks SLA keparahan masalah, dan playbook rollback darurat dapat dibaca pada:
- [Release Report Candidate v1.1.0+3](docs/release-report.md)
