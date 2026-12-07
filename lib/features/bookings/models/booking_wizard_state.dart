import 'package:servio_mobile/core/constants/app_constants.dart';
import 'package:servio_mobile/core/utils/distance_calculator.dart';
import 'package:servio_mobile/data/mock/mock_providers_merchants.dart';
import 'package:servio_mobile/data/mock/mock_services.dart';
import 'package:servio_mobile/features/discovery/models/service_model.dart';
import 'package:servio_mobile/features/discovery/models/storefront_model.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';

import 'booking_wizard_types.dart';

export 'booking_wizard_types.dart';

/// Immutable state container & validators for the 4-step Booking Wizard (`CUST-11`).
class BookingWizardState {
  const BookingWizardState({
    this.selectedServiceId,
    this.selectedProviderId,
    this.catalogServices,
    this.catalogProviders,
    this.brand = '',
    this.issueDetails = '',
    this.attachments = const <BookingAttachment>[],
    this.selectedAddressId,
    this.street = '',
    this.notes = '',
    this.cityCode = 'JKT-SELATAN',
    this.cityLabel = 'Jakarta Selatan',
    this.latitude = -6.2442,
    this.longitude = 106.7988,
    this.scheduleMode = 'SEKARANG',
    this.serviceMode = 'HOME_VISIT',
    required this.scheduledDate,
    this.customHour = '09',
    this.customMinute = '00',
    this.paymentMethod,
    this.termsAccepted = false,
  });

  static const int maxAttachments = 5;
  static const int maxAttachmentBytes = 10 * 1024 * 1024;
  static const int fallbackSurveyFee = 50000;

  static const List<String> popularTimes = <String>[
    '08:00',
    '09:00',
    '10:00',
    '11:00',
    '12:00',
    '13:00',
    '14:00',
    '15:00',
    '16:00',
    '17:00',
    '18:00',
    '20:00',
  ];

  static const List<ServicePaymentMethod> supportedPaymentMethods =
      <ServicePaymentMethod>[
        ServicePaymentMethod.qris,
        ServicePaymentMethod.bcaVa,
        ServicePaymentMethod.mandiriVa,
        ServicePaymentMethod.briVa,
        ServicePaymentMethod.bniVa,
      ];

  static const List<String> monthNamesId = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  final String? selectedServiceId;
  final String? selectedProviderId;
  final List<ServiceItemModel>? catalogServices;
  final List<ProviderStorefrontModel>? catalogProviders;
  final String brand;
  final String issueDetails;
  final List<BookingAttachment> attachments;
  final String? selectedAddressId;
  final String street;
  final String notes;
  final String cityCode;
  final String cityLabel;
  final double latitude;
  final double longitude;
  final String scheduleMode;
  final String serviceMode;
  final DateTime scheduledDate;
  final String customHour;
  final String customMinute;
  final ServicePaymentMethod? paymentMethod;
  final bool termsAccepted;

