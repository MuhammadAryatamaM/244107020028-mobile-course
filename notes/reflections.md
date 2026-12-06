[Week 1](#week-1--mobile-development-ecosystem--flutter-refresh) | [Week 2](#week-2--declarative-ui--responsive-design) | [Week 3](#week-3-navigation--state-management) | [Week 4](#week-4-networking--rest-api) | [Week 5](#week-5-local-storage--offline-first) | [Week 6](#week-6-authentication-security--fcm) | [Week 7](#week-7-clean-architecture) | [Week 9](#week-9-ai-assisted-development--vibe-coding) | [Week 10](#week-10-ai-feature-integration) | [Week 11](#week-11-performance-optimization) | [Week 12](#week-12-testing--quality-assurance) | [Week 13](#week-13-cicd--automation) | [Week 14](#week-14-deployment--monitoring) | [Week 15](#week-15-secure-mobile-development)

# Week 1:  Mobile Development Ecosystem & Flutter Refresh

## Kapan native lebih tepat dipilih daripada cross-platform?
- Aplikasi memang hanya ditargetkan ke platform itu 
-  Membutuhkan performa maksimal
- Membutuhkan integrasi alat hardware-specific

## Bagaimana perubahan state berhubungan dengan widget tree dan UI deklaratif?

UI dideklarasikan sebagai fungsi dari state menggunakan widget tree. Ketika state berubah, Flutter membangun ulang bagian widget tree yang terpengaruh dengan state yang baru. Flutter membandingkan widget tree lama dan baru, lalu memperbarui UI di layar hanya pada bagian yang berubah.

## Mengapa commit kecil dengan pesan jelas bermanfaat bagi pekerjaan tim dan portfolio?

Karena akan jelas perubahan tertentu itu memengaruhi file yang mana, memudahkan tim/orang lain untuk membaca atau mencari perubahan. Commit yang rapi juga menunjukkan profesionalisme untuk portfolio. Commit file banyak dengan pesan ambigu/tidak jelas akan menyulitkan tim, misalnya saat debugging.

# Week 2:  Declarative UI & Responsive Design

## Apa perbedaan cara berpikir imperative dan declarative saat membangun UI?

Imperative fokus pada langkah-langkah bagaimana memanipulasi UI secara manual, mencari elemennya lalu memberikan perintah satu per satu untuk mengubah warna atau teksnya setiap kali terjadi aksi. Declarative fokus mendeskripsikan seperti apa bentuk UI berdasarkan kondisi state saat ini, cukup memperbarui variabel datanya saja, dan framework menggambar ulang seluruh tampilan agar sesuai dengan kondisi data yang baru. 

## Kapan Expanded membantu dan kapan penggunaannya justru menghasilkan layout error?

Expanded membantu saat butuh responsitivas (most of the time berhasil), tapi kadang bisa overflow jika elemen expandednya ke kanan tapi elemennya punya fixed height, membuatnya tidak bisa kemana-mana. Expanded juga bisa menghasilkan error jika ditaruh di elemen yang size nya tak hingga karena Expanded mengambil sisa ruang yang ada

## Bagaimana breakpoint dan theme memengaruhi pengalaman pengguna?

Breakpoint mengatur kapan suatu elemen bisa berubah layoutnya bergantung pada ukuran atau orientasi layar, misal jika layar lebar bisa muat 2 kolom, maka layar sempit tidak bisa dipaksa untuk muat 2 kolom, lebih baik 1 kolom. Theme juga berpengaruh ke preferensi user nyamannya bagaimana (light/dark) dan overall design UI juga

## Apa yang Anda verifikasi dari rekomendasi AI setelah tugas inti selesai?

Semua fitur berjalan dengan normal, tidak ada yang error, dan yang ditanyakan terjawab dengan baik seperti aksesibilitasnya, responsivitas, layout, dll

# Week 3: Navigation & State Management

## Kapan setState masih cukup, dan kapan state harus naik ke Riverpod?

`setState` cukup untuk mengelola state yang bersifat lokal, sementara, dan hanya relevan untuk UI di satu layar tersebut (misalnya untuk mengontrol jalannya animasi, menyembunyikan/menampilkan menu dropdown, atau menyimpan isian karakter sementara pada TextField). Riverpod cocok jika menjadi global, ketika data tersebut mulai dibutuhkan oleh layar/halaman lain, memiliki logika bisnis yang rumit, atau ketika ingin datanya tetap aman tersimpan di memori meskipun pengguna sudah menavigasi keluar dan kembali lagi ke halaman tersebut di lain waktu

## Apa perbedaan context.go dan context.push, dan kapan masing-masing tepat digunakan?

`context.go` membuang tumpukan lama dan membentuk struktur halaman baru sesuai rutenya, digunakan untuk berpindah antar Tab menu utama atau forward paksa pengguna ke layar Login agar mereka tidak bisa menekan tombol Back

`context.push` meminjam halaman baru dan sekadar menumpuk di atas layar saat ini, digunakan untuk alur pendalaman, misal dari halaman "Daftar Produk" ke halaman "Detail Produk", dimana wajib ada tombol Back agar pengguna bisa kembali ke halaman asal

## Bagaimana AsyncValue mencegah bug dibanding tiga boolean terpisah?

Riverpod memaksa data hanya bisa berada di satu kondisi pasti dalam satu waktu, jika ia berubah menjadi Error, maka Loading otomatis musnah di detik itu juga, sehingga mustahil terjadi bentrok tampilan di aplikasi

## Bagian mana dari hasil AI yang Anda perbaiki, dan mengapa?

Di menu utama (provider dan page), tidak ada yang diubah karena sesuai dengan prompt. Hanya bagian test yang error, dan diperbaiki karena itu

# Week 4: Networking & REST API

## Mengapa UI dilarang memanggil Dio langsung? Apa yang rusak jika aturan ini dilanggar?

Memanggil Dio secara langsung dari UI melanggar prinsip Separation of Concerns (SoC) dan arsitektur Clean Code, membuat UI terikat dengan mekanisme pengambilan data. Jika aturan dilanggar, UI akan menjadi sulit diuji karena memerlukan HTTP client langsung di komponen tampilan, kode menjadi sulit dipelihara akibat logika bisnis berserakan di widget, dan aplikasi menjadi kaku di mana perubahan endpoint, header API, atau migrasi library HTTP di masa depan akan memaksa untuk merombak kode di seluruh file UI aplikasi

## Kapan pagination client-side cukup, dan kapan harus mengandalkan pagination server (_page/_limit)?

- Pagination Client-Side artinya download semua data, baru menampilkannya misal 20 demi 20 di aplikasi. Cukup kalau data bersifat statis dan berukuran kecil.                                                                                          
- Pagination Server-Sidea artinya meminta data dari database server sesuai yang dilihat pengguna misal hanya 10 item. Wajib jika data berpotensi tumbuh tanpa batas (ribuan hingga jutaan)                             

## Bagaimana exception repository berubah menjadi AsyncError tanpa try/catch di setiap widget? Kapan try/catch eksplisit tetap dibutuhkan?

Saat mengembalikan sebuah Future di dalam method `build()` milik AsyncNotifier maupun FutureProvider, Riverpod sudah ada try/catch-nya sendiri. Ketika fetchPosts() melempar error jaringan, Riverpod akan menangkapnya dan otomatis menghentikan status Loading, lalu mengubah state menjadi tipe AsyncError. Di UI, pakai `.when(error: ...)` untuk menanganinya. Gunakan try/catch eksplisit saat mutasi data dari aksi user (tambah/edit/hapus/refresh manual) yang berada di luar `build()` Riverpod

## Bagian mana dari hasil AI yang Anda perbaiki, dan mengapa?

Tidak ada yang diperbaiki

# Week 5: Local Storage & Offline First

## Mengapa daftar catatan tidak boleh disimpan di SharedPreferences? Apa yang rusak jika aturan ini dilanggar?

SharedPreferences hanya untuk key-value sederhana (boolean, string), bukan untuk data terstruktur dengan relasi dan query

## Kapan cache-first cukup, dan kapan Anda membutuhkan strategi lain (misalnya network-first untuk data harga real-time)?

Cache-first untuk data yang toleran terhadap stale (posts, catatan) karena UX lebih penting dari freshness. Network-first untuk data yang harus real-time (harga, stok, saldo) karena menampilkan data lama bisa membuat kerugian atau keputusan salah

## Bagaimana dirty flag berubah menjadi antrean sync tanpa memblokir UI? Kapan antrean terpisah (tabel outbox) menjadi perlu?

Setiap operasi tulis langsung update SQLite + set `dirty = 1`, lalu `syncNotes()` dijalankan async di background untuk upload semua dirty records. Tabel outbox terpisah diperlukan ketika butuh retry per-item, tracking status (pending/sent/failed), atau urutan upload

## Bagian mana dari rekomendasi AI yang Anda tolak, dan mengapa?

Tidak ada

# Week 6: Authentication, Security & FCM

## Mengapa refresh token tidak boleh disimpan di SharedPreferences? Apa risikonya bila bocor?

SharedPreferences menyimpan data dalam bentuk plaintext tanpa enkripsi sehingga rentan diakses oleh malware atau perangkat root. Risikonya, peretas dapat mencuri token tersebut untuk mengambil sesi login pengguna secara permanen

## Apa yang rusak bila onTokenRefresh diabaikan selama satu semester perkuliahan?

Token FCM di backend menjadi expired,  menyebabkan pengiriman push notification gagal total sehingga mahasiswa tidak akan menerima informasi atau pengumuman kampus sepanjang semester

## Kapan memakai topik dan kapan memakai token perangkat? Beri contoh pesan kampus untuk masing-masing.

- Topik (Broadcast): Digunakan untuk informasi umum ke grup pengguna. Contoh: "Pengumuman: Seluruh kegiatan perkuliahan ditiadakan pada hari libur nasional."

- Token Perangkat (Personal): Digunakan untuk notifikasi spesifik ke satu mahasiswa. Contoh: "Pengajuan revisi skripsi Anda (#101) telah disetujui oleh Dosen Pembimbing."

## Bagian mana dari draf AI yang Anda tolak atau perbaiki, dan mengapa?

Tidak ada

# Week 7: Clean Architecture

## Mengapa interface repository harus tinggal di domain, bukan di data? Apa yang rusak bila dibalik?

Karena domain mendefinisikan "kontrak bisnis", data hanya implementasi. Kalau dibalik, domain bergantung pada detail implementasi (Dio, SQLite, Firebase), jadinya tidak bisa test mock dan tidak bisa ganti data source tanpa ubah domain

## Kapan use case benar-benar dibutuhkan, dan kapan repository langsung ke notifier sudah cukup?

Use case wajib kalau ada gabungan lebih dari 1 repo, validasi bisnis, atau logika reusable (contoh: LoginUseCase = login + simpan token + kirim FCM). CRUD sederhana 1 repo 1 operasi → repository → notifier sudah cukup (seperti GetAnnouncementsUseCase yang cuma delegasi ke repo)

## Apa biaya over-engineering (use case per CRUD satu-baris) bagi tim kecil? Kapan biayanya sepadan?

Use case per CRUD satu baris menambah boilerplate ~3 file per operasi, memperlambat delivery tim kecil tanpa manfaat. Biayanya sepadan saat logika bisnis tumbuh (validasi, transaksi, multi-repo) atau tim butuh untuk parallel development.

## Bagian mana dari usulan AI yang Anda tolak atau sederhanakan, dan mengapa?

Tidak ada yang ditolak, hanya memperbaiki setelahnya (seperti kesalahan format import) karena secara logika masih bekerja

# Week 8: Mid Project Review & Code Review

## Apa beda LGTM buta dengan approve yang bertanggung jawab? Apa risikonya bagi tim?

LGTM buta menilai dari permukaan (compile, CI hijau, diff dibaca sekilas), sedangkan approve yang bertanggung jawab menyatakan properti yang benar-benar diverifikasi beserta residual risk yang belum diuji. Risikonya bagi tim: "approve" kehilangan nilai informasi sehingga bug senyap bergeser ke produksi, biaya perbaikan membengkak, kepemilikan jadi kabur, dan utang test menumpuk tanpa disadari.

## Kapan komentar wajib berstatus request changes, dan kapan cukup saran?

Request changes wajib saat defect-nya senyap/permanen/makin mahal diperbaiki nanti — data & auth, kontrak yang berbohong, invariant arsitektur yang mengikat, klaim tanpa bukti, atau perilaku kritis yang berubah tanpa test regresi. Cukup saran untuk hal yang murah dan aman diubah belakangan: style, penamaan, penempatan file, alternatif desain yang sama valid, serta masalah pra-ada di luar perubahan PR ini.

## Bagian mana dari review AI yang Anda tolak atau sederhanakan, dan mengapa?

Tidak ada

## Satu hal konkret yang Anda perbaiki setelah review sejawat — apa dampaknya?

Mengubah review dari opini menjadi bukti, ada artefak yang bisa diverifikasi (diff + test repro)

# Week 9: AI-assisted Development / Vibe Coding

## Satu halusinasi AI apa yang Anda temukan dan bagaimana membuktikannya?

AI berasumsi bahwa `StateProvider` masih didukung dan tersedia di dependensi project (`flutter_riverpod: ^3.4.3`), padahal tidak. Saat `flutter test`, error `build: lib/domain/search_notes_use_case.dart: Error: Method not found: 'StateProvider'`.

## Prompt mana yang paling membantu dan apa yang Anda ubah?

`"Review kode search Flutter ini sebagai senior dev. Konteks: feature-first (presentation->domain<-data), Riverpod, SQLite + Dio. Fokus: kebenaran, arsitektur, test. Abaikan style. Beri 3 temuan + level blocker/saran + alasan."`. Diubah Keamanan SQL, debounce saat Search, dan buat test NotesPage langsung daripada widget palsu

## Satu refactor apa yang Anda lakukan pada kode AI?

Memecah UI menjadi `NotesAppBar`, `NotesSearchBar`, dan `NotesEmptyState`, tiap widget fokus pada satu tanggung jawab

## Keputusan terima/tolak mana yang paling sulit?

Menolak saran AI untuk mem-mock konfigurasi global go_router pada widget test karena menjalankan `MaterialApp.router(routerConfig: goRouter)` tampak lebih "realistis" dan end-to-end karena menggunakan router bawaan app

# Week 10: AI Feature Integration

## Fitur AI mana yang Anda integrasikan dan mengapa?

AI Note Summarizer menggunakan Google Gemini API karena relevan dengan offline notes. Pengguna dengan banyak catatan panjang dapat ringkasan dalam beberapa detik tanpa mengubah catatan aslinya

## Bagaimana Anda melindungi privasi pengguna saat menggunakan AI API?

- API Key tidak di-hardcode ke dalam kode, tapi diatur melalui setting dan disimpan di `flutter_secure_storage`
- Tidak ada data pribadi atau metadata pengguna yang dikirim ke AI
- Hanya teks catatan yang secara eksplisit ditekan tombol "Ringkas" oleh user yang dikirim ke API

## Fallback apa yang Anda sediakan jika layanan AI error?

- Jika catatan kosong, validasi lokal  memberi tahu user tanpa membuang kuota
- Jika API key belum diisi, user diarahkan ke dialog pengaturan API key
- Jika terjadi error jaringan, limit kuota, atau server AI down, exception ditangani dengan menampilkan pesan peringatan tanpa membuat aplikasi freeze
- Aplikasi tetap berfungsi secara lokal sesuai prinsip offline-first

## Satu hal yang Anda pelajari tentang UX fitur AI di mobile?

Fitur AI di  mobile perlu penanganan feedback visual yang jelas (status loading terpisah, disabling tombol saat proses berjalan untuk mencegah multi-request, kontainer output mudah dibedakan dari isi catatan asli). Fitur AI harus bersifat opsional dan tidak boleh memblokir interaksi inti aplikasi saat offline

# Week 11: Performance Optimization

## Optimasi mana yang memberikan dampak terbesar dan mengapa?

Riverpod `select` + `Consumer` terisolasi di `NotesAppBar` dan pembungkusan item list dengan `RepaintBoundary`. Rebuild awalnya seluruh struktur header (Switch offline, judul, tombol aksi) dikunci hanya pada elemen badge kecil. `RepaintBoundary` juga mencegah GPU membuat ulang canvas saat daftar catatan digulirkan cepat, menjaga animasi tetap mulus pada 60 FPS (16,67 ms).

## Bagaimana Anda memverifikasi bahwa optimasi benar-benar bekerja (bukan placebo)?

Menggunakan Flutter DevTools dalam mode `--profile`
1. Membaca Timeline & Flame Chart pada tab Performance untuk melihat frame merah/kuning tidak muncul saat scrolling dan penambahan catatan
2. Memeriksa tab Memory untuk memastikan tidak ada alokasi objek yang menumpuk 
3. `flutter analyze` dan `flutter test` pass semua

## Trade-off apa yang Anda hadapi (misalnya kompleksitas kode vs performa)?

Pemisahan widget dan penggunaan selector granular (`provider.select(...)`) membuat widget tree memiliki lebih banyak baris kode. Namun, trade-off ini sepadan karena mencegah UI thread terbebani oleh render berulang.

## Kapan sebaiknya optimasi premature dihindari?

Saat struktur data masih sangat kecil atau fitur masih dalam tahap awal. Menerapkan pembungkus kompleks setiap widget kecil dapat menambah overhead alokasi layer memori GPU.

# Week 12: Testing & Quality Assurance

## Bug apa yang paling mungkin terlewat tanpa pengujian yang Anda tulis?

Bug pada edge cases dan deserialisasi data null, seperti saat `fromMap()` menerima map kosong atau field yang hilang. Tanpa pengujian unit, deserialisasi seperti ini rentan memicu `TypeError` atau crash saat runtime jika database SQLite mengembalikan baris yang tidak lengkap. Selain itu, bug interaksi pencarian—seperti query dengan spasi berlebih atau debounce yang gagal dibersihkan saat menekan tombol clear akan sangat mudah lolos tanpa widget test otomatis.

## Bagian mana yang perlu fake, dan bagaimana fake itu membuat pengujian lebih konsisten?

Bagian akses data atau persistensi database (`NoteRepositoryInterface`). Dengan membuat `FakeNoteRepository`, kita tidak bergantung pada SQLite sungguhan yang membutuhkan native FFI, sistem berkas, atau state database yang tertinggal dari pengujian sebelumnya. Fake repository membuat pengujian berjalan deterministik, cepat, dan memungkinkan simulasi skenario kegagalan koneksi yang sulit direproduksi di database nyata.

## Apa perbedaan nilai yang diberikan pengujian widget dan pengujian integrasi pada fitur Anda?

- Pengujian Widget (`test/widget/`): Memberikan verifikasi cepat dan terisolasi pada level komponen UI, memastikan elemen seperti `NotesAppBar`, `NotesSearchBar`, `NotesEmptyState`, dan reaksi input teks bekerja sesuai aturan desain tanpa perlu meluncurkan seluruh lifecycle aplikasi.
- Pengujian Integrasi (`integration_test/`): Memberikan jaminan tingkat tinggi bahwa seluruh komponen yang berbeda (routing navigasi, state management Riverpod, repository, dan interaksi layar nyata) dapat berkolaborasi dengan benar dalam satu alur di lingkungan perangkat target. Widget test menjamin bahwa komponen dibuat dengan benar, sedangkan integration test menjamin bahwa seluruh sistem bekerja bersama dengan benar.

# Week 13: CI/CD & Automation

## Masalah apa yang ditemukan otomatis sebelum perubahan di-merge?

1. Inkonsistensi indentasi dan trailing comma yang langsung ditolak oleh perintah `dart format --set-exit-if-changed`.
2. Penggunaan variabel yang tidak terpakai, deklarasi tipe yang tidak aman, atau aturan konvensi Dart yang terlewatkan (warning yang ditangkap sebagai kegagalan build oleh flag `--fatal-infos` pada `flutter analyze`).
3. Kerusakan pada logika bisnis pencarian catatan atau rendering UI yang langsung memicu kegagalan build pada tahap `flutter test` sebelum perubahan sempat masuk ke branch utama.

## Informasi apa yang Anda butuhkan untuk menyelidiki build yang gagal?

1. Nama Step & Exit Code Pipeline (apakah gagal pada saat format, static analysis, unit test, atau build APK/AAB).
2. Console Stack Trace (baris kode spesifik dan nama file yang memicu error).
3. Pesan commit, commit hash (SHA), branch pengirim, serta versi Flutter SDK/Java JDK yang digunakan pada runner GitHub Actions.

## Bagian mana yang masih perlu persetujuan atau pemeriksaan manual sebelum rilis?

1. Keputusan akhir untuk merilis versi baru ke pengguna publik di Google Play Store atau App Store melalui review manual.
2. Tampilan visual di berbagai ukuran layar fisik asli serta nuansa interaksi sentuhan nyata yang tidak dapat diuji sepenuhnya oleh pipeline otomatis.
3. Penandatanganan aplikasi dengan kunci privat produksi dan pembaruan dokumen Release Notes / changelog untuk pengguna.

# Week 14: Deployment & Monitoring

## Bukti apa yang diperlukan sebelum memperluas distribusi beta?

1. Pipeline CI/CD lulus 100% tanpa kompromi (`dart format` rapi, `flutter analyze` 0 issues, dan seluruh suite unit/widget test lulus).
2. Tingkat *Crash-Free Users* mencapai minimal 99.5% dan *Crash-Free Sessions* minimal 99.9% pada grup penguji internal selama periode observasi minimal 48 jam.
3. Tidak ada insiden Severity 1 (seperti aplikasi crash loop saat startup, data catatan pengguna terhapus/korup, atau freezing pada UI utama).
4. Sistem telemetri dan crash monitoring terbukti aktif menerima laporan error dan event analitik tanpa kebocoran data pribadi (PII).

## Bagaimana Anda memutuskan untuk menahan atau melanjutkan rilis?

- Lanjut jika metrik kestabilan melampaui ambang batas (> 99.5% crash-free), tidak ada regresi pada fitur utama (pencarian, pembuatan catatan, dan AI summarizer), dan keluhan tester hanya berkisar pada isu minor non-fungsional (Severity 3) yang dapat dijadwalkan pada sprint berikutnya. Promosi rilis dilakukan secara bertahap (*staged rollout*, misal 5% -> 20% -> 50% -> 100%).
- Tahan jika ditemukan isu Severity 2 (seperti latensi ringkasan AI melonjak tajam, error sinkronisasi berulang, atau penurunan performa render) yang belum sampai membuat aplikasi crash total namun merusak pengalaman pengguna inti. Rilis ditahan untuk pembuatan patch hotfix.
- Rollback jika terjadi Severity 1 (crash saat startup atau kehilangan data lokal), di mana rollout di Google Play Console langsung dihentikan dan build versi stabil sebelumnya segera diaktifkan kembali.

## Data apa yang tidak perlu dikirim ke layanan monitoring?

1. Konten pribadi pengguna (isi bodi catatan, judul catatan spesifik, alamat email mentah, nomor telepon, atau data sensitif lainnya), cukup kirimkan metadata struktural seperti panjang karakter (`body_length`) atau flag boolean (`has_title`).
2. Kredensial dan rahasia seperti API Key (misalnya Gemini API key pengguna), password, private tokens, bearer tokens, dan kunci enkripsi lokal.
3. Data respon HTTP mentah berukuran besar yang tidak relevan dengan diagnosis error dan hanya membuang kuota data pengguna.

# Week 15: Secure Mobile Development

## Risiko keamanan apa yang paling berdampak pada aplikasi Anda dan mengapa?

Risiko paling berdampak adalah backup perangkat yang aktif secara default. Tanpa `allowBackup=false`, database `offline_notes.db` dan `SharedPreferences` dapat ikut cloud backup atau device transfer, sehingga seluruh isi catatan dapat diekstrak tanpa membuka aplikasi. Dampaknya tinggi karena data catatan bersifat pribadi dan tidak terenkripsi di tingkat aplikasi. Risiko kedua adalah log rilis: `developer.log` tanpa gate dapat menulis API key, token, email, atau isi exception mentah ke logcat dan bug report. Risiko ketiga adalah artefak rilis yang ditandatangani debug key, karena siapa pun yang memiliki debug keystore umum dapat menandatangani update yang dipercaya oleh instalasi sebelumnya.

## Kontrol mana yang gagal atau belum ada, dan bagaimana Anda memprioritaskan perbaikannya?

Kontrol yang belum ada: backup restriction, redaksi log, abstraksi secure storage, kebijakan cleartext eksplisit, penghapusan advertising ID, dan obfuscation. Prioritas ditentukan dari kombinasi likelihood dan impact. Backup, log, dan signing berada di prioritas pertama karena berdampak tinggi dan jalurnya nyata. Secure storage, kebijakan jaringan, ad-ID, dan obfuscation menyusul karena dampaknya menengah dan perbaikannya dapat diverifikasi secara lokal. Signing tidak diperbaiki pada iterasi ini karena mengganti kunci memaksa uninstall/reinstall pada perangkat tester; keputusan tersebut dicatat sebagai risiko yang diterima, bukan diabaikan.

## Bagian mana dari hasil AI yang Anda tolak setelah verifikasi, dan apa alasannya?

Tiga saran AI ditolak setelah diperiksa. Pertama, klaim bahwa APK rilis tidak memiliki izin `INTERNET` tidak benar; `aapt dump permissions` menunjukkan izin itu sudah ditambahkan oleh plugin Firebase. Kedua, klaim bahwa `flutter_secure_storage` 11.2.0 default-nya tidak aman juga tidak akurat, karena default-nya sudah memakai RSA-OAEP dan AES-GCM; yang diperlukan adalah kebijakan eksplisit, abstraksi, dan test, bukan penambalan kebocoran. Ketiga, saran certificate pinning untuk domain Google dan jsonplaceholder ditolak karena aplikasi tidak mengontrol domain tersebut dan rotasi pin berisiko memutus semua pengguna. Saran SQLCipher juga ditunda karena membutuhkan migrasi database dan pengujian regresi yang lebih besar.

## Risiko sisa apa yang Anda terima, dan dengan justifikasi apa?

Risiko yang diterima: debug signing untuk beta internal, database SQLite tanpa enkripsi, tanpa certificate pinning, tanpa `FLAG_SECURE`, dan pengiriman isi catatan ke Gemini tanpa layar consent khusus. Debug signing diterima karena distribusi hanya ke tester internal dan penggantian kunci akan mengganggu instalasi yang ada. SQLite tanpa enkripsi diterima karena sandbox Android, file-based encryption, dan backup yang sudah dimatikan mengurangi jalur ekstraksi utama. Pinning diterima karena domain pihak ketiga memiliki risiko rotasi yang lebih besar daripada manfaatnya saat ini. `FLAG_SECURE` dan consent AI ditunda karena scope iterasi ini tidak mencakup perubahan UI; keduanya dicatat sebagai tindak lanjut pada risk register.
s