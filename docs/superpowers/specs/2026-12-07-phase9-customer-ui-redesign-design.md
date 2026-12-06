# Phase 9 — Customer UI Redesign, 5-Tab Navigation & Impeccable Visual Coherence Design Spec

- **Branch:** `feat/phase1-foundation-auth` (continuing from Phase 8 `5d41bb4`)
- **Scope:** 100% Frontend-Only (`servio_mobile` Customer UX/UI). Role Worker & `servio_web_13/` remain untouched.
- **Target Aesthetic:** Modern Precision & Trustworthy Glass + 3-Layer Visual Depth (`surfaceSubtle` `#F8FAFC` canvas, `#FFFFFF` / `#111A2C` elevated cards, semantic domain hues, & Servio Crimson–Indigo–Navy gradients).

## 1. Visual Architecture & `impeccable` System Rules
- **No White-on-White Flattening:** Light Mode scaffold canvas uses `colors.surfaceSubtle` (`#F8FAFC`) while cards use `colors.surfaceCard` (`#FFFFFF`) with crisp `1px` `colors.border` borders. Dark Mode uses `colors.background` (`#090E1A`) canvas and `#111A2C` / `#1A263E` layers.
- **No One-Sided Vertical Accent Bars (`craft-floor`):** Never draw thick vertical stripes down one edge of rounded cards; convey state through soft full-perimeter borders, leading colored icon wells, and status badges.
- **Semantic Multi-Hue Domain Palette (`ServioDomainPalette`):** 8 distinct soft-tinted icon & card washes derived solely from `ServioColorTokens` tokens (zero hardcoded `Color(0x...)` outside `lib/core/theme/`).
- **Web-Faithful S-Pay Gradient Card:** Diagonal `#F43F5E -> #6D28D9 -> #0F4C81` gradient with frosted inner escrow readout (`Escrow Terproteksi`, balance + eye toggle, `1. Titip Dana · 2. SOP · 3. Rilis/Refund`, loyalty coins chip).

## 2. Navigation & Header Structure (`Opsi A` + `Solusi N1`)
- **5 Bottom Tabs:**
  - `0`: `Beranda` (`CustomerHomeTab`)
  - `1`: `Jasa` (`ServicesCatalogScreen` embedded)
  - `2`: `Tanya AI` (`AiDiscoveryTab` — highlighted center spotlight button)
  - `3`: `Belanja` (`ProductsCatalogScreen` embedded)
  - `4`: `Profil` (`CustomerAccountHubTab`, with `accountActionDot` when unread notifications > 0)
- **Dynamic Header:**
  - Tabs `0, 1, 3` (`Beranda`, `Jasa`, `Belanja`): `ShopeeTopHeader` displays GPS location + Search pill + **strictly 2 right-side icons** (`🛒 Keranjang` with bounce key + `💬 Chat`).
  - Tab `2` (`Tanya AI`): clean full-height AI studio surface (no `ShopeeTopHeader`).
  - Tab `4` (`Profil`): hides `ShopeeTopHeader`; renders Shopee-style gradient profile top bar with **`⚙️ Pengaturan`** (`/settings`), **`🛒 Keranjang`**, and **`💬 Chat`**.
- **Focused Routes (`showBottomBar == false`):**
  - `/orders` (`OrdersHubScreen` wrapping `OrdersHubTab`), `/notifications` (`CustomerNotificationsPage` wrapping `CustomerNotificationsScreen`), `/settings` (`CustomerSettingsScreen`), `/profile` (`ProfileDetailScreen` — `Ubah Profil` Shopee-style).

## 3. Core Flows & Components
- **Onboarding (5 Slides) & Assets:** Clean white/subtle editorial stage (`Image.asset('assets/images/onboarding_1.png'...'5.png')` with `OnboardingIsometricScenePainter` fallback) paired with rounded bottom CTA card (`Masuk` & `Buat Akun` side-by-side).
- **Auth (`LoginScreen` & `RegisterCustomerScreen`):** Curved wave brand-gradient header + rounded top-corner white sheet form + gradient primary CTA + SSO row.
- **Home (`CustomerHomeTab`):** Top Search -> **Web-styled S-Pay Escrow Card** -> (Active Order live banner if any) -> **directly 2×4 Multi-Color `BigCategoryGrid`** (no middle promo banner) -> Curated `HomeCatalogFeed`.
- **Separated Catalogs & Search:** `CategoriesScreen` (`[Layanan Jasa]` | `[Suku Cadang & Produk]`), `UnifiedSearchScreen` (`Semua | Jasa | Barang | Mitra`).
- **3-Stage `FlyToCartOverlay`:** Mirrors `servio_web_13/src/components/feedback/FlyToCart.tsx` (lift `1.12x` -> parabolic curve dive `0.2x` + `360°` spin into Header Cart `GlobalKey` -> header cart bounce). Respects `AppMotion.shouldReduceMotion` & disposes cleanly on route pop.
- **Profile (`Solusi N1`), Settings (`Switch` Dark Mode) & Edit Profile:**
  - `Profil` tap Avatar/Nama -> `/profile` (`Ubah Profil`). `ThemeSwitcherTile` removed from `Profil`.
  - `CustomerSettingsScreen` (`/settings`) hosts `Mode Gelap` single `Switch`, `Biometrik` `Switch`, `Ubah Profil`, `Buku Alamat`, `NIK`, `Keamanan`, `Rekening S-Pay`, `Bantuan`, & `Keluar Akun`.
  - `Ubah Profil` (`ProfileDetailScreen`) presents centered avatar + `"Ubah"` picker + Shopee-style inline editable rows (`Nama`, `Bio`, `Gender`, `Tanggal Lahir`, `NIK`, `No. HP`, `Email`).
- **Global Visual Coherence (`Orders`, `AI`, `S-Pay`, `Warranties`, `Booking`, `Cart/Checkout`):** Unified `surfaceSubtle` canvas, colored anchor headers, status-tinted icon wells, and 4-dot mini progress stepper on order cards.
