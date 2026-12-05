# 02 — Dashboard, Profil & Portofolio, Panduan SOP & Chat Worker

Dokumen ini merinci seluruh halaman operasional non-detail-order bagi teknisi lapangan: Dashboard (`/worker/dashboard`), Profil & Telemetry (`/worker/profile`), Buku Saku SOP (`/worker/guide`), dan Chat Realtime (`/worker/chat`).

---

## 1. Dashboard Teknisi Lapangan (`/worker/dashboard`)

- **Route URL:** `/worker/dashboard`
- **Sumber:** `src/app/(business)/worker/dashboard/page.tsx`
- **Data & Sinkronisasi:** Memakai `useOrderJasa()` (`GET /api/v1/order-jasa/worker/tasks?per_page=50`), cache `localStorage` (`servio_cache_service_orders_v3_worker`), polling 25 detik, dan `BroadcastChannel("servio_order_jasa_channel")`.

### 1.1 Header Persisten & Toggle Kesiapan
- **Data Tampil:** Foto profil (`useWorkerPhoto` / inisial), dot status (`emerald` berdenyut vs `amber`), badge `"Teknisi Lapangan"`, nama bengkel naungan (`user?.activeOrganization?.name || businessProfile?.name`), sapaan `"Halo, {workerName}"`.
- **Tombol Toggle Kesiapan:** `"Siap Bertugas (Online)"` ↔ `"Sedang Istirahat"`.
  - *Catatan:* Saat ini disimpan di state lokal & `localStorage` (`servio_worker_readiness`), **belum memanggil API backend**.

### 1.2 Tab 1 — `Tugas Aktif & Operasional` (`OPERATIONAL`, default)
- **4 Kartu KPI (Dihitung dari `myOrders`):**
  1. `Sedang Berlangsung` (`ongoingOrders.length`): status bukan `COMPLETED`/`CANCELLED`/`REFUNDED` dengan `subStatus` di `WORKER_OTW`, `WORKER_ARRIVED`, `DIAGNOSING`, `WAITING_CUSTOMER_CONSENT`, `PRICE_APPROVED`, `EXECUTING`, `WORK_FINISHED`, `AWAITING_CUSTOMER_CONFIRMATION`.
  2. `Tugas Hari Ini` (`todayOrders.length`): `schedule.date === todayStr` & non-terminal.
  3. `Terjadwal Mendatang` (`futureOrders.length`): `schedule.date > todayStr` & non-terminal.
  4. `Selesai Bulan Ini` (`monthPerformance.totalDone`): rincian `{fullRepairCompleted} Servis • {diagnosisOnlyCompleted} Diagnosa`.
- **Kartu Hero Tugas Aktif (`activeJob`):**
  - Prioritas pemilihan: `ongoingOrders[0]` → `todayOrders` berstatus `WORKER_ACCEPTED` → `ASSIGNED_PENDING`/`ASSIGNED` → `todayOrders[0]`.
  - **Data Tampil:** Badge tahap (`getWorkerStageBadge`), `#orderNumber`, tanggal & slot jam, judul layanan, keluhan pelanggan, nama & telepon pelanggan (tombol klik `tel:` dan `wa.me`), serta alamat lengkap.
  - **Satu Tombol Aksi Utama Kontekstual (Live API):**
    - `ASSIGNED_PENDING` / `ASSIGNED` → `"TERIMA PENUGASAN INI SEKARANG"` (`acceptAssignment`)
    - `WORKER_ACCEPTED` → `"MULAI PERJALANAN (OTW)"` (`startTrip`) + link `"Lihat Rute & Detail Tugas"` (`/worker/jobs/{id}`)
    - `WORKER_OTW` → `"SAYA SUDAH TIBA DI LOKASI"` (`arriveAtLocation`) + link `"Buka Lembar Kerja"` (`/worker/jobs/{id}`)
    - Tahap lainnya → Link `"BUKA LEMBAR KERJA TUGAS & SOP"` (`/worker/jobs/{id}`).
  - **Empty State Hero:** `"Tidak Ada Pekerjaan Sedang Berlangsung"`.
- **Antrean Tugas Hari Ini (`todayOrders`):** Daftar ringkas tugas hari ini + link `"Buka Lembar Kerja"` (`/worker/jobs/{id}`) & tombol pindah ke tab `"Buka Papan Jadwal"`.

### 1.3 Tab 2 — `Papan Jadwal & Antrean` (`SCHEDULE`)
- Tombol `"Sinkron Data"` (`refreshOrders(true)`).
- **Sub-filter Pills:** `Semua` (`ALL`), `Sedang Berjalan` (`ONGOING`), `Hari Ini` (`TODAY`), `Mendatang` (`FUTURE`), `Selesai` (`COMPLETED`).
- **Input Pencarian (`searchQuery`):** Mencocokkan `orderNumber`, judul layanan, `customerName`, `city`, `district`.
- Daftar kartu tugas menuju `/worker/jobs/{order.id}`.