  factory BookingWizardState.initial({
    String? serviceId,
    String? providerId,
    List<ServiceItemModel>? catalogServices,
    List<ProviderStorefrontModel>? catalogProviders,
    String? selectedAddressId,
    String street = '',
    String notes = '',
    String cityCode = 'JKT-SELATAN',
    String cityLabel = 'Jakarta Selatan',
    double latitude = -6.2442,
    double longitude = 106.7988,
    String brand = '',
    String issueDetails = '',
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final service = serviceId != null
        ? _resolveService(serviceId, catalogServices)
        : null;
    final resolvedProviderId = providerId ?? service?.providerId;
    return BookingWizardState(
      selectedServiceId: service?.id ?? serviceId,
      selectedProviderId: resolvedProviderId,
      catalogServices: catalogServices,
      catalogProviders: catalogProviders,
      brand: brand,
      issueDetails: issueDetails,
      selectedAddressId: selectedAddressId,
      street: street,
      notes: notes,
      cityCode: cityCode,
      cityLabel: cityLabel,
      latitude: latitude,
      longitude: longitude,
      scheduledDate: today,
    );
  }

  static ServiceItemModel? _resolveService(
    String id,
    List<ServiceItemModel>? catalogServices,
  ) {
    final normalized = id.trim();
    if (normalized.isEmpty) return null;
    if (catalogServices != null) {
      for (final item in catalogServices) {
        if (item.id == normalized) return item;
      }
      return null;
    }
    return MockServices.findById(normalized);
  }

  ServiceItemModel? get selectedService {
    if (selectedServiceId == null || selectedServiceId!.trim().isEmpty) {
      return null;
    }
    return _resolveService(selectedServiceId!, catalogServices);
  }

  ProviderStorefrontModel? get selectedProvider {
    final pid = selectedProviderId ?? selectedService?.providerId;
    if (pid == null || pid.trim().isEmpty) return null;
    final normalized = pid.trim();
    if (catalogProviders != null) {
      for (final p in catalogProviders!) {
        if (p.id == normalized) return p;
      }
      return null;
    }
    return MockProvidersMerchants.findProviderById(normalized);
  }

  /// Survey/diagnosis fee (`Rp 0` when gratis, else `service.surveyFee` or fallback `50000`).
  int get diagnosisFee {
    final service = selectedService;
    if (service == null) return fallbackSurveyFee;
    if (service.surveyRequirement == SurveyRequirement.gratis ||
        service.surveyFee <= 0) {
      return service.surveyRequirement == SurveyRequirement.required
          ? fallbackSurveyFee
          : 0;
    }
    return service.surveyFee;
  }

  int get platformFee => 0;

  int get totalFee => diagnosisFee + platformFee;

  String get serviceModeLabel =>
      serviceMode == 'WORKSHOP'
          ? 'Datang ke Bengkel Mitra'
          : 'Kunjungan ke Rumah (Teknisi Datang)';

  String get scheduledDateLabel {
    if (scheduleMode == 'SEKARANG') {
      return 'Hari ini';
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = DateTime(
      scheduledDate.year,
      scheduledDate.month,
      scheduledDate.day,
    );
    if (picked == today) {
      return 'Hari ini';
    }
    final month = monthNamesId[picked.month - 1];
    return '${picked.day} $month ${picked.year}';
  }

  String get scheduledTimeLabel {
    if (scheduleMode == 'SEKARANG') {
      return 'Secepatnya (WIB)';
    }
    return '$customHour:$customMinute WIB';
  }

  String? validateStep1() {
    if (selectedService == null) {
      return 'Pilih layanan terlebih dahulu sebelum melanjutkan.';
    }
    if (brand.trim().length < 2) {
      return 'Merek / tipe unit wajib diisi minimal 2 karakter.';
    }
    if (issueDetails.trim().length < 5) {
      return 'Detail keluhan wajib diisi minimal 5 karakter.';
    }
    return null;
  }

  bool get isStep1Valid => validateStep1() == null;

  String? validateStep2() {
    if (street.trim().length < 5) {
      return 'Alamat jalan wajib diisi minimal 5 karakter.';
    }
    if (cityCode.trim().isEmpty) {
      return 'Kota tujuan layanan wajib tersedia.';
    }
    final coverage = evaluateCoverage();
    if (!coverage.isCovered) {
      return 'Lokasi berada di luar cakupan layanan (${coverage.reason}) Pilih alamat lain atau ubah kota layanan.';
    }
    return null;
  }

  bool get isStep2Valid => validateStep2() == null;

  String? validateStep3({DateTime? now}) {
    if (scheduleMode != 'SEKARANG' && scheduleMode != 'NANTI') {
      return 'Pilih mode jadwal kunjungan terlebih dahulu.';
    }
    if (scheduleMode == 'NANTI') {
      final ref = now ?? DateTime.now();
      final today = DateTime(ref.year, ref.month, ref.day);
      final target = DateTime(
        scheduledDate.year,
        scheduledDate.month,
        scheduledDate.day,
      );
      if (target.isBefore(today)) {
        return 'Tanggal kunjungan tidak boleh kurang dari hari ini.';
      }
      final h = int.tryParse(customHour);
      final m = int.tryParse(customMinute);
      if (h == null || h < 0 || h > 23 || m == null || m < 0 || m > 59) {
        return 'Format jam kunjungan 24 jam tidak valid.';
      }
    }
    return null;
  }

  bool get isStep3Valid => validateStep3() == null;

  String? validateStep4() {
    if (diagnosisFee > 0 && paymentMethod == null) {
      return 'Pilih metode pembayaran biaya survei terlebih dahulu.';
    }
    if (!termsAccepted) {
      return 'Setujui syarat & ketentuan layanan Servio untuk melanjutkan.';
    }
    return null;
  }

  bool get isStep4Valid => validateStep4() == null;

  /// Evaluates service coverage against supported cities and Haversine workshop radius.
  BookingCoverageEvaluation evaluateCoverage() {
    final service = selectedService;
    final provider = selectedProvider;
    final targetLat = provider?.latitude ?? service?.latitude ?? -6.2361;
    final targetLng = provider?.longitude ?? service?.longitude ?? 106.8522;
    final maxRadius =
        provider?.workRadiusKm ?? AppConstants.maxCoverageRadiusKm;
    final distanceKm = DistanceCalculator.calculateKm(
      latitude,
      longitude,
      targetLat,
      targetLng,
    );
    final citySupported = service == null || service.supportsCity(cityCode);
    final withinRadius = distanceKm <= maxRadius;
    final isCovered = citySupported && withinRadius;

    final formattedDist = DistanceCalculator.formatDistance(distanceKm);
    final reason = isCovered
        ? 'Jarak bengkel $formattedDist (dalam radius layanan ${maxRadius.round()} km).'
        : !citySupported
        ? 'Kota $cityLabel belum termasuk cakupan layanan ini.'
        : 'Jarak $formattedDist melebihi radius maksimum ${maxRadius.round()} km.';

    return BookingCoverageEvaluation(
      isCovered: isCovered,
      distanceKm: distanceKm,
      maxRadiusKm: maxRadius,
      citySupported: citySupported,
      reason: reason,
    );
  }

  /// Validates and appends a simulated media attachment, enforcing 5-file and 10 MB caps.
  ({BookingWizardState state, String? error}) tryAddAttachment(
    BookingAttachment item,
  ) {
    if (attachments.length >= maxAttachments) {
      return (
        state: this,
        error: 'Maksimal $maxAttachments lampiran foto/video per pesanan.',
      );
    }
    if (item.sizeBytes > maxAttachmentBytes) {
      return (
        state: this,
        error: 'Ukuran ${item.fileName} (${item.formattedSize}) melebihi batas 10 MB.',
      );
    }
    return (
      state: copyWith(
        attachments: List<BookingAttachment>.unmodifiable([
          ...attachments,
          item,
        ]),
      ),
      error: null,
    );
  }

  BookingWizardState removeAttachment(String id) {
    return copyWith(
      attachments: List<BookingAttachment>.unmodifiable(
        attachments.where((a) => a.id != id),
      ),
    );
  }

  BookingWizardState copyWith({
    String? selectedServiceId,
    String? selectedProviderId,
    List<ServiceItemModel>? catalogServices,
    List<ProviderStorefrontModel>? catalogProviders,
    String? brand,
    String? issueDetails,
    List<BookingAttachment>? attachments,
    String? selectedAddressId,
    bool clearAddressId = false,
    String? street,
    String? notes,
    String? cityCode,
    String? cityLabel,
    double? latitude,
    double? longitude,
    String? scheduleMode,
    String? serviceMode,
    DateTime? scheduledDate,
    String? customHour,
    String? customMinute,
    ServicePaymentMethod? paymentMethod,
    bool clearPaymentMethod = false,
    bool? termsAccepted,
  }) {
    return BookingWizardState(
      selectedServiceId: selectedServiceId ?? this.selectedServiceId,
      selectedProviderId: selectedProviderId ?? this.selectedProviderId,
      catalogServices: catalogServices ?? this.catalogServices,
      catalogProviders: catalogProviders ?? this.catalogProviders,
      brand: brand ?? this.brand,
      issueDetails: issueDetails ?? this.issueDetails,
      attachments: attachments ?? this.attachments,
      selectedAddressId: clearAddressId
          ? null
          : (selectedAddressId ?? this.selectedAddressId),
      street: street ?? this.street,
      notes: notes ?? this.notes,
      cityCode: cityCode ?? this.cityCode,
      cityLabel: cityLabel ?? this.cityLabel,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      scheduleMode: scheduleMode ?? this.scheduleMode,
      serviceMode: serviceMode ?? this.serviceMode,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      customHour: customHour ?? this.customHour,
      customMinute: customMinute ?? this.customMinute,
      paymentMethod: clearPaymentMethod
          ? null
          : (paymentMethod ?? this.paymentMethod),
      termsAccepted: termsAccepted ?? this.termsAccepted,
    );
  }
}
