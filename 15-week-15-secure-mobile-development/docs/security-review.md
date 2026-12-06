# Security Review - Offline Notes v1.1.0+3

**Tanggal:** 6 Desember 2026
**Ruang lingkup:** Android release build, kode Dart, konfigurasi Gradle/manifest, dependency, dan artefak rilis.
**Referensi:** OWASP Mobile Top 10 (2024), MASVS, dan codelab Week 15.

## 1. Ringkasan Eksekutif

Enam perbaikan nyata diterapkan dan diverifikasi:

1. Backup dan device transfer dimatikan.
2. Izin Advertising ID dihapus dan koleksi ad-ID/SSAID dimatikan.
3. Log rilis digerbangi dan diredaksi.
4. Secure storage diabstraksikan dan diuji.
5. Kebijakan cleartext/TLS dibuat eksplisit.
6. Artefak rilis diobfuscate dengan symbol file terpisah.

Lima risiko diterima secara sadar dan didokumentasikan: debug signing, database SQLite tanpa enkripsi, tanpa certificate pinning, tanpa `FLAG_SECURE`, dan pengiriman isi catatan ke Gemini tanpa layar consent khusus. Tidak ada temuan Severity 1 yang terbuka.

**Status quality gate:** `dart format` 0 perubahan, `flutter analyze --fatal-infos` 0 issue, `flutter test` **51/51 lulus**, APK/AAB release berhasil dibangun.

## 2. Metodologi

1. **Inventory:** aset, endpoint, penyimpanan, izin, dan dependency.
2. **Static review:** kode Dart, `AndroidManifest.xml`, resource XML, Gradle, dan `.gitignore`.
3. **Build inspection:** `aapt dump permissions`, `aapt dump xmltree`, dan dump resource XML dari APK release.
4. **Automated verification:** unit test, widget test, test konfigurasi Android, dan secret scanner.
5. **Dependency review:** `flutter pub outdated`.
6. **Dynamic testing:** build debug dipasang pada TECNO LG7n (Android 16). Yang diperiksa: isi secure storage, flag backup, izin iklan, event Analytics, dan non-fatal Crashlytics. Bukti ada di `screenshots/`.

Lingkungan: Flutter `3.50.2`, Dart `3.14.2`, AGP `9.3.1`, Gradle `9.5.0`, Kotlin `2.4.20`, target Android Flutter default (API 36), `applicationId` `com.example.week5_offline_notes`.

## 3. Tabel Temuan

| ID | Temuan | Severity | Status |
|---|---|---|---|
| SEC-001 | Backup perangkat mengaktifkan ekstraksi database dan preferensi | High | Fixed |
| SEC-002 | Advertising ID dan SSAID dikumpulkan melalui Firebase Analytics | Medium | Fixed |
| SEC-003 | Log rilis tidak digerbangi dan mencatat exception mentah | Medium | Fixed |
| SEC-004 | Akses secure storage tersebar dan tidak teruji | Medium | Fixed |
| SEC-005 | Kebijakan cleartext/TLS implisit | Low | Fixed |
| SEC-006 | Artefak rilis tidak diobfuscate | Medium | Fixed |
| SEC-007 | Artefak rilis ditandatangani dengan debug key | High | Accepted (beta internal) |
| SEC-008 | Database catatan SQLite tidak terenkripsi | Medium | Accepted |
| SEC-009 | Firebase API key berada di repository dan riwayat Git | Low | Accepted + manual restriction |
| SEC-010 | Certificate pinning tidak diterapkan | Low | Accepted |
| SEC-011 | Tidak ada `FLAG_SECURE` pada layar catatan | Medium | Accepted |
| SEC-012 | Isi catatan dikirim ke Gemini tanpa layar consent khusus | Medium | Accepted |
| SEC-013 | Beberapa dependency langsung tertinggal versi | Low | Monitor |
| SEC-014 | Tidak ada backend autentikasi/otorisasi | N/A | Informational |

## 4. Detail Temuan

### SEC-001 - Backup perangkat mengaktifkan ekstraksi data

**Evidence sebelum:** APK release tidak memiliki atribut `allowBackup`, `fullBackupContent`, atau `dataExtractionRules`. Default Android adalah backup aktif, sehingga database `offline_notes.db` dan `SharedPreferences` dapat ikut cloud backup atau device transfer.

**Impact:** Catatan pribadi dan preferensi dapat diekstrak dari backup, terutama pada perangkat yang tidak terenkripsi penuh atau backup yang disimpan di layanan pihak ketiga.

