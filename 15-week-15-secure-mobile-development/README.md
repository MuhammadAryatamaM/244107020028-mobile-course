# Week 15 - Secure Mobile Development

## Tujuan

- Memetakan risiko aplikasi Flutter ke OWASP Mobile Top 10 (2024).
- Menyimpan API key dengan secure storage yang dikelola sistem operasi.
- Mengelola secrets tanpa menanamkannya di kode sumber atau riwayat Git.
- Menerapkan hardening pada komunikasi jaringan dan build release.
- Melakukan privacy review, data minimization, dan menyusun risk register.
- Menguji perbaikan dengan test negatif dan bukti build, bukan asumsi.

---

## Fitur Utama

- Abstraksi `SecureKeyStore` di atas Android Keystore untuk Gemini API key.
- Log rilis digerbangi `kDebugMode` dan diredaksi sebelum ditulis.
- Backup, cloud backup, dan device transfer dimatikan.
- Izin Advertising ID dihapus dan koleksi ad-ID/SSAID dimatikan.
- Cleartext traffic ditolak; hanya system CA yang dipercaya.
- Secret scanner, test anti-hardcoded-secret, dan `.gitignore` untuk material signing.
- AAB dan APK rilis dibangun dengan obfuscation dan symbol file terpisah.

---

## Hasil yang Dicapai

### 1. Secure storage untuk API key

Akses `flutter_secure_storage` dipusatkan pada satu abstraksi agar mudah diuji dan diganti. Nama key `ai_api_key` dan namespace tidak diubah supaya key yang sudah tersimpan pada versi sebelumnya tetap terbaca.

```dart
abstract interface class SecureKeyStore {
  Future<String?> read();
  Future<void> write(String value);
  Future<void> delete();
  Future<bool> hasValue();
}
```

```dart
class FlutterSecureKeyStore implements SecureKeyStore {
  static const String storageKey = 'ai_api_key';

  static const AndroidOptions androidOptions = AndroidOptions(
    resetOnError: true,
    migrateOnAlgorithmChange: true,
    keyCipherAlgorithm:
        KeyCipherAlgorithm.RSA_ECB_OAEPwithSHA_256andMGF1Padding,
    storageCipherAlgorithm: StorageCipherAlgorithm.AES_GCM_NoPadding,
  );

  final FlutterSecureStorage _storage;

  FlutterSecureKeyStore({FlutterSecureStorage? storage})
    : _storage =
          storage ?? const FlutterSecureStorage(aOptions: androidOptions);
}
```

`GeminiAiService` sekarang menerima `SecureKeyStore`, memangkas spasi pada nilai, dan menghapus key jika input kosong. Enam unit test mencakup simpan, baca, hapus, `hasValue`, trim, dan kegagalan saat key tidak ada.

### 2. Redaksi dan gating log rilis

Seluruh logging melewati `_debugLog` yang hanya aktif pada debug build. Nilai sensitif dihapus sebelum ditulis, dan objek exception mentah tidak lagi diteruskan ke `developer.log`.

```dart
static String redactSensitiveText(String input) {
  return input
      .replaceAllMapped(
        _googleKeyHeaderPattern,
        (match) => '${match.group(1)}[REDACTED]',
      )
      .replaceAll(_googleApiKeyPattern, '[REDACTED_API_KEY]')
      .replaceAllMapped(
        _bearerTokenPattern,
        (match) => 'Bearer [REDACTED]',
      )
      .replaceAll(_emailPattern, '[REDACTED_EMAIL]')
      .replaceAll(_phonePattern, '[REDACTED_PHONE]');
}

static void _debugLog(String message, {StackTrace? stackTrace}) {
  if (kDebugMode) {
    developer.log(message, name: 'TelemetryService', stackTrace: stackTrace);
  }
}
```

Pola yang diredaksi: Google API key (`AIza...`), header `x-goog-api-key`, bearer token, email, dan nomor telepon Indonesia.

### 3. Backup dan data extraction dimatikan

Manifest menetapkan backup nonaktif dan memakai aturan ekstraksi data untuk cloud backup maupun device transfer.

```xml
<application
    android:allowBackup="false"
    android:fullBackupContent="false"
    android:dataExtractionRules="@xml/data_extraction_rules"
    android:usesCleartextTraffic="false"
    android:networkSecurityConfig="@xml/network_security_config">
```

