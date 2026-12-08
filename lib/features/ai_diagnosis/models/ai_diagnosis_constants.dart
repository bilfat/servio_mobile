/// Static UI constants and symptom chip presets for Smart Discovery AI (`CUST-10`).
class AiDiagnosisConstants {
  const AiDiagnosisConstants._();

  static const int maxAttachmentsPerTurn = 8;

  static const List<String> quickSymptomChips = [
    'AC tidak dingin & menetes air',
    'MCB listrik sering turun saat nyalakan alat',
    'Kulkas 2 pintu atas dingin bawah tidak',
    'Ban mobil kempes atau bocor halus',
  ];
}