**Likelihood:** Medium. **Severity:** High (M8 Security Misconfiguration, M9 Insecure Data Storage).

**Mitigasi:** `android:allowBackup="false"`, `android:fullBackupContent="false"`, dan `android:dataExtractionRules="@xml/data_extraction_rules"` yang mengecualikan `root`, `file`, `database`, `sharedpref`, dan `external` untuk cloud backup maupun device transfer.

**Verifikasi:**
- `screenshots/02_manifest_hardening.txt` menunjukkan `allowBackup=0x0`, `fullBackupContent=0x0`, dan resource `data_extraction_rules` berisi exclude untuk semua domain.
- `test/security/android_hardening_test.dart` gagal jika atribut atau isi XML dihapus.

**Status:** Fixed.

---

### SEC-002 - Advertising ID dan SSAID dikumpulkan

**Evidence sebelum:** `aapt dump permissions` pada APK release menunjukkan `com.google.android.gms.permission.AD_ID`, `android.permission.ACCESS_ADSERVICES_AD_ID`, dan `android.permission.ACCESS_ADSERVICES_ATTRIBUTION`. Izin ini dibawa oleh Firebase Analytics, bukan dibutuhkan oleh fitur catatan.

**Impact:** Pengumpulan identifier iklan memperluas data pribadi yang dikirim ke Firebase dan tidak sesuai prinsip data minimization untuk aplikasi catatan lokal.

**Likelihood:** High (otomatis aktif). **Severity:** Medium (M6 Inadequate Privacy Controls).

**Mitigasi:** Tiga izin dihapus dengan `tools:node="remove"` pada manifest aplikasi. Metadata `google_analytics_adid_collection_enabled=false` dan `google_analytics_ssaid_collection_enabled=false` ditambahkan. Analytics tetap aktif untuk event non-sensitif.

**Verifikasi:**
- `screenshots/02_manifest_hardening.txt` menunjukkan izin AD_ID/ADSERVICES sudah tidak ada, sementara `INTERNET`, `ACCESS_NETWORK_STATE`, dan `WAKE_LOCK` tetap ada.
- `test/security/android_hardening_test.dart` menjaga konfigurasi ini.

**Status:** Fixed. Catatan: efek runtime perlu dikonfirmasi pada perangkat; verifikasi statis menunjukkan permission sudah hilang dari merged manifest.

---

### SEC-003 - Log rilis tidak digerbangi dan tidak diredaksi

**Evidence sebelum:** `TelemetryService` memanggil `developer.log` tanpa `kDebugMode`, meneruskan objek exception mentah, dan mencetak event beserta parameternya. Jika pesan exception memuat API key, bearer token, email, atau nomor telepon, nilai itu dapat muncul di logcat.

**Impact:** Kebocoran kredensial atau data pribadi ke log perangkat, bug report, atau alat debugging.

**Likelihood:** Medium. **Severity:** Medium (M1 Improper Credential Usage, M6 Inadequate Privacy Controls).

**Mitigasi:**
- Semua logging melalui `_debugLog`, yang hanya aktif saat `kDebugMode`.
- `redactSensitiveText` menghapus Google API key (`AIza...`), header `x-goog-api-key`, bearer token, email, dan nomor telepon Indonesia sebelum logging.
- Objek exception tidak lagi diteruskan sebagai parameter `error` ke `developer.log`; hanya pesan yang sudah diredaksi dan stack trace.

**Verifikasi:**
- Lima test redaksi di `test/unit/telemetry_service_test.dart` lulus.
- `flutter test` total 51 test lulus.
- Build release tidak memiliki logika `developer.log` yang aktif karena `kDebugMode` bernilai `false` pada release.

**Status:** Fixed.

---

### SEC-004 - Akses secure storage tersebar dan tidak teruji

**Evidence sebelum:** `GeminiAiService` langsung memakai `FlutterSecureStorage` dan membuat instance default di dalam constructor. Tidak ada abstraksi, tidak ada test, dan kebijakan cipher tidak eksplisit.

**Impact:** Sulit mengganti implementasi, sulit menguji, dan rawan regresi jika plugin berubah. Bukan kebocoran langsung, tetapi melemahkan maintainability kontrol keamanan.

**Likelihood:** Medium. **Severity:** Medium (M1 Improper Credential Usage, M9 Insecure Data Storage).

