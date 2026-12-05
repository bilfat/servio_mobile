# Phase 1: Foundation, Design System, Shells, Splash, Onboarding & Auth Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the foundational Flutter frontend architecture for `servio_mobile`—including the single global design system (`lib/core/theme/`), Telegram-style floating liquid-glass bottom bar, Shopee/Worker top headers, Splash Screen, 5-slide animated Onboarding carousel, 1-door Login, 2-step Customer Register (Opsi B), Forgot Password, Worker Invitation Activation, and interactive shell preview for Customer (5 tabs) and Worker (4 tabs) with Light/Dark theme switching.

**Architecture:** Feature-First modular Flutter architecture (`lib/core/`, `lib/shared/`, `lib/data/mock/`, `lib/features/`) driven by `ChangeNotifier` controllers and structured local mock repositories (100% frontend-only, zero backend/database dependencies). All visual tokens (colors, `Sora` + `Plus Jakarta Sans` typography, radii, spacing, glass surfaces, shadows, motion) originate exclusively from `lib/core/theme/`.

**Tech Stack:** Flutter 3.35.4 (Dart `^3.9.2`), `phosphor_flutter`, `flutter_animate`, `google_fonts`, `shared_preferences`.

**Spec & Mandatory References:**
- PRD Utama: [PRD_FRONTEND.md](../../PRD_FRONTEND.md)
- Analisis Fitur & Alur: [docs/customer/](../../customer/00-INDEX-DAN-RINGKASAN-ARSITEKTUR.md) · [docs/worker/](../../worker/00-INDEX-DAN-ARSITEKTUR-WORKER.md) · [docs/kebutuhan/](../../kebutuhan/00-INDEX-KEBUTUHAN-AWAL-MOBILE.md)
- Arsitektur Navigasi: [navigasi-menu.md](../../navigasi-menu.md)
- Sistem Desain & Token UI (Wajib): [design.md](../../design.md)
- Aturan Pengerjaan Ketat (Wajib): [rules.md](../../rules.md) · [AGENTS.md](../../../AGENTS.md)

## Global Constraints

- **Kepatuhan Penuh pada `rules.md` & `AGENTS.md` (Rule 1–10):**
  - Strictly modular: every screen, section, modal, and reusable UI primitive MUST live in its own focused `.dart` file; **no file may exceed 1000 lines** (target 150–400 lines).
  - Single Global Theme Folder (`lib/core/theme/`): **zero hardcoded `Color(0xFF...)`, raw `fontSize`, or raw `BorderRadius` inside `lib/features/` or `lib/shared/`**; all widgets read from `Theme.of(context)` / `ServioTheme` extensions.
- **Kepatuhan Penuh pada `design.md` & `navigasi-menu.md`:**
  - Light Mode tokens MUST match `design.md` (`#0F4C81` primary, `#F43F5E` secondary, `#FFFFFF` background, `#F8FAFC` subtle, `#172033` text primary, `#64748B` text secondary); Dark Mode uses Deep Navy-Slate (`#090E1A` background, `#111A2C` card, `#1A263E` elevated, `#3898EC` bright active primary, `#FB7185` secondary, `#F8FAFC` text primary).
  - Bottom Bar & Top Header MUST match `navigasi-menu.md` (Customer: 5 tab Telegram capsule + Shopee Top Header; Worker: 4 tab Telegram capsule + Worker Top Header).
- **Kepatuhan Isi & Flow terhadap `PRD_FRONTEND.md`, `docs/customer/`, `docs/worker/`, & `docs/kebutuhan/`:** Every label, input validation, onboarding slide copy, and role route MUST align with those reference docs.
- `servio_web_13/` MUST remain completely untouched (read-only); all work stays inside `servio_mobile/`.
- Frontend-only phase: no backend HTTP calls, no database drivers, and offline-safe font configuration (`GoogleFonts.config.allowRuntimeFetching = false` in tests).
- Every task must pass `flutter analyze` (zero issues), `flutter test`, and line-count check (`< 1000` lines) before moving on.

## Review Focus

