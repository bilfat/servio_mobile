/// Storefront profile for a verified service provider workshop (`CUST-08`).
class ProviderStorefrontModel {
  const ProviderStorefrontModel({
    required this.id,
    required this.name,
    required this.avatarInitials,
    required this.cityCode,
    required this.city,
    required this.address,
    required this.operatingHours,
    this.isOpenNow = true,
    this.isVerified = true,
    required this.rating,
    required this.reviewCount,
    required this.completedJobs,
    required this.workRadiusKm,
    required this.latitude,
    required this.longitude,
    required this.specialties,
    required this.phoneDisplay,
    required this.description,
    required this.domainIds,
  });

  final String id;
  final String name;
  final String avatarInitials;
  final String cityCode;
  final String city;
  final String address;
  final String operatingHours;
  final bool isOpenNow;
  final bool isVerified;
  final double rating;
  final int reviewCount;
  final int completedJobs;
  final double workRadiusKm;
  final double latitude;
  final double longitude;
  final List<String> specialties;
  final String phoneDisplay;
  final String description;
  final List<String> domainIds;
}

/// Storefront profile for a verified sparepart/equipment merchant (`CUST-08`).
class MerchantStorefrontModel {
  const MerchantStorefrontModel({
    required this.id,
    required this.name,
    required this.avatarInitials,
    required this.cityCode,
    required this.city,
    required this.address,
    required this.operatingHours,
    this.isOpenNow = true,
    this.isVerified = true,
    this.deliveryEnabled = true,
    required this.rating,
    required this.reviewCount,
    required this.soldCount,
    required this.maxDeliveryRadiusKm,
    required this.latitude,
    required this.longitude,
    required this.brandSpecialties,
    required this.phoneDisplay,
    required this.description,
  });

  final String id;
  final String name;
  final String avatarInitials;
  final String cityCode;
  final String city;
  final String address;
  final String operatingHours;
  final bool isOpenNow;
  final bool isVerified;
  final bool deliveryEnabled;
  final double rating;
  final int reviewCount;
  final int soldCount;
  final double maxDeliveryRadiusKm;
  final double latitude;
  final double longitude;
  final List<String> brandSpecialties;
  final String phoneDisplay;
  final String description;
}