### 1.4 Tab 3 — `Performa & SOP K3` (`PERFORMANCE_SOP`)
- **Performa Bulan Ini:** Total selesai, breakdown Full Repair vs Selesai Tahap Diagnosis, dan persentase `completionRate`.
- **Checklist APD & Peralatan K3 (6 item interaktif lokal):** `helm_apd`, `sarung_tangan`, `multimeter`, `manifold_freon`, `toolkit_lengkap`, `app_aktif` (state React lokal) + tombol ke `/worker/guide` (`"Buku Saku SOP Lengkap"`).
- **Ringkasan 14 Tahapan Resmi Siklus Servis Servio:** Grid statis tahap 1–14.

---

## 2. Profil & Portofolio Teknisi (`/worker/profile`)

- **Route URL:** `/worker/profile`
- **Sumber:** `src/app/(business)/worker/profile/page.tsx`, `useWorkerOperations.ts`, `workerPhotoHelper.ts`
- **Header & Identitas Teknisi:**
  - Tombol kembali ke `/worker/dashboard`.
  - **Upload & Hapus Foto Profil:**
    - Input file `accept="image/*"` (validasi tipe `image/*`, maks **5 MB**).
    - Menyimpan preview ke `localStorage` (`servio_worker_profile_photo`) + `BroadcastChannel` (`servio_worker_photo_channel`) agar sinkron antar tab/Navbar/Sidebar, lalu mengunggah ke **Live API** `POST /api/v1/profiles/me/avatar` (`profileApi.uploadAvatar`) dan memanggil `refreshUser()`.
    - Tombol `"Hapus Foto"` menghapus dari `localStorage` dan memanggil `profileApi.updateProfile({ photo_path: "" })` (*catatan: backend `ProfileOrganizationController::updateMyProfile` belum memproses field `photo_path`*).
  - Badge: `"Akun Terverifikasi"`, `"ID: {displayEmployeeId}"` (`WRK-001` fallback), `"Mitra / Bengkel Induk: {displayProvider}"`.
- **Toggle Ketersediaan Operasional (`AVAILABLE` / `UNAVAILABLE`):**
  - Saat mount memanggil `GET /api/v1/worker/availability`; saat diklik memanggil `PATCH /api/v1/worker/availability` (`workerApi.updateAvailability`).
  - *Catatan Gap Kritis:* Endpoint `/worker/availability` belum terdaftar di `identity-service/routes/api.php`, sehingga di runtime akan mengembalikan 404/error toast `"Gagal memperbarui status ketersediaan."` kecuali ditambahkan di backend.
- **4 Kartu Metrik Operasional:**
  1. `Bengkel / Workshop` (`displayProvider`)
  2. `Jadwal Kerja Bengkel` (dari `localStorage.servio_workshop_schedule` atau default `"Senin - Sabtu, 08:30 - 17:00 WIB"`)
  3. `Kontak WhatsApp` (`displayPhone` & `displayEmail`)
  4. `Status Kehadiran Hari Ini` (`"Hadir & Siap Tugas"` vs `"Tidak Tersedia (OFF)"`)
- **Seksyen Kompetensi Layanan:**
  - Mengambil dari `repo.getWorkerCapabilities(worker.id)` (in-memory mock, fallback dari `user.workerProfile.capabilities`).
  - Ditampilkan dalam struktur tree `Category → Subcategory → Master Services` + ringkasan `{N} Kategori • {N} Subkategori • {N} Layanan Dikuasai`.
- **Seksyen Pelacakan Lokasi (Telemetry GPS):**
  - Badge `"● Sedang Aktif"` / `"○ Tidak Aktif"`, info tujuan berbagi lokasi (Provider), koordinat terakhir, akurasi GPS, dan status sesi (`TRACKING_OFF` / aktif / `TRACKING_PERMISSION_DENIED` / `TRACKING_LOCATION_UNAVAILABLE`).
  - Tombol `"Aktifkan Pelacakan"` / `"Hentikan Pelacakan"`: meminta `navigator.geolocation.getCurrentPosition` (timeout 5s, `enableHighAccuracy: true`) dan menyimpan state di **in-memory `DomainRepository`** (Mock/local, belum memanggil backend tracking API).

---

## 3. Panduan SOP & Batasan Wewenang (`/worker/guide`)

- **Route URL:** `/worker/guide`
- **Sumber:** `src/app/(business)/worker/guide/page.tsx` *(100% statis/interaktif sisi klien, tanpa API)*
- **Header & Diagram Alur:** Tombol kembali ke `/worker/dashboard`, link ke `/worker/jobs`, badge `"v2.6 Locked Flow"`, serta diagram alur 8 node (`Booking Pelanggan` → `Terima Provider` → `Service Order` → `Penugasan Teknisi` → `8 Langkah Eksekusi` → `Kirim Bukti` → `Konfirmasi Pelanggan` → `Uang Aman & Garansi`).
- **4 Tab Konten:**
  1. `8 Langkah SOP` (`STEPS`, default):
     - Input search (`searchQuery` + clear `✕`) + tombol `"Buka Semua"` / `"Tutup Semua"`.
     - 8 Accordion langkah eksekusi: (1) Lihat & Terima Tugas (`ASSIGNED`), (2) Persiapkan Pekerjaan, (3) Berangkat ke Lokasi (`DISPATCHED`), (4) Tiba di Lokasi (`ARRIVED`), (5) Diagnosis & Pemeriksaan, (6) Konfirmasi Perubahan Biaya & Material, (7) Kerjakan Layanan (`IN_PROGRESS`), (8) Selesaikan & Serahkan Bukti (`PROOF_SUBMITTED`).
     - Tiap langkah memuat: Tujuan, Konteks yang Wajib Dipahami, Contoh Konteks Nyata, Aturan Mutlak SOP, Tindakan Teknisi, Larangan Khusus, Meta Tombol, Langkah Berikutnya, dan Tips Teknisi Ahli.
  2. `Batasan Wewenang` (`ROLE_LOCK`): Perbandingan 2 kolom — **10 Hak & Wewenang Sah (BOLEH)** vs **10 Larangan Mutlak Teknisi (TIDAK BOLEH)**.
  3. `Biaya & Sparepart` (`COST_MATERIAL`): Prinsip *Customer as Exclusive Approval Owner*, flowchart 4 tahap *Price Adjustment*, mode hadir vs remote, 3 sumber suku cadang (*Provider-Owned*, *Partner Store*, *Self-Purchase*), serta aturan pemblokiran layanan (`MANDATORY_PART_BLOCKED`).
  4. `Garansi & Uang Aman` (`POST_SERVICE`): 4 kartu edukasi pasca-kerja (Konfirmasi Pelanggan, Escrow & Pelepasan Uang, Sertifikat Garansi 30–90 hari, Penanganan Sengketa).

---

## 4. Chat Pelanggan & Provider (`/worker/chat`)

- **Route URL:** `/worker/chat` (juga menerima query params inisiasi chat seperti `partner_id`, `partner_type`, `ctx_type=order_jasa`, `ctx_id`, dll.)
- **Sumber:** `src/app/(business)/worker/chat/page.tsx` → `<UniversalChatView currentEntityRole="worker" portalTitle="Chat Pelanggan (Teknisi Lapangan)" />`
- **API & Realtime (`chat-service` `:8009` + Reverb `:8089`):**
  - `POST /api/v1/chat/conversations/initiate`
  - `GET /api/v1/chat/conversations`
  - `GET /api/v1/chat/conversations/{id}/messages`
  - `POST /api/v1/chat/conversations/{id}/messages`
  - `PATCH /api/v1/chat/conversations/{id}/status` (`read`)
  - `POST /api/v1/chat/upload-media`
  - WebSocket Laravel Reverb channel `chat.${activeChatId}` (`message.new`, `message.status_updated`, chime audio).
- **Perilaku Khusus Role Worker:**
  - `getActorContext()` memakai data `user` yang login (fallback dev: `"Ahmad Teknisi"`, `WORKER_TECHNICIAN`, `acfdfc27-9ba5-472f-bec1-3c372f47fff6`).
  - Saat membuka link konteks `order_jasa` dari kartu order, `resolveContextDetails()` mengarahkan `actionUrl` ke `/worker/jobs/${ctxId}`.
  - **Fitur UI:** Pane kiri daftar inbox (search nama/pesan, 4 tab filter UI `Semua | Pesanan | Katalog | Garansi`), pane kanan ruang obrolan (badge role lawan bicara — `Pelanggan` atau `Provider Jasa`, kartu konteks interaktif, upload gambar galeri dengan kompresi WebP maks 1280px, `CameraCaptureModal` kamera langsung, bubble teks + status `pending`/`sent`/`delivered`/`read`).
  - *Catatan:* Ikon telepon & menu 3-titik pada header room chat belum memiliki handler aksi, dan 4 tab filter inbox belum memfilter array percakapan selain `searchQuery`.