**Mitigasi:**
- Interface `SecureKeyStore` di `lib/domain/secure_key_store.dart`.
- Implementasi `FlutterSecureKeyStore` di `lib/data/security/flutter_secure_key_store.dart` dengan `AndroidOptions` eksplisit: RSA-OAEP SHA-256 untuk key wrapping dan AES-GCM untuk data.
- `GeminiAiService` sekarang menerima `SecureKeyStore` dan menyimpan nilai yang sudah di-trim. Nilai kosong menghapus key.
- Nama key `ai_api_key` dan namespace tidak diubah agar key yang sudah tersimpan tetap terbaca.

**Verifikasi:**
- Enam test di `test/unit/secure_key_store_test.dart` lulus: simpan, baca, hapus, `hasValue`, trim, clear, dan gagal aman saat key tidak ada.
- Static review memastikan tidak ada akses `SharedPreferences` untuk API key.

**Status:** Fixed. Catatan penting: default `flutter_secure_storage` 11.2.0 sebenarnya sudah kuat. Perbaikan ini terutama membuat kebijakan eksplisit, terpusat, dan teruji, bukan menambal kebocoran yang sudah terbukti.

---

### SEC-005 - Kebijakan cleartext/TLS implisit

**Evidence sebelum:** Manifest tidak memiliki `networkSecurityConfig` atau `usesCleartextTraffic`. Pada targetSdk modern cleartext sudah diblokir secara default, tetapi tidak ada kebijakan eksplisit yang dapat diaudit.

**Impact:** Risiko regresi jika targetSdk diturunkan atau konfigurasi jaringan berubah; tidak ada bukti tertulis bahwa cleartext ditolak.

**Likelihood:** Low. **Severity:** Low (M5 Insecure Communication).

**Mitigasi:** `network_security_config.xml` dengan `cleartextTrafficPermitted="false"` dan hanya `system` CA. Manifest menetapkan `usesCleartextTraffic="false"` dan `networkSecurityConfig`.

**Verifikasi:**
- Dump resource APK di `screenshots/02_manifest_hardening.txt` menunjukkan `cleartextTrafficPermitted=0x0` dan `src="system"`.
- `test/security/android_hardening_test.dart` menjaga konfigurasi.

**Status:** Fixed (defense in depth).

---

### SEC-006 - Artefak rilis tidak diobfuscate

**Evidence sebelum:** Build release menggunakan perintah biasa tanpa `--obfuscate` dan tanpa `--split-debug-info`. Nama kelas/fungsi Dart dan symbol debug lebih mudah dibaca.

**Impact:** Reverse engineering lebih mudah; memperbesar peluang modifikasi dan pemahaman alur internal.

**Likelihood:** Medium. **Severity:** Medium (M7 Insufficient Binary Protections).

**Mitigasi:** `tool/build_release.sh` membangun AAB dan APK dengan `--obfuscate --split-debug-info=build/symbols`. Symbol file disimpan untuk simbolisasi stack trace.

**Verifikasi:**
- `screenshots/03_release_artifacts.txt` mencatat AAB/APK dan tiga symbol file (arm, arm64, x64).
- AAB SHA-256: `105e7338d936ff0bc2aeca00a3589cd87e2cbfc7d011a357ed816c9e1f958f9f`.
- APK SHA-256: `b647f7f516abf0a1bb4282d8234b373cca9adce62413ff086a627065df720cee`.
- Build memunculkan peringatan bahwa ELF engine masih memuat DWARF. Ini dicatat sebagai risiko residual: obfuscation Dart berhasil, tetapi symbol engine tidak sepenuhnya di-strip.

**Status:** Fixed untuk kode Dart; residual risk untuk DWARF engine.

---

### SEC-007 - Artefak rilis ditandatangani dengan debug key

**Evidence:** `android/app/build.gradle.kts` masih menggunakan `signingConfig = signingConfigs.getByName("debug")`.

**Impact:** Siapa pun yang memiliki debug keystore umum dapat menandatangani update yang dipercaya oleh instalasi sebelumnya. Tidak layak untuk distribusi publik.

**Likelihood:** Medium. **Severity:** High (M7 Insufficient Binary Protections, M8 Security Misconfiguration).

**Mitigasi yang disarankan:** Buat upload/release keystore, simpan di luar repository, gunakan Play App Signing untuk produksi, dan rotasi jika debug key pernah dipakai untuk distribusi publik.