```xml
<data-extraction-rules>
    <cloud-backup>
        <exclude domain="root" path="." />
        <exclude domain="file" path="." />
        <exclude domain="database" path="." />
        <exclude domain="sharedpref" path="." />
        <exclude domain="external" path="." />
    </cloud-backup>
    <device-transfer>
        <exclude domain="root" path="." />
        <exclude domain="file" path="." />
        <exclude domain="database" path="." />
        <exclude domain="sharedpref" path="." />
        <exclude domain="external" path="." />
    </device-transfer>
</data-extraction-rules>
```

### 4. Advertising ID dan SSAID dihapus

Firebase Analytics membawa izin advertising ID secara default. Izin tersebut dihapus dari merged manifest karena tidak dibutuhkan oleh aplikasi catatan.

```xml
<uses-permission
    android:name="com.google.android.gms.permission.AD_ID"
    tools:node="remove" />
<uses-permission
    android:name="android.permission.ACCESS_ADSERVICES_ATTRIBUTION"
    tools:node="remove" />
<uses-permission
    android:name="android.permission.ACCESS_ADSERVICES_AD_ID"
    tools:node="remove" />

<meta-data
    android:name="google_analytics_adid_collection_enabled"
    android:value="false" />
<meta-data
    android:name="google_analytics_ssaid_collection_enabled"
    android:value="false" />
```

Analytics tetap aktif untuk event non-sensitif, tanpa identifier iklan.

### 5. Kebijakan jaringan eksplisit

Cleartext ditolak dan aplikasi hanya mempercayai CA sistem. Pinning tidak diterapkan pada domain pihak ketiga karena risiko rotasi sertifikat; keputusan ini dicatat di risk register.

```xml
<network-security-config>
    <base-config cleartextTrafficPermitted="false">
        <trust-anchors>
            <certificates src="system" />
        </trust-anchors>
    </base-config>
</network-security-config>
```

### 6. Higiene secrets

Material signing dan konfigurasi lokal tidak di-commit:

```gitignore
.env
.env.*
*.jks
*.keystore
*.p12
*.pem
key.properties
android/key.properties
```

Dua lapis pemeriksaan ditambahkan:

- `test/security/no_hardcoded_secrets_test.dart` memindai `lib/` untuk private key, token GitHub/Slack/AWS, dan Google API key. File `firebase_options.dart` dikecualikan karena berisi public client identifier, bukan secret server.
- `tool/check_secrets.sh` memindai `lib/`, `test/`, `android/`, dan `pubspec.yaml`.

### 7. Build rilis terobfuscate

`tool/build_release.sh` membangun AAB dan APK dengan `--obfuscate` dan `--split-debug-info=build/symbols`, lalu mencetak ukuran dan SHA-256.

```bash
flutter build appbundle --release \
  --obfuscate \
  --split-debug-info=build/symbols

flutter build apk --release \
  --obfuscate \
  --split-debug-info=build/symbols
```

| Artefak | Ukuran | SHA-256 |
| :--- | :--- | :--- |
| `app-release.aab` | 56.5 MB | `105e7338d936ff0bc2aeca00a3589cd87e2cbfc7d011a357ed816c9e1f958f9f` |
| `app-release.apk` | 55.9 MB | `b647f7f516abf0a1bb4282d8234b373cca9adce62413ff086a627065df720cee` |

Symbol Dart yang dihasilkan: `app.android-arm.symbols`, `app.android-arm64.symbols`, dan `app.android-x64.symbols`.

### Ringkasan sebelum dan sesudah

| Area | Sebelum | Sesudah | Bukti |
| :--- | :--- | :--- | :--- |
| Backup | Default Android aktif | `allowBackup=false` + data extraction rules | `screenshots/02_manifest_hardening.txt`, `screenshots/allow_backup.png` |
| Advertising ID | Tiga izin ikut ter-merge | Izin dihapus, ad-ID/SSAID dimatikan | `screenshots/02_manifest_hardening.txt`, `screenshots/adid.png` |
| Log | `developer.log` tanpa gate, exception mentah | Gate `kDebugMode` + redaksi | `test/unit/telemetry_service_test.dart` |
| Secure storage | Akses langsung, tanpa test | `SecureKeyStore` + 6 test | `test/unit/secure_key_store_test.dart`, `screenshots/secure.png`, `screenshots/secure-storage.png` |
| Jaringan | Kebijakan implisit | Cleartext ditolak, system CA saja | `screenshots/02_manifest_hardening.txt` |
| Build | Tanpa obfuscation | `--obfuscate` + symbol terpisah | `screenshots/03_release_artifacts.txt` |
| Telemetri | Belum diverifikasi di perangkat | Event dan non-fatal tercatat | `screenshots/debugview.png`, `screenshots/crashlytic.png` |

