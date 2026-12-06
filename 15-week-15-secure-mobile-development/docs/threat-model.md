# Threat Model - Offline Notes v1.1.0+3

**Aplikasi:** Offline Notes (`com.example.week5_offline_notes`)
**Tanggal:** 6 Desember 2026
**Metode:** OWASP Mobile Top 10 (2024), empat pertanyaan threat modeling, dan inspeksi kode/konfigurasi/build nyata.

## 1. Ruang Lingkup

Yang dinilai:

- kode Dart di `lib/` (penyimpanan, jaringan, telemetri, AI);
- konfigurasi Android (`AndroidManifest.xml`, resource XML, Gradle);
- artefak rilis APK/AAB dan dependency;
- alur data lokal ke Gemini API dan Firebase.

Di luar ruang lingkup:

- backend server (aplikasi ini tidak memiliki backend autentikasi);
- iOS (hanya Android yang dibangun dan diuji);
- keamanan perangkat fisik dan OS di luar kontrol aplikasi;
- Google Gemini dan Firebase sebagai pihak ketiga (hanya konfigurasi klien yang dinilai).

## 2. Aset yang Dilindungi

| ID | Aset | Klasifikasi | Lokasi | Dampak jika bocor/berubah |
|---|---|---|---|---|
| A1 | Isi catatan pengguna | Confidential | `offline_notes.db` (SQLite) | Kebocoran catatan pribadi, kehilangan integritas data |
| A2 | Gemini API key | Restricted | `flutter_secure_storage` (Keystore) | Penyalahgunaan kuota/biaya atas nama pengguna |
| A3 | Prompt AI berisi judul dan isi catatan | Confidential | Transit HTTPS ke `generativelanguage.googleapis.com` | Kebocoran isi catatan ke pihak ketiga |
| A4 | Telemetri Crashlytics/Analytics | Internal | Firebase | Profil penggunaan, versi, model perangkat |
| A5 | Cache postingan publik | Public | `cached_posts` (SQLite) | Rendah, data sudah publik |
| A6 | Konfigurasi Firebase dan API key klien | Public identifier | `firebase_options.dart`, `google-services.json` | Penyalahgunaan kuota jika tidak dibatasi |
| A7 | Artefak rilis dan kunci signing | Restricted | `build/`, keystore lokal | Modifikasi aplikasi, pembaruan palsu |
| A8 | Preferensi lokal | Internal | `SharedPreferences` | Profil perilaku ringan (`dark_mode`, `last_opened_at`) |
| A9 | Backup perangkat | Confidential | Cloud/device transfer | Ekstraksi database dan preferensi |

## 3. Aktor dan Kemampuan

| Aktor | Kemampuan | Motivasi |
|---|---|---|
| Penyerang dengan akses fisik | Membuka device, mencoba backup, membaca layar | Mencuri catatan atau token |
| Malware/rooted device | Membaca sandbox aplikasi, memodifikasi proses | Ekstraksi data, pencurian kredensial |
| Penyerang jaringan | MITM pada Wi-Fi publik, DNS spoofing | Intersepsi isi catatan atau API key |
| Pihak ketiga | Menerima data AI/telemetri | Sesuai kebijakan layanan masing-masing |
| Penyerang supply chain | Dependency atau tool yang dikompromikan | Eksekusi kode, pencurian data |
| Reverse engineer | Membongkar APK/AAB | Memahami logika, mencari rahasia |

## 4. Alur Data dan Trust Boundary

```text
[Pengguna]
   |
   v
[UI Flutter] --(catatan lokal)--> [SQLite sandbox] --(backup?)--> [Cloud/Transfer]
   |
   |--(tekan "Ringkas dengan AI")--> [HTTPS + system CA] --> [Gemini API]
   |
   |--(event sanitized / error)--> [Firebase Crashlytics + Analytics]

[APK/AAB] --(dibangun dari)--> [Gradle + dependency] --> [Perangkat]
```

Batas kepercayaan utama:

1. Perangkat tidak dipercaya penuh. Sandbox dan enkripsi OS adalah kontrol utama.
2. Gemini dan Firebase adalah pihak ketiga. Data yang dikirim harus minimal dan disengaja.
3. APK dapat dibongkar. Tidak ada rahasia jangka panjang yang boleh ditanam di binary.

## 5. Kebutuhan dan Asumsi

- Aplikasi tidak memiliki login, backend, atau sinkronisasi nyata. `SyncService` hanya simulasi.
- Catatan disimpan lokal dan hanya dikirim ke Gemini saat pengguna menekan tombol ringkas.
- API key Gemini diisi pengguna dan disimpan di secure storage.
- Firebase Analytics hanya menerima event non-sensitif yang telah disanitasi.
- build rilis saat ini ditandatangani dengan debug key untuk beta internal (lihat risk register).

## 6. Tabel Ancaman

Skala: **Likelihood** dan **Impact** = Low / Medium / High. **Initial risk** = kombinasi keduanya sebelum hardening.

| ID | Aset | Ancaman | Jalur serangan | Kontrol yang ada | L | I | Risiko awal |
|---|---|---|---|---|---|---|---|
| T1 | A1, A9 | Backup mengekstrak database dan preferensi | `adb backup`, cloud backup, device transfer | Sandbox OS, full-disk encryption | Medium | High | **High** |
| T2 | A1 | Database SQLite dibaca pada device rooted | Akses root ke sandbox aplikasi | Sandbox, FBE, backup dimatikan | Medium | High | **High** |
| T3 | A2 | API key dibaca dari penyimpanan | SharedPreferences/file plaintext | `flutter_secure_storage` + Keystore | Low | High | Medium |
| T4 | A2, A3 | API key/isi catatan bocor ke log | `developer.log`, logcat, crash report | Redaksi parameter telemetri | Medium | High | **High** |
| T5 | A3 | Intersepsi isi catatan saat ringkasan AI | MITM, HTTP cleartext, CA palsu | HTTPS, validasi sertifikat default | Low | High | Medium |
| T6 | A4 | Pengumpulan data berlebihan | Advertising ID, SSAID, event sensitif | Sanitasi parameter, minimisasi | Medium | Medium | Medium |
| T7 | A7 | APK dibongkar/dimodifikasi | Reverse engineering, patching | Obfuscation, split debug info, R8 | Medium | Medium | Medium |
| T8 | A7 | Artefak ditandatangani kunci uji | Distribusi dengan debug key | Tidak ada (diterima untuk beta) | Medium | High | **High** |
| T9 | A6 | API key Firebase disalahgunakan | Kuota/penagihan, pemakaian dari app lain | API key publik, belum dibatasi | Low | Medium | Medium |
| T10 | A1 | Prompt injection dari isi catatan | Catatan berisi instruksi untuk model | Prompt dibatasi, output dibersihkan sebagian | Low | Medium | Low |
| T11 | A1 | Screenshot/recents menampilkan catatan | Screenshot, task switcher | Tidak ada `FLAG_SECURE` | Medium | Medium | Medium |
| T12 | A1 | Input berbahaya pada pencarian | SQL injection melalui query | Query parameterized + escape `LIKE` | Low | High | Low |
| T13 | A1, A4 | Dependency rentan | Supply chain | Versi dipin, `pub outdated` ditinjau | Low | Medium | Low |
| T14 | A1 | Akses objek tanpa otorisasi | IDOR | Tidak ada backend/IDOR | N/A | N/A | N/A |

## 7. Prioritas

Prioritas perbaikan didasarkan pada risiko awal dan biaya perubahan:

1. **T1, T4, T8** (High): backup, log, signing.
2. **T3, T5, T6, T7** (Medium): secure storage, TLS policy, ad-ID, obfuscation.
3. **T2, T9, T11, T13** (Medium/Low): enkripsi database, pembatasan API key, `FLAG_SECURE`, dependency review.

Hasil implementasi dan risiko residual dicatat di `security-review.md` dan `risk-register.md`.