- **Splash timer leak on unmount:** If the Splash widget is popped or disposed before its 1.8s delay finishes, `mounted` checks must prevent navigation on a deactivated context (pinned in Task 5).
- **Onboarding persistence flag:** Tapping `Lewati` or `Jelajahi Sebagai Tamu` must set `hasSeenOnboarding = true` in `SharedPreferences` so subsequent app launches go to Login/Guest rather than repeating Onboarding (pinned in Task 4 & Task 5).
- **OTP & cooldown edge cases:** Submitting an incomplete/wrong OTP code must show an inline validation error without authenticating, and `Kirim Ulang Kode` must remain disabled during the 30s countdown (pinned in Task 4 & Task 6).
- **Dark Mode & large `textScaler` safety:** Switching between Light and Deep Navy-Slate Dark Mode must update all surfaces cleanly with zero overflow under `textScaler: TextScaler.linear(1.3)` on Onboarding and Auth screens (pinned in Task 2, Task 5, & Task 6).
- **1-Door Login role routing:** Logging in as Customer routes to the 5-tab Customer Shell, while Worker routes to the 4-tab Worker Shell; invalid email/password shows inline error without mutating session state (pinned in Task 4 & Task 6).

---

### Task 1: Project Packages, Visual Assets & Core Utilities (`constants` & `utils`)

**Files:**
- Modify: `pubspec.yaml`
- Create (copy from `docs/assets/`): `assets/images/logo_servio.png`, `assets/images/logo_spay.png`
- Create: `lib/core/constants/app_constants.dart`
- Create: `lib/core/utils/currency_formatter.dart`
- Create: `lib/core/utils/date_formatter.dart`
- Create: `lib/core/utils/form_validators.dart`
- Test: `test/core/utils/form_validators_test.dart`
- Test: `test/core/utils/formatters_test.dart`

**Interfaces:**
- Produces:
  - `AppConstants` (`brandName = 'Servio'`, `brandTagline = 'More Than Service, A Better Everyday.'`, `otpLength = 6`, `otpCooldownSeconds = 30`, `otpValiditySeconds = 300`, `minPasswordLength = 8`, `maxCoverageRadiusKm = 80.0`)
  - `CurrencyFormatter.formatIdr(num amount) -> String`
  - `DateFormatter.formatCountdown(int totalSeconds) -> String`
  - `FormValidators.validateRequired(String? value, String label) -> String?`
  - `FormValidators.validateEmail(String? value) -> String?`
  - `FormValidators.validatePhone(String? value) -> String?`
  - `FormValidators.validatePassword(String? value) -> String?`
  - `FormValidators.validateConfirmPassword(String? value, String original) -> String?`
  - `FormValidators.validateOtp(String? value) -> String?`
  - `FormValidators.validateNik(String? value) -> String?`

- [ ] **Step 1: Update `pubspec.yaml` and copy brand assets**

Add `phosphor_flutter`, `flutter_animate`, `google_fonts`, and `shared_preferences` to `pubspec.yaml`, declare `assets/images/`, copy `docs/assets/logo_servio.png` -> `assets/images/logo_servio.png` and `docs/assets/logo-Spay.png` -> `assets/images/logo_spay.png`, then run `flutter pub get`.

- [ ] **Step 2: Write the failing tests for validators and formatters**

```dart
// test/core/utils/form_validators_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:servio_mobile/core/utils/form_validators.dart';

void main() {
  test('validateEmail rejects empty and malformed emails', () {
    expect(FormValidators.validateEmail(''), isNotNull);
    expect(FormValidators.validateEmail('bukan-email'), isNotNull);
    expect(FormValidators.validateEmail('customer@servio.id'), isNull);
  });

  test('validatePassword enforces min 8 chars and confirm matches', () {
    expect(FormValidators.validatePassword('1234567'), isNotNull);
    expect(FormValidators.validatePassword('12345678'), isNull);
    expect(FormValidators.validateConfirmPassword('123', '12345678'), isNotNull);
    expect(FormValidators.validateConfirmPassword('12345678', '12345678'), isNull);
  });

  test('validateOtp enforces 6 digits and validateNik enforces 16 digits', () {
    expect(FormValidators.validateOtp('12345'), isNotNull);
    expect(FormValidators.validateOtp('123456'), isNull);
    expect(FormValidators.validateNik('320101'), isNotNull);
    expect(FormValidators.validateNik('3201011205980001'), isNull);
  });
}
```

```dart
// test/core/utils/formatters_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:servio_mobile/core/utils/currency_formatter.dart';
import 'package:servio_mobile/core/utils/date_formatter.dart';

void main() {
  test('CurrencyFormatter formats IDR with thousand dots', () {
    expect(CurrencyFormatter.formatIdr(0), 'Rp 0');
    expect(CurrencyFormatter.formatIdr(150000), 'Rp 150.000');
  });

  test('DateFormatter formats countdown MM:SS', () {
    expect(DateFormatter.formatCountdown(30), '00:30');
    expect(DateFormatter.formatCountdown(300), '05:00');
  });
}
```

- [ ] **Step 3: Run tests to verify they fail**

