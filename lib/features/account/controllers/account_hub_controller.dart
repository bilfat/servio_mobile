import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:servio_mobile/core/network/api_exception.dart';
import 'package:servio_mobile/data/mock/mock_account_features.dart';
import 'package:servio_mobile/features/account/models/account_feature_models.dart';
import 'package:servio_mobile/features/ai_diagnosis/services/ai_api_service.dart';
import 'package:servio_mobile/features/auth/services/auth_api_service.dart';

/// State manager for Customer Security Sessions, Maintenance, Loyalty, Favorites, Recommendations & Support (`CUST-27`).
class AccountHubController extends ChangeNotifier {
  AccountHubController({
    AuthApiService? authService,
    AiApiService? aiService,
    bool Function()? canUseRemote,
  }) : _authService = authService,
       _aiService = aiService,
       _canUseRemote = canUseRemote,
       _deviceSessions = List<DeviceSessionModel>.of(
         MockAccountFeatures.createInitialDeviceSessions(),
       ),
       _maintenancePlans = List<MaintenancePlanModel>.of(
         MockAccountFeatures.createInitialMaintenancePlans(),
       ),
       _loyaltyWallet = MockAccountFeatures.createInitialLoyaltyWallet(),
       _logbook = List<ServiceLogbookEntry>.of(
         MockAccountFeatures.createInitialLogbook(),
       ),
       _favorites = List<FavoriteItemModel>.of(
         MockAccountFeatures.createInitialFavorites(),
       ),
       _recommendations = List<SmartRecommendationModel>.of(
         MockAccountFeatures.createInitialRecommendations(),
       );

  final AuthApiService? _authService;
  final AiApiService? _aiService;
  final bool Function()? _canUseRemote;

  List<DeviceSessionModel> _deviceSessions;
  bool _isLoadingSessions = false;
  bool _isMutatingSession = false;
  String? _sessionsError;
  List<MaintenancePlanModel> _maintenancePlans;
  LoyaltyWalletState _loyaltyWallet;
  List<ServiceLogbookEntry> _logbook;
  List<FavoriteItemModel> _favorites;
  List<SmartRecommendationModel> _recommendations;
  bool _isLoadingRecommendations = false;
  String? _recommendationsError;
  String? _recommendationProviderMode;
  int _recReqId = 0;
  final List<SupportTicketModel> _submittedTickets = <SupportTicketModel>[];
  int _nextTicketSeq = 104200;

  List<DeviceSessionModel> get deviceSessions =>
      UnmodifiableListView(_deviceSessions);
  bool get isLoadingSessions => _isLoadingSessions;
  bool get isMutatingSession => _isMutatingSession;
  String? get sessionsError => _sessionsError;
  bool get isRemoteEnabled =>
      _authService != null && (_canUseRemote?.call() ?? true);
  bool get isAiRemoteEnabled =>
      _aiService != null && (_canUseRemote?.call() ?? true);
  bool get isLoadingRecommendations => _isLoadingRecommendations;
  String? get recommendationsError => _recommendationsError;
  String? get recommendationProviderMode => _recommendationProviderMode;
  List<MaintenancePlanModel> get maintenancePlans =>
      UnmodifiableListView(_maintenancePlans);
  int get overdueMaintenanceCount =>
      _maintenancePlans.where((m) => m.status == MaintenanceStatus.overdue).length;
  LoyaltyWalletState get loyaltyWallet => _loyaltyWallet;
  List<ServiceLogbookEntry> get logbook => UnmodifiableListView(_logbook);
  List<FavoriteItemModel> get favorites => UnmodifiableListView(_favorites);
  List<SmartRecommendationModel> get recommendations =>
      UnmodifiableListView(_recommendations);
  List<SupportTicketModel> get submittedTickets =>
      UnmodifiableListView(_submittedTickets);