### Bukti perangkat

Diuji pada TECNO LG7n, Android 16. Secure storage, backup, dan izin diperiksa pada build debug `1.1.0+3`. DebugView dan Crashlytics diambil dari build `1.0` (5 Des) sebagai bukti pipeline telemetri; event dan non-fatal yang sama masih ada pada build sekarang.

<div align="center">

| Secure storage (Settings) | Secure storage (XML) |
| :---: | :---: |
| <img src="screenshots/secure.png" width="320"> | <img src="screenshots/secure-storage.png" width="480"> |
| Status "Sudah terkonfigurasi (Tersimpan aman)" | `ai_api_key` tersimpan sebagai ciphertext |

| Backup | Advertising ID |
| :---: | :---: |
| <img src="screenshots/allow_backup.png" width="480"> | <img src="screenshots/adid.png" width="480"> |
| `grep ALLOW_BACKUP` tidak menghasilkan output | `grep AD_ID` tidak menghasilkan output |

| Analytics DebugView | Crashlytics |
| :---: | :---: |
| <img src="screenshots/debugview.png" width="480"> | <img src="screenshots/crashlytic.png" width="480"> |
| Event `beta_feedback_sent` tetap terkirim (build 1.0) | Non-fatal `simulateNonFatalError` tercatat (build 1.0) |

</div>

`allow_backup.png` menunjukkan hasil kosong karena flag `ALLOW_BACKUP` tidak ada. Perbandingan flag dan detail perangkat ada di `screenshots/06_device_verification.txt`; bukti utama tetap `aapt` di `screenshots/02_manifest_hardening.txt`.

---

## AI Challenge

Prompt yang dipakai (konteks sudah disamarkan, tanpa token, email, atau isi catatan):

```text
Peran: reviewer keamanan aplikasi mobile.
Konteks: aplikasi Flutter dengan catatan lokal SQLite, Gemini API key milik pengguna
di flutter_secure_storage, Firebase Crashlytics/Analytics, Dio HTTPS, tanpa backend.
Tugas: petakan kode dan konfigurasi Android ke OWASP Mobile Top 10 (2024).
Untuk setiap temuan, berikan kategori, alasan, dampak, bukti yang perlu diperiksa,
dan langkah verifikasi. Tandai ketidakpastian. Jangan mengarang API atau perilaku paket.

Kode (disamarkan): potongan AndroidManifest.xml, TelemetryService, GeminiAiService,
dan build.gradle.kts tanpa nilai sensitif.
```

### Temuan AI yang diterima setelah verifikasi

| Temuan | Verifikasi | Tindakan |
| :--- | :--- | :--- |
| Backup perangkat aktif secara default | Manifest rilis tidak punya `allowBackup`; dicek dengan `aapt` | `allowBackup=false`, `fullBackupContent=false`, data extraction rules |
| Firebase membawa izin Advertising ID | `aapt dump permissions` menunjukkan `AD_ID` dan `ACCESS_ADSERVICES_*` | Izin dihapus, ad-ID/SSAID dimatikan |
| Log rilis mencatat exception mentah | Source review `TelemetryService` | Gate `kDebugMode` + `redactSensitiveText` |
| Akses secure storage tersebar | Source review `GeminiAiService` | Abstraksi `SecureKeyStore` + 6 test |
| Kebijakan jaringan implisit | Manifest tidak punya `networkSecurityConfig` | Cleartext ditolak, system CA saja |
| Artefak rilis tanpa obfuscation | Perintah build sebelumnya tanpa `--obfuscate` | `tool/build_release.sh` + symbol file |
| Release memakai debug key | `android/app/build.gradle.kts` | Dicatat sebagai risiko R-01 |

### Temuan AI yang ditolak atau dikoreksi

| Klaim AI | Koreksi | Bukti |
| :--- | :--- | :--- |
| APK rilis tidak punya izin `INTERNET` | Salah. Izin sudah ditambahkan plugin Firebase | `aapt dump permissions` |
| `flutter_secure_storage` default tidak aman | Tidak akurat untuk 11.2.0; default sudah RSA-OAEP + AES-GCM | Source package dan dokumentasi versi |
| Pin sertifikat Google dan jsonplaceholder | Ditolak. Domain bukan milik aplikasi dan rotasi pin berisiko memutus pengguna | Keputusan R-03 |
| Enkripsi database dengan SQLCipher sekarang | Ditunda. Butuh migrasi skema, key management, dan regresi besar | Keputusan R-02 |
| `FLAG_SECURE` global | Ditunda. Memblokir screenshot yang sah dan di luar scope UI | Keputusan R-04 |