Run: `flutter test test/core/utils/`
Expected: FAIL because `app_constants.dart`, `form_validators.dart`, `currency_formatter.dart`, and `date_formatter.dart` do not exist yet.

- [ ] **Step 4: Implement constants, formatters, and validators**

Create `lib/core/constants/app_constants.dart`, `lib/core/utils/currency_formatter.dart`, `lib/core/utils/date_formatter.dart`, and `lib/core/utils/form_validators.dart` matching the exact signatures above. Keep each file under 120 lines.

- [ ] **Step 5: Run tests & analyzer to verify pass**

Run: `flutter test test/core/utils/ ; flutter analyze`
Expected: All tests PASS and `No issues found!`

---

### Task 2: Single Global Design System (`lib/core/theme/`)

**Files:**
- Create: `lib/core/theme/app_colors.dart`
- Create: `lib/core/theme/app_typography.dart`
- Create: `lib/core/theme/app_radius.dart`
- Create: `lib/core/theme/app_spacing.dart`
- Create: `lib/core/theme/app_shadows.dart`
- Create: `lib/core/theme/app_glass.dart`
- Create: `lib/core/theme/app_motion.dart`
- Create: `lib/core/theme/app_theme.dart`
- Create: `lib/core/theme/theme_controller.dart`
- Test: `test/core/theme/app_theme_test.dart`

**Interfaces:**
- Consumes: `google_fonts`, `shared_preferences`
- Produces:
  - `ServioColorTokens extends ThemeExtension<ServioColorTokens>` (`primary`, `primaryDark`, `primaryLight`, `primaryBright`, `secondary`, `secondaryDark`, `secondaryLight`, `sky`, `skyLight`, `ivory`, `ivoryLight`, `background`, `surfaceCard`, `surfaceElevated`, `surfaceSubtle`, `surfaceSoft`, `border`, `textPrimary`, `textSecondary`, `textMuted`, `textDisabled`, `success`, `successSubtle`, `warning`, `warningSubtle`, `error`, `errorSubtle`, `info`, `infoSubtle`, `glassFill`, `glassBorder`)
  - `extension ServioThemeContext on BuildContext` (`servioColors`, `servioText`, `isDarkMode`)
  - `AppTypography` (`displayHero`, `h1`, `h2`, `h3`, `bodyPrimary`, `bodySecondary`, `caption`, `microLabel`, `tabularStyle(TextStyle base)`)
  - `AppRadius` (`xs = 8.0`, `input = 14.0`, `card = 16.0`, `hero = 24.0`, `onboardingStage = 28.0`, `pill = 999.0`, `concentric(double outer, double padding) -> double`)
  - `AppSpacing` (`xs = 4.0`, `sm = 8.0`, `md = 12.0`, `lg = 16.0`, `xl = 20.0`, `xxl = 24.0`, `bottomNavClearance(BuildContext) -> double`)
  - `AppMotion` (`instant`, `fast`, `defaultDuration`, `comfort`, `hero`, `easeDefault`, `easeHero`, `selectionHaptic()`, `lightHaptic()`, `mediumHaptic()`)
  - `AppShadows.card(bool isDark)`, `AppShadows.floatingBar(bool isDark)`
  - `AppTheme.light() -> ThemeData`, `AppTheme.dark() -> ThemeData`
  - `ThemeController extends ChangeNotifier` (`themeMode`, `load()`, `setThemeMode(ThemeMode)`, `toggleLightDark()`)

- [ ] **Step 1: Write the failing test for Light/Dark theme tokens and ThemeController**

```dart
// test/core/theme/app_theme_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/theme/app_colors.dart';
import 'package:servio_mobile/core/theme/app_radius.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/core/theme/theme_controller.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  test('AppTheme exposes exact Light and Dark ServioColorTokens', () {
    final light = AppTheme.light().extension<ServioColorTokens>()!;
    final dark = AppTheme.dark().extension<ServioColorTokens>()!;

    expect(light.primary, const Color(0xFF0F4C81));
    expect(light.secondary, const Color(0xFFF43F5E));
    expect(light.background, const Color(0xFFFFFFFF));

    expect(dark.background, const Color(0xFF090E1A));
    expect(dark.surfaceCard, const Color(0xFF111A2C));
    expect(dark.primaryBright, const Color(0xFF3898EC));
    expect(dark.secondary, const Color(0xFFFB7185));
  });

  test('AppRadius.concentric clamps cleanly', () {
    expect(AppRadius.concentric(24, 8), 16);
    expect(AppRadius.concentric(8, 12), 0);
  });

  test('ThemeController persists ThemeMode across instances', () async {
    final c1 = ThemeController();
    await c1.load();
    expect(c1.themeMode, ThemeMode.system);

    await c1.setThemeMode(ThemeMode.dark);
    expect(c1.themeMode, ThemeMode.dark);

    final c2 = ThemeController();
    await c2.load();
    expect(c2.themeMode, ThemeMode.dark);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/core/theme/app_theme_test.dart`
