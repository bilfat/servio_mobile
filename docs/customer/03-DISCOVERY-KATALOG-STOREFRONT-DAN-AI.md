# 03 — Discovery, Katalog Jasa/Produk, Storefront, Pencarian & Diagnosa AI

Dokumen ini merinci seluruh halaman eksplorasi layanan jasa, produk/sparepart, toko mitra (Provider & Merchant), pencarian terpadu, sistem diagnosa AI multimodal, rekomendasi, dan favorit pada `servio_web_13`.

---

## 1. Direktori Kategori (`/categories`) & Detail Kategori (`/categories/[categoryId]`)

### 1.1 Direktori Kategori (`/categories`)
- **Sumber:** `src/app/(public)/categories/page.tsx`
- **Akses:** Publik (Guest & Customer).
- **API:** `GET /api/v1/categories/tree?master_code=JASA` (`taxonomyApi.getTree`)
- **Alur & Konten UI:**
  - Badge header `"Kategori Jasa Servio Resmi (Terverifikasi)"` + banner tautan ke `/smart-discovery` + info `"Live Sync Database"`.
  - Grid 2 kolom kartu kategori:
    - Ikon (`CategoryIconRenderer`), badge opsional (`"Paling Populer"`, `"Diskon Promo"`, `"Paket Rutin"`), nama kategori, deskripsi.
    - Daftar subkategori klikable → menuju `/categories/${cat.id}?sub=${sub.id}`.
    - Tombol `"Buka Domain {cat.name}"` → menuju `/categories/${cat.id}`.
  - State: Loading (6 kartu skeleton pulse), Empty (`"Belum ada kategori layanan aktif"`), Error fallback banner.

### 1.2 Detail Kategori (`/categories/[categoryId]`)
- **Sumber:** `src/app/(public)/categories/[categoryId]/page.tsx`
- **Query Params:** `?sub=<subcategoryId>`
- **API:** `taxonomyApi.getCategory(id)`, `taxonomyApi.getSubcategories({ category_id, status: "ACTIVE" })`, `useServices()` (`publicCatalogApi.getCatalog`).
- **Alur & Konten UI:**
  - Header `<PageHeader>` dengan breadcrumb.
  - Bar pill horizontal scrollable filter subkategori (`Semua Subkategori ({N})` + masing-masing subkategori, mengubah URL `?sub=...`).
  - Banner diagnosa AI (`/smart-discovery`).
  - Grid `<ServiceCard>` hasil filter sisi klien berdasarkan kategori/subkategori.
  - Empty state kategori tidak ditemukan (tombol kembali ke `/categories`) atau layanan kosong di subkategori (tombol reset filter).

---

## 2. Katalog Jasa (`/services`) & Detail Jasa (`/services/[serviceId]`)

### 2.1 Katalog Jasa (`/services`)
- **Sumber:** `src/app/(public)/services/page.tsx`, `src/features/discovery/useServices.ts`
- **Query Params:** `?city=`, `?city_code=`, `?search=`/`?q=`, `?category=`/`?categories=`, `?subcategory=`/`?subcategories=`, `?sort=RELEVANT|PRICE_LOW|PRICE_HIGH`
- **API:**
  - `taxonomyApi.getCategories({ master: "JASA", status: "ACTIVE" })`
  - `taxonomyApi.getSubcategories({ master: "JASA", status: "ACTIVE" })`
  - `publicCatalogApi.getCatalog({ city_code, lat, lng, search })`
  - `afterSalesApi.public.getBatchRatingsSummary("SERVICE" | "PROVIDER", ids)`
- **Input & Filter:**
  - Input pencarian debounced 250ms (`searchQuery`) + tombol hapus (`X`).
  - Tombol Lokasi (membuka `LocationPickerModal`, menyinkronkan `selectedCityCode`).
  - **Filter Modal:**
    - Urutkan (`sort`): `RELEVANT`, `PRICE_LOW`, `PRICE_HIGH`
    - Multi-select checkbox Kategori (`icon | name`) & Subkategori (tombol `Pilih Semua Sub` / `Batalkan Semua`; mencentang subkategori otomatis mencentang induk kategorinya)
    - Tombol `Reset Semua Filter`, `Batalkan`, `Terapkan Filter`.
  - Chip filter aktif di bawah search bar (klik `X` hapus per filter).
- **Konten UI:** Sticky header + badge escrow + tombol `"Diagnosa AI Servio"` (`/smart-discovery`), grid 4 kolom `<ServiceCard>` dengan jarak GPS (`getStoreDistance`) & konfigurasi garansi, skeleton 4 kartu, empty state ketidakcocokan filter atau luar cakupan wilayah (`openLocationModal`).

### 2.2 Detail Jasa (`/services/[serviceId]`)
- **Sumber:** `src/app/(public)/services/[serviceId]/page.tsx`, `src/features/discovery/useServiceDetail.ts`
- **API:** `publicCatalogApi.getDetail(serviceId, cityCode)`, `publicCatalogApi.getCatalog({ city_code })`, `afterSalesApi.public.getServiceReviews(serviceId)`, `afterSalesApi.public.getBusinessReputation("PROVIDER", provId)`, `productsApi.list({ scope: "public" })`.
- **Konten UI & Interaksi:**
  - **Kolom Kiri:**
    - Galeri foto hero (fallback Unsplash berdasar kata kunci), badge subkategori & durasi, badge survei (`Gratis Biaya Survei` / `Biaya Survei: Rp...`), strip thumbnail klikable.
    - Judul jasa, chip kategori/subkategori/durasi, rating gabungan `(sAvg + pAvg) / 2`, jumlah pekerjaan selesai (`completedJobs`, fallback `142`).
    - Box Harga & Survei: `Rentang Biaya Layanan` / `Biaya Layanan`, `Status Biaya Survei` (`REQUIRED` / `OPTIONAL`), jaminan escrow.
    - Deskripsi lengkap layanan.
  - **Sidebar Kanan (`aside`):**
    - Kartu Provider Terverifikasi: avatar inisial, nama, kota kantor, reputasi rating, status `"Buka Sekarang"`, jam operasional (fallback `"08:00 - 18:00 WIB"`), jumlah pekerjaan selesai.
    - Tombol `"Lihat Toko"` (`/providers/${providerId}`) & `"Chat Toko"` (`/chat?partner_id=...&partner_type=provider&ctx_type=catalog_jasa&...`).
    - **Dropdown Cakupan Kota (`selectedCityCode`):** Memuat semua `OFFICIAL_CITIES` (default `"JKT-BARAT"`). Mengubah kota me-refetch detail layanan & memperbarui status `service.serviceable` (`Mitra Melayani` vs `Di Luar Wilayah`).
    - **Tombol Aksi:**
      - `"Pesan Layanan Sekarang"` (disabled jika `!service.serviceable`) → navigasi ke `/bookings/new?serviceId=...&providerId=...&mode=${selectedMode}` (akan meminta login customer jika guest).
      - `"Simpan ke Favorit"` → *Catatan: saat ini masih state React lokal `isFavorited` saja, belum tersimpan ke DB.*
    - Ringkasan jaminan (Escrow + Hari Garansi).
  - **Seksyen Bawah (Full Width):**
    - SOP 4 Langkah Teknisi & Lingkup Pekerjaan (`Termasuk`, `Biaya Terpisah`, `Kebutuhan`).
    - Kartu Garansi: `GARANSI AKTIF ({warDays} HARI)` dengan `warName`, `warCoverage`, `warExclusions`, `warTerms` (atau fallback proteksi platform).
    - **Ulasan Terverifikasi:** Skor rata-rata, bar distribusi 5→1 bintang, kartu Reputasi Provider (`purple-50`), daftar ulasan pelanggan + balasan resmi provider.
    - **Sparepart Terkait** (jika ada produk DB yang cocok kata kunci): maks 4 kartu menuju `/products/${productId}`.

---

## 3. Katalog Produk (`/products`) & Detail Produk (`/products/[productId]`)

### 3.1 Katalog Produk (`/products`)
- **Sumber:** `src/app/(public)/products/page.tsx`
- **Query Params:** `?search=`, `?merchantId=`, `?category=`/`?categoryId=`/`?categories=`, `?subcategory=`/`?subcategoryId=`/`?subcategories=`, `?brand=`/`?brands=`
- **API:** `taxonomyApi.getCategories/getSubcategories/getBrands`, `productsApi.list({ scope: "public", ... })`, `shopsApi.get(id)`, `afterSalesApi.public.getBatchRatingsSummary("PRODUCT" | "MERCHANT", ids)`.
- **Logika Bisnis Penting:**
  - Filter radius sisi klien: hanya menampilkan produk dari merchant dengan pengiriman aktif (`is_enabled !== false`) dalam jarak `calculateStoreDistanceKm <= Math.min(Math.max(merchantRadius || 25, 1), 80)` km dari lokasi aktif.
- **Alur & Konten UI:**
  - Search debounced 250ms, tombol `"Filter"` (Modal Sort `POPULAR | PRICE_LOW | PRICE_HIGH` + 2-kolom Kategori/Subkategori), chip filter aktif.
  - Jika `?merchantId=` aktif atau user mengklik nama toko: tampil banner profil toko (`shopsApi.get`) + tombol `"Lihat Semua Toko"`.
  - Jika hasil search cocok dengan nama toko (`matchedMerchants`): tampil kartu toko klikable di atas grid produk.
  - Grid 4 kolom `<ProductCard>` + Seksyen `"Rekomendasi Katalog dari Toko Mitra Lainnya"`, atau empty state luar jangkauan dengan tombol `openLocationModal()`.

### 3.2 Detail Produk (`/products/[productId]`)
- **Sumber:** `src/app/(public)/products/[productId]/page.tsx`
- **API:** `productsApi.get(productId)`, `productsApi.list({ limit: 12 })`, `productCompatibilitiesApi.list(productId, variantId)`, `orderBarangApi.public.checkDelivery`, `afterSalesApi.public.getProductReviews(productId)`, `afterSalesApi.public.getBusinessReputation("MERCHANT", orgId)`, `useCart().addItem`.
- **Alur & Interaksi Utama:**
  - **Galeri Carousel 2-Arah (Kolom Kiri):** Menggabungkan foto `GENERAL` lalu foto `VARIANT` (`Foto Varian: {name}`). Mengklik chip varian otomatis memindahkan slide ke foto varian tersebut; menggeser slide ke foto varian otomatis memilih varian terkait; menggeser ke foto `GENERAL` mengosongkan pilihan varian.
  - **Info Produk & Varian (Kolom Kanan):**
    - Kategori, Merek, ID singkat, Judul. (*Catatan: baris ringkasan atas di line 765–774 masih hardcoded `"4.9 • 48+ Ulasan Pelanggan • Terjual 120+ unit"`, sementara bagian ulasan di bawah memuat data live `afterSalesApi`*).
    - Harga & Stok dinamis (sesuai varian terpilih atau rentang harga & total stok).
    - Kartu Toko Merchant (link ke `/merchants/${merchantOrganizationId}/storefront`, reputasi live, kota, badge jarak).
    - **Cek Ongkir & Ketersediaan Pengiriman Live (`orderBarangApi.public.checkDelivery`):** Hijau `"Pengiriman tersedia"` vs Merah `"Pengiriman Tidak Tersedia"` (`deliveryReason` / batas radius).
    - Chip pilih varian (memicu `productCompatibilitiesApi.list`), stepper kuantitas (`1`..`selectedVariant.stock`), dan tombol:
      - `Chat Toko` (`/chat?...&ctx_type=catalog_barang...`)
      - `+ Keranjang Belanja` (`useCart().addItem` + animasi `FlyToCart` + Toast; jika HTTP 401 redirect ke `/auth/login?returnUrl=...`)
      - `Beli Langsung` (simpan item terpilih ke `localStorage.servio_selected_cart_items_v1`, arahkan ke `/checkout/products?from=detail&...`).
  - **Seksyen Bawah:** Deskripsi & Spesifikasi, Daftar Kompatibilitas Teknis, Kartu Garansi (live `warrantyPolicy` atau proteksi retur platform), Ulasan Produk Terverifikasi (live skor, bar 5→1, balasan toko), dan Produk Terkait (tab `Semua | Toko Ini | Merchant Lain`).
  - **Mobile Sticky Bar & Bottom Sheet Varian:** Bar bawah tetap (`Toko`, `Chat`, `Keranjang`, tombol `Ubah Alamat` jika di luar jangkauan atau `+ Keranjang` & `Beli Sekarang` yang membuka bottom sheet pemilih varian & jumlah).

---

## 4. Storefront Mitra (`/providers/[providerId]` & `/merchants/[merchantId]`)

Kedua storefront menyembunyikan `Navbar` dan `Footer` utama (`isStoreDetailPage`) dan memiliki pola tata letak paralel:
- **Provider Storefront (`/providers/[providerId]` & `/providers/[providerId]/storefront`):**
  - **API:** `publicCatalogApi.getStorefront(providerId)`, `taxonomyApi.getCategories/getSubcategories({ master: "JASA" })`, `afterSalesApi.publicCatalog.getBusinessReputation/getBusinessReviews("PROVIDER", providerId)`.
  - **UI:** Hero gelap (link kembali `/services`, avatar, nama, alamat, jarak GPS, jam operasional, badge skor reputasi klikable ke tab `REVIEWS`, tombol `Bagikan Toko` copy link, tombol `Hubungi Toko` modal dengan nomor WA hardcoded `+62 816-3344-556`). Sidebar kiri filter kategori + checkbox `Hanya Layanan Aktif`. Tab kanan: `Katalog Layanan` (search + sort `featured | price_asc | price_desc` + grid 3 kolom) & `Reputasi & Ulasan Provider`.
- **Merchant Storefront (`/merchants/[merchantId]/storefront`; `/merchants/[merchantId]` redirect ke `/storefront`):**
  - **API:** `shopsApi.get(merchantId)`, `taxonomyApi.getCategories({ master: "PRODUK" })`, `afterSalesApi.publicCatalog.getBusinessReputation/getBusinessReviews("MERCHANT", merchantId)`.
  - **UI:** Hero gelap (link kembali `/products`, badge `"Mitra Terverifikasi"` & `"Suku Cadang 100% Asli"`, tombol `Hubungi Toko` modal WA hardcoded `+62 812-8899-7711`). Sidebar kiri filter kategori + checkbox `Stok Ready Saja`. Tab kanan: `Katalog Produk` (search + sort + grid 4 kolom kartu ringkas dengan badge `Ready Kirim`/`Pre-Order` & garansi) & `Reputasi & Ulasan Toko`.

---

## 5. Pencarian Terpadu (`/search`)

- **Sumber:** `src/app/(public)/search/page.tsx`
- **Query Params:** `?q=`, `?category=` (`FixedDomainId | "all"`)
- **API:** `useServices()` (`publicCatalogApi.getCatalog`), `productsApi.list({ scope: "public" })`, dan `useProviders()` (*catatan: `useProviders` memakai data statis `MOCK_PROVIDERS`*).
- **Input & Filter:**
  - Bar atas: Input `query` + tombol clear, dropdown `sort` (`recommended | price_asc | price_desc | rating`), 4 tab tipe hasil (`Semua Hasil`, `Jasa Servis`, `Produk & Suku Cadang`, `Mitra Bengkel`) dengan hitungan live.
  - Sidebar filter kiri:
    - `Kategori Domain`: `all`, `repair`, `home`, `cleaning`, `maintenance`, `environment`, `automotive`
    - `Mode Pelaksanaan`: radio `ALL | HOME_SERVICE | WORKSHOP`
    - `Rating Minimum`: pill `0 | 4.0 | 4.5 | 4.8`
    - `Batas Harga Maks`: slider `Rp 50.000` – `Rp 3.000.000` (step `50.000`, default `2.000.000`)
    - Tombol `Reset`.
- **Output:** Grid gabungan `<ServiceCard>`, `<ProductCard>`, `<ProviderCard>` atau `<EmptyState>` jika 0 hasil.

---

## 6. Smart Discovery AI (`/smart-discovery`)

