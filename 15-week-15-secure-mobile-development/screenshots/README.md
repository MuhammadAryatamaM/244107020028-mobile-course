# Screenshots dan Bukti - Week 15

Folder ini berisi bukti statis dari build dan bukti dinamis dari perangkat. Tidak ada API key asli, email, atau isi catatan pribadi yang ditampilkan; nilai yang dipakai adalah dummy key.

## Bukti Statis

| File | Isi |
|---|---|
| `01_quality_gates.txt` | `dart format`, `flutter analyze --fatal-infos`, dan `flutter test` (51 test) |
| `02_manifest_hardening.txt` | Izin APK, atribut backup/cleartext, network security config, data extraction rules |
| `03_release_artifacts.txt` | Ukuran AAB/APK, SHA-256, symbol file, native library |
| `04_secrets_scan.txt` | Secret test, `tool/check_secrets.sh`, entri `.gitignore` |
| `05_repo_secret_scan.txt` | Pemindaian seluruh repository: private key/token, file signing, Firebase client key (diredaksi) |
| `06_device_verification.txt` | Dump teks dari perangkat: model, versi, `pkgFlags`, izin, file secure storage |

## Bukti Perangkat

Perangkat: TECNO LG7n, Android 16. Secure storage, backup, dan izin diambil pada build debug `1.1.0+3`. DebugView dan Crashlytics berasal dari build `1.0` (5 Des) dan disertakan sebagai bukti pipeline telemetri.

| File | Isi |
|---|---|
| `secure.png` | Settings setelah dummy key disimpan; subtitle "Sudah terkonfigurasi (Tersimpan aman)" |
| `secure-storage.png` | `shared_prefs/FlutterSecureStorage.xml`; `ai_api_key` tersimpan sebagai ciphertext |
| `allow_backup.png` | `grep ALLOW_BACKUP` tidak menghasilkan output |
| `adid.png` | `grep AD_ID\|ACCESS_ADSERVICES` tidak menghasilkan output |
| `debugview.png` | Firebase Analytics DebugView menampilkan event `beta_feedback_sent` (build 1.0) |
| `crashlytic.png` | Crashlytics menampilkan non-fatal `TelemetryService.simulateNonFatalError` (build 1.0) |

Untuk backup, `06_device_verification.txt` memuat perbandingan `pkgFlags`: aplikasi ini tanpa `ALLOW_BACKUP`, sedangkan `com.android.settings` memilikinya. Bukti utama tetap `aapt` pada `02_manifest_hardening.txt`.

## Cara Mengambil Ulang

Gunakan **dummy key** `AIzaTEST-ONLY-DO-NOT-USE`. Jangan pernah memakai API key asli di screenshot atau dokumen.

### 1. Siapkan debug build

```bash
cd /path/ke/week5_offline_notes
flutter build apk --debug
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

`run-as` hanya bekerja pada build yang debuggable. Build release tidak bisa dipakai untuk langkah ini.

### 2. Secure storage

1. Buka aplikasi, masuk ke **Settings**.
2. Pada **Google Gemini API Key**, isi `AIzaTEST-ONLY-DO-NOT-USE`, lalu tekan **Simpan**. Tunggu snackbar "API Key berhasil disimpan!" dan subtitle berubah menjadi "Sudah terkonfigurasi (Tersimpan aman)".
3. Cek file yang dibuat:

```bash
adb shell run-as com.example.week5_offline_notes ls -la shared_prefs
```

Pada `flutter_secure_storage` 11.x, file yang muncul:

- `FlutterSecureStorage.xml` berisi data terenkripsi, termasuk `ai_api_key`;
- `FlutterSecureKeyStorage.xml` berisi wrapped AES key;
- `FlutterSecureStorageConfiguration:FlutterSecureStorage.xml` berisi penanda algoritma.

4. Tampilkan data terenkripsi:

```bash
adb shell run-as com.example.week5_offline_notes cat shared_prefs/FlutterSecureStorage.xml
```

Jika `FlutterSecureStorage.xml` belum ada, berarti belum ada nilai yang berhasil ditulis. Periksa langkah 2, lalu jalankan:

```bash
adb logcat -d | grep -i "FlutterSecureStorage"
```

Yang harus terlihat: key `ai_api_key` ada (dengan prefix internal plugin) dan nilainya ciphertext/base64, bukan `AIzaTEST-ONLY-DO-NOT-USE` plaintext.

### 3. Backup dan izin

`dumpsys package` tidak mencetak baris `allowBackup`; status backup terlihat dari flag `ALLOW_BACKUP` di `pkgFlags`. Pada aplikasi ini flag tersebut tidak ada:

```bash
adb shell dumpsys package com.example.week5_offline_notes | grep -iE "pkgFlags"
```

Pembanding dengan backup aktif:

```bash
adb shell dumpsys package com.android.settings | grep -iE "pkgFlags"
```

Untuk izin iklan, perintah ini harus tidak menghasilkan output:

```bash
adb shell dumpsys package com.example.week5_offline_notes | grep -iE "AD_ID|ACCESS_ADSERVICES"
```

### 4. Analytics

```bash
adb shell setprop debug.firebase.analytics.app com.example.week5_offline_notes
adb shell am force-stop com.example.week5_offline_notes
```

Buka aplikasi, tekan **Send Beta Feedback Event**, lalu buka **Analytics > DebugView**.

### 5. Crashlytics

Tekan **Simulate Non-Fatal Error**, tutup aplikasi sepenuhnya, buka lagi, tunggu 1 sampai 5 menit, lalu cek issue non-fatal di Crashlytics.

## Aturan Redaksi

- Jangan tampilkan API key asli, email, nomor telepon, token, atau isi catatan pribadi.
- Gunakan catatan uji seperti "Catatan uji keamanan" dan dummy key di atas.
- Redaksi device ID dan alamat email jika muncul di terminal.
- Jangan mengunggah file keystore, `key.properties`, atau `google-services.json` ke folder ini.

## Setelah Selesai

Hapus dummy key dari Settings (simpan kosong). Untuk memasang kembali build release:

```bash
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

Build release ditandatangani dengan debug key pada iterasi ini, sehingga dapat menggantikan debug build di perangkat yang sama. Untuk produksi, lihat R-01 di `docs/risk-register.md`.