Expected: FAIL because `lib/core/theme/` files do not exist yet.

- [ ] **Step 3: Implement all files in `lib/core/theme/`**

Implement `app_colors.dart`, `app_typography.dart`, `app_radius.dart`, `app_spacing.dart`, `app_shadows.dart`, `app_glass.dart`, `app_motion.dart`, `app_theme.dart`, and `theme_controller.dart` matching every token in `design.md`. Each file stays concise (50–180 lines).

- [ ] **Step 4: Run test & analyzer to verify pass**

Run: `flutter test test/core/theme/app_theme_test.dart ; flutter analyze`
Expected: PASS and `No issues found!`

---

### Task 3: Shared UI Primitives, Telegram Floating Bottom Bar & Role Scaffolds (`lib/shared/`)

**Files:**
- Create: `lib/shared/widgets/glass_container.dart`
- Create: `lib/shared/widgets/servio_button.dart`
- Create: `lib/shared/widgets/servio_text_field.dart`
- Create: `lib/shared/widgets/status_badge.dart`
- Create: `lib/shared/widgets/countdown_timer_pill.dart`
- Create: `lib/shared/widgets/floating_toast.dart`
- Create: `lib/shared/widgets/servio_bottom_sheet.dart`
- Create: `lib/shared/widgets/theme_switcher_tile.dart`
- Create: `lib/shared/widgets/telegram_bottom_bar.dart`
- Create: `lib/shared/widgets/shopee_top_header.dart`
- Create: `lib/shared/widgets/worker_top_header.dart`
- Create: `lib/shared/layouts/customer_shell_scaffold.dart`
- Create: `lib/shared/layouts/worker_shell_scaffold.dart`
- Create: `lib/shared/layouts/focused_page_scaffold.dart`
- Test: `test/shared/widgets/telegram_bottom_bar_test.dart`

**Interfaces:**
- Consumes: `lib/core/theme/*`, `phosphor_flutter`, `flutter_animate`
- Produces:
  - `TelegramNavItem` (`label: String`, `icon: IconData`, `activeIcon: IconData`, `badgeCount: int`, `showDot: bool`)
  - `TelegramBottomBar({required List<TelegramNavItem> items, required int currentIndex, required ValueChanged<int> onTap})`
  - `ShopeeTopHeader({required String locationLabel, required int cartCount, required int chatUnreadCount, required VoidCallback onSearchTap, required VoidCallback onAiCameraTap, required VoidCallback onCartTap, required VoidCallback onChatTap, required VoidCallback onLocationTap})`
  - `WorkerTopHeader({required String workerName, required String orgName, required String employeeId, required bool isOnline, required int notifCount, required VoidCallback onToggleOnline, required VoidCallback onNotifTap})`
  - `ServioButton.primary(...)`, `.secondary(...)`, `.outline(...)`, `.workerHighContrast(...)`
  - `ServioTextField(...)` (with optional password obscure toggle)
  - `FloatingToast.show(BuildContext context, {required String message, ToastType type = ToastType.info})`
  - `ServioBottomSheet.show<T>(BuildContext context, {required String title, required Widget child})`

- [ ] **Step 1: Write failing widget tests for `TelegramBottomBar` (5 Customer tabs vs 4 Worker tabs & Dark Mode)**

