import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:servio_mobile/core/network/api_exception.dart';
import 'package:servio_mobile/data/mock/mock_account_features.dart';
import 'package:servio_mobile/features/account/models/account_feature_models.dart';
import 'package:servio_mobile/features/account/services/favorites_api_service.dart';
import 'package:servio_mobile/features/ai_diagnosis/services/ai_api_service.dart';
import 'package:servio_mobile/features/auth/services/auth_api_service.dart';
import 'package:servio_mobile/features/service_orders/services/order_jasa_api_service.dart';

/// State manager for Customer Security Sessions, Maintenance, Loyalty, Favorites, Recommendations & Support (`CUST-27`).
class AccountHubController extends ChangeNotifier {
  AccountHubController({
    AuthApiService? authService,
    AiApiService? aiService,
    FavoritesApiService? favoritesService,
    OrderJasaApiService? orderJasaApiService,
    bool Function()? canUseRemote,
    List<ServiceLogbookEntry>? initialLogbook,
  }) : _authService = authService,
       _aiService = aiService,
       _favoritesService = favoritesService,
       _orderJasaApiService = orderJasaApiService,
       _canUseRemote = canUseRemote,
       _deviceSessions = List<DeviceSessionModel>.of(
         MockAccountFeatures.createInitialDeviceSessions(),
       ),
       _maintenancePlans = List<MaintenancePlanModel>.of(
         MockAccountFeatures.createInitialMaintenancePlans(),
       ),
       _loyaltyWallet = MockAccountFeatures.createInitialLoyaltyWallet(),
       _logbook = List<ServiceLogbookEntry>.of(
         initialLogbook ?? MockAccountFeatures.createInitialLogbook(),
       ),
       _favorites = List<FavoriteItemModel>.of(
         MockAccountFeatures.createInitialFavorites(),
       ),
       _recommendations = List<SmartRecommendationModel>.of(
         MockAccountFeatures.createInitialRecommendations(),
       );

  final AuthApiService? _authService;
  final AiApiService? _aiService;
  final FavoritesApiService? _favoritesService;
  final OrderJasaApiService? _orderJasaApiService;
  final bool Function()? _canUseRemote;

  bool _disposed = false;
  List<DeviceSessionModel> _deviceSessions;
  bool _isLoadingSessions = false;
  bool _isMutatingSession = false;
  String? _sessionsError;
  List<MaintenancePlanModel> _maintenancePlans;
  LoyaltyWalletState _loyaltyWallet;
  List<ServiceLogbookEntry> _logbook;
  List<FavoriteItemModel> _favorites;
  bool _isLoadingFavorites = false;
  String? _favoritesError;
  int _favReqId = 0;
  int _activeFavoriteLoads = 0;
  int _favoriteResetEpoch = 0;
  final Set<String> _togglingTargetKeys = <String>{};
  List<SmartRecommendationModel> _recommendations;
  bool _isLoadingRecommendations = false;
  String? _recommendationsError;
  String? _recommendationProviderMode;
  int _recReqId = 0;
  final List<SupportTicketModel> _submittedTickets = <SupportTicketModel>[];
  int _nextTicketSeq = 104200;
  bool _isLoadingLogbook = false;
  String? _logbookError;
  int _logbookReqId = 0;

  List<DeviceSessionModel> get deviceSessions =>
      UnmodifiableListView(_deviceSessions);
  bool get isLoadingSessions => _isLoadingSessions;
  bool get isMutatingSession => _isMutatingSession;
  String? get sessionsError => _sessionsError;
  bool get isRemoteEnabled =>
      _authService != null && (_canUseRemote?.call() ?? true);
  bool get isAiRemoteEnabled =>
      _aiService != null && (_canUseRemote?.call() ?? true);
  bool get isFavoritesRemoteEnabled =>
      _favoritesService != null && (_canUseRemote?.call() ?? true);
  bool get isLogbookRemoteEnabled =>
      _orderJasaApiService != null && (_canUseRemote?.call() ?? true);
  bool get isLoadingLogbook => _isLoadingLogbook;
  String? get logbookError => _logbookError;
  bool get isLoadingFavorites => _isLoadingFavorites;
  String? get favoritesError => _favoritesError;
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

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Loads active device sessions via `GET /auth/sessions` when remote mode is active.
  Future<void> loadDeviceSessions() async {
    if (!isRemoteEnabled || _disposed) return;
    _isLoadingSessions = true;
    _sessionsError = null;
    _safeNotify();

    try {
      final sessions = await _authService!.listSessions();
      if (_disposed) return;
      _deviceSessions = sessions;
    } on ApiException catch (e) {
      if (_disposed) return;
      _sessionsError = e.message;
    } catch (_) {
      if (_disposed) return;
      _sessionsError = 'Gagal memuat daftar sesi perangkat.';
    } finally {
      if (!_disposed) {
        _isLoadingSessions = false;
        _safeNotify();
      }
    }
  }

