# 00 — Index & Ringkasan Arsitektur Worker SERVIO (Hasil Analisis `servio_web_13`)

> **Tujuan Dokumen:** Referensi lengkap (*zero-omission*) seluruh fitur, alur (*flow*), data yang dibutuhkan, halaman, konten UI yang tampil, serta kontrak API backend untuk role **Worker / Teknisi Lapangan (`WORKER_TECHNICIAN`)** pada proyek web `servio_web_13`, sebagai acuan perancangan aplikasi mobile Flutter (`servio_mobile`).
> **Constraint:** Analisis murni dari `servio_web_13` (tanpa mengubah kode `servio_web_13` dan belum ada implementasi kode Flutter).

---

## 1. Daftar Dokumen Analisis Worker (`docs/worker/`)

| File | Cakupan Utama |
| :--- | :--- |
| [00-INDEX-DAN-ARSITEKTUR-WORKER.md](./00-INDEX-DAN-ARSITEKTUR-WORKER.md) | Indeks, Role Guard `(business)/layout.tsx`, Navigasi (`AppShell`, `Navbar`, `RoleSidebar`, `BottomNav`), Redirect, Peta API, dan Inventaris Halaman/Komponen Worker |
| [01-AUTH-UNDANGAN-DAN-AKTIVASI-WORKER.md](./01-AUTH-UNDANGAN-DAN-AKTIVASI-WORKER.md) | Login Worker (`/auth/login`), Aktivasi Undangan (`/auth/invitation`), Aktivasi Khusus (`/worker/activate`), Invarian Single Active Worker, dan Kontrak Backend `WorkerInvitationController` |
| [02-DASHBOARD-PROFIL-PANDUAN-DAN-CHAT-WORKER.md](./02-DASHBOARD-PROFIL-PANDUAN-DAN-CHAT-WORKER.md) | Dashboard Teknisi (`/worker/dashboard`), Profil & Portofolio (`/worker/profile`), Panduan SOP (`/worker/guide`), dan Chat Realtime (`/worker/chat`) |
| [03-MANAJEMEN-PEKERJAAN-DAN-GARANSI-REWORK.md](./03-MANAJEMEN-PEKERJAAN-DAN-GARANSI-REWORK.md) | Daftar Pekerjaan (`/worker/jobs` — 6 tab, 4 metrik), Pekerjaan Garansi Rework (`/order-jasa/worker/warranty-jobs/*`), Modal Tolak & Selesai Garansi, serta `ServiceOrderCard` |
| [04-DETAIL-PEKERJAAN-EKSEKUSI-05B-DAN-LEGACY.md](./04-DETAIL-PEKERJAAN-EKSEKUSI-05B-DAN-LEGACY.md) | Detail Tugas (`/worker/jobs/[jobId]`), State Machine 13 tahap `05B`, 3 Modal Eksekusi (`WorkerDiagnosisFormModal`, `WorkerInPersonConsentModal`, `WorkerFinishFormModal`), serta Alur Legacy/Mock (`/materials`, `/proof`, `WorkerDiagnosisDecisionWorkspace`, `WorkerSparepartStation`) |
| [05-KONTRAK-API-GAP-DAN-CHECKLIST-VERIFIKASI.md](./05-KONTRAK-API-GAP-DAN-CHECKLIST-VERIFIKASI.md) | Kontrak Eksak & Validasi Backend `order-jasa-service`, Daftar Gap/Mismatch Web vs Backend, Pemetaan Live API vs Mock, dan Checklist Verifikasi Kelengkapan (`[x]`) |

---

## 2. Role Guard & Layout Wrapper `(business)/layout.tsx`

- **Sumber:** `src/app/(business)/layout.tsx`, `loading.tsx`, `error.tsx`, `src/lib/roleNavigation.ts`
- **Role Target:** `WORKER_TECHNICIAN` (`portalName: "Portal Teknisi Lapangan"`, `roleLabel: "Teknisi Lapangan"`) untuk prefix `/worker` atau `/business/worker`.
- **Aturan Guard:**
  1. **Bypass Aktivasi:** Jika `pathname.startsWith("/worker/activate")`, layout langsung merender `{children}` **tanpa** `AppShell` dan tanpa guard peran.
  2. **Auto-Switch Role:** Jika `activeRole !== "WORKER_TECHNICIAN"`, tetapi user memiliki `WORKER_TECHNICIAN` pada `user.activeRole` atau `user.availableRoles`, `useEffect` otomatis memanggil `switchRole("WORKER_TECHNICIAN")`.
  3. **Loading Auth:** Menampilkan `<ServioLoadingScreen message="Memuat Portal Bisnis..." subMessage="Menyiapkan hak akses mitra SERVIO" />`.
  4. **Role Mismatch (`!isRoleMatching`):** Menampilkan `<PermissionDenied requiredRole="WORKER_TECHNICIAN" />` dengan tombol `"Beralih ke Peran Teknisi Lapangan"` (`switchRole("WORKER_TECHNICIAN")`) dan `"Kembali ke Beranda"` (`/`).
- **Loading & Error Boundary:**
  - `loading.tsx`: Progress bar gradient `#0F4C81` → `sky-400` → `#F43F5E` di puncak viewport.
  - `error.tsx`: `<ErrorState title="Gagal Memuat Workspace Mitra" onRetry={reset} />` (*catatan: tombol fallback error-nya mengarah statis ke `/provider/dashboard`, bukan `/worker/dashboard`*).

---

## 3. Navigasi Global Worker (`AppShell`, `Navbar`, `RoleSidebar`, `BottomNav`)

### 3.1 `AppShell` (`src/components/layout/AppShell.tsx`)
- Untuk rute `/worker/*` non-chat: `isOperationalRoute = true`, `isDashboardRole = true`, `showFooter = false`, memberi padding bawah `pb-20 md:pb-12` untuk ruang `BottomNav`.
- Untuk `/worker/chat`: diperlakukan sebagai `isChatRoute` (viewport terkunci `h-[100dvh] max-h-[100dvh] overflow-hidden`, `p-0`, tanpa `Footer` dan tanpa `BottomNav`).

### 3.2 `Navbar` (`src/components/navigation/Navbar.tsx`)
- **Kiri:** Tombol toggle sidebar + Logo `/brand/logo.png` + `"Servio"` (menuju `/worker/dashboard`).
- **Tengah:** Pill nama organisasi/bengkel induk (`user.organizationName || "WORKER TECHNICIAN"`).
- **Kanan:**
  - Lonceng Notifikasi (`GET /api/v1/notifications?limit=5`, cache 30s, tombol `"Tandai Semua Dibaca"` via `notificationsApi.markAllAsRead()`).
  - Dropdown Profil (avatar via `useWorkerPhoto()` + fallback `user.avatar`, `user.name`, subtitle `"worker technician"`):
    - `Profil Akun` → `/worker/profile`
    - `Pengaturan` → `/settings` (*catatan: route `/settings` tidak ada di `src/app/`*)
    - `Keluar / Logout` → `logout()` + redirect ke `/`.

### 3.3 `RoleSidebar` (`src/components/navigation/RoleSidebar.tsx` & `src/config/navigation.ts`)
4 Section menu untuk `WORKER_TECHNICIAN` (`CANONICAL_NAVIGATION_SECTIONS.WORKER_TECHNICIAN`):
1. **Dashboard:** `Dashboard` → `/worker/dashboard`
2. **Pekerjaan:** `Pekerjaan Saya` → `/worker/jobs`, `Chat Pelanggan` → `/worker/chat`
3. **Bantuan:** `Bantuan & SOP` → `/worker/guide`
4. **Profil:** `Profil & Portofolio` → `/worker/profile`
- Footer Sidebar: Avatar (`useWorkerPhoto(user?.id)`), `user.name`, `user.email`, dan tombol `"Keluar / Logout"`.

### 3.4 `BottomNav` (`src/components/navigation/BottomNav.tsx`) — *Referensi Tab Bar Mobile!*
- Tampil pada layar mobile untuk `WORKER_TECHNICIAN` yang terautentikasi (disembunyikan di `/worker/chat`).
- **4 Tab Utama Mobile Worker:**
  1. `Dashboard` → `/worker/dashboard`
  2. `Pekerjaan` → `/worker/jobs` (mendukung `orderBadgeCount`)
  3. `Panduan SOP` → `/worker/guide`
  4. `Profil` → `/worker/profile`

