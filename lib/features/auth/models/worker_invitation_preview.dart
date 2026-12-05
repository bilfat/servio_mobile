/// Preview metadata returned when validating a Worker invitation token.
class WorkerInvitationPreview {
  const WorkerInvitationPreview({
    required this.token,
    required this.organizationName,
    required this.roleLabel,
    required this.maskedEmail,
    required this.workerName,
    required this.employeeId,
    required this.phone,
  });

  final String token;
  final String organizationName;
  final String roleLabel;
  final String maskedEmail;
  final String workerName;
  final String employeeId;
  final String phone;
}