**Keputusan:** **Accepted** untuk beta internal. Belum diubah pada iterasi ini karena scope yang disetujui dan karena mengganti signing key memaksa uninstall/reinstall pada perangkat tester. Wajib diperbaiki sebelum produksi.

**Status:** Accepted, open.

---

### SEC-008 - Database catatan SQLite tidak terenkripsi

**Evidence:** `lib/data/local/db.dart` membuat `offline_notes.db` tanpa SQLCipher. Isi catatan tersimpan sebagai teks biasa di dalam sandbox aplikasi.

**Impact:** Pada perangkat rooted atau malware dengan akses sandbox, isi catatan dapat dibaca. Backup sudah dimatikan, sehingga jalur ekstraksi utama berkurang.

**Likelihood:** Medium. **Severity:** Medium (M9 Insecure Data Storage).

**Mitigasi yang ada:** Sandbox Android, file-based encryption OS, backup dimatikan, dan tidak ada izin storage eksternal.

**Keputusan:** **Accepted** untuk iterasi ini. SQLCipher membutuhkan migrasi database, pengelolaan key tambahan, dan pengujian regresi yang lebih besar. Rekomendasi: implementasikan `sqflite_sqlcipher` dengan key di secure storage pada iterasi berikutnya.

**Status:** Accepted, open.

---

### SEC-009 - Firebase API key di repository dan riwayat Git

**Evidence:** `lib/firebase_options.dart` memuat empat nilai `AIza...` dan sudah masuk riwayat commit week 14. `google-services.json` juga memuat API key yang sama.

**Impact:** Firebase API key adalah **public client identifier**, bukan rahasia server. Dampak utama adalah penyalahgunaan kuota atau biaya jika tidak dibatasi, bukan akses ke data pengguna.

**Likelihood:** Low. **Severity:** Low (M1 Improper Credential Usage).

**Mitigasi:**
- Dokumentasikan bahwa key bersifat publik.
- Batasi key di Google Cloud Console ke package `com.example.week5_offline_notes` dan SHA-1 signing certificate.
- Aktifkan App Check jika backend Firebase dipakai untuk operasi sensitif.
- Secret scanner (`tool/check_secrets.sh`) memisahkan pola private key/token dari Firebase client key.

**Keputusan:** **Accepted + manual restriction.** Tidak ada rotasi karena key publik dan konfigurasi masih dipakai build; rotasi tetap opsi jika terjadi penyalahgunaan.

**Status:** Accepted, manual step pending.

---

### SEC-010 - Certificate pinning tidak diterapkan

**Evidence:** `GeminiAiService` dan `PostsSyncService` memakai `Dio` dengan HTTPS default, tanpa `SecurityContext` atau pin.

**Impact:** MITM dengan CA yang dipercaya sistem dapat memantau trafik. Namun, pinning pada domain pihak ketiga (`generativelanguage.googleapis.com`, `jsonplaceholder.typicode.com`) membawa risiko operasional besar saat sertifikat berganti.

**Likelihood:** Low. **Severity:** Low (M5 Insecure Communication).

**Keputusan:** **Accepted.** System CA store + HTTPS + cleartext diblokir dianggap proporsional. Jika backend sendiri ditambahkan, pinning dengan backup pin dan rotasi wajib dipertimbangkan.

**Status:** Accepted.

---

### SEC-011 - Tidak ada `FLAG_SECURE`

**Evidence:** `MainActivity` tidak menetapkan `WindowManager.LayoutParams.FLAG_SECURE`.

**Impact:** Screenshot dan preview di task switcher dapat menampilkan isi catatan.

**Likelihood:** Medium. **Severity:** Medium (M6 Inadequate Privacy Controls).

**Keputusan:** **Accepted** untuk iterasi ini. `FLAG_SECURE` global akan memblokir screenshot yang dibutuhkan untuk dokumentasi dan mengurangi kegunaan aplikasi catatan. Rekomendasi: terapkan hanya pada layar detail catatan melalui platform channel, bukan seluruh aplikasi.

**Status:** Accepted.

---

### SEC-012 - Isi catatan dikirim ke Gemini tanpa layar consent khusus

**Evidence:** `NoteDetailPage._summarize` mengirim `title` dan `body` ke `GeminiAiService.summarizeNote`, yang mengirim prompt ke `generativelanguage.googleapis.com`. Tidak ada dialog konfirmasi atau pemberitahuan alur data.

**Impact:** Pengguna mungkin tidak menyadari isi catatan dikirim ke pihak ketiga. Ini adalah risiko privasi, bukan kebocoran teknis.

