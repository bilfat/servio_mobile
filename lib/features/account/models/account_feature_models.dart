/// Security, maintenance, loyalty, logbook, favorites, recommendations & support models (`CUST-27`).
class DeviceSessionModel {
  const DeviceSessionModel({
    required this.id,
    required this.deviceName,
    required this.ipAddress,
    required this.lastActiveLabel,
    this.isCurrent = false,
  });

  final String id;
  final String deviceName;
  final String ipAddress;
  final String lastActiveLabel;
  final bool isCurrent;
}

enum MaintenanceStatus {
  overdue,
  snoozed,
  healthy;

  String get labelId => switch (this) {
    overdue => 'Jatuh Tempo!',
    snoozed => 'Ditunda (Snoozed)',
    healthy => 'Terkontrol Baik',
  };
}

class MaintenancePlanModel {
  const MaintenancePlanModel({
    required this.id,
    this.assetId,
    required this.assetName,
    required this.locationLabel,
    required this.linkedServiceId,
    required this.linkedServiceTitle,
    required this.frequencyMonths,
    required this.status,
    required this.nextDueLabel,
    required this.lastServiceLabel,
    this.notificationEnabled = true,
    this.snoozeUntilLabel,
    this.whatsappReminderEnabled = true,
    this.emailReminderEnabled = false,
  });

  final String id;
  final String? assetId;
  final String assetName;
  final String locationLabel;
  final String linkedServiceId;
  final String linkedServiceTitle;
  final int frequencyMonths;
  final MaintenanceStatus status;
  final String nextDueLabel;
  final String lastServiceLabel;
  final bool notificationEnabled;
  final String? snoozeUntilLabel;
  final bool whatsappReminderEnabled;
  final bool emailReminderEnabled;

  String get effectiveAssetId => assetId ?? 'AST-${id.toUpperCase()}';

  MaintenancePlanModel copyWith({
    int? frequencyMonths,
    MaintenanceStatus? status,
    String? nextDueLabel,
    String? lastServiceLabel,
    bool? notificationEnabled,
    String? snoozeUntilLabel,
    bool? whatsappReminderEnabled,
    bool? emailReminderEnabled,
  }) {
    return MaintenancePlanModel(
      id: id,
      assetId: assetId,
      assetName: assetName,
      locationLabel: locationLabel,
      linkedServiceId: linkedServiceId,
      linkedServiceTitle: linkedServiceTitle,
      frequencyMonths: frequencyMonths ?? this.frequencyMonths,
      status: status ?? this.status,
      nextDueLabel: nextDueLabel ?? this.nextDueLabel,
      lastServiceLabel: lastServiceLabel ?? this.lastServiceLabel,
      notificationEnabled: notificationEnabled ?? this.notificationEnabled,
      snoozeUntilLabel: snoozeUntilLabel ?? this.snoozeUntilLabel,
      whatsappReminderEnabled:
          whatsappReminderEnabled ?? this.whatsappReminderEnabled,
      emailReminderEnabled: emailReminderEnabled ?? this.emailReminderEnabled,
    );
  }
}

enum LoyaltyTier {
  bronze,
  silver,
  gold,
  platinum;

  String get label => switch (this) {
    bronze => 'Bronze',
    silver => 'Silver',
    gold => 'Gold',
    platinum => 'Platinum',
  };
}

class LoyaltyVoucherModel {
  const LoyaltyVoucherModel({
    required this.id,
    required this.code,
    required this.title,
    required this.discountLabel,
    required this.minSpendLabel,
    required this.validUntilLabel,
    this.domainRestriction = 'Semua Transaksi',
  });

  final String id;
  final String code;
  final String title;
  final String discountLabel;
  final String minSpendLabel;
  final String validUntilLabel;
  final String domainRestriction;
}

class LoyaltyWalletState {
  const LoyaltyWalletState({
    required this.tier,
    required this.coins,
    required this.expiringCoins,
    required this.expiringDateLabel,
    required this.progressToNextTier,
    required this.nextTierHint,
    required this.vouchers,
  });