```dart
// test/shared/widgets/telegram_bottom_bar_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/shared/widgets/telegram_bottom_bar.dart';

void main() {
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('TelegramBottomBar renders 5 Customer tabs with badges and switches index', (tester) async {
    int selected = 0;
    final items = [
      TelegramNavItem(label: 'Beranda', icon: PhosphorIconsRegular.house, activeIcon: PhosphorIconsFill.house),
      TelegramNavItem(label: 'Tanya AI', icon: PhosphorIconsRegular.sparkle, activeIcon: PhosphorIconsFill.sparkle),
      TelegramNavItem(label: 'Pesanan', icon: PhosphorIconsRegular.receipt, activeIcon: PhosphorIconsFill.receipt, badgeCount: 2),
      TelegramNavItem(label: 'Notif', icon: PhosphorIconsRegular.bell, activeIcon: PhosphorIconsFill.bell, badgeCount: 12),
      TelegramNavItem(label: 'Akun', icon: PhosphorIconsRegular.userCircle, activeIcon: PhosphorIconsFill.userCircle),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Align(
              alignment: Alignment.bottomCenter,
              child: TelegramBottomBar(
                items: items,
                currentIndex: selected,
                onTap: (i) => setState(() => selected = i),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Tanya AI'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);

    await tester.tap(find.text('Pesanan'));
    await tester.pumpAndSettle();
    expect(selected, 2);
  });

  testWidgets('TelegramBottomBar renders cleanly in Dark Mode with 4 Worker tabs', (tester) async {
    final items = [
      TelegramNavItem(label: 'Dashboard', icon: PhosphorIconsRegular.house, activeIcon: PhosphorIconsFill.house),
      TelegramNavItem(label: 'Pekerjaan', icon: PhosphorIconsRegular.wrench, activeIcon: PhosphorIconsFill.wrench, badgeCount: 3),
      TelegramNavItem(label: 'Chat', icon: PhosphorIconsRegular.chatCircleText, activeIcon: PhosphorIconsFill.chatCircleText, badgeCount: 1),
      TelegramNavItem(label: 'Profil', icon: PhosphorIconsRegular.userCircle, activeIcon: PhosphorIconsFill.userCircle),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: TelegramBottomBar(items: items, currentIndex: 0, onTap: (_) {}),
          ),
        ),
      ),
    );

    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Pekerjaan'), findsOneWidget);
    expect(find.text('Chat'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/shared/widgets/telegram_bottom_bar_test.dart`
Expected: FAIL because `telegram_bottom_bar.dart` does not exist yet.

- [ ] **Step 3: Implement shared UI primitives, Telegram Bottom Bar, Headers, and Scaffolds**

Create all 14 modular files under `lib/shared/`. Ensure zero hardcoded colors/sizes (all from `context.servioColors`, `context.servioText`, `AppRadius`, `AppSpacing`, `AppMotion`) and keep every file under 250 lines. `TelegramBottomBar` uses `ClipRRect(borderRadius: BorderRadius.circular(AppRadius.pill))` + `BackdropFilter` + specular top border + sliding/animated active oval pill + `#F43F5E` badge pill.

- [ ] **Step 4: Run test & analyzer to verify pass**

Run: `flutter test test/shared/ ; flutter analyze`
Expected: PASS and `No issues found!`

---

### Task 4: Mock Auth Data, Local Session Controller & App Router (`lib/data/mock/`, `lib/core/state/`, `lib/core/router/`)

**Files:**
- Create: `lib/features/auth/models/app_user.dart`
- Create: `lib/features/auth/models/worker_invitation_preview.dart`
- Create: `lib/data/mock/mock_auth_users.dart`
- Create: `lib/core/state/app_session_controller.dart`
- Create: `lib/core/router/route_names.dart`
- Create: `lib/core/router/route_guards.dart`
- Create: `lib/core/router/app_router.dart`
- Test: `test/core/state/app_session_controller_test.dart`

**Interfaces:**
- Produces:
  - `enum ServioRole { guest, customer, worker }`
  - `class AppUser` (`id`, `name`, `email`, `phone`, `role`, `isVerified`, `employeeId?`, `organizationName?`, `loyaltyTier?`, `nik?`)
  - `class WorkerInvitationPreview` (`token`, `organizationName`, `roleLabel`, `maskedEmail`, `workerName`, `employeeId`, `phone`)
  - `class AppSessionController extends ChangeNotifier`:
    - `loadInitialState() -> Future<void>`
    - `markOnboardingSeen() -> Future<void>`
    - `enterGuestMode() -> Future<void>`
    - `loginWithCredentials({required String email, required String password}) -> Future<AuthActionResult>`
    - `loginDemoRole(ServioRole role) -> Future<void>`
    - `startCustomerRegistration({required String fullName, required String email, required String phone, required String password}) -> Future<AuthActionResult>`
    - `verifyRegistrationOtp(String otp) -> Future<AuthActionResult>`
    - `resendRegistrationOtp() -> Future<void>`
    - `previewWorkerInvitation(String rawToken) -> WorkerInvitationPreview?`
    - `completeWorkerInvitation({required String token, required String password, required String displayName, required String phone, required String gender, required String birthDate, required bool sopAgreed}) -> Future<AuthActionResult>`
    - `startPasswordReset(String email) -> Future<AuthActionResult>`
    - `verifyPasswordResetOtp(String otp) -> Future<AuthActionResult>`
    - `completePasswordReset(String newPassword) -> Future<AuthActionResult>`
    - `logout() -> Future<void>`

