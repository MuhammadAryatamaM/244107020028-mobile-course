# Release Report — Candidate v1.1.0+3 (Internal Beta Track)

## 1. Release Candidate Information

| Parameter | Detail |
| :--- | :--- |
| **Aplikasi** | Offline Notes App (Flutter) |
| **Versi Rilis (Semantic Version)** | `1.1.0` |
| **Nomor Build (Build Number)** | `3` (`1.1.0+3`) |
| **Commit SHA Basis** | `5f5cd259eb9c15d0dc66638feae32a88aaf7ce1e` |
| **Target Track Distribusi** | Firebase App Distribution (Internal Beta Testing) |
| **Target Platform** | Android 7.0+ (diuji pada Android 16) |
| **Artefak AAB** | `build/app/outputs/bundle/release/app-release.aab` (59.7 MB) |
| **SHA-256 AAB** | `9ef1a15834040f8f16451daae69297ab03b0f93b6af5b0f267d49164ae4b339f` |
| **Artefak APK** | `build/app/outputs/flutter-apk/app-release.apk` (59.3 MB) |
| **SHA-256 APK** | `1bd20a5a1fc8a2ee82499610f5799ae395e050785a524e195b13d4a4eebbfdc2` |
| **Signing** | Debug key (khusus internal beta; **bukan** untuk produksi/Play Store) |
| **Status Quality Gate** | **Pass** (Format: clean, Analyze: 0 issues, Tests: 35/35 pass, Build: OK) |

**Toolchain:** Flutter `3.50.2`, Dart `3.14.2`, Android Gradle Plugin `9.3.1`, Gradle `9.5.0`, Kotlin `2.4.20`.

---

## 2. Hasil Pemeriksaan (Quality Gates, Tercatat)

Dijalankan pada commit kandidat tanggal **2026-12-05**:

```text
$ flutter pub get
Got dependencies!

$ dart format --output=none --set-exit-if-changed .
Formatted 35 files (0 changed)   -> PASS

$ flutter analyze --fatal-infos
No issues found!                 -> PASS

$ flutter test
+35: All tests passed!           -> PASS

$ flutter build appbundle --release
✓ Built build/app/outputs/bundle/release/app-release.aab (59.7MB)   -> PASS

$ flutter build apk --release
✓ Built build/app/outputs/flutter-apk/app-release.apk (59.3MB)      -> PASS
```

Ringkasan: **0 error analisis, format konsisten, 35/35 test lulus, AAB & APK berhasil dibangun.**

---

## 3. Bukti Distribusi — Firebase App Distribution

| Parameter | Detail |
| :--- | :--- |
| **Firebase Project** | `offline-notes-244107020028` |
| **Android App ID** | `1:324740858809:android:79227df9e0f353e4042c68` |
| **Release** | `1.1.0 (3)` — *uploaded new release successfully* |
| **Grup Tester** | `testers` |
| **Release Notes** | `v1.1.0+3 internal beta` |
| **Status** | *distributed to testers/groups successfully* |
| **Console Release** | https://console.firebase.google.com/project/_/notes/releases/5uuduejpeepn8 |

Perintah distribusi:

```bash
firebase appdistribution:distribute build/app/outputs/flutter-apk/app-release.apk \
  --app 1:324740858809:android:79227df9e0f353e4042c68 \
  --groups "testers" \
  --release-notes "v1.1.0+3 internal beta"
```

---

## 4. Pengujian pada Perangkat

| Parameter | Detail |
| :--- | :--- |
| **Perangkat** | TECNO LG7n |
| **OS** | Android 16 |
| **Versi terpasang** | `v1.1.0+3 (Internal Beta Track)` |

| Skenario Uji | Hasil |
| :--- | :--- |
| Aplikasi terbuka tanpa crash | PASS |
| Membuat catatan baru | PASS |
| Pencarian catatan | PASS |
| Membuka detail catatan | PASS |
| Halaman Settings & panel Beta | PASS |
| Kirim event Analytics `beta_feedback_sent` | PASS (terlihat di DebugView) |
| Simulasi non-fatal error → Crashlytics | PASS (issue tercatat) |
| Crash-free users / sessions | 100% / 100% |

> Catatan: fitur AI summarizer tidak diuji pada sesi ini karena API key Gemini belum diisi. Tidak ada data pribadi/nyata yang dimasukkan selama pengujian.

---

## 5. Telemetri & Monitoring (Firebase Crashlytics + Analytics)

### 5.1 Crashlytics

- SDK terinisialisasi: **Firebase Crashlytics 21.1.0** (`FirebaseApp initialization successful`).
- Handler terpasang di `main.dart`:
  - `FlutterError.onError` → `TelemetryService.recordFlutterFatalError` → Crashlytics.
  - `PlatformDispatcher.instance.onError` → `TelemetryService.recordError(fatal: true)` → Crashlytics.
  - Error tertangani (non-fatal) → `FirebaseCrashlytics.instance.recordError(...)`.

