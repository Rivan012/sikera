# Manual Book Aplikasi SIKERA

**SIKERA (Sistem Informasi Kesehatan Reproduksi Remaja & Edukasi Mahasiswa)**  
Panduan Penggunaan untuk Mahasiswa dan Admin

- **Versi Aplikasi:** `1.0.2+4` (mengacu pada `pubspec.yaml`)
- **Platform:** Flutter Mobile & Web (Android, iOS, Web)
- **Pengembang:** Tim Pengembang SIKERA (D3 Kebidanan & S1 Sistem Informasi Universitas Bengkulu)
- **Kontak Pengelola Resmi:** `Nayzilaramadani06@gmail.com` dan `rivan@rivan.my.id`

> **Catatan Medis:** Materi edukasi, interpretasi warna darah haid, skor nyeri NRS, kalkulator PBAC, skor WaLIDD, prediksi siklus haid, serta kalkulator IMT di dalam SIKERA ditujukan sebagai media edukasi dan skrining mandiri. Hasilnya bukan diagnosis medis dan bukan pengganti konsultasi dengan tenaga kesehatan profesional. Dalam kondisi darurat, segera hubungi fasilitas atau layanan kesehatan terdekat.

---

## Daftar Isi

1. [Pengenalan SIKERA dan Peran Pengguna](#1-pengenalan-sikera-dan-peran-pengguna)
2. [Memulai Aplikasi, Pendaftaran, dan Masuk Akun](#2-memulai-aplikasi-pendaftaran-dan-masuk-akun)
3. [Navigasi Utama dan Halaman Beranda](#3-navigasi-utama-dan-halaman-beranda)
4. [Edukasi Kesehatan Reproduksi, Pre-Test, dan Post-Test Akhir](#4-edukasi-kesehatan-reproduksi-pre-test-dan-post-test-akhir)
5. [Pemantauan Mandiri: Catat Haid dan Kalkulator Siklus](#5-pemantauan-mandiri-catat-haid-dan-kalkulator-siklus)
6. [Pemantauan Mandiri: Kalkulator Indeks Massa Tubuh (IMT)](#6-pemantauan-mandiri-kalkulator-indeks-massa-tubuh-imt)
7. [Profil Pengguna, Pengaturan Tampilan, dan Keluar Akun](#7-profil-pengguna-pengaturan-tampilan-dan-keluar-akun)
8. [Panduan Khusus Admin: Kelola Pre-Test dan Post-Test](#8-panduan-khusus-admin-kelola-pre-test-dan-post-test)
9. [Penanganan Kendala Umum, Aksesibilitas, dan Catatan Fitur](#9-penanganan-kendala-umum-aksesibilitas-dan-catatan-fitur)

---

## 1. Pengenalan SIKERA dan Peran Pengguna

SIKERA adalah aplikasi edukasi kesehatan reproduksi remaja dan mahasiswa yang memadukan pembelajaran terstruktur per modul, evaluasi pemahaman (Pre-Test, Post-Test, dan N-Gain), serta pemantauan kesehatan mandiri (Catat Haid, PBAC, WaLIDD, dan Kalkulator IMT).

Aplikasi menyesuaikan antarmuka dan menu utama berdasarkan peran akun yang masuk:

| Peran Akun | Menu Navigasi Utama | Akses Utama |
| :--- | :--- | :--- |
| **Mahasiswa** | 3 tab bawah: `Beranda`, `Edukasi`, `Profil` | Pencarian modul, materi belajar, Pre-Test per modul, Post-Test Akhir, Catat Haid (khusus mahasiswi), Kalkulator Mandiri, Kalkulator IMT, dan Profil |
| **Admin** (`admin`, `super_admin`, `superadmin`) | 4 tab: `Beranda`, `Pre-Test` (`Kelola Pre-Test`), `Post-Test` (`Kelola Post-Test`), `Profil` | Seluruh fungsi Beranda dan Profil, ditambah pengelolaan bank soal Pre-Test per modul dan bank soal Post-Test Akhir |

### Alur Akses Awal Aplikasi

Saat aplikasi dibuka, sistem memeriksa status sesi login dan penyimpanan lokal perangkat secara berurutan:

1. **Belum pernah menyelesaikan pengenalan awal dan belum masuk akun:** diarahkan ke **Onboarding** (3 halaman).
2. **Sudah menyelesaikan pengenalan awal, tetapi belum masuk akun:** diarahkan ke **Masuk Akun**.
3. **Sudah masuk akun, tetapi belum menyetujui dokumen hukum pada akun tersebut:** diarahkan ke **Persetujuan Syarat & Ketentuan serta Kebijakan Privasi**.
4. **Sudah masuk akun dan sudah menyetujui dokumen hukum:** langsung diarahkan ke **Beranda**.

---

## 2. Memulai Aplikasi, Pendaftaran, dan Masuk Akun

### 2.1 Layar Pembuka (Splash) dan Onboarding

1. **Layar Pembuka (Splash):** Menampilkan logo SIKERA dan keterangan *Edukasi & Kesehatan Kampus* selama sekitar 3 detik sebelum mengarahkan ke halaman tujuan.
2. **Onboarding (3 Halaman):**
   - Halaman 1: **Selamat Datang!** (pengenalan fungsi edukasi kesehatan reproduksi dan panduan perawatan diri).
   - Halaman 2: **Edukasi & Pemantauan Mandiri** (modul belajar, pencatatan siklus haid serta status gizi, dan pengenalan konseling kampus).
   - Halaman 3: **Siap Untuk Memulai?** (ajakan masuk atau membuat akun).
3. Geser layar ke samping atau ketuk tombol **Selanjutnya** untuk berpindah halaman. Pada halaman 1 dan 2 tersedia tombol **Lewati** di kanan atas. Pada halaman 3, ketuk **Masuk ke Aplikasi** untuk menuju halaman masuk.
4. Setelah onboarding selesai atau dilewati, statusnya tersimpan di perangkat sehingga tidak muncul lagi saat aplikasi dibuka kembali (selama data aplikasi tidak dihapus).

### 2.2 Masuk ke Akun

Pada halaman **Masuk ke akunmu**, pengguna dapat memilih salah satu dari dua metode berikut:

1. **Masuk dengan Email dan Kata Sandi:**
   - Isi kolom **Email** sesuai format akun terdaftar (contoh format: `nama@kampus.ac.id`).
   - Isi kolom **Kata sandi**. Gunakan ikon mata di ujung kanan kolom untuk menampilkan atau menyembunyikan kata sandi.
   - Ketuk tombol **Masuk** (atau tekan tombol selesai pada keyboard).
2. **Masuk dengan Google:**
   - Ketuk tombol **Masuk dengan Google**.
   - Aplikasi akan membuka browser sistem untuk memilih dan memverifikasi akun Google.
   - Setelah proses verifikasi selesai, sesi SIKERA aktif secara otomatis.
3. Jika belum memiliki akun, ketuk tautan **Daftar Mahasiswa** di bawah formulir masuk.
4. Untuk membaca dokumen aturan layanan sebelum masuk, ketuk **Syarat & Ketentuan** atau **Kebijakan Privasi** di bagian bawah halaman.

### 2.3 Pendaftaran Mahasiswa Baru

Pada halaman **Pendaftaran Mahasiswa**, tersedia dua cara pendaftaran:

- **Daftar cepat:** Ketuk **Daftar dengan Google** di bagian atas halaman.
- **Formulir manual:** Isi dua bagian formulir berikut, lalu ketuk **Daftar Akun Sekarang**.

#### Bagian 1: Data Pribadi Mahasiswa

| Nama Kolom | Sifat | Aturan / Pilihan |
| :--- | :--- | :--- |
| **Nama Lengkap** | Wajib | Nama lengkap mahasiswa (misalnya sesuai KTM) |
| **Inisial** | Opsional | Inisial nama untuk menjaga privasi saat tampil di fitur diskusi |
| **Usia (Tahun)** | Wajib | Angka bulat antara `15` sampai `40` tahun |
| **Jenis Kelamin** | Wajib | Pilih `Perempuan` atau `Laki-laki` |
| **Agama** | Wajib | Pilih: `Islam`, `Kristen Protestan`, `Katolik`, `Hindu`, `Buddha`, atau `Konghucu` |
| **Pendidikan Terakhir** | Wajib | Pilih: `SMA/SMK/MA/Sederajat`, `Diploma (D3/D4)`, atau `Sarjana (S1)` |

#### Bagian 2: Informasi Akademik & Akun

| Nama Kolom | Sifat | Aturan / Keterangan |
| :--- | :--- | :--- |
| **NIM** | Opsional | Nomor Induk Mahasiswa; harus unik jika diisi |
| **Program Studi** | Wajib | Nama program studi mahasiswa |
| **Fakultas** | Opsional | Nama fakultas asal |
| **Email Aktif** | Wajib | Format email valid (`nama@kampus.ac.id`), digunakan saat login |
| **Kata Sandi** | Wajib | Minimal `6` karakter |
| **Konfirmasi Kata Sandi** | Wajib | Harus sama persis dengan Kata Sandi |

Jika server menolak pendaftaran karena kesalahan isian (misalnya email atau NIM sudah terdaftar), pesan kesalahan akan tampil langsung di bawah kolom terkait atau di kotak peringatan di atas tombol daftar.

### 2.4 Persetujuan Syarat & Ketentuan serta Kebijakan Privasi

Setiap akun yang baru masuk atau mendaftar di suatu perangkat harus menyetujui kebijakan aplikasi terlebih dahulu pada halaman **Persetujuan**:

1. Ketuk tombol **Syarat & Ketentuan** dan **Kebijakan Privasi** jika ingin membaca isi dokumen secara lengkap.
2. Centang kotak persetujuan: *"Saya telah membaca dan menyetujui Syarat & Ketentuan serta Kebijakan Privasi SIKERA."*
3. Ketuk tombol **Lanjutkan** (tombol ini tidak aktif sebelum kotak dicentang).
4. Jika memilih untuk tidak melanjutkan, ketuk **Keluar** di kanan atas AppBar untuk mengakhiri sesi kembali ke halaman Masuk.

> **Catatan Transparansi Dokumen Legal:** Dokumen Syarat & Ketentuan dan Kebijakan Privasi yang tampil di dalam aplikasi saat ini masih memuat penanda **draf** untuk beberapa rincian tata kelola pengelola (seperti konfirmasi alur evaluasi global, mitra penerima laporan, dan masa retensi data). Status persetujuan disimpan di perangkat berdasarkan ID akun sehingga akun berbeda pada perangkat yang sama tetap diminta persetujuannya masing-masing.

---

## 3. Navigasi Utama dan Halaman Beranda

### 3.1 Bilah Navigasi Utama

- **Untuk Mahasiswa:** Bilah navigasi berada di bagian bawah layar berisi 3 tab: **Beranda**, **Edukasi**, dan **Profil**.
- **Untuk Admin:**
  - Pada ponsel atau layar dengan lebar di bawah `720 px`: bilah navigasi bawah berisi 4 tab (**Beranda**, **Pre-Test**, **Post-Test**, **Profil**).
  - Pada tablet atau layar dengan lebar `720 px` ke atas: bilah navigasi berubah menjadi bilah samping kiri (*Navigation Rail*) berlabel **SIKERA Admin** (atau **Admin** pada lebar 720 sampai 1023 px) dengan menu **Beranda**, **Kelola Pre-Test**, **Kelola Post-Test**, dan **Profil**.

### 3.2 Fitur di Halaman Beranda

1. **Header dan Pintasan Profil:**
   - Menampilkan logo dan nama aplikasi **SIKERA** beserta subjudul *Sistem Informasi Kesehatan Remaja*.
   - Ketuk ikon profil di pojok kanan atas untuk langsung membuka tab **Profil**.
   - Di bawah header terdapat sapaan personal `Halo, <Nama Depan>` (atau `Halo, Mahasiswa` jika nama belum tersedia).
2. **Pencarian Modul Edukasi:**
   - Ketik kata kunci pada kolom **Cari modul edukasi** untuk menyaring daftar modul berdasarkan judul secara langsung.
   - Hasil pencarian menampilkan judul modul dan jumlah submateri selesai. Ketuk salah satu hasil untuk langsung membuka halaman Detail Modul.
   - Ketuk ikon silang (`Hapus pencarian`) di sisi kanan kolom pencarian untuk kembali ke tampilan normal Beranda.
3. **Carousel Ruang Belajar:**
   - Menampilkan banner modul aktif beserta ringkasan jumlah modul selesai (misalnya `1 dari 4 modul selesai`), jumlah submateri tuntas, persentase, dan progress bar.
   - Jika terdapat lebih dari satu modul, slide modul bergeser otomatis setiap 4 detik (kecuali pengaturan *reduce motion* / nonaktifkan animasi di perangkat aktif).
   - Pengguna dapat menggeser kartu ke kiri atau kanan, menekan tombol `<` (**Modul sebelumnya**) atau `>` (**Modul berikutnya**), atau mengetuk **Semua modul** untuk membuka daftar lengkap.
   - Tombol aksi utama di dalam kartu menyesuaikan progres modul:
     - **Mulai Belajar** (jika progres 0%)
     - **Lanjutkan Belajar** (jika progres antara 1% sampai 99%)
     - **Baca Ulang Materi** (jika progres 100%)
4. **Jelajah Layanan:**
   - Berisi 3 pintasan cepat layanan utama:
     - **Edukasi:** Membuka tab Edukasi (untuk mahasiswa) atau daftar modul edukasi (untuk admin).
     - **Catat Haid:** Membuka halaman Catat Haid & Kalkulator Mandiri.
     - **Kalkulator IMT:** Membuka halaman Kalkulator Indeks Massa Tubuh.
5. **Menyegarkan Data:** Tarik layar ke bawah (*pull-to-refresh*) untuk memuat ulang data terbaru dari server.

---

## 4. Edukasi Kesehatan Reproduksi, Pre-Test, dan Post-Test Akhir

### 4.1 Tab Edukasi / Materi

Tab **Edukasi** (berjudul **Materi** di AppBar) menampilkan dua bagian utama:

1. **Kartu Kemajuan Belajar:**
   - Menampilkan persentase rata-rata seluruh modul dalam indikator lingkaran (pada lebar layar normal), progress bar terpisah untuk tiap modul, jumlah total submateri tuntas, serta modul aktif berikutnya.
   - Tombol cepat di dalam kartu mengajak langsung ke langkah berikutnya pada modul aktif (`Mulai Pre-Test Modul X`, `Mulai Modul X`, atau `Lanjutkan Modul X`).
2. **Daftar Pilih Materi:**
   - Setiap kartu modul menampilkan nomor modul, judul, jumlah submateri yang telah selesai, status belajar (`Pre-Test wajib`, `Belum dimulai`, `Sedang dipelajari`, atau `Selesai`), serta label aksi (`Mulai Pre-Test`, `Buka materi`, `Lanjutkan`, atau `Baca lagi`).
   - Ketuk kartu modul untuk masuk ke halaman **Detail Modul**.

### 4.2 Langkah 1: Pre-Test Modul

Setiap modul memiliki gerbang **Pre-Test Sebelum Mengakses Materi**:

1. Jika Pre-Test pada modul tersebut belum pernah diselesaikan, daftar submateri belum ditampilkan. Sebagai gantinya muncul kotak informasi Pre-Test dengan tombol **Mulai Pre-Test Modul X**.
2. Pada halaman **Pre-Test Modul**, soal pilihan ganda ditampilkan satu per satu:
   - Bagian atas menampilkan posisi soal (`Soal 1 dari N`), jumlah soal terjawab (`X terjawab`), dan progress bar.
   - Pilih salah satu jawaban yang tersedia.
   - Gunakan tombol panah kiri (`Soal sebelumnya`) untuk meninjau soal sebelumnya, atau ketuk **Berikutnya** setelah memilih jawaban untuk lanjut ke soal berikutnya.
   - Pada soal terakhir, tombol **Kirim Jawaban** hanya aktif apabila seluruh soal sudah terjawab.
3. Setelah Pre-Test berhasil dikirim, aplikasi membuka akses seluruh submateri pada modul tersebut dan langsung mengarahkan kembali ke halaman **Detail Modul**.

### 4.3 Langkah 2: Membaca Submateri (Flipbook dan Video)

Pada halaman **Detail Modul** yang sudah terbuka:

1. Daftar submateri ditampilkan berurutan beserta kode topik dan statusnya:
   - **Ketuk untuk membaca materi** (ikon putar biru): submateri siap dipelajari.
   - **Terkunci** (ikon gembok): selesaikan submateri sebelumnya terlebih dahulu.
   - **Selesai dipelajari** (ikon centang hijau): submateri telah tuntas dan masih dapat dibuka kembali untuk dibaca ulang.
   - Submateri yang dilengkapi video memiliki penanda **Video**.
2. **Pembaca Flipbook (`TopicFlipbook`):**
   - Jika submateri memiliki berkas PDF, halaman PDF dimuat mulai dari halaman pertama sebagai sampul.
   - Jika tidak ada PDF (atau setelah halaman PDF terakhir), konten teks submateri dibagi per halaman bacaan dengan sampul pembuka dan tombol **Mulai Membaca**.
   - Jika submateri memiliki video YouTube sekaligus teks/PDF, halaman terakhir flipbook menampilkan pemutar video pembelajaran (**Tonton Materi**). Jika submateri hanya memiliki video dan teks tanpa PDF, pemutar video tampil langsung bersama teks di bawahnya.
   - **Cara navigasi halaman flipbook:**
     - Geser layar ke kiri atau kanan.
     - Ketuk tombol **Halaman sebelumnya** (`<`) atau **Halaman berikutnya** (`>`) di bagian bawah layar.
     - Ketuk ikon **Kembali ke sampul** di kanan atas judul submateri.
     - Gunakan keyboard fisik: tombol panah kiri/kanan untuk berpindah halaman, `Home` untuk ke halaman pertama, dan `End` untuk ke halaman terakhir.
3. **Menyelesaikan Submateri:** Pada halaman terakhir, ketuk tombol **Selesai Membaca** (atau **Selesai Menonton**) untuk mencatat progres dan kembali ke Detail Modul.

### 4.4 Langkah 3: Post-Test Akhir dan Evaluasi N-Gain

Evaluasi akhir berupa **Post-Test Akhir** (berlaku menyeluruh untuk seluruh modul) tampil pada kartu khusus di tab **Materi** dan di bagian bawah halaman **Detail Modul**. Kartu ini memiliki 4 status:

1. **Belum Terbuka:** Ditampilkan selama masih ada modul yang belum selesai. Kartu menampilkan progres jumlah modul yang telah tuntas dan tombol **Lihat Daftar Modul**.
2. **Menunggu 3 Hari:** Setelah seluruh modul selesai dipelajari, sistem menerapkan masa tunggu (bawaan **3 hari**, atau sesuai konfigurasi `delayDays` server) sebelum Post-Test Akhir dibuka. Kartu menampilkan hitung mundur sisa waktu (hari/jam/menit) serta tanggal dan jam terbukanya evaluasi.
3. **Tersedia Sekarang:** Setelah masa tunggu selesai, tombol **Mulai Post-Test Akhir** aktif dan siap dikerjakan.
4. **Post-Test Selesai:** Menampilkan skor Post-Test akhir (`Skor: X/100`), skor **N-Gain**, dan kategori efektivitas peningkatan pemahaman.

Saat mahasiswa menyelesaikan Post-Test (baik Post-Test Akhir maupun Post-Test modul jika tersedia dari API), halaman **Hasil Evaluasi** menampilkan:
- Skor utama (`X / 100`)
- Nilai Pre-Test dan Nilai Post-Test
- Skor **N-Gain** beserta kategori efektivitasnya
- **Poin Kaspro Didapat** (`+X Poin`)

---

## 5. Pemantauan Mandiri: Catat Haid dan Kalkulator Siklus

Halaman **Catat Haid** dapat dibuka dari bagian **Jelajah Layanan** di Beranda dan memiliki 4 tab: **Catatan**, **Prediksi**, **Riwayat**, dan **Kalkulator**.

### 5.1 Ketentuan Akses Tab Catat Haid

- **Tab Catatan, Prediksi, dan Riwayat:** Diperuntukkan bagi **akun mahasiswi (Perempuan) yang sudah masuk ke akun**.
  - Jika belum masuk akun, layar menampilkan tombol **Masuk**.
  - Jika akun terdaftar sebagai Laki-laki, layar menampilkan pemberitahuan *Pencatatan khusus mahasiswi* dan tombol **Buka kalkulator**.
- **Tab Kalkulator:** Bersifat publik dan dapat digunakan tanpa login maupun oleh akun laki-laki. Perhitungan pada tab Kalkulator tidak menyimpan catatan ke riwayat dan tidak menambah poin.

### 5.2 Mengisi Formulir di Tab Catatan

Formulir pencatatan haid terdiri atas 5 bagian berurutan:

1. **Pola Haid:**
   - **Usia haid pertama (opsional):** Isi angka antara `8` sampai `25` tahun.
   - **Panjang siklus:** Isi jarak hari pertama haid ke hari pertama haid berikutnya, antara `15` sampai `60` hari (nilai bawaan `28`).
   - **Apakah siklus biasanya teratur?:** Wajib pilih `Teratur` atau `Tidak teratur`.
2. **Tanggal Haid:**
   - Ketuk **Tanggal mulai** untuk memilih hari pertama haid (tidak boleh melebihi tanggal hari ini).
   - Ketuk **Tanggal selesai** jika haid sudah berakhir. Jika haid masih berlangsung, biarkan kosong atau ketuk **Haid masih berlangsung** untuk menghapus tanggal selesai.
   - Jika Tanggal selesai diisi, aplikasi menghitung **Durasi otomatis**. Jika kosong, isi **Perkiraan durasi haid** antara `1` sampai `14` hari (nilai bawaan `5`).
3. **Volume dan Warna Darah:**
   - **Level aliran:** `Ringan`, `Sedang`, `Deras`, atau `Sangat deras`.
   - **Warna darah:** `Merah terang`, `Merah gelap`, `Cokelat`, `Merah muda`, atau `Hitam`.
   - **Konsistensi darah:** `Sedang`, `Cair / encer`, atau `Kental / menggumpal`.
   - **Sertakan pencatatan PBAC (opsional):** Aktifkan sakelar untuk mencatat jumlah pembalut dan gumpalan darah **selama satu siklus** (bukan per hari):
     - Pembalut bercak ringan
     - Pembalut terisi sebagian
     - Pembalut penuh
     - Gumpalan kecil
     - Gumpalan besar
     - Ketuk **Hitung skor PBAC** untuk melihat hasil skrining volume darah dan deteksi indikasi perdarahan haid banyak (menoragia/HMB).
4. **Nyeri dan Aktivitas (NRS & WaLIDD):**
   - **Skor nyeri NRS:** Geser slider dari `0` (tidak nyeri) sampai `10` (nyeri terberat).
   - **Dampak pada aktivitas (W):** `Tidak terganggu`, `Sedikit terganggu`, `Cukup terganggu`, atau `Harus beristirahat di tempat tidur`.
   - **Lokasi nyeri (L):** Pilih satu atau beberapa lokasi: `Perut bawah`, `Pinggang`, `Paha dalam`.
   - **Jumlah hari nyeri (D):** Isi angka `0` sampai `30` hari.
   - Ketuk **Hitung skor WaLIDD** untuk melihat skor evaluasi dismenore (`total/12`), kategori, dan sarannya.
   - *Aturan validasi nyeri:* Jika skor **NRS bernilai `0`**, isian W, L, dan D tidak boleh diisi adanya gangguan/lokasi/hari nyeri. Sesuaikan nilai NRS jika memang mengalami nyeri.
5. **Gejala dan Catatan:**
   - Pilih chip gejala yang dirasakan: `Kram Perut`, `Sakit Kepala`, `Lelah / Lemas`, `Nyeri Payudara`, `Perubahan Suasana Hati`, `Nafsu Makan Meningkat`, `Jerawat`, atau `Kembung`.
   - Isi **Catatan pribadi (opsional)** hingga maksimal `500` karakter.

Ketuk tombol **Simpan catatan haid** di bagian bawah. Jika berhasil disimpan, aplikasi memberikan tambahan poin (tampilan formulir mencatat `+10 poin` per catatan tersimpan sesuai respons server) dan menyediakan tombol pintasan **Lihat prediksi**, **Lihat riwayat**, serta **Buat catatan baru**.

### 5.3 Membaca Tab Prediksi

Tab **Prediksi** menghitung perkiraan berdasarkan catatan haid tersimpan:

- **Kalender Perkiraan:** Kalender bulanan interaktif (tombol panah kiri/kanan untuk pindah bulan) dengan penanda visual **Haid**, **Masa subur**, dan **Ovulasi**.
- **Ringkasan Tanggal:** Perkiraan tanggal haid berikutnya, estimasi ovulasi, jendela masa subur, fase siklus saat ini beserta penjelasannya, dan daftar proyeksi **Siklus mendatang**.
- **Detail Perhitungan:** Bagian lipat yang memuat hari siklus, status keteraturan, rumus perhitungan (termasuk variasi siklus **Ogino-Knaus**), konteks hormon, dan referensi ilmiah.
- Ketuk **Muat ulang prediksi** untuk menyegarkan perkiraan terbaru.

> **Pengingat Klinis:** Perkiraan tanggal haid, ovulasi, dan masa subur pada tab Prediksi maupun Kalkulator merupakan estimasi matematis, bukan kepastian ovulasi dan tidak dapat dijadikan dasar tunggal untuk mencegah atau merencanakan kehamilan.

### 5.4 Melihat Tab Riwayat

Tab **Riwayat** menampilkan hingga **20 catatan haid terakhir**, lengkap dengan tanggal mulai/selesai, durasi siklus dan haid, level aliran dan warna darah, status keteraturan, skor NRS, WaLIDD, PBAC, daftar gejala, serta catatan pribadi. Gunakan tombol **Muat ulang riwayat** di bawah daftar untuk memperbarui data.

### 5.5 Menggunakan Tab Kalkulator Mandiri

Tab **Kalkulator** menyediakan 3 pilihan alat hitung mandiri melalui tombol pilihan (`ChoiceChip`):

1. **Siklus:** Pilih **Hari pertama haid terakhir**, isi **Panjang siklus** (`15–60` hari), **Durasi haid** (`1–14` hari), serta **Riwayat panjang siklus (opsional)** dengan angka dipisahkan tanda koma (contoh: `27, 29, 28`), lalu ketuk **Hitung perkiraan siklus**.
2. **PBAC:** Atur jumlah masing-masing kategori pembalut dan gumpalan selama 1 siklus dengan tombol `+` dan `-`, lalu ketuk **Hitung skor PBAC**.
3. **WaLIDD:** Isi skor nyeri NRS (`0–10`), dampak aktivitas (W), lokasi nyeri (L), dan jumlah hari nyeri (D), lalu ketuk **Hitung skor WaLIDD**.

### 5.6 Panduan Warna Darah dan Panduan Kebersihan

Pada bagian bawah tab **Catatan** dan tab **Kalkulator**, tersedia dua tautan bacaan:

- **Panduan warna darah:** Menampilkan daftar warna darah haid beserta indikator warna visual, status kondisi, dan penjelasannya.
- **Panduan kebersihan:** Menampilkan langkah-langkah berurutan perawatan kebersihan reproduksi sehari-hari.

---

## 6. Pemantauan Mandiri: Kalkulator Indeks Massa Tubuh (IMT)

Halaman **Kalkulator Indeks Massa Tubuh** dapat dibuka langsung dari bagian **Jelajah Layanan** di Beranda:

1. **Mengukur dan Menyimpan IMT:**
   - Isi **Berat Badan (kg)** (contoh: `54.0`).
   - Isi **Tinggi Badan (cm)** (contoh: `162.0`).
   - Ketuk tombol **Hitung & Simpan Status Gizi (IMT)**.
2. **Membaca Hasil Analisis Status Gizi:**
   - Nilai IMT ditampilkan dalam satuan `kg/m²` bersama lencana kategori status gizi (seperti Normal, Kurang, Lebih/Overweight, atau Obesitas).
   - Di bawahnya terdapat kotak **Rekomendasi Medis Terkait Gizi & Reproduksi** yang memuat saran tindak lanjut terkait kesehatan gizi dan siklus reproduksi.
3. **Riwayat Pengukuran IMT:**
   - Seluruh pengukuran yang tersimpan tampil di bagian **Riwayat Pengukuran IMT** lengkap dengan tanggal pengukuran, berat badan, tinggi badan, nilai IMT, kategori, dan ringkasan saran.
   - Ketuk ikon **Segarkan Riwayat** di pojok kanan atas AppBar untuk memuat ulang daftar riwayat.

---

## 7. Profil Pengguna, Pengaturan Tampilan, dan Keluar Akun

Buka tab **Profil** (berjudul **Profil Saya** di AppBar) untuk mengelola data akun dan preferensi aplikasi:

1. **Kartu Profil Pengguna:**
   - **Foto Avatar:** Menampilkan foto profil akun (termasuk dari Google jika ada) atau huruf inisial nama jika foto belum tersedia. Ketuk avatar untuk membuka pratinjau dialog **Avatar profil** berukuran lebih besar.
   - **Identitas & Peran:** Menampilkan nama lengkap dan alamat email. Khusus akun Admin, muncul penanda **Peran: Admin**.
   - **Ringkasan Aktivitas:** Menampilkan jumlah **Poin belajar** dan **Hari aktif**.
2. **Menu Admin (Khusus Akun Admin):**
   - Menampilkan pintasan langsung menuju **Kelola Pre-Test** dan **Kelola Post-Test**.
3. **Informasi Akademik:**
   - Menampilkan **Nomor induk mahasiswa (NIM)**, **Program studi**, **Fakultas**, dan **Jenis kelamin**. Jika suatu data belum diisi saat pendaftaran (misalnya pendaftaran melalui Google), aplikasi menampilkan keterangan `Belum tersedia`.
4. **Pengaturan Tampilan:**
   - Aktifkan atau nonaktifkan sakelar **Mode gelap** untuk mengganti tema terang dan gelap di seluruh aplikasi. Pilihan tema tersimpan di perangkat.
5. **Dokumen Legal dan Keluar Akun:**
   - Ketuk **Syarat & Ketentuan** atau **Kebijakan Privasi** untuk membaca dokumen legal kapan saja.
   - Ketuk **Keluar dari akun**, lalu konfirmasi pada dialog **Keluar dari akun?** dengan memilih **Keluar** (atau **Batal** untuk tetap masuk). Proses keluar akan menghapus sesi login lokal dan mencabut sesi Google jika akun terhubung dengan Google.

---

## 8. Panduan Khusus Admin: Kelola Pre-Test dan Post-Test

Bagian ini berlaku bagi akun dengan peran `admin`, `super_admin`, atau `superadmin`. Admin mengelola bank soal evaluasi melalui tab **Pre-Test** dan **Post-Test** pada navigasi utama, atau melalui **Menu Admin** di tab Profil.

### 8.1 Kelola Pre-Test (Per Modul)

Halaman **Kelola Pre-Test** memungkinkan Admin mengatur soal evaluasi awal untuk masing-masing modul pembelajaran:

1. **Memilih Modul:**
   - Pada layar lebar (`>= 760 px`), daftar modul tampil di panel kiri (**Pilih Modul**). Ketuk salah satu modul untuk melihat daftar soalnya di panel kanan.
   - Pada ponsel, pilih modul melalui deretan tombol chip (`Modul 1`, `Modul 2`, dan seterusnya) di bagian atas layar.
2. **Meninjau Daftar Soal:**
   - Setiap kartu soal menampilkan nomor urut, label kunci jawaban (**Kunci: X**), teks pertanyaan, dan seluruh pilihan jawaban dengan sorotan warna hijau pada jawaban benar.
   - Tarik layar ke bawah untuk menyegarkan daftar soal.
3. **Menambah, Mengubah, dan Menghapus Soal:**
   - Ketuk **Tambah Soal Pre-Test** (atau **Tambah Soal Pertama** jika modul belum memiliki soal).
   - Ketuk **Edit** pada kartu soal untuk mengubah isi atau kunci jawaban soal yang sudah ada.
   - Ketuk **Hapus** pada kartu soal, lalu konfirmasi pada dialog **Hapus soal Pre-Test?** untuk menghapus soal dari modul tersebut.

### 8.2 Kelola Post-Test (Evaluasi Akhir)

Halaman **Kelola Post-Test** mengelola bank soal **Post-Test Akhir (Seluruh Modul)** yang muncul otomatis kepada mahasiswa setelah seluruh modul selesai dan masa tunggu berakhir (bawaan `3 hari`, menyesuaikan konfigurasi server):

1. Ketuk **Tambah Soal Post-Test** untuk menambahkan soal baru ke bank Post-Test Akhir.
2. Gunakan tombol **Edit** untuk memperbarui soal atau **Hapus** (dengan konfirmasi **Hapus soal Post-Test?**) untuk menghapus soal.
3. Tarik layar ke bawah untuk memuat ulang daftar soal dan memeriksa perubahan terbaru.

### 8.3 Mengisi Formulir Tambah / Edit Soal

Saat menambah atau menyunting soal Pre-Test maupun Post-Test, halaman formulir menampilkan kolom berikut:

1. **Modul Pre-Test** *(khusus saat menambah/mengedit soal Pre-Test)*: Pilih modul tujuan melalui dropdown **Pilih modul untuk Pre-Test**.
2. **Pertanyaan:** Tulis kalimat pertanyaan dengan jelas pada kolom teks (wajib diisi).
3. **Pilihan Jawaban & Kunci (`A` sampai `E`):**
   - Secara bawaan tersedia 4 opsi jawaban (`A`, `B`, `C`, `D`).
   - Minimal harus ada **2 opsi** dan maksimal **5 opsi** (`A` sampai `E`).
   - Ketuk **Tambah Opsi** untuk menambah pilihan baru (selama jumlah opsi kurang dari 5).
   - Ketuk ikon silang (`X`) di sisi kanan opsi untuk menghapus opsi tersebut (tersedia selama jumlah opsi lebih dari 2).
   - Pilih **kunci jawaban yang benar** dengan mengetuk tombol radio bulat di sebelah kiri pilihan jawaban. Kotak ringkasan di bagian bawah formulir akan menampilkan **Kunci jawaban terpilih: X**.
4. Ketuk **Simpan Soal** untuk menyimpan ke server, atau ketuk **Batal** untuk kembali tanpa menyimpan perubahan. Selama proses penyimpanan berlangsung, tombol simpan tidak dapat ditekan ganda untuk mencegah duplikasi data.

---

## 9. Penanganan Kendala Umum, Aksesibilitas, dan Catatan Fitur

### 9.1 Tabel Pemecahan Masalah Umum

| Kondisi / Pesan yang Muncul | Penyebab yang Terjadi di Aplikasi | Langkah Tindak Lanjut |
| :--- | :--- | :--- |
| Tiba-tiba diarahkan kembali ke halaman **Masuk** | Sesi login habis atau ditolak server (kode HTTP `401`), sehingga token lokal dihapus otomatis | Masuk kembali menggunakan email dan kata sandi atau tombol **Masuk dengan Google** |
| Pesan koneksi internet bermasalah atau server belum merespons | Koneksi terputus atau batas waktu permintaan 25 detik terlampaui | Periksa jaringan internet perangkat, lalu ketuk tombol **Coba Lagi** atau tarik layar ke bawah untuk menyegarkan |
| Halaman Detail Modul hanya menampilkan kotak **Pre-Test Sebelum Mengakses Materi** | Mahasiswa belum menyelesaikan Pre-Test pada modul tersebut | Ketuk **Mulai Pre-Test Modul X** dan selesaikan semua soal sampai terkirim |
| Muncul pesan **Materi Masih Terkunci** saat mengetuk submateri | Submateri sebelumnya pada modul yang sama belum selesai dipelajari | Buka submateri yang sudah terbuka terlebih dahulu hingga halaman terakhir dan tekan **Selesai Membaca** |
| Kartu **Post-Test Akhir** berstatus **Belum Terbuka** atau **Menunggu 3 Hari** | Belum seluruh modul tuntas, atau masa tunggu 3 hari sejak modul terakhir selesai belum berakhir | Selesaikan seluruh submateri di semua modul, lalu tunggu hingga hitungan mundur pada kartu selesai |
| Tab **Catatan / Prediksi / Riwayat** pada Catat Haid menampilkan pesan **Pencatatan khusus mahasiswi** | Akun yang masuk terdaftar dengan jenis kelamin Laki-laki (`L`) | Gunakan tab **Kalkulator** untuk simulasi siklus, PBAC, WaLIDD, serta baca panduan perawatan |
| Muncul peringatan validasi **NRS 0 berarti tidak ada nyeri** saat menyimpan Catat Haid | Slider nyeri bernilai `0`, tetapi W (dampak aktivitas), L (lokasi), atau D (hari nyeri) terisi > 0 | Naikkan slider NRS sesuai tingkat nyeri yang dirasakan, atau kosongkan pilihan W/L dan isi jumlah hari nyeri dengan `0` |
| Video materi gagal dimuat atau PDF tidak terbuka | Koneksi internet tidak stabil atau tautan video/berkas tidak dapat dijangkau | Periksa koneksi lalu ketuk **Coba Lagi** pada pemutar video atau halaman PDF |

### 9.2 Dukungan Aksesibilitas

SIKERA dirancang untuk mendukung kebutuhan aksesibilitas pengguna pada perangkat Android, iOS, dan Web:

- **Skala Teks Besar:** Tata letak halaman utama, formulir, soal evaluasi, dan pembaca materi mendukung pembesaran teks sistem hingga `2.0x` tanpa tumpang tindih atau pemotongan teks.
- **Mode Terang dan Gelap:** Tema terang dan gelap tersedia melalui pengaturan di tab **Profil** dengan rasio kontras teks yang terbaca jelas.
- **Preferensi Pengurangan Gerak (*Reduced Motion*):** Jika pengaturan kurangi animasi aktif di perangkat, animasi pembuka, transisi halaman flipbook, dan geser otomatis carousel Beranda dinonaktifkan.
- **Navigasi Keyboard:** Pada halaman pengerjaan soal dan flipbook materi, pengguna keyboard dapat berpindah dengan tombol `Tab`, `Enter`/`Space`, serta tombol panah kiri/kanan, `Home`, dan `End` pada flipbook.

### 9.3 Catatan Transparansi Cakupan Fitur di Kodebase

Berdasarkan pemeriksaan terhadap kode sumber dan routing aktif aplikasi versi `1.0.2+4`:

- **Fitur aktif di navigasi utama:** Onboarding, Login (Email & Google PKCE), Registrasi Mahasiswa, Persetujuan Syarat & Ketentuan/Privasi, Beranda (pencarian modul, carousel Ruang Belajar, Jelajah Layanan), Edukasi (Pre-Test per modul, Flipbook PDF/HTML, Video YouTube, Post-Test Akhir 3 hari, hasil N-Gain), Catat Haid (Catatan, Prediksi, Riwayat, Kalkulator Siklus/PBAC/WaLIDD, Panduan Warna Darah & Kebersihan), Kalkulator IMT & Riwayat, Profil & Mode Gelap, serta Panel Admin (Kelola Pre-Test & Kelola Post-Test).
- **Modul di basis kode yang belum ditautkan ke menu navigasi utama:** Halaman `SelfcareTab` (`/selfcare`), `Poster Visual Edukasi` (`/posters`), `Studi Kasus & Analisis` (`/cases`), dan `Forum Tanya Anonim` (`/forum`) tersedia di kode sumber, namun saat ini belum memiliki pintasan aktif di Beranda maupun bilah navigasi utama. Modul `Trivia` dan `Myth-Fact` (`lib/app/modules/gamification/`) juga belum didaftarkan ke rute aktif `AppPages.routes` karena menunggu ketersediaan endpoint terkait di API mobile.
- **Fitur Secret Diary PIN/Biometrik:** Tidak tersedia di kode aplikasi saat ini (sebagaimana dicatat pula pada bagian draf Kebijakan Privasi aplikasi).