### 3.5 Redirect Config (`next.config.ts`)
- `/worker/schedule` di-redirect sementara ke `/worker/jobs`.

---

## 4. Peta Microservices Backend untuk Role Worker

| Port | Service | Endpoint yang Dipakai Worker | Fungsi |
| :--- | :--- | :--- | :--- |
| `:8001` | `identity-service` | `/auth/login`, `/auth/me`, `/auth/logout`, `/invitations/{token}/preview`, `/invitations/{token}/accept`, `/auth/invitation/complete`, `/profiles/me`, `/profiles/me/avatar`, `/notifications*` | Login, aktivasi undangan teknisi (Single Active Worker), profil & upload foto avatar, notifikasi |
| `:8007` | `order-jasa-service` | `/order-jasa/worker/tasks*`, `/order-jasa/orders/{id}`, `/order-jasa/orders/{id}/consent`, `/order-jasa/worker/warranty-jobs*` | Daftar tugas 05B, terima/tolak tugas, OTW/tiba/mulai diagnosa/mulai eksekusi, kirim diagnosa & biaya, catat persetujuan lisan di lokasi, selesai kerja + bukti before/after, tutup kunjungan, lapor kendala, serta eksekusi pekerjaan garansi ulang (*rework*) |
| `:8008` | `after-sales-service` | *(S2S internal callback dari `05B`)* + halaman `/worker/jobs` juga memanggil `/after-sales/business/cases` | Membaca daftar klaim servis untuk sinkronisasi tampilan rework; update status rework dikirim server-to-server oleh `05B` |
| `:8009` + `:8089` | `chat-service` + Reverb | `/chat/conversations*`, `/chat/upload-media`, WebSocket `chat.{id}` | Chat realtime dengan pelanggan & provider naungan, kirim gambar/kamera & kartu konteks order |

---

## 5. Inventaris Lengkap Halaman & Komponen Worker (`servio_web_13`)

- **Halaman App Router Worker (9 file):**
  1. `(business)/layout.tsx`, `loading.tsx`, `error.tsx`
  2. `(public)/auth/invitation/page.tsx` (jalur undangan `kind === "WORKER"`)
  3. `(business)/worker/activate/page.tsx` (`/worker/activate`)
  4. `(business)/worker/dashboard/page.tsx` (`/worker/dashboard`)
  5. `(business)/worker/jobs/page.tsx` (`/worker/jobs`)
  6. `(business)/worker/jobs/[jobId]/page.tsx` (`/worker/jobs/[jobId]`)
  7. `(business)/worker/jobs/[jobId]/materials/page.tsx` (`/worker/jobs/[jobId]/materials` — Legacy/Mock)
  8. `(business)/worker/jobs/[jobId]/proof/page.tsx` (`/worker/jobs/[jobId]/proof` — Legacy/Mock)
  9. `(business)/worker/chat/page.tsx` (`/worker/chat`)
  10. `(business)/worker/guide/page.tsx` (`/worker/guide`)
  11. `(business)/worker/profile/page.tsx` (`/worker/profile`)
- **Komponen & Hook Khusus Worker:**
  - `src/features/order-jasa/components/worker/WorkerDiagnosisFormModal.tsx`
  - `src/features/order-jasa/components/worker/WorkerInPersonConsentModal.tsx`
  - `src/features/order-jasa/components/worker/WorkerFinishFormModal.tsx`
  - `src/features/order-jasa/components/common/ServiceOrderDetailLayout.tsx`, `CurrentOrderStatusPanel.tsx`, `ServiceOrderStageBanner.tsx`, `ServiceOrderCard.tsx` (mode `role="WORKER"`)
  - `src/components/features/worker/WorkerDiagnosisDecisionWorkspace.tsx`, `WorkerSparepartStation.tsx` (Legacy/Mock)
  - `src/features/worker/useWorkerOperations.ts`, `workerPhotoHelper.ts`

