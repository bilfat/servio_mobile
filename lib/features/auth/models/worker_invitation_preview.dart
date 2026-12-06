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
  });

  final String token;
  final String organizationName;
  final String roleLabel;
  final String maskedEmail;
  final String workerName;
  final String employeeId;
  final String phone;
  final WorkerInvitationKind kind;

  bool get isStaff => kind == WorkerInvitationKind.staff;
}
