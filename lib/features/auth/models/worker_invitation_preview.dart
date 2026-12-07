/// Category distinguishing field technicians from internal staff invitations.
enum WorkerInvitationKind {
  worker,
  staff,
}

/// Preview metadata returned when validating a Worker or Staff invitation token.
class WorkerInvitationPreview {
  const WorkerInvitationPreview({
    required this.token,
    required this.organizationName,
    required this.roleLabel,
    required this.maskedEmail,
    required this.workerName,
    required this.employeeId,
    required this.phone,
    this.kind = WorkerInvitationKind.worker,
    this.rawEmail,
  });

  final String token;
  final String organizationName;
  final String roleLabel;
  final String maskedEmail;
  final String workerName;
  final String employeeId;
  final String phone;
  final WorkerInvitationKind kind;
  final String? rawEmail;

  bool get isStaff => kind == WorkerInvitationKind.staff;

  /// Maps an Identity Service `/invitations/{token}/preview` payload into [WorkerInvitationPreview].
  factory WorkerInvitationPreview.fromBackendJson(
    Map<String, dynamic> json, {
    String? fallbackToken,
  }) {
    final kindRaw = json['kind']?.toString().trim().toUpperCase();
    return WorkerInvitationPreview(
      token: _firstNonEmpty([json['token'], fallbackToken]) ?? '',
      organizationName:
          _firstNonEmpty([
            json['organization_name'],
            json['entity_name'],
          ]) ??
          'Mitra Bengkel',
      roleLabel:
          _firstNonEmpty([
            json['role_label'],
            json['role_name'],
            json['target_role'],
          ]) ??
          'Teknisi Lapangan',
      maskedEmail:
          _firstNonEmpty([
            json['masked_recipient'],
            json['recipient_email'],
          ]) ??
          '',
      workerName:
          _firstNonEmpty([
            json['worker_name'],
            json['recipient_name'],
          ]) ??
          'Teknisi',
      employeeId: _firstNonEmpty([json['employee_id']]) ?? '-',
      phone: _firstNonEmpty([json['phone']]) ?? '',
      kind: kindRaw == 'STAFF'
          ? WorkerInvitationKind.staff
          : WorkerInvitationKind.worker,
      rawEmail: _firstNonEmpty([json['raw_email']]),
    );
  }

  static String? _firstNonEmpty(List<Object?> candidates) {
    for (final item in candidates) {
      if (item is String && item.trim().isNotEmpty) {
        return item.trim();
      }
    }
    return null;
  }
}
