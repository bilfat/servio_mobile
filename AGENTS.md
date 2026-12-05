# SERVIO Mobile (`servio_mobile`) — Project Engineering & UI Rules

Aturan pengerjaan wajib untuk seluruh pengembangan aplikasi Flutter **SERVIO Mobile** (role **Customer** dan **Worker**) di dalam direktori `servio_mobile/`.

---

## Rule 1 — Wajib Modular & Dipecah ke Beberapa File / Widget
- Setiap halaman/layar dan fitur wajib dipecah menjadi beberapa file terpisah yang fokus dan terstruktur (`screens/`, `widgets/`, `modals/`, `sections/`).
- Dilarang menumpuk seluruh komponen UI ke dalam satu file atau menggunakan helper method `_buildSomething()` raksasa di dalam file screen. Pecah menjadi `StatelessWidget` / `StatefulWidget` di file tersendiri.

## Rule 2 — Batas Keras Maksimal 1000 Baris Kode per File
- **DILARANG KERAS** membuat atau membiarkan satu file `.dart` melebihi **1000 baris kode**.
- Target sehat per file adalah **150–400 baris**. Jika sebuah file mendekati 500–700 baris, wajib langsung direfaktor/dipecah ke sub-widget atau helper terpisah sebelum dilanjutkan.

## Rule 3 — Wajib Menggunakan 1 Folder Desain Global Tunggal (`design.md`)
- Seluruh tampilan aplikasi wajib diatur dari **1 folder desain global tunggal** (mis. `lib/core/theme/` atau `lib/design_system/`) yang mengambil seluruh token langsung dari [docs/design.md](./docs/design.md):
  - Warna Light Mode & Dark Mode (*Deep Navy-Slate*)
  - Tipografi (`Sora` & `Plus Jakarta Sans` + skala ukuran `sp` & `TabularFigures`)
  - Spacing (`4dp`/`8dp` + *bottom clearance* untuk Floating Bottom Bar), Radius (`8/14/16/24/28/999dp` + *Concentric Radius*)
  - Shadow/Elevation & Tier Efek Glass (`liquid_glass_renderer` / `BackdropFilter`)
  - Durasi Motion & Haptic Feedback

## Rule 4 — Larangan Hardcode Token UI & Wajib Dukung Light + Dark Mode
- Di dalam file fitur/halaman/widget, **dilarang keras** melakukan hardcode warna (`Color(0xFF...)`), ukuran font manual, atau radius manual.
- Seluruh widget wajib membaca warna, teks style, dan surface dari tema global (`Theme.of(context)` / token global), sehingga fitur **Ganti Tema Gelap/Terang** bekerja 100% konsisten di seluruh layar.

## Rule 5 — Batas Keras Workspace (`servio_web_13` Read-Only)
- **DILARANG KERAS** mengubah, menambah, atau menghapus file apa pun di dalam folder `servio_web_13/`.
- Semua perubahan, aset, dokumentasi, dan kode Flutter hanya boleh dilakukan di dalam `servio_mobile/`.

## Rule 6 — Arsitektur Feature-First & Pemisahan UI vs Logika
- Gunakan struktur folder yang memisahkan tanggung jawab dengan jelas:
  - `lib/core/` — Tema global (Rule 3), konfigurasi router, network/API client, local storage, constants, & utilities.
  - `lib/shared/` — Widget & komponen global lintas fitur.
  - `lib/features/<nama_fitur>/` — `models/`, `services/` (atau `repositories/`), `controllers/` (state management), `screens/`, `widgets/`.
- File UI (`screens/`, `widgets/`) fokus pada rendering dan event user; dilarang mencampur panggilan HTTP mentah atau logika bisnis berat di dalam method `build()`.

## Rule 7 — Wajib Pakai Komponen Global Bersama & Patuh Peta Navigasi
- Komponen bersama (Telegram Floating Bottom Bar, Shopee-style Top Header, Glass Surface, Button, Input, Status Badge, Shimmer Skeleton, Empty/Error State, Floating Toast, Modal Bottom Sheet standar) wajib ditempatkan dan dipakai ulang dari `lib/shared/widgets/` — dilarang membuat duplikat komponen serupa di tiap fitur.
- Struktur tab, konten tiap menu, dan visibilitas Bottom Bar wajib mematuhi [docs/navigasi-menu.md](./docs/navigasi-menu.md).

## Rule 8 — Standar Penamaan & Tanpa Duplikasi Utilitas
- File menggunakan `snake_case.dart` yang deskriptif (contoh: `customer_home_screen.dart`, `telegram_bottom_bar.dart`); class menggunakan `PascalCase`.
- Utilitas umum (format Rupiah `Rp`, format tanggal/jam WIB, kalkulasi jarak GPS, kompresi gambar) wajib memakai helper terpusat di `lib/core/utils/` tanpa duplikasi.

## Rule 9 — Kepatuhan Kontrak API, Keamanan & Catatan Gap Web
- Tidak boleh ada API key, password, atau kredensial rahasia yang di-hardcode di kode sumber.
- Seluruh payload, validasi form, state machine, dan penyesuaian gap dari web wajib merujuk pada dokumentasi hasil analisis:
  - [docs/customer/](./docs/customer/00-INDEX-DAN-RINGKASAN-ARSITEKTUR.md)
  - [docs/worker/](./docs/worker/00-INDEX-DAN-ARSITEKTUR-WORKER.md)
  - [docs/kebutuhan/](./docs/kebutuhan/00-INDEX-KEBUTUHAN-AWAL-MOBILE.md)

## Rule 10 — Verifikasi Wajib Sebelum Menyatakan Selesai
- Setiap selesai membuat atau mengubah kode Flutter, wajib melakukan pemeriksaan berikut sebelum melaporkan selesai:
  1. Verifikasi tidak ada file `.dart` yang melebihi **1000 baris**.
  2. Jalankan `flutter analyze` dan pastikan bebas dari error/warning baru.
  3. Jalankan `flutter test` untuk memastikan seluruh pengujian lulus.
  4. Pastikan folder `servio_web_13/` tetap tidak tersentuh.