- [ ] **Step 1: Write failing unit tests covering Login routing, Register Opsi B OTP, & Worker Invitation**

```dart
// test/core/state/app_session_controller_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('loginWithCredentials routes Customer vs Worker and rejects bad password', () async {
    final session = AppSessionController();
    await session.loadInitialState();

    final bad = await session.loginWithCredentials(email: 'customer@servio.id', password: 'wrong');
    expect(bad.isSuccess, isFalse);
    expect(session.currentRole, ServioRole.guest);

    final cust = await session.loginWithCredentials(email: 'customer@servio.id', password: '12345678');
    expect(cust.isSuccess, isTrue);
    expect(session.currentRole, ServioRole.customer);

    await session.logout();
    final wrk = await session.loginWithCredentials(email: 'ahmad.teknisi@servio.id', password: '12345678');
    expect(wrk.isSuccess, isTrue);
    expect(session.currentRole, ServioRole.worker);
  });

  test('2-step Customer Register requires valid 6-digit OTP before activating session', () async {
    final session = AppSessionController();
    final reg = await session.startCustomerRegistration(
      fullName: 'Budi Pelanggan',
      email: 'budi@example.com',
      phone: '081234567890',
      password: 'password123',
    );
    expect(reg.isSuccess, isTrue);
    expect(session.currentRole, ServioRole.guest);

    final badOtp = await session.verifyRegistrationOtp('000000');
    expect(badOtp.isSuccess, isFalse);

    final okOtp = await session.verifyRegistrationOtp('123456');
    expect(okOtp.isSuccess, isTrue);
    expect(session.currentRole, ServioRole.customer);
    expect(session.currentUser?.name, 'Budi Pelanggan');
  });

  test('markOnboardingSeen persists across reload', () async {
    final s1 = AppSessionController();
    await s1.loadInitialState();
    expect(s1.hasSeenOnboarding, isFalse);
    await s1.markOnboardingSeen();

    final s2 = AppSessionController();
    await s2.loadInitialState();
    expect(s2.hasSeenOnboarding, isTrue);
  });

  test('completeWorkerInvitation extracts URL token and activates Worker role', () async {
    final session = AppSessionController();
    final preview = session.previewWorkerInvitation('https://servio.id/auth/invitation?token=INV-TECH-2026');
    expect(preview, isNotNull);

    final res = await session.completeWorkerInvitation(
      token: preview!.token,
      password: 'password123',
      displayName: 'Ahmad Teknisi Baru',
      phone: '081299988877',
      gender: 'LAKI_LAKI',
      birthDate: '1998-05-12',
      sopAgreed: true,
    );
    expect(res.isSuccess, isTrue);
    expect(session.currentRole, ServioRole.worker);
  });

  test('4-step password reset validates email, OTP 123456, and updates mock password', () async {
    final session = AppSessionController();
    final start = await session.startPasswordReset('customer@servio.id');
    expect(start.isSuccess, isTrue);

    final badOtp = await session.verifyPasswordResetOtp('999999');
    expect(badOtp.isSuccess, isFalse);

    final okOtp = await session.verifyPasswordResetOtp('123456');
    expect(okOtp.isSuccess, isTrue);

    final done = await session.completePasswordReset('newpass123');
    expect(done.isSuccess, isTrue);

    final loginNew = await session.loginWithCredentials(email: 'customer@servio.id', password: 'newpass123');
    expect(loginNew.isSuccess, isTrue);
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/core/state/app_session_controller_test.dart`
Expected: FAIL because models, mock users, and `AppSessionController` do not exist yet.

- [ ] **Step 3: Implement models, `mock_auth_users.dart`, `app_session_controller.dart`, and router files**

Implement clean models, deterministic mock accounts (`customer@servio.id`, `ahmad.teknisi@servio.id`, demo OTP `123456`, demo invitation `INV-TECH-2026`), `AppSessionController`, and `RouteNames` + `AppRouter`.

- [ ] **Step 4: Run test & analyzer to verify pass**

Run: `flutter test test/core/state/ ; flutter analyze`
Expected: PASS and `No issues found!`

---

### Task 5: Splash Screen & 5-Slide Interactive Onboarding (`lib/features/splash/`, `lib/features/onboarding/`)