  /// Loads active device sessions via `GET /auth/sessions` when remote mode is active.
  Future<void> loadDeviceSessions() async {
    if (!isRemoteEnabled) return;
    _isLoadingSessions = true;
    _sessionsError = null;
    notifyListeners();

    try {
      _deviceSessions = await _authService!.listSessions();
    } on ApiException catch (e) {
      _sessionsError = e.message;
    } catch (_) {
      _sessionsError = 'Gagal memuat daftar sesi perangkat.';
    } finally {
      _isLoadingSessions = false;
      notifyListeners();
    }
  }

  /// Revokes a single device session via `DELETE /auth/sessions/{id}` or locally.
  Future<bool> revokeDeviceSessionRemote(String sessionId) async {
    if (!isRemoteEnabled) {
      return revokeDeviceSession(sessionId);
    }

    _isMutatingSession = true;
    _sessionsError = null;
    notifyListeners();

    try {
      await _authService!.revokeSession(sessionId);
      _deviceSessions = _deviceSessions
          .where((s) => s.id != sessionId)
          .toList();
      return true;
    } on ApiException catch (e) {
      _sessionsError = e.message;
      return false;
    } catch (_) {
      _sessionsError = 'Gagal mencabut sesi perangkat.';
      return false;
    } finally {
      _isMutatingSession = false;
      notifyListeners();
    }
  }

  /// Revokes all sessions via `POST /auth/logout-all` in live mode, or other sessions locally.
  Future<({bool success, bool requiresRelogin, String message})>
  revokeAllOtherSessionsRemote() async {
    if (!isRemoteEnabled) {
      revokeOtherDeviceSessions();
      return (
        success: true,
        requiresRelogin: false,
        message: 'Seluruh sesi perangkat lain dicabut.',
      );
    }

    _isMutatingSession = true;
    _sessionsError = null;
    notifyListeners();

    try {
      await _authService!.logoutAll();
      _deviceSessions = <DeviceSessionModel>[];
      return (
        success: true,
        requiresRelogin: true,
        message: 'Seluruh sesi perangkat dicabut. Silakan masuk kembali.',
      );
    } on ApiException catch (e) {
      _sessionsError = e.message;
      return (
        success: false,
        requiresRelogin: false,
        message: e.message,
      );
    } catch (_) {
      const fallback = 'Gagal mencabut seluruh sesi perangkat.';
      _sessionsError = fallback;
      return (
        success: false,
        requiresRelogin: false,
        message: fallback,
      );
    } finally {
      _isMutatingSession = false;
      notifyListeners();
    }
  }

