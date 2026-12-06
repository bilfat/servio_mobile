# Roadmap Rencana Implementasi Bertahap — SERVIO Mobile Frontend (`servio_mobile`)

> **Acuan Wajib Seluruh Fase:**  
> - PRD Lengkap: [PRD_FRONTEND.md](../../PRD_FRONTEND.md)  
> - Analisis Fitur & Alur: [docs/customer/](../../customer/00-INDEX-DAN-RINGKASAN-ARSITEKTUR.md) · [docs/worker/](../../worker/00-INDEX-DAN-ARSITEKTUR-WORKER.md) · [docs/kebutuhan/](../../kebutuhan/00-INDEX-KEBUTUHAN-AWAL-MOBILE.md)  
> - Arsitektur Navigasi: [navigasi-menu.md](../../navigasi-menu.md)  
> - Sistem Desain & Token UI: [design.md](../../design.md)  
> - Aturan Pengerjaan Ketat: [rules.md](../../rules.md) · [AGENTS.md](../../../AGENTS.md)  
> **Lingkup:** Frontend-Only (Flutter + Data Mock Lokal). Setiap fase menghasilkan aplikasi yang dapat dijalankan, diuji (`flutter test` & `flutter analyze`), serta mematuhi aturan desain [design.md](../../design.md) dan aturan ketat [rules.md](../../rules.md) (`< 1000` baris per file, 1 folder desain global tunggal, modular, `servio_web_13` *read-only*).

---

## Pembagian Sub-Sistem menjadi 6 Fase Rencana Implementasi

| Fase | Sub-Sistem & Cakupan Fitur | Dokumen Rencana |
| :---: | :--- | :--- |
| **Fase 1 (Selesai — Branch `feat/phase1-foundation-auth`)** | **Foundation, Design System Global (`lib/core/theme/`), Shared UI & Telegram Bottom Bar, Splash Screen, Onboarding 5-Slide, Login 1-Pintu, Register Customer (Opsi B 2-Step), Lupa Password, Aktivasi Worker, & Shell Preview** | [2026-12-06-phase1-foundation-splash-onboarding-auth.md](./2026-12-06-phase1-foundation-splash-onboarding-auth.md) |
| **Fase 2 (Selesai — Branch `feat/phase1-foundation-auth`)** | **Customer Super-Home, Location Picker (GPS & Cascading Wilayah), Direktori Kategori, Katalog & Detail Jasa, Katalog & Detail Produk (Carousel Varian), Storefront Provider & Merchant, Pencarian Terpadu, & Tab `Tanya AI` (Smart Discovery)** | [2026-12-06-phase2-customer-home-discovery-ai.md](./2026-12-06-phase2-customer-home-discovery-ai.md) |
| **Fase 3 (Selesai — Branch `feat/phase1-foundation-auth`)** | **Customer Booking Wizard 4-Langkah, Tab `Pesanan` Hub, Detail Order Jasa `05B` (25 sub-status, 14 tahap, & seluruh modal diagnosa/sumber sparepart/completion), Live Tracking Teknisi, Quotation, Proof, Completion, & Pembayaran Jasa** | [2026-12-06-phase3-booking-orders-service-cycle.md](./2026-12-06-phase3-booking-orders-service-cycle.md) |
| **Fase 4 (Selesai — Branch `feat/phase1-foundation-auth`)** | **Customer Keranjang Belanja, Multi-Merchant Checkout, Pembayaran Produk, Detail Order Barang `05A` (POD & 9 modal), Tracking Pengiriman, & Dompet Refund S-Pay (4 tab & pencairan 2 tahap)** | [2026-12-06-phase4-cart-checkout-order05a-spay.md](./2026-12-06-phase4-cart-checkout-order05a-spay.md) |
| **Fase 5 (Selesai — Branch `feat/phase1-foundation-auth`)** | **Customer Tab `Notif`, Chat Realtime UI + Kamera + 6 Kartu Konteks, Pusat & Detail Garansi, Retur, Komplain Mediasi, Rating & Ulasan, serta Tab `Akun` Hub ala Shopee (Profil, Buku Alamat CRUD, Keamanan, Maintenance, Loyalty, Logbook, Favorit, Rekomendasi, Support/FAQ)** | [2026-12-06-phase5-notifications-chat-aftersales-account.md](./2026-12-06-phase5-notifications-chat-aftersales-account.md) |
| **Fase 6 (Selesai — Branch `feat/phase1-foundation-auth`)** | **Portal Lengkap Worker (`WORKER_TECHNICIAN`): Top Header + Toggle Siap Bertugas, Dashboard 3-Tab, Pekerjaan 6-Tab `05B` + Garansi Rework, Detail Pekerjaan 13-Tahap + Modal Diagnosis/Consent/Finish + Material/Proof, Chat Worker, Profil Shopee-Hub + GPS + Panduan SOP 4-Tab, & Notifikasi Worker** | [2026-12-06-phase6-worker-portal.md](./2026-12-06-phase6-worker-portal.md) |
| **Fase 7 (Selesai — Branch `feat/phase1-foundation-auth`)** | **Perbaikan Paritas Penuh Role Customer (Prioritas 1–5, 100% Frontend-Only): Unifikasi State After-Sales & Rute Terhubung, Kelengkapan Retur 6-Field & QC/Refund Breakdown, Mediasi & Ulasan Multi-Target & S-Pay Mutasi, Tracking Jasa/Barang & Orders Hub, Bug Fix Alamat/Checkout/Booking, Auth/Discovery/Storefront/AI/Cart, Chat/Profil/SSO/Support, & Gerbang Verifikasi Paritas Akhir** | [2026-12-06-phase7-customer-parity-remediation.md](./2026-12-06-phase7-customer-parity-remediation.md) |