**Likelihood:** Medium. **Severity:** Medium (M6 Inadequate Privacy Controls).

**Mitigasi yang ada:** Pengiriman hanya terjadi saat pengguna menekan tombol, bukan otomatis. API key diisi sendiri oleh pengguna di Settings. Tidak ada isi catatan yang dikirim ke Analytics/Crashlytics.

**Keputusan:** **Accepted** untuk iterasi ini karena scope yang disetujui tidak mencakup perubahan UI. Rekomendasi: tambahkan dialog consent satu kali dan bagian "Data & Privacy" di Settings pada iterasi berikutnya.

**Status:** Accepted.

---

### SEC-013 - Dependency tertinggal versi

**Evidence:** `flutter pub outdated` menunjukkan `go_router` 14.8.1 (tersedia 18.1.5), `flutter_riverpod` 3.4.3 (3.5.0), `sqflite` 2.4.4 (2.4.6), dan beberapa transitive. Tidak ada advisory keamanan yang teridentifikasi pada sesi ini.

**Impact:** Risiko supply chain jangka panjang dan kehilangan patch.

**Likelihood:** Low. **Severity:** Low (M2 Inadequate Supply Chain Security).

**Keputusan:** **Monitor.** Upgrade major (terutama `go_router` 14 ke 18) membutuhkan perubahan routing dan regresi terpisah. Versi di-pin di `pubspec.lock`; review berkala direkomendasikan.

**Status:** Accepted, monitor.

---

### SEC-014 - Tidak ada backend autentikasi/otorisasi

**Evidence:** `SyncService.syncNotes` hanya simulasi (`Future.delayed` + `markAllSynced`). Tidak ada endpoint login, token, atau IDOR.

**Impact:** M3 (Insecure Authentication/Authorization) dan M4 (Insufficient Input/Output Validation) pada sisi server tidak berlaku saat ini.

**Keputusan:** **Informational.** Jika backend nyata ditambahkan, threat model dan review ini harus diperbarui.

**Status:** N/A.

## 5. Verifikasi

```text
$ dart format --output=none --set-exit-if-changed .
Formatted 41 files (0 changed)                       PASS

$ flutter analyze --fatal-infos
No issues found!                                     PASS

$ flutter test
+51: All tests passed!                               PASS

$ ./tool/build_release.sh
Built app-release.aab (56.5MB)                       PASS
Built app-release.apk (55.9MB)                       PASS
Symbol files: arm, arm64, x64                        PASS

$ aapt dump permissions app-release.apk
Tidak ada AD_ID / ACCESS_ADSERVICES_*                PASS

$ aapt dump xmltree app-release.apk AndroidManifest.xml
allowBackup=false, fullBackupContent=false,
usesCleartextTraffic=false, networkSecurityConfig,
dataExtractionRules                                  PASS

$ adb shell run-as com.example.week5_offline_notes cat shared_prefs/FlutterSecureStorage.xml
ai_api_key = ciphertext, bukan plaintext             PASS

$ adb shell dumpsys package com.example.week5_offline_notes | grep pkgFlags
Tanpa ALLOW_BACKUP; pembanding memilikinya           PASS

$ adb shell dumpsys package com.example.week5_offline_notes | grep -iE "AD_ID|ACCESS_ADSERVICES"
Tidak ada output                                     PASS
```

Bukti statis: `screenshots/01_quality_gates.txt`, `02_manifest_hardening.txt`, `03_release_artifacts.txt`, `04_secrets_scan.txt`, `05_repo_secret_scan.txt`.

Bukti perangkat: `screenshots/06_device_verification.txt`, `secure.png`, `secure-storage.png`, `allow_backup.png`, `adid.png`, `debugview.png`, `crashlytic.png`.

## 6. Keterbatasan

- Pengujian perangkat hanya pada satu perangkat (TECNO LG7n, Android 16) dengan build debug; belum diuji pada perangkat atau vendor lain.
- Tidak ada pengujian pada perangkat rooted atau emulator dengan MobSF.
- iOS tidak dibangun atau diuji.
- Analytics tetap mengirim event setelah izin ad-ID dihapus (DebugView), tetapi koleksi ad-ID sendiri tidak diukur secara langsung.
- Peringatan DWARF pada ELF engine belum dihilangkan.
- Tidak ada backend, sehingga M3/M4 server-side tidak dapat diuji.