  /// Revokes a non-current device session.
  bool revokeDeviceSession(String sessionId) {
    final idx = _deviceSessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0 || _deviceSessions[idx].isCurrent) return false;
    _deviceSessions.removeAt(idx);
    notifyListeners();
    return true;
  }

  /// Revokes every other device session except the current active device.
  void revokeOtherDeviceSessions() {
    final before = _deviceSessions.length;
    _deviceSessions = _deviceSessions
        .where((s) => s.isCurrent)
        .toList();
    if (_deviceSessions.length != before) {
      notifyListeners();
    }
  }

  MaintenancePlanModel? findMaintenancePlan(String planId) {
    for (final m in _maintenancePlans) {
      if (m.id == planId) return m;
    }
    return null;
  }

  /// Snoozes a maintenance reminder by [days] (7 or 14 days).
  void snoozeMaintenance(String planId, {int days = 7}) {
    final idx = _maintenancePlans.indexWhere((m) => m.id == planId);
    if (idx < 0) return;
    _maintenancePlans[idx] = _maintenancePlans[idx].copyWith(
      status: MaintenanceStatus.snoozed,
      nextDueLabel: 'Ditunda $days hari',
    );
    notifyListeners();
  }

  /// Updates reminder interval in months (`1 | 3 | 6 | 12`).
  void updateMaintenanceFrequency(String planId, int months) {
    final idx = _maintenancePlans.indexWhere((m) => m.id == planId);
    if (idx < 0) return;
    _maintenancePlans[idx] = _maintenancePlans[idx].copyWith(
      frequencyMonths: months,
    );
    notifyListeners();
  }

  void toggleMaintenanceNotification(String planId) {
    final idx = _maintenancePlans.indexWhere((m) => m.id == planId);
    if (idx < 0) return;
    _maintenancePlans[idx] = _maintenancePlans[idx].copyWith(
      notificationEnabled: !_maintenancePlans[idx].notificationEnabled,
    );
    notifyListeners();
  }

  void snoozeMaintenanceUntil(String planId, {required String untilLabel}) {
    final idx = _maintenancePlans.indexWhere((m) => m.id == planId);
    if (idx < 0) return;
    _maintenancePlans[idx] = _maintenancePlans[idx].copyWith(
      status: MaintenanceStatus.snoozed,
      snoozeUntilLabel: untilLabel,
      nextDueLabel: 'Ditunda hingga $untilLabel',
    );
    notifyListeners();
  }

  void toggleMaintenanceChannel(String planId, {bool? whatsapp, bool? email}) {
    final idx = _maintenancePlans.indexWhere((m) => m.id == planId);
    if (idx < 0) return;
    _maintenancePlans[idx] = _maintenancePlans[idx].copyWith(
      whatsappReminderEnabled: whatsapp,
      emailReminderEnabled: email,
    );
    notifyListeners();
  }

  void completeSelfMaintenance(String planId) {
    final idx = _maintenancePlans.indexWhere((m) => m.id == planId);
    if (idx < 0) return;
    _maintenancePlans[idx] = _maintenancePlans[idx].copyWith(
      status: MaintenanceStatus.healthy,
      lastServiceLabel: 'Hari ini (Mandiri)',
      nextDueLabel: '${_maintenancePlans[idx].frequencyMonths} bulan lagi',
    );
    notifyListeners();
  }

  /// Claims a promo code (auto-uppercased), prevents duplicates, and rewards coins + voucher.
  bool claimPromoCode(String rawCode) {
    final code = rawCode.trim().toUpperCase();
    if (code.length < 4) return false;
    if (_loyaltyWallet.vouchers.any((v) => v.code == code)) return false;

    final voucher = LoyaltyVoucherModel(
      id: 'voc-${_loyaltyWallet.vouchers.length + 10}',
      code: code,
      title: 'Voucher Promo $code',
      discountLabel: 'Potongan Rp 30.000',
      minSpendLabel: 'Min. transaksi Rp 100.000',
      validUntilLabel: 'Berlaku 30 hari',
    );
    _loyaltyWallet = _loyaltyWallet.copyWith(
      coins: _loyaltyWallet.coins + 150,
      vouchers: [voucher, ..._loyaltyWallet.vouchers],
    );
    notifyListeners();
    return true;
  }

  /// Redeems loyalty coins (default 1000 points) into a new transaction voucher.
  bool redeemPointsToVoucher({int costCoins = 1000}) {
    if (_loyaltyWallet.coins < costCoins) return false;
    final idx = _loyaltyWallet.vouchers.length + 1;
    final code = 'TUKARPOIN$idx';
    final voucher = LoyaltyVoucherModel(
      id: 'voc-redeem-$idx',
      code: code,
      title: 'Voucher Tukar $costCoins Poin',
      discountLabel: 'Potongan Rp 15.000',
      minSpendLabel: 'Tanpa min. transaksi',
      validUntilLabel: 'Berlaku 30 hari',
      domainRestriction: 'Semua Transaksi',
    );
    _loyaltyWallet = _loyaltyWallet.copyWith(
      coins: _loyaltyWallet.coins - costCoins,
      vouchers: [voucher, ..._loyaltyWallet.vouchers],
    );
    notifyListeners();
    return true;
  }

  void removeFavorite(String favoriteId) {
    final before = _favorites.length;
    _favorites.removeWhere((f) => f.id == favoriteId);
    if (_favorites.length != before) notifyListeners();
  }

  /// Loads personalized smart recommendations via `/api/ai/recommendations` when AI remote mode is active.
  Future<void> loadRecommendations({String? city}) async {
    if (!isAiRemoteEnabled) return;
    final reqId = ++_recReqId;
    _isLoadingRecommendations = true;
    _recommendationsError = null;
    notifyListeners();

    try {
      final result = await _aiService!.fetchRecommendationsResult(city: city);
      if (reqId != _recReqId) return;
      if (result.items.isNotEmpty) {
        _recommendations = result.items;
      }
      _recommendationProviderMode = result.providerMode;
    } on ApiException catch (e) {
      if (reqId != _recReqId) return;
      _recommendationsError = e.message;
    } catch (_) {
      if (reqId != _recReqId) return;
      _recommendationsError = 'Gagal memuat rekomendasi pintar dari server AI.';
    } finally {
      if (reqId == _recReqId) {
        _isLoadingRecommendations = false;
        notifyListeners();
      }
    }
  }

  void setRecommendationFeedback(String recId, bool isHelpful) {
    final idx = _recommendations.indexWhere((r) => r.id == recId);
    if (idx < 0) return;
    _recommendations[idx] = _recommendations[idx].copyWith(feedback: isHelpful);
    notifyListeners();
    if (isAiRemoteEnabled) {
      unawaited(_sendRecommendationFeedbackSafe(recId, isHelpful));
    }
  }

  /// Updates recommendation feedback optimistically and persists it to `/api/ai/recommendations/feedback`.
  Future<void> setRecommendationFeedbackRemote(
    String recId,
    bool isHelpful,
  ) async {
    final idx = _recommendations.indexWhere((r) => r.id == recId);
    if (idx < 0) return;
    _recommendations[idx] = _recommendations[idx].copyWith(feedback: isHelpful);
    notifyListeners();
    if (!isAiRemoteEnabled) return;
    await _sendRecommendationFeedbackSafe(recId, isHelpful);
  }

  Future<void> _sendRecommendationFeedbackSafe(
    String recId,
    bool isHelpful,
  ) async {
    try {
      await _aiService!.sendRecommendationFeedback(
        recommendationId: recId,
        isHelpful: isHelpful,
      );
    } catch (_) {
      // Best-effort feedback sync; keep optimistic UI intact offline.
    }
  }

  /// Submits a customer support ticket and generates simulated ticket code `SRV-TCK-XXXXXX`.
  SupportTicketModel? submitSupportTicket({
    required String name,
    required String email,
    required String category,
    required String subject,
    required String message,
  }) {
    if (name.trim().isEmpty ||
        email.trim().isEmpty ||
        subject.trim().isEmpty ||
        message.trim().isEmpty) {
      return null;
    }
    final code = 'SRV-TCK-${_nextTicketSeq++}';
    final ticket = SupportTicketModel(
      ticketNumber: code,
      subject: subject.trim(),
      category: category.trim(),
      createdAtLabel: 'Baru saja',
    );
    _submittedTickets.insert(0, ticket);
    notifyListeners();
    return ticket;
  }

  /// Restores seeded state on customer logout.
  void resetForLogout() {
    _recReqId += 1;
    _isLoadingSessions = false;
    _isMutatingSession = false;
    _sessionsError = null;
    _isLoadingRecommendations = false;
    _recommendationsError = null;
    _recommendationProviderMode = null;
    _deviceSessions = List<DeviceSessionModel>.of(
      MockAccountFeatures.createInitialDeviceSessions(),
    );
    _maintenancePlans = List<MaintenancePlanModel>.of(
      MockAccountFeatures.createInitialMaintenancePlans(),
    );
    _loyaltyWallet = MockAccountFeatures.createInitialLoyaltyWallet();
    _logbook = List<ServiceLogbookEntry>.of(
      MockAccountFeatures.createInitialLogbook(),
    );
    _favorites = List<FavoriteItemModel>.of(
      MockAccountFeatures.createInitialFavorites(),
    );
    _recommendations = List<SmartRecommendationModel>.of(
      MockAccountFeatures.createInitialRecommendations(),
    );
    _submittedTickets.clear();
    notifyListeners();
  }
}
