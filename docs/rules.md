# Dokumentasi Rule Pengerjaan Proyek `servio_mobile`

> Salinan dokumentasi referensi dari [../AGENTS.md](../AGENTS.md) yang berlaku sebagai pedoman tetap pengembangan aplikasi mobile Flutter **SERVIO** (Customer & Worker).

---

## Daftar 10 Rule Pengerjaan Wajib

1. **Wajib Modular & Dipecah ke Beberapa File / Widget:**
   Setiap layar/fitur wajib dipecah ke komponen widget terpisah (`screens/`, `widgets/`, `modals/`, `sections/`). Hindari helper method `_build...()` raksasa di dalam 1 file.
2. **Batas Keras Maksimal 1000 Baris Kode per File:**
   Setiap file `.dart` **DILARANG KERAS melebihi 1000 baris kode** (target sehat ideal **150–400 baris** per file).
3. **1 Folder Desain Global Tunggal (Mengacu [design.md](./design.md)):**
   Wajib menggunakan 1 folder global tunggal (`lib/core/theme/` atau `lib/design_system/`) sebagai sumber tunggal seluruh warna Light & Dark Mode, font (`Sora` & `Plus Jakarta Sans`), skala ukuran font (`sp`), radius (`dp` + *Concentric Radius*), spacing, shadow, dan efek glass.
4. **Larangan Hardcode Token UI & Wajib Dukung Light/Dark Mode:**
   Dilarang menulis warna (`Color(0xFF...)`), `fontSize`, atau `BorderRadius` manual di file fitur/halaman; semua wajib memakai token dari folder desain global agar *Theme Switcher* bekerja seragam di seluruh aplikasi.
5. **Batas Keras Workspace (`servio_web_13` Read-Only):**
   Dilarang keras mengubah, menambah, atau menghapus file apa pun di dalam `servio_web_13/`.
6. **Arsitektur *Feature-First* & Pemisahan UI vs Logika:**
   Pisahkan `lib/core/`, `lib/shared/`, dan `lib/features/<fitur>/` (`models/`, `services/`, `controllers/`, `screens/`, `widgets/`). Jangan mencampur request HTTP mentah atau logika bisnis di dalam `build()`.
7. **Wajib Pakai Komponen Global Bersama & Patuh [navigasi-menu.md](./navigasi-menu.md):**
   Gunakan komponen bersama di `lib/shared/widgets/` (Telegram Floating Bottom Bar, Shopee Top Header, Glass Surface, Button, Input, Badge, Shimmer, Empty/Error State, Toast, Bottom Sheet) tanpa duplikasi di tiap fitur, serta patuhi peta visibilitas Bottom Bar.
8. **Standar Penamaan & Utilitas Terpusat:**
   Gunakan `snake_case.dart` dan `PascalCase`, serta pusatkan helper format Rupiah, tanggal WIB, dan kalkulasi jarak di `lib/core/utils/`.
9. **Kepatuhan Kontrak API, Keamanan & Gap Web:**
   Seluruh integrasi & validasi mengacu pada [docs/customer/](./customer/00-INDEX-DAN-RINGKASAN-ARSITEKTUR.md), [docs/worker/](./worker/00-INDEX-DAN-ARSITEKTUR-WORKER.md), dan [docs/kebutuhan/](./kebutuhan/00-INDEX-KEBUTUHAN-AWAL-MOBILE.md). Dilarang hardcode secret/kredensial.
10. **Verifikasi Wajib Sebelum Selesai:**
    Pastikan tidak ada file `.dart` > 1000 baris, jalankan `flutter analyze` dan `flutter test`, serta pastikan `servio_web_13/` tidak berubah.
