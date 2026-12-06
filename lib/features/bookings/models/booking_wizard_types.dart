/// Simulated media attachment uploaded during Booking Step 1 (`CUST-11`).
class BookingAttachment {
  const BookingAttachment({
    required this.id,
    required this.fileName,
    required this.mimeType,
    required this.sizeBytes,
  });

  final String id;
  final String fileName;
  final String mimeType;
  final int sizeBytes;

  bool get isVideo => mimeType.startsWith('video/');

  double get sizeMb => sizeBytes / (1024 * 1024);

  String get formattedSize => '${sizeMb.toStringAsFixed(1)} MB';

  String get extensionBadge => switch (mimeType) {
    'image/png' => 'PNG',
    'video/mp4' => 'MP4',
    _ => 'JPEG',
  };
}

/// Coverage evaluation result for Booking Step 2 (`TERJANGKAU` / `DI LUAR AREA`).
class BookingCoverageEvaluation {
  const BookingCoverageEvaluation({
    required this.isCovered,
    required this.distanceKm,
    required this.maxRadiusKm,
    required this.citySupported,
    required this.reason,
  });

  final bool isCovered;
  final double distanceKm;
  final double maxRadiusKm;
  final bool citySupported;
  final String reason;

  String get badgeLabel => isCovered ? 'TERJANGKAU' : 'DI LUAR AREA';

  String get code => isCovered ? 'COVERED' : 'NOT_COVERED';
}
