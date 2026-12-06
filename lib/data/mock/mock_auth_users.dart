import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/auth/models/worker_invitation_preview.dart';

/// Credential record pairing a mock [AppUser] with its simulated login password.
class MockAuthAccountRecord {
  const MockAuthAccountRecord({
    required this.user,
    required this.password,
  });

  final AppUser user;
  final String password;

  MockAuthAccountRecord copyWith({
    AppUser? user,
    String? password,
  }) {
    return MockAuthAccountRecord(
      user: user ?? this.user,
      password: password ?? this.password,
    );
  }
}

/// Invitation record linking a [WorkerInvitationPreview] with a mock account email.
class MockWorkerInvitationRecord {
  const MockWorkerInvitationRecord({
    required this.preview,
    required this.email,
  });

  final WorkerInvitationPreview preview;
  final String email;
}

/// Deterministic mock accounts, OTP code, and worker invitations for frontend simulation.
class MockAuthUsers {
  const MockAuthUsers._();

  static const String demoOtpCode = '123456';
  static const String demoInvitationToken = 'INV-TECH-2026';
  static const String demoStaffInvitationToken = 'INV-STAFF-2026';
  static const String demoCustomerEmail = 'customer@servio.id';
  static const String demoWorkerEmail = 'ahmad.teknisi@servio.id';
  static const String demoPassword = '12345678';

  static const AppUser demoCustomer = AppUser(
    id: 'usr-cust-001',
    name: 'Rina Pelanggan',
    email: demoCustomerEmail,
    phone: '081234567890',
    role: ServioRole.customer,
    isVerified: true,
    loyaltyTier: 'Gold',
  );

  static const AppUser demoWorker = AppUser(
    id: 'usr-wrk-001',
    name: 'Ahmad Teknisi',
    email: demoWorkerEmail,
    phone: '081298765432',
    role: ServioRole.worker,
    isVerified: true,
    employeeId: 'WRK-001',
    organizationName: 'PT Servio Mandiri Teknik',
    gender: 'LAKI_LAKI',
    birthDate: '1995-08-17',
  );

  static const WorkerInvitationPreview demoWorkerInvitation =
      WorkerInvitationPreview(
        token: demoInvitationToken,
        organizationName: 'PT Servio Mandiri Teknik',
        roleLabel: 'Teknisi Lapangan',
        maskedEmail: 'ah***@servio.id',
        workerName: 'Ahmad Teknisi Baru',
        employeeId: 'SMT-AHM-206',
        phone: '081299988877',
        kind: WorkerInvitationKind.worker,
      );

  static const WorkerInvitationPreview demoStaffInvitation =
      WorkerInvitationPreview(
        token: demoStaffInvitationToken,
        organizationName: 'Staf Internal SERVIO',
        roleLabel: 'Customer Service / Admin',
        maskedEmail: 'bu***@servio.id',
        workerName: 'Budi Santoso Staff',
        employeeId: 'STF-OPS-104',
        phone: '081355566677',
        kind: WorkerInvitationKind.staff,
      );

  static const Map<String, MockWorkerInvitationRecord> _invitations = {
    demoInvitationToken: MockWorkerInvitationRecord(
      preview: demoWorkerInvitation,
      email: 'ahmad.baru@servio.id',
    ),
    demoStaffInvitationToken: MockWorkerInvitationRecord(
      preview: demoStaffInvitation,
      email: 'budi.staff@servio.id',
    ),
  };

  /// Returns a fresh mutable map of seeded mock accounts keyed by lowercase email.
  static Map<String, MockAuthAccountRecord> createSeededAccounts() {
    return {
      demoCustomerEmail: const MockAuthAccountRecord(
        user: demoCustomer,
        password: demoPassword,
      ),
      demoWorkerEmail: const MockAuthAccountRecord(
        user: demoWorker,
        password: demoPassword,
      ),
    };
  }

  /// Extracts a token from a full invitation URL or raw token string.
  static String? extractInvitationToken(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) return null;

    final parsedUri = Uri.tryParse(trimmed);
    final queryToken = parsedUri?.queryParameters['token']?.trim();
    if (queryToken != null && queryToken.isNotEmpty) {
      return queryToken;
    }

    final match = RegExp(r'token=([a-zA-Z0-9_\-\.]+)').firstMatch(trimmed);
    if (match != null) {
      return match.group(1)?.trim();
    }

    return trimmed;
  }

  /// Finds a mock worker invitation record from a raw URL or token string.
  static MockWorkerInvitationRecord? findInvitation(String rawToken) {
    final extracted = extractInvitationToken(rawToken);
    if (extracted == null) return null;
    return _invitations[extracted.toUpperCase()];
  }
}