### Checklist verifikasi AI

- Temuan merujuk kode yang benar-benar ada pada versi saat ini: ya, dicek langsung di source dan manifest.
- False positive: izin `INTERNET` dan klaim keamanan default `flutter_secure_storage`.
- False negative yang ditambahkan sendiri: certificate pinning, `FLAG_SECURE`, dan consent AI.
- Rekomendasi masih berlaku untuk versi paket: dicek pada `flutter_secure_storage` 11.2.0.
- Risiko baru dari perbaikan: rotasi pin dan migrasi SQLCipher, keduanya dicatat di risk register.
- Bukti pendukung: 51 test, `aapt`, build AAB/APK, dan secret scan.

### Refactoring yang dipilih

Perbaikan berprioritas tinggi yang di-refactor adalah akses API key dan penulisan log:

- `GeminiAiService` tidak lagi membuat `FlutterSecureStorage` sendiri. Akses dipindah ke `SecureKeyStore`, dengan nama key `ai_api_key` yang dipertahankan agar data lama tetap terbaca.
- `TelemetryService` memakai satu helper `_debugLog` dan `redactSensitiveText`, sehingga tidak ada lagi `developer.log` tanpa gate.

Verifikasi: `test/unit/secure_key_store_test.dart` (6 test) dan lima test redaksi di `test/unit/telemetry_service_test.dart` lulus. Total suite menjadi 51 test.

### Keputusan akhir

Enam perbaikan diterapkan dan diverifikasi dengan test, `aapt`, dan build rilis. Lima risiko diterima secara eksplisit: debug signing, SQLite tanpa enkripsi, tanpa pinning, tanpa `FLAG_SECURE`, dan consent AI. Tidak ada temuan Severity 1 yang dibiarkan terbuka.

---

## Verifikasi & Quality Assurance

```text
$ dart format --output=none --set-exit-if-changed .
Formatted 41 files (0 changed)                 -> PASS

$ flutter analyze --fatal-infos
No issues found!                               -> PASS

$ flutter test
+51: All tests passed!                         -> PASS
```

Pemeriksaan APK release dengan `aapt`:

```text
allowBackup=false
fullBackupContent=false
usesCleartextTraffic=false
networkSecurityConfig=@xml/network_security_config
dataExtractionRules=@xml/data_extraction_rules
```

Izin `AD_ID`, `ACCESS_ADSERVICES_AD_ID`, dan `ACCESS_ADSERVICES_ATTRIBUTION` tidak lagi muncul pada hasil `aapt dump permissions`. Izin `INTERNET`, `ACCESS_NETWORK_STATE`, dan `WAKE_LOCK` tetap ada.

Pengujian pada perangkat TECNO LG7n (Android 16):

| Pemeriksaan | Hasil | Bukti |
| :--- | :--- | :--- |
| Secure storage | `ai_api_key` tersimpan sebagai ciphertext, bukan plaintext | `screenshots/secure.png`, `screenshots/secure-storage.png` |
| Backup | `ALLOW_BACKUP` tidak ada pada `pkgFlags`; pembanding `com.android.settings` memilikinya | `screenshots/allow_backup.png`, `screenshots/06_device_verification.txt` |
| Advertising ID | `AD_ID` dan `ACCESS_ADSERVICES_*` tidak ditemukan | `screenshots/adid.png`, `screenshots/06_device_verification.txt` |
| Analytics | Event `beta_feedback_sent` muncul di DebugView (build 1.0) | `screenshots/debugview.png` |
| Crashlytics | Non-fatal `simulateNonFatalError` tercatat (build 1.0) | `screenshots/crashlytic.png` |

Test keamanan yang dapat dijalankan tanpa perangkat:

```bash
flutter test test/unit/secure_key_store_test.dart
flutter test test/unit/telemetry_service_test.dart
flutter test test/security/android_hardening_test.dart
flutter test test/security/no_hardcoded_secrets_test.dart
```

Bukti terminal lengkap tersedia di `screenshots/01_quality_gates.txt` sampai `screenshots/06_device_verification.txt`. Bukti layar perangkat ada pada `secure.png`, `secure-storage.png`, `allow_backup.png`, `adid.png`, `debugview.png`, dan `crashlytic.png`.

---

## Dokumentasi

- [Threat Model](docs/threat-model.md)
- [Security Review](docs/security-review.md)
- [Risk Register](docs/risk-register.md)
- [Screenshot dan Bukti](screenshots/README.md)