  final LoyaltyTier tier;
  final int coins;
  final int expiringCoins;
  final String expiringDateLabel;
  final double progressToNextTier;
  final String nextTierHint;
  final List<LoyaltyVoucherModel> vouchers;

  LoyaltyWalletState copyWith({
    int? coins,
    List<LoyaltyVoucherModel>? vouchers,
  }) {
    return LoyaltyWalletState(
      tier: tier,
      coins: coins ?? this.coins,
      expiringCoins: expiringCoins,
      expiringDateLabel: expiringDateLabel,
      progressToNextTier: progressToNextTier,
      nextTierHint: nextTierHint,
      vouchers: vouchers ?? this.vouchers,
    );
  }
}

class ServiceLogbookEntry {
  const ServiceLogbookEntry({
    required this.id,
    required this.orderId,
    required this.dateLabel,
    required this.title,
    required this.assetName,
    required this.providerId,
    required this.providerName,
    required this.technicianName,
    required this.linkedServiceId,
    required this.costIdr,
    required this.partsReplaced,
    required this.technicianNotes,
    this.rebookOrderId,
  });

  final String id;
  final String orderId;
  final String dateLabel;
  final String title;
  final String assetName;
  final String providerId;
  final String providerName;
  final String technicianName;
  final String linkedServiceId;
  final int costIdr;
  final List<String> partsReplaced;
  final String technicianNotes;
  final String? rebookOrderId;

  String get effectiveRebookOrderId => rebookOrderId ?? orderId;
}

class FavoriteItemModel {
  const FavoriteItemModel({
    required this.id,
    required this.targetId,
    required this.isService,
    required this.title,
    required this.partnerName,
    required this.priceIdr,
    required this.rating,
    String? targetType,
    this.defaultMode = 'HOME_SERVICE',
    this.technicianName,
    this.lastBookedDate,
  }) : targetType = targetType ?? (isService ? 'SERVICE' : 'PRODUCT');

  final String id;
  final String targetId;
  final bool isService;
  final String targetType;
  final String title;
  final String partnerName;
  final int priceIdr;
  final double rating;
  final String defaultMode;
  final String? technicianName;
  final String? lastBookedDate;

  /// Parses a `:8001 /me/favorites` item payload defensively.
  factory FavoriteItemModel.fromBackendJson(Map<String, dynamic> json) {
    final rawTargetType =
        (json['target_type'] ?? json['targetType'])
            ?.toString()
            .trim()
            .toUpperCase() ??
        '';
    final rawIsService = json['is_service'] ?? json['isService'];
    final resolvedTargetType = rawTargetType.isNotEmpty
        ? rawTargetType
        : (rawIsService == false ? 'PRODUCT' : 'SERVICE');
    final isService = rawIsService is bool
        ? rawIsService
        : resolvedTargetType == 'SERVICE';

    final rawPrice = json['price_idr'] ?? json['priceIdr'];
    final parsedPrice = rawPrice is num
        ? rawPrice.round()
        : (int.tryParse(rawPrice?.toString().trim() ?? '') ?? 0);

    final rawRating = json['rating'];
    final parsedRating = rawRating is num
        ? rawRating.toDouble()
        : (double.tryParse(rawRating?.toString().trim() ?? '') ?? 0.0);

    final rawTitle = json['title']?.toString().trim() ?? '';
    final rawPartner =
        (json['partner_name'] ?? json['partnerName'])?.toString().trim() ?? '';
    final rawMode =
        (json['default_mode'] ?? json['defaultMode'])?.toString().trim() ?? '';
    final rawTech =
        (json['technician_name'] ?? json['technicianName'])?.toString().trim();
    final rawBooked =
        (json['last_booked_date'] ?? json['lastBookedDate'])
            ?.toString()
            .trim();

    return FavoriteItemModel(
      id: json['id']?.toString().trim() ?? '',
      targetId: (json['target_id'] ?? json['targetId'])?.toString().trim() ?? '',
      isService: isService,
      targetType: resolvedTargetType,
      title: rawTitle.isEmpty ? 'Item Favorit' : rawTitle,
      partnerName: rawPartner.isEmpty ? 'Mitra SERVIO' : rawPartner,
      priceIdr: parsedPrice < 0 ? 0 : parsedPrice,
      rating: parsedRating < 0 ? 0.0 : parsedRating,
      defaultMode: rawMode.isEmpty
          ? (isService ? 'HOME_SERVICE' : 'STORE_PICKUP')
          : rawMode,
      technicianName: (rawTech == null || rawTech.isEmpty) ? null : rawTech,
      lastBookedDate:
          (rawBooked == null || rawBooked.isEmpty) ? null : rawBooked,
    );
  }
}