**Bukti dashboard:**

| Field | Nilai |
| :--- | :--- |
| Issue | `TelemetryService.simulateNonFatalError` |
| Lokasi | `package:week5_offline_notes/data/telemetry/telemetry_service.dart:321` |
| Jenis | Non-fatal |
| Versi | `1.1.0` |
| Event / User | 1 / 1 |
| Tanggal | 5 Des 2026 |
| Pesan | `Bad state: Simulated non-fatal test error for telemetry validation` |

### 5.2 Analytics (event non-sensitif)

| Nama Event | Parameter | Nilai | Tujuan |
| :--- | :--- | :--- | :--- |
| `beta_feedback_sent` | `screen_name` | `settings` | Mengukur penggunaan tombol feedback beta |
| `app_open` | `platform`, `app_version` | `android`, `1.1.0+3` | Sesi aktif / DAU |
| `note_summarized` | `has_title`, `body_length`, `duration_ms`, `success` | metrik struktural | Latensi AI tanpa membaca isi catatan |

**Bukti dashboard:** Analytics → DebugView menampilkan `beta_feedback_sent` (3 event) bersama `app_open`, `screen_view`, dan `user_engagement` (total 17 event dalam 30 menit terakhir).

### 5.3 Privasi (Privacy by Design)

- Tidak ada isi catatan, email, token, atau API key yang dikirim ke Analytics/Crashlytics.
- Parameter dengan kunci sensitif (`body`, `content`, `password`, `token`, `secret`, `api_key`, `email`, `phone`, `prompt`) disaring menjadi metrik panjang/`[REDACTED]`.
- `setUserId` mem-hash email menjadi `anon_<hash>` sehingga tidak memuat PII.

---

## 6. Temuan, Dampak, dan Keputusan

| Temuan | Tingkat | Dampak | Tindakan |
| :--- | :--- | :--- | :--- |
| Non-fatal uji coba `simulateNonFatalError` | Informasional | Tidak ada (error buatan untuk verifikasi) | Diabaikan, sesuai rencana |
| Crash-free users/sessions 100% | — | Stabil | Lanjutkan |

**Keputusan:** **Lanjutkan** rilis internal beta. Tidak ada blocker (Severity 1/2). Setelah minimal 48 jam stabil, distribusi dapat diperluas ke closed beta. Bila muncul crash blocker, ikuti Rollback Playbook (Bagian 8).

---

## 7. Langkah Berikutnya

1. Kumpulkan umpan balik tester dari grup `testers` selama 48 jam.
2. Pantau Crashlytics (crash-free ≥ 99.5%) dan Analytics (`beta_feedback_sent`, `app_open`).
3. Jika stabil, perluas ke closed beta (100–500 tester).
4. Sebelum produksi: ganti debug signing dengan upload/release keystore yang aman.

---

## 8. Rollback Playbook (Ringkas)

1. **Hentikan rollout** pada track distribusi (halt release / hentikan undangan tester).
2. **Revert/hotfix**: perbaikan cepat → commit hotfix + naikkan build (`1.1.1+4`); jika berat → bangun ulang dari commit stabil terakhir dengan build number lebih tinggi.
3. **Komunikasi** ke grup tester mengenai status dan instruksi pembaruan.
4. **Catat** alasan, bukti, penanggung jawab, dan versi perbaikan.

---

## 9. Penggunaan AI (Transparansi)

- AI digunakan untuk membantu integrasi Firebase (`firebase_core`, `firebase_crashlytics`, `firebase_analytics`) dan penyusunan laporan ini.
- **Konteks log yang dibagikan telah disamarkan**: hanya nama event, nama issue, versi, dan lokasi file; tidak ada token, API key, email, atau isi catatan.
- **Verifikasi saran AI**: dilakukan dengan `flutter analyze --fatal-infos`, `flutter test` (35/35), build AAB/APK, serta pembuktian langsung pada perangkat (DebugView dan Crashlytics dashboard).

---

## 10. Indeks Bukti

1. `flutter analyze` / `flutter test` / build — output terminal (Bagian 2).
2. Firebase App Distribution release `1.1.0 (3)` — output CLI + console link (Bagian 3).
3. Analytics DebugView — `beta_feedback_sent` (Bagian 5.2).
4. Crashlytics — issue non-fatal `TelemetryService.simulateNonFatalError` (Bagian 5.1).
5. Settings aplikasi — `v1.1.0+3 (Internal Beta Track)` (Bagian 4).
6. Perangkat: TECNO LG7n, Android 16.

## 11. Keterbatasan

- Build beta ditandatangani dengan **debug key** (bukan untuk produksi).
- Distribusi memakai **Firebase App Distribution**, bukan Google Play Internal Testing.
- Pengujian perangkat dilakukan pada **satu perangkat** (TECNO LG7n, Android 16).
- Firebase project menggunakan paket **Spark (gratis)**.