  /// Revokes a single device session via `DELETE /auth/sessions/{id}` or locally.
  Future<bool> revokeDeviceSessionRemote(String sessionId) async {
    if (!isRemoteEnabled) {
      return revokeDeviceSession(sessionId);
    }
    if (_disposed) return false;

    _isMutatingSession = true;
    _sessionsError = null;
    _safeNotify();

    try {
      await _authService!.revokeSession(sessionId);
      if (_disposed) return true;
      _deviceSessions = _deviceSessions
          .where((s) => s.id != sessionId)
          .toList();
      return true;
    } on ApiException catch (e) {
      if (_disposed) return false;
      _sessionsError = e.message;
      return false;
    } catch (_) {
      if (_disposed) return false;
      _sessionsError = 'Gagal mencabut sesi perangkat.';
      return false;
    } finally {
      if (!_disposed) {
        _isMutatingSession = false;
        _safeNotify();
      }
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
    if (_disposed) {
      return (
        success: false,
        requiresRelogin: false,
        message: 'Controller telah ditutup.',
      );
    }

    _isMutatingSession = true;
    _sessionsError = null;
    _safeNotify();

    try {
      await _authService!.logoutAll();
      if (_disposed) {
        return (
          success: true,
          requiresRelogin: true,
          message: 'Seluruh sesi perangkat dicabut. Silakan masuk kembali.',
        );
      }
      _deviceSessions = <DeviceSessionModel>[];
      return (
        success: true,
        requiresRelogin: true,
        message: 'Seluruh sesi perangkat dicabut. Silakan masuk kembali.',
      );
    } on ApiException catch (e) {
      if (!_disposed) {
        _sessionsError = e.message;
      }
      return (
        success: false,
        requiresRelogin: false,
        message: e.message,
      );
    } catch (_) {
      const fallback = 'Gagal mencabut seluruh sesi perangkat.';
      if (!_disposed) {
        _sessionsError = fallback;
      }
      return (
        success: false,
        requiresRelogin: false,
        message: fallback,
      );
    } finally {
      if (!_disposed) {
        _isMutatingSession = false;
        _safeNotify();
      }
    }
  }

  /// Revokes a non-current device session.
  bool revokeDeviceSession(String sessionId) {
    final idx = _deviceSessions.indexWhere((s) => s.id == sessionId);
    if (idx < 0 || _deviceSessions[idx].isCurrent) return false;
    _deviceSessions.removeAt(idx);
    _safeNotify();
    return true;
  }

  /// Revokes every other device session except the current active device.
  void revokeOtherDeviceSessions() {
    final before = _deviceSessions.length;
    _deviceSessions = _deviceSessions
        .where((s) => s.isCurrent)
        .toList();
    if (_deviceSessions.length != before) {
      _safeNotify();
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
    _safeNotify();
  }

  /// Updates reminder interval in months (`1 | 3 | 6 | 12`).
  void updateMaintenanceFrequency(String planId, int months) {
    final idx = _maintenancePlans.indexWhere((m) => m.id == planId);
    if (idx < 0) return;
    _maintenancePlans[idx] = _maintenancePlans[idx].copyWith(
      frequencyMonths: months,
    );
    _safeNotify();
  }

  void toggleMaintenanceNotification(String planId) {
    final idx = _maintenancePlans.indexWhere((m) => m.id == planId);
    if (idx < 0) return;
    _maintenancePlans[idx] = _maintenancePlans[idx].copyWith(
      notificationEnabled: !_maintenancePlans[idx].notificationEnabled,
    );
    _safeNotify();
  }

  void snoozeMaintenanceUntil(String planId, {required String untilLabel}) {
    final idx = _maintenancePlans.indexWhere((m) => m.id == planId);
    if (idx < 0) return;
    _maintenancePlans[idx] = _maintenancePlans[idx].copyWith(
      status: MaintenanceStatus.snoozed,
      snoozeUntilLabel: untilLabel,
      nextDueLabel: 'Ditunda hingga $untilLabel',
    );
    _safeNotify();
  }

  void toggleMaintenanceChannel(String planId, {bool? whatsapp, bool? email}) {
    final idx = _maintenancePlans.indexWhere((m) => m.id == planId);
    if (idx < 0) return;
    _maintenancePlans[idx] = _maintenancePlans[idx].copyWith(
      whatsappReminderEnabled: whatsapp,
      emailReminderEnabled: email,
    );
    _safeNotify();
  }

  void completeSelfMaintenance(String planId) {
    final idx = _maintenancePlans.indexWhere((m) => m.id == planId);
    if (idx < 0) return;
    _maintenancePlans[idx] = _maintenancePlans[idx].copyWith(
      status: MaintenanceStatus.healthy,
      lastServiceLabel: 'Hari ini (Mandiri)',
      nextDueLabel: '${_maintenancePlans[idx].frequencyMonths} bulan lagi',
    );
    _safeNotify();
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
    _safeNotify();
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
    _safeNotify();
    return true;
  }

  /// Returns whether [targetId] is currently saved in favorites.
  bool isTargetFavorited(
    String targetId, {
    bool? isService,
    String? targetType,
  }) {
    final cleanId = targetId.trim();
    if (cleanId.isEmpty) return false;
    final normalizedType = targetType?.trim().toUpperCase();
    return _favorites.any((f) {
      if (f.targetId != cleanId) return false;
      if (normalizedType != null && normalizedType.isNotEmpty) {
        return f.targetType.toUpperCase() == normalizedType;
      }
      if (isService != null) {
        return f.isService == isService;
      }
      return true;
    });
  }

  /// Loads customer favorites from `:8001 GET /me/favorites` when remote mode is active.
  Future<void> loadFavorites({String? targetType}) async {
    if (!isFavoritesRemoteEnabled || _disposed) return;
    final reqId = ++_favReqId;
    final resetEpoch = _favoriteResetEpoch;
    _activeFavoriteLoads += 1;
    _isLoadingFavorites = true;
    _favoritesError = null;
    _safeNotify();

    try {
      final items = await _favoritesService!.listFavorites(
        targetType: targetType,
      );
      if (_disposed || reqId != _favReqId || resetEpoch != _favoriteResetEpoch) {
        return;
      }
      _favorites = List<FavoriteItemModel>.of(items);
    } on ApiException catch (e) {
      if (_disposed || reqId != _favReqId || resetEpoch != _favoriteResetEpoch) {
        return;
      }
      _favoritesError = e.message;
    } catch (_) {
      if (_disposed || reqId != _favReqId || resetEpoch != _favoriteResetEpoch) {
        return;
      }
      _favoritesError = 'Gagal memuat daftar favorit.';
    } finally {
      if (!_disposed && resetEpoch == _favoriteResetEpoch) {
        if (_activeFavoriteLoads > 0) {
          _activeFavoriteLoads -= 1;
        }
        _isLoadingFavorites = _activeFavoriteLoads > 0;
        _safeNotify();
      }
    }
  }

  String _favoriteLockKey(String targetType, String targetId) =>
      '${targetType.trim().toUpperCase()}:${targetId.trim()}';

  void _rollbackFavoriteMutation({
    required String targetType,
    required String targetId,
    required FavoriteItemModel? previousItem,
    required int previousIdx,
    required bool wasAdding,
  }) {
    final normalizedType = targetType.trim().toUpperCase();
    final cleanId = targetId.trim();
    if (wasAdding) {
      _favorites.removeWhere(
        (f) =>
            f.targetId == cleanId && f.targetType.toUpperCase() == normalizedType,
      );
      return;
    }

    if (previousItem == null) return;
    final alreadyPresent = _favorites.any(
      (f) =>
          f.id == previousItem.id ||
          (f.targetId == cleanId &&
              f.targetType.toUpperCase() == normalizedType),
    );
    if (!alreadyPresent) {
      final insertIdx = previousIdx.clamp(0, _favorites.length);
      _favorites.insert(insertIdx, previousItem);
    }
  }

  /// Toggles a favorite optimistically and syncs with `:8001 POST /me/favorites/toggle`.
  Future<bool> toggleFavorite({
    required String targetType,
    required String targetId,
    required String title,
    String? partnerName,
    int priceIdr = 0,
    double? rating,
    String? defaultMode,
    String? technicianName,
    String? lastBookedDate,
  }) async {
    if (_disposed) return false;
    final normalizedType = targetType.trim().toUpperCase();
    final cleanId = targetId.trim();
    final lockKey = _favoriteLockKey(normalizedType, cleanId);
    if (_togglingTargetKeys.contains(lockKey)) {
      return isTargetFavorited(cleanId, targetType: normalizedType);
    }

    _favReqId += 1;
    final isService = normalizedType == 'SERVICE';
    final existingIdx = _favorites.indexWhere(
      (f) => f.targetId == cleanId && f.targetType.toUpperCase() == normalizedType,
    );
    final previousItem = existingIdx >= 0 ? _favorites[existingIdx] : null;
    final optimisticFavorited = existingIdx < 0;

    if (existingIdx >= 0) {
      _favorites.removeAt(existingIdx);
    } else {
      _favorites.insert(
        0,
        FavoriteItemModel(
          id: 'local-$normalizedType-$cleanId',
          targetId: cleanId,
          isService: isService,
          targetType: normalizedType,
          title: title.trim(),
          partnerName: (partnerName == null || partnerName.trim().isEmpty)
              ? 'Mitra SERVIO'
              : partnerName.trim(),
          priceIdr: priceIdr < 0 ? 0 : priceIdr,
          rating: rating ?? 0.0,
          defaultMode: (defaultMode == null || defaultMode.trim().isEmpty)
              ? (isService ? 'HOME_SERVICE' : 'STORE_PICKUP')
              : defaultMode.trim(),
          technicianName: technicianName,
          lastBookedDate: lastBookedDate,
        ),
      );
    }
    _favoritesError = null;
    _safeNotify();

    if (!isFavoritesRemoteEnabled) {
      return optimisticFavorited;
    }

    _togglingTargetKeys.add(lockKey);
    try {
      final result = await _favoritesService!.toggleFavorite(
        targetType: normalizedType,
        targetId: cleanId,
        title: title,
        partnerName: partnerName,
        priceIdr: priceIdr,
        rating: rating,
        defaultMode: defaultMode,
        technicianName: technicianName,
        lastBookedDate: lastBookedDate,
      );
      if (_disposed) return result.favorited;

      _favReqId += 1;
      _favorites.removeWhere(
        (f) =>
            f.targetId == cleanId && f.targetType.toUpperCase() == normalizedType,
      );
      if (result.favorited && result.favorite != null) {
        _favorites.insert(0, result.favorite!);
      } else if (result.favorited) {
        _rollbackFavoriteMutation(
          targetType: normalizedType,
          targetId: cleanId,
          previousItem: previousItem,
          previousIdx: existingIdx,
          wasAdding: false,
        );
      }
      _safeNotify();
      return result.favorited;
    } on ApiException catch (e) {
      if (_disposed) return !optimisticFavorited;
      _rollbackFavoriteMutation(
        targetType: normalizedType,
        targetId: cleanId,
        previousItem: previousItem,
        previousIdx: existingIdx,
        wasAdding: optimisticFavorited,
      );
      _favoritesError = e.message;
      _safeNotify();
      return !optimisticFavorited;
    } catch (_) {
      if (_disposed) return !optimisticFavorited;
      _rollbackFavoriteMutation(
        targetType: normalizedType,
        targetId: cleanId,
        previousItem: previousItem,
        previousIdx: existingIdx,
        wasAdding: optimisticFavorited,
      );
      _favoritesError = 'Gagal memperbarui status favorit.';
      _safeNotify();
      return !optimisticFavorited;
    } finally {
      _togglingTargetKeys.remove(lockKey);
    }
  }

  /// Removes a favorite locally and triggers remote deletion when live mode is active.
  void removeFavorite(String favoriteId) {
    if (isFavoritesRemoteEnabled) {
      unawaited(removeFavoriteRemote(favoriteId));
      return;
    }
    final before = _favorites.length;
    _favorites.removeWhere((f) => f.id == favoriteId || f.targetId == favoriteId);
    if (_favorites.length != before) {
      _safeNotify();
    }
  }

  /// Removes a favorite optimistically and deletes it on `:8001 DELETE /me/favorites/{id}` with rollback on error.
  Future<bool> removeFavoriteRemote(String favoriteId) async {
    if (_disposed) return false;
    var idx = _favorites.indexWhere((f) => f.id == favoriteId);
    if (idx < 0) {
      idx = _favorites.indexWhere((f) => f.targetId == favoriteId);
    }
    if (idx < 0) return false;

    final removed = _favorites[idx];
    final lockKey = _favoriteLockKey(removed.targetType, removed.targetId);
    if (_togglingTargetKeys.contains(lockKey)) {
      return false;
    }

    _favReqId += 1;
    _favorites.removeAt(idx);
    _favoritesError = null;
    _safeNotify();

    if (!isFavoritesRemoteEnabled) {
      return true;
    }

    _togglingTargetKeys.add(lockKey);
    try {
      final remoteId =
          removed.id.startsWith('local-') || removed.id.trim().isEmpty
          ? removed.targetId
          : removed.id;
      await _favoritesService!.removeFavorite(
        remoteId,
        targetType: removed.targetType,
      );
      if (_disposed) return true;
      _favReqId += 1;
      return true;
    } on ApiException catch (e) {
      if (_disposed) return false;
      _rollbackFavoriteMutation(
        targetType: removed.targetType,
        targetId: removed.targetId,
        previousItem: removed,
        previousIdx: idx,
        wasAdding: false,
      );
      _favoritesError = e.message;
      _safeNotify();
      return false;
    } catch (_) {
      if (_disposed) return false;
      _rollbackFavoriteMutation(
        targetType: removed.targetType,
        targetId: removed.targetId,
        previousItem: removed,
        previousIdx: idx,
        wasAdding: false,
      );
      _favoritesError = 'Gagal menghapus item dari favorit.';
      _safeNotify();
      return false;
    } finally {
      _togglingTargetKeys.remove(lockKey);
    }
  }

  /// Loads personalized smart recommendations via `/api/ai/recommendations` when AI remote mode is active.
  Future<void> loadRecommendations({String? city}) async {
    if (!isAiRemoteEnabled || _disposed) return;
    final reqId = ++_recReqId;
    _isLoadingRecommendations = true;
    _recommendationsError = null;
    _safeNotify();

    try {
      final result = await _aiService!.fetchRecommendationsResult(city: city);
      if (_disposed || reqId != _recReqId) return;
      if (result.items.isNotEmpty) {
        _recommendations = result.items;
      }
      _recommendationProviderMode = result.providerMode;
    } on ApiException catch (e) {
      if (_disposed || reqId != _recReqId) return;
      _recommendationsError = e.message;
    } catch (_) {
      if (_disposed || reqId != _recReqId) return;
      _recommendationsError = 'Gagal memuat rekomendasi pintar dari server AI.';
    } finally {
      if (!_disposed && reqId == _recReqId) {
        _isLoadingRecommendations = false;
        _safeNotify();
      }
    }
  }

  void setRecommendationFeedback(String recId, bool isHelpful) {
    final idx = _recommendations.indexWhere((r) => r.id == recId);
    if (idx < 0) return;
    _recommendations[idx] = _recommendations[idx].copyWith(feedback: isHelpful);
    _safeNotify();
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
    _safeNotify();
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
    _safeNotify();
    return ticket;
  }

  /// Fetches completed service logbook entries from `:8007` `GET /logbook`.
  Future<void> loadLogbook({
    String? search,
    String? serviceOfferingId,
  }) async {
    final api = _orderJasaApiService;
    if (api == null || !isLogbookRemoteEnabled) return;
    final reqId = ++_logbookReqId;
    _isLoadingLogbook = true;
    _logbookError = null;
    _safeNotify();
    try {
      final fetched = await api.fetchLogbook(
        search: search,
        serviceOfferingId: serviceOfferingId,
      );
      if (reqId != _logbookReqId) return;
      _logbook = List<ServiceLogbookEntry>.of(fetched);
    } catch (error) {
      if (reqId != _logbookReqId) return;
      _logbookError = error.toString();
    } finally {
      if (reqId == _logbookReqId) {
        _isLoadingLogbook = false;
        _safeNotify();
      }
    }
  }

  /// Restores seeded state on customer logout.
  void resetForLogout() {
    _recReqId += 1;
    _favReqId += 1;
    _logbookReqId += 1;
    _favoriteResetEpoch += 1;
    _activeFavoriteLoads = 0;
    _togglingTargetKeys.clear();
    _isLoadingSessions = false;
    _isMutatingSession = false;
    _sessionsError = null;
    _isLoadingFavorites = false;
    _favoritesError = null;
    _isLoadingLogbook = false;
    _logbookError = null;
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
    _safeNotify();
  }
}