class SmartRecommendationModel {
  const SmartRecommendationModel({
    required this.id,
    required this.assetName,
    required this.title,
    required this.rationale,
    required this.estimatedSavingsIdr,
    this.linkedServiceId = '',
    this.linkedProductId,
    this.targetType = 'SERVICE',
    this.feedback,
    this.category = 'Perawatan Preventif',
  });

  final String id;
  final String assetName;
  final String title;
  final String rationale;
  final int estimatedSavingsIdr;
  final String linkedServiceId;
  final String? linkedProductId;
  final String targetType;
  final bool? feedback;
  final String category;

  /// Parses a `/api/ai/recommendations` item payload defensively.
  factory SmartRecommendationModel.fromBackendJson(Map<String, dynamic> json) {
    final linkedServiceId =
        json['linkedServiceId']?.toString().trim() ?? '';
    final rawProductId = json['linkedProductId']?.toString().trim();
    final linkedProductId =
        (rawProductId == null || rawProductId.isEmpty) ? null : rawProductId;
    final rawTargetType =
        json['targetType']?.toString().trim().toUpperCase() ?? '';
    final targetType = rawTargetType == 'PRODUCT' ||
            (rawTargetType.isEmpty &&
                linkedServiceId.isEmpty &&
                linkedProductId != null)
        ? 'PRODUCT'
        : 'SERVICE';

    final rawSavings = json['estimatedSavingsIdr'];
    final estimatedSavingsIdr = rawSavings is num
        ? rawSavings.round()
        : (int.tryParse(rawSavings?.toString().trim() ?? '') ?? 0);

    final rawAsset = json['assetName']?.toString().trim() ?? '';
    final rawTitle = json['title']?.toString().trim() ?? '';
    final rawCategory = json['category']?.toString().trim() ?? '';

    return SmartRecommendationModel(
      id: json['id']?.toString().trim() ?? '',
      assetName: rawAsset.isEmpty ? 'Perangkat Rumah' : rawAsset,
      title: rawTitle.isEmpty ? 'Rekomendasi Perawatan' : rawTitle,
      rationale: json['rationale']?.toString().trim() ?? '',
      estimatedSavingsIdr: estimatedSavingsIdr < 0 ? 0 : estimatedSavingsIdr,
      linkedServiceId: linkedServiceId,
      linkedProductId: linkedProductId,
      targetType: targetType,
      feedback: json['feedback'] is bool ? json['feedback'] as bool : null,
      category: rawCategory.isEmpty ? 'Perawatan Preventif' : rawCategory,
    );
  }

  SmartRecommendationModel copyWith({
    bool? feedback,
    bool clearFeedback = false,
  }) {
    return SmartRecommendationModel(
      id: id,
      assetName: assetName,
      title: title,
      rationale: rationale,
      estimatedSavingsIdr: estimatedSavingsIdr,
      linkedServiceId: linkedServiceId,
      linkedProductId: linkedProductId,
      targetType: targetType,
      feedback: clearFeedback ? null : (feedback ?? this.feedback),
      category: category,
    );
  }
}

class SupportFaqItem {
  const SupportFaqItem({
    required this.id,
    required this.categoryCode,
    required this.categoryLabel,
    required this.question,
    required this.answer,
  });

  final String id;
  final String categoryCode;
  final String categoryLabel;
  final String question;
  final String answer;
}

class SupportTicketModel {
  const SupportTicketModel({
    required this.ticketNumber,
    required this.subject,
    required this.category,
    required this.createdAtLabel,
  });

  final String ticketNumber;
  final String subject;
  final String category;
  final String createdAtLabel;
}
