import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/data/mock/mock_auth_users.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('loginWithCredentials routes Customer vs Worker and rejects bad password', () async {
    final session = AppSessionController();
    await session.loadInitialState();

    final bad = await session.loginWithCredentials(
      email: 'customer@servio.id',
      password: 'wrong',
    );
    expect(bad.isSuccess, isFalse);
    expect(session.currentRole, ServioRole.guest);

    final cust = await session.loginWithCredentials(
      email: 'customer@servio.id',
      password: '12345678',
    );
    expect(cust.isSuccess, isTrue);
    expect(session.currentRole, ServioRole.customer);

    await session.logout();
    final wrk = await session.loginWithCredentials(
      email: 'ahmad.teknisi@servio.id',
      password: '12345678',
    );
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
    final preview = session.previewWorkerInvitation(
      'https://servio.id/auth/invitation?token=INV-TECH-2026',
    );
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
    expect(session.currentUser?.name, 'Ahmad Teknisi Baru');
    expect(session.currentUser?.employeeId, preview.employeeId);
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

    final loginNew = await session.loginWithCredentials(
      email: 'customer@servio.id',
      password: 'newpass123',
    );
    expect(loginNew.isSuccess, isTrue);
  });

  test('active user session persists across reload and clears on logout or guest mode', () async {
    final s1 = AppSessionController();
    await s1.loadInitialState();
    await s1.loginDemoRole(ServioRole.worker);
    expect(s1.currentRole, ServioRole.worker);

    final s2 = AppSessionController();
    await s2.loadInitialState();
    expect(s2.currentRole, ServioRole.worker);
    expect(s2.currentUser?.email, 'ahmad.teknisi@servio.id');

    await s2.enterGuestMode();
    expect(s2.currentRole, ServioRole.guest);

    final s3 = AppSessionController();
    await s3.loadInitialState();
    expect(s3.currentRole, ServioRole.guest);
  });

  test('completeWorkerInvitation rejects when SOP is not agreed', () async {
    final session = AppSessionController();
    final res = await session.completeWorkerInvitation(
      token: 'INV-TECH-2026',
      password: 'password123',
      displayName: 'Teknisi Uji',
      phone: '081299988877',
      gender: 'LAKI_LAKI',
      birthDate: '1998-05-12',
      sopAgreed: false,
    );
    expect(res.isSuccess, isFalse);
    expect(session.currentRole, ServioRole.guest);
  });

  test('updateProfile, completeNik (write-once 16 digits), and changePassword update authenticated customer safely', () async {
    final session = AppSessionController();
    await session.loadInitialState();
    await session.loginDemoRole(ServioRole.customer);

    final updated = await session.updateProfile(
      displayName: 'Rina P. Santoso',
      bio: 'Pelanggan setia perawatan AC',
      gender: 'PEREMPUAN',
      birthDate: '1996-03-21',
      emergencyContact: '081112223334',
    );
    expect(updated.isSuccess, isTrue);
    expect(session.currentUser?.name, 'Rina P. Santoso');
    expect(session.currentUser?.bio, 'Pelanggan setia perawatan AC');
    expect(session.currentUser?.emergencyContact, '081112223334');

    final badNik = await session.completeNik('12345');
    expect(badNik.isSuccess, isFalse);

    final okNik = await session.completeNik('3174012345678901');
    expect(okNik.isSuccess, isTrue);
    expect(session.currentUser?.nik, '3174012345678901');

    // Write-once permanently locks NIK once filled
    final secondNik = await session.completeNik('3174099999999999');
    expect(secondNik.isSuccess, isFalse);
    expect(session.currentUser?.nik, '3174012345678901');

    final wrongPwd = await session.changePassword(
      oldPassword: 'wrongpassword',
      newPassword: 'newpassword1',
    );
    expect(wrongPwd.isSuccess, isFalse);

    final okPwd = await session.changePassword(
      oldPassword: MockAuthUsers.demoPassword,
      newPassword: 'newpassword1',
    );
    expect(okPwd.isSuccess, isTrue);

    await session.logout();
    final relogin = await session.loginWithCredentials(
      email: MockAuthUsers.demoCustomerEmail,
      password: 'newpassword1',
    );
    expect(relogin.isSuccess, isTrue);
  });
}