- **Sumber:** `src/app/(public)/smart-discovery/page.tsx`, `src/app/api/ai/*`, `src/lib/aiDiagnosis/*`
- **Akses & Guard:**
  - Guest → layar kunci (daftar benefit + tombol ke `/auth/login?returnUrl=/smart-discovery`, `/auth/register?type=customer`, `/#uji-diagnosa-ai`).
  - Role Non-Customer → layar pembatasan dengan tombol ke dashboard role-nya.
  - `CUSTOMER` terautentikasi → antarmuka chat AI full-viewport (`Navbar` & `Footer` disembunyikan).
- **Input & Batasan Lampiran:**
  - `inputMessage` (teks keluhan) + 4 chip gejala cepat.
  - Upload Foto (`image/jpeg, image/png, image/webp`, multiple; dikompres di sisi klien jika >1,8 MB menjadi maks 1280px JPEG).
  - Upload Video (`video/mp4, video/webm, video/quicktime`, maks **60 MB**; klien mengekstrak **2–4 keyframe** gambar menggunakan `<video>` + `<canvas>`).
  - Batas: Maks **8 lampiran per giliran chat**, maks **5 MB per gambar/keyframe**.
  - Sesi disimpan di `localStorage` (`servio_ai_diagnosis_session_v1`) dan dimuat ulang via `GET /api/ai/sessions/${sessionId}`; tombol `"Konsultasi Baru"` mereset sesi.
- **Pipeline Server (`POST /api/ai/diagnose`):**
  - Menyimpan media ke `storage/ai-media/<sessionId>/<uuid>.<ext>` dan log ke MySQL `servio_ai_db`.
  - Menggunakan mode `CUSTOM_AGENT` atau `GEMINI` (model default `gemini-3.8-flash`, fallback `gemini-flash-latest`, serta deterministic rule fallback jika tidak ada API key/error) dengan function-calling hingga 4 turn ke `search_services` (Port 8004) dan `search_products` (Port 8003).
- **Konten Respon Terstruktur (`AiStructuredResponse`):**
  - Header diagnosa (`deviceCategory`, `urgency`: `HIGH | MEDIUM | ROUTINE`, `modelName`, `latencyMs`) atau mode `isGeneralChat`
  - `summary` (ringkasan analisa)
  - `causes[]` (daftar dugaan penyebab) & `solutions[]` (langkah solusi)
  - `safetyWarning` (peringatan K3 jika berbahaya)
  - `needsClarification` + `clarifyingQuestion` + chip `quickReplies[]` klikable
  - `recommendedServices[]` terhubung katalog asli (tombol `"Pesan Sekarang"` mencatat konversi via `POST /api/ai/feedback` lalu navigasi ke `bookingUrl`)
  - `recommendedProducts[]` terhubung katalog asli (tombol `"Lihat Produk"` mencatat konversi lalu ke `productUrl`)
  - Tombol umpan balik `Membantu` (`UP`) / `Kurang Tepat` (`DOWN`) (`POST /api/ai/feedback`).

---

## 7. Rekomendasi (`/recommendations`) & Favorit (`/favorites`)

- **`/recommendations` (`src/app/(customer)/recommendations/page.tsx`):**
  - *Status: Mock lokal (`INITIAL_RECOMMENDATIONS`, 3 kartu statis).*
  - Menampilkan kategori, nama aset, judul saran, alasan, estimasi penghematan, tombol `"Panggil Teknisi Sesuai Saran"` (`/bookings/new?serviceId=...&source=ai-advisor`), serta tombol `ThumbsUp` / `ThumbsDown` lokal dengan `<Toast>`.
- **`/favorites` (`src/app/(customer)/favorites/page.tsx`):**
  - *Status: Mock lokal (`INITIAL_FAVORITES`, 2 kartu statis).*
  - Menampilkan badge mode (`HOME_SERVICE` / `WORKSHOP`), tombol hapus (ikon sampah, update state lokal + `<Toast>`), judul jasa, provider, nama teknisi, tanggal booking terakhir, harga, rating, dan tombol `"Pesan Ulang Instan"` (`/bookings/new?serviceId=...&providerId=...&technician=...`). Menampilkan `<EmptyState>` dengan link ke `/search` jika semua dihapus.
