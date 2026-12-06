# Risk Register - Offline Notes v1.1.0+3

**Tanggal:** 6 Desember 2026
**Pemilik:** Mahasiswa 244107020028
**Keputusan keseluruhan:** Lanjutkan beta internal dengan risiko residual yang dicatat. Perbaiki R-01 (debug signing) sebelum distribusi produksi.

## 1. Skala Risiko

| Komponen | Low | Medium | High |
|---|---|---|---|
| **Likelihood** | Butuh kondisi khusus atau akses tidak umum | Mungkin terjadi pada skenario normal | Hampir pasti atau otomatis terjadi |
| **Impact** | Tidak ada data sensitif, dampak terbatas | Data internal atau gangguan terbatas | Data pribadi, kredensial, atau integritas aplikasi |

Matriks: Low x Low/Low = Low; kombinasi Medium = Medium; High x High = High. Kombinasi yang meragukan dinaikkan satu tingkat (fail safe).

## 2. Risiko Residual

| ID | Risiko | L | I | Residual | Keputusan | Justifikasi | Kontrol kompensasi | Review |
|---|---|---|---|---|---|---|---|---|
| R-01 | Release ditandatangani debug key | Medium | High | **High** | **Accept (beta only)** | Scope yang disetujui tidak mencakup penggantian signing key. Distribusi hanya ke tester internal. | Akses App Distribution dibatasi; tidak dipublikasikan ke Play Store. | Sebelum produksi |
| R-02 | Database SQLite tidak terenkripsi | Medium | Medium | **Medium** | **Accept** | Migrasi SQLCipher membutuhkan perubahan skema, key management, dan regresi besar. | Sandbox Android, FBE OS, backup dimatikan, tidak ada izin storage eksternal. | Iterasi berikutnya |
| R-03 | Tanpa certificate pinning | Low | Medium | **Low** | **Accept** | Domain Gemini/jsonplaceholder bukan milik aplikasi; pinning menimbulkan risiko rotasi dan lockout. | HTTPS, cleartext diblokir, hanya system CA. | Jika backend sendiri ditambahkan |
| R-04 | Tanpa `FLAG_SECURE` | Medium | Medium | **Medium** | **Accept** | `FLAG_SECURE` global memblokir screenshot yang sah dan dokumentasi. | Pengguna mengendalikan kapan screenshot diambil; tidak ada data di notifikasi. | Iterasi berikutnya, per layar |
| R-05 | Isi catatan dikirim ke Gemini | Medium | Medium | **Medium** | **Accept** | Pengiriman hanya saat pengguna menekan tombol; API key diisi pengguna; tidak ada pengiriman otomatis. | Tidak ada isi catatan di Analytics/Crashlytics; pengguna dapat menghapus API key. | Iterasi berikutnya, consent |
| R-06 | Firebase API key publik di repo/riwayat | Low | Medium | **Low** | **Accept + restrict** | Firebase API key adalah public client identifier, bukan secret server. | Batasi key ke package + SHA-1 di Google Cloud Console; App Check jika perlu. | Manual, sebelum produksi |
| R-07 | Dependency tertinggal versi | Low | Medium | **Low** | **Monitor** | Upgrade major (`go_router` 14 ke 18) membutuhkan regresi routing terpisah. | `pubspec.lock` di-pin; review `flutter pub outdated` berkala. | Bulanan |
| R-08 | DWARF engine tidak di-strip | Low | Low | **Low** | **Accept** | Obfuscation Dart sudah aktif; DWARF yang tersisa berasal dari engine, bukan logika aplikasi. | Symbol file Dart disimpan; build release tidak memuat source aplikasi. | Saat upgrade Flutter |
| R-09 | Perangkat rooted dapat membaca sandbox | Medium | High | **High** | **Accept (OS-level)** | Aplikasi tidak dapat menjamin keamanan pada OS yang dikompromikan. | FBE, sandbox, backup dimatikan, tidak ada secret jangka panjang di binary. | Berkelanjutan |
| R-10 | Prompt injection dari isi catatan | Low | Medium | **Low** | **Accept** | Output model diperlakukan sebagai teks, tidak ada tool execution atau akses data lain. | Prompt dibatasi; output dibersihkan dari pola draft; tidak ada aksi otomatis. | Berkelanjutan |
| R-11 | Penyalahgunaan kuota Gemini | Medium | Medium | **Medium** | **Transfer** | Kuota dan pembatasan menjadi tanggung jawab Google Cloud dan pemilik API key. | Key disimpan di secure storage; pengguna dapat menghapusnya; tidak ada key bersama di aplikasi. | Berkelanjutan |
| R-12 | Retensi data Firebase Analytics | Low | Medium | **Low** | **Accept + configure** | Event yang dikirim non-sensitif; retensi dapat diatur di console. | Sanitasi parameter; ad-ID/SSAID dimatikan; event tanpa isi catatan. | Manual, sebelum produksi |
| R-13 | Tidak ada backend auth/otorisasi | N/A | N/A | **N/A** | **Accept** | Aplikasi lokal tanpa login; sync hanya simulasi. Tidak ada IDOR yang dapat diuji. | Tidak ada endpoint data pengguna. | Jika backend ditambahkan |

## 3. Risiko yang Sudah Dimitigasi

| ID | Risiko | Kontrol | Status |
|---|---|---|---|
| M-01 | Backup mengekstrak database/prefs | `allowBackup=false`, `fullBackupContent=false`, data extraction rules | Fixed |
| M-02 | Advertising ID/SSAID dikumpulkan | Permission dihapus, metadata collection false | Fixed |
| M-03 | Log membocorkan token/PII | `kDebugMode` gate + redaksi | Fixed |
| M-04 | Secure storage tidak teruji | `SecureKeyStore` + 6 test | Fixed |
| M-05 | Cleartext/TLS policy implisit | Network security config + `usesCleartextTraffic=false` | Fixed |
| M-06 | Artefak mudah dibongkar | `--obfuscate --split-debug-info` | Fixed |
| M-07 | Secret hardcoded | Secret scanner + test + `.gitignore` | Fixed |

## 4. Rencana Tindak Lanjut

| Prioritas | Tindakan | Target |
|---|---|---|
| P1 | Ganti debug signing dengan upload/release keystore dan Play App Signing | Sebelum produksi |
| P1 | Batasi Firebase Android API key ke package + SHA-1 | Segera (manual) |
| P2 | Tambahkan dialog consent AI dan bagian Data & Privacy | Iterasi berikutnya |
| P2 | Terapkan `FLAG_SECURE` pada layar detail catatan | Iterasi berikutnya |
| P2 | Enkripsi database dengan SQLCipher | Iterasi berikutnya |
| P3 | Review dan upgrade dependency major | Bulanan |
| P3 | Dokumentasikan retensi Analytics dan aktifkan App Check jika perlu | Sebelum produksi |

## 5. Sign-off

Saya telah meninjau temuan, menerima risiko residual yang tercantum, dan memahami bahwa R-01 wajib diperbaiki sebelum distribusi produksi.

```text
Nama      : Mahasiswa 244107020028
Tanggal   : 6 Desember 2026
Keputusan : Lanjutkan beta internal, dengan catatan risiko di atas.
```