**Files:**
- Create: `lib/features/splash/widgets/splash_logo_animator.dart`
- Create: `lib/features/splash/widgets/splash_footer_badge.dart`
- Create: `lib/features/splash/screens/splash_screen.dart`
- Create: `lib/features/onboarding/models/onboarding_slide_model.dart`
- Create: `lib/features/onboarding/widgets/onboarding_3d_stage.dart`
- Create: `lib/features/onboarding/widgets/onboarding_slide_card.dart`
- Create: `lib/features/onboarding/widgets/onboarding_bottom_actions.dart`
- Create: `lib/features/onboarding/screens/onboarding_screen.dart`
- Test: `test/features/splash/splash_screen_test.dart`
- Test: `test/features/onboarding/onboarding_screen_test.dart`

**Interfaces:**
- Consumes: `lib/core/theme/*`, `lib/core/state/app_session_controller.dart`, `lib/core/router/route_names.dart`, `lib/shared/widgets/*`, `assets/images/logo_servio.png`, `assets/images/logo_spay.png`
- Produces:
  - `SplashScreen({required AppSessionController session})`
  - `OnboardingScreen({required AppSessionController session})` (renders all 5 slides from `docs/kebutuhan/03` with interactive swipe-reactive isometric/3D CustomPainter + `flutter_animate` stage, `Lewati`, `Masuk`, `Daftar Pelanggan`, `Jelajahi Sebagai Tamu`, and `Aktivasi Undangan Teknisi`)

- [ ] **Step 1: Write failing widget tests for Splash safety and Onboarding 5 slides + textScaler**

```dart
// test/features/splash/splash_screen_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/splash/screens/splash_screen.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('SplashScreen displays Servio brand + tagline and safely handles early dispose', (tester) async {
    final session = AppSessionController();
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: SplashScreen(session: session)),
    );
    expect(find.text('Servio'), findsOneWidget);
    expect(find.text('More Than Service, A Better Everyday.'), findsOneWidget);

    // Unmount before 1.8s timer completes to ensure no disposed-context crash
    await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
    await tester.pump(const Duration(seconds: 2));
  });
}
```

```dart
// test/features/onboarding/onboarding_screen_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/onboarding/screens/onboarding_screen.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Onboarding renders slides, CTAs, marks seen on skip, and avoids overflow at 1.3x scale', (tester) async {
    final session = AppSessionController();
    String? navigatedRoute;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        onGenerateRoute: (settings) {
          navigatedRoute = settings.name;
          return MaterialPageRoute(builder: (_) => const Scaffold(body: Text('Target')));
        },
        home: OnboardingScreen(session: session),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Urusan Rumah & Kendaraan Beres Tanpa Ribet'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Daftar Pelanggan'), findsOneWidget);

    await tester.tap(find.text('Lewati'));
    await tester.pumpAndSettle();
    expect(session.hasSeenOnboarding, isTrue);
    expect(navigatedRoute, RouteNames.customerShell);
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/features/splash/ test/features/onboarding/`
Expected: FAIL because `SplashScreen` and `OnboardingScreen` do not exist yet.

- [ ] **Step 3: Implement Splash Screen and 5-Slide Interactive Onboarding**

