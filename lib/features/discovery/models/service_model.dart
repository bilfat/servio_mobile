/// Survey fee requirement state for a Servio service item.
enum SurveyRequirement {
  gratis,
  required,
  optional;

  /// Human-readable Indonesian badge label for service cards and detail boxes.
  String get badgeLabel => switch (this) {
        SurveyRequirement.gratis => 'Gratis Survei',
        SurveyRequirement.required => 'Wajib Survei',
        SurveyRequirement.optional => 'Survei Opsional',
      };
}

/// Canonical service execution mode constants (`HOME_SERVICE` / `WORKSHOP`).
class ServiceExecutionModes {
  const ServiceExecutionModes._();

  static const String homeService = 'HOME_SERVICE';
  static const String workshop = 'WORKSHOP';

  static String labelOf(String mode) => switch (mode) {
        homeService => 'Panggil ke Rumah',
        workshop => 'Datang ke Bengkel',
        _ => mode,
      };
}

/// Domain model for a Servio technician service listing (`CUST-04`, `CUST-05`).
class ServiceItemModel {
  const ServiceItemModel({
    required this.id,
    required this.categoryId,
    required this.subcategoryId,
    required this.domainId,
    required this.title,
    required this.description,
    required this.providerId,
    required this.providerName,
    required this.providerCity,
    required this.minPrice,
    required this.maxPrice,
    required this.surveyFee,
    required this.surveyRequirement,
    required this.durationLabel,
    required this.rating,
    required this.completedJobs,
    required this.warrantyDays,
    required this.warrantyName,
    required this.warrantyCoverage,
    required this.warrantyExclusions,
    required this.warrantyTerms,
    required this.sopSteps,
    required this.includedItems,
    required this.excludedItems,
    required this.customerRequirements,
    required this.supportedCities,
    required this.serviceModes,
    required this.latitude,
    required this.longitude,
    required this.imageIconKey,
    this.isActive = true,
    this.isFeatured = false,
  });

  final String id;
  final String categoryId;
  final String subcategoryId;
  final String domainId;
  final String title;
  final String description;
  final String providerId;
  final String providerName;
  final String providerCity;
  final int minPrice;
  final int maxPrice;
  final int surveyFee;
  final SurveyRequirement surveyRequirement;
  final String durationLabel;
  final double rating;
  final int completedJobs;
  final int warrantyDays;
  final String warrantyName;
  final String warrantyCoverage;
  final String warrantyExclusions;
  final String warrantyTerms;
  final List<String> sopSteps;
  final List<String> includedItems;
  final List<String> excludedItems;
  final List<String> customerRequirements;
  final List<String> supportedCities;
  final List<String> serviceModes;
  final double latitude;
  final double longitude;
  final String imageIconKey;
  final bool isActive;
  final bool isFeatured;

  bool get hasWarranty => warrantyDays > 0;

  bool supportsCity(String cityCode) =>
      supportedCities.contains(cityCode.trim().toUpperCase());

  bool supportsMode(String mode) => serviceModes.contains(mode);
}