Implement all 8 modular files in `lib/features/splash/` and `lib/features/onboarding/`. `Onboarding3dStage` renders rich multi-layered isometric/3D illustrations using `CustomPainter` + `flutter_animate` (with `logo_spay.png` featured inside Slide 4's Escrow shield) that react dynamically to `pageOffset` on swipe, ready to be swapped seamlessly with `.riv` files when Rive assets are exported.

- [ ] **Step 4: Run tests & analyzer to verify pass**

Run: `flutter test test/features/splash/ test/features/onboarding/ ; flutter analyze`
Expected: PASS and `No issues found!`

---

### Task 6: Auth Screens (`Login`, `Register Customer Opsi B`, `Forgot Password`, `Worker Activation`) & Phase 1 Shell Integration

**Files:**
- Create: `lib/features/auth/widgets/login_form_section.dart`
- Create: `lib/features/auth/widgets/demo_role_quick_access.dart`
- Create: `lib/features/auth/screens/login_screen.dart`
- Create: `lib/features/auth/widgets/register_step_indicator.dart`
- Create: `lib/features/auth/widgets/register_account_form.dart`
- Create: `lib/features/auth/widgets/otp_verification_step.dart`
- Create: `lib/features/auth/widgets/terms_privacy_sheet.dart`
- Create: `lib/features/auth/screens/register_customer_screen.dart`
- Create: `lib/features/auth/widgets/reset_password_form.dart`
- Create: `lib/features/auth/screens/forgot_password_screen.dart`
- Create: `lib/features/auth/widgets/invitation_preview_card.dart`
- Create: `lib/features/auth/widgets/worker_activation_form.dart`
- Create: `lib/features/auth/screens/worker_invitation_screen.dart`
- Create: `lib/features/customer_home/screens/customer_phase1_shell_screen.dart` (5-tab Telegram capsule shell with Theme Switcher & Gojek+Shopee preview placeholders for Phases 2–5)
- Create: `lib/features/worker_dashboard/screens/worker_phase1_shell_screen.dart` (4-tab Telegram capsule shell with WorkerTopHeader & Theme Switcher preview for Phase 6)
- Modify: `lib/main.dart` & Create: `lib/app.dart` (wiring `ThemeController`, `AppSessionController`, `AppRouter`)
- Test: `test/features/auth/auth_screens_test.dart`
- Test: `test/widget_test.dart` (update smoke test to verify `ServioApp` launches cleanly)

**Interfaces:**
- Consumes: `AppSessionController`, `ThemeController`, `FormValidators`, `lib/shared/*`, `lib/core/theme/*`
- Produces: Complete runnable Phase 1 app covering Splash → Onboarding → Guest/Login/Register/Forgot Password/Worker Activation → Customer 5-Tab Shell & Worker 4-Tab Shell + Live Theme Mode Switching.

- [ ] **Step 1: Write failing widget tests for Login, 2-step Register Opsi B, & App smoke test**

```dart
// test/features/auth/auth_screens_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/auth/screens/login_screen.dart';
import 'package:servio_mobile/features/auth/screens/register_customer_screen.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('LoginScreen validates empty fields and logs in Worker to Worker shell', (tester) async {
    final session = AppSessionController();
    String? destination;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        onGenerateRoute: (s) {
          destination = s.name;
          return MaterialPageRoute(builder: (_) => const Scaffold(body: Text('Dest')));
        },
        home: LoginScreen(session: session),
      ),
    );

    await tester.tap(find.text('Masuk').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('wajib diisi'), findsWidgets);

    await tester.enterText(find.byType(TextFormField).at(0), 'ahmad.teknisi@servio.id');
    await tester.enterText(find.byType(TextFormField).at(1), '12345678');
    await tester.tap(find.text('Masuk').last);
    await tester.pumpAndSettle();

    expect(destination, RouteNames.workerShell);
  });

  testWidgets('RegisterCustomerScreen completes 2-step Opsi B flow with OTP 123456', (tester) async {
    final session = AppSessionController();
    String? destination;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        onGenerateRoute: (s) {
          destination = s.name;
          return MaterialPageRoute(builder: (_) => const Scaffold(body: Text('Home')));
        },
        home: RegisterCustomerScreen(session: session),
      ),
    );

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Siti Aminah');
    await tester.enterText(fields.at(1), 'siti@example.com');
    await tester.enterText(fields.at(2), '081234567890');
    await tester.enterText(fields.at(3), 'password123');
    await tester.enterText(fields.at(4), 'password123');
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Daftar & Kirim OTP'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Verifikasi Kode OTP'), findsOneWidget);
    final resendBtn = tester.widget<TextButton>(find.widgetWithText(TextButton, 'Kirim Ulang Kode'));
    expect(resendBtn.onPressed, isNull); // disabled during 30s cooldown

    await tester.enterText(find.byType(TextFormField).first, '123456');
    await tester.tap(find.text('Verifikasi & Masuk'));
    await tester.pumpAndSettle();

    expect(destination, RouteNames.customerShell);
  });
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/features/auth/auth_screens_test.dart`
Expected: FAIL because `LoginScreen` and `RegisterCustomerScreen` do not exist yet.

- [ ] **Step 3: Implement all Auth screens, Customer & Worker Phase 1 Shells, `app.dart`, and `main.dart`**

Implement all files in `lib/features/auth/`, `customer_phase1_shell_screen.dart`, `worker_phase1_shell_screen.dart`, `lib/app.dart`, and `lib/main.dart`. Ensure zero hardcoded design tokens, full Light/Dark Mode reactivity, and each file stays well under 300 lines.

- [ ] **Step 4: Run all tests, analyzer, and line-count check (< 1000 lines per file)**

Run:
```powershell
flutter test
flutter analyze
Get-ChildItem -Recurse "lib" -Filter "*.dart" | ForEach-Object { $c = (Get-Content $_.FullName).Count; [PSCustomObject]@{File=$_.Name; Lines=$c} } | Where-Object { $_.Lines -ge 1000 }
```
Expected: All unit/widget tests PASS, `flutter analyze` reports `No issues found!`, and the line-count check returns **zero files >= 1000 lines**.
