part of 'service_order_controller.dart';

/// Remote live tracking snapshot & Rp 0 follow-up confirmation helpers for [ServiceOrderController].
extension ServiceOrderRemoteTrackingExtension on ServiceOrderController {
  /// Fetches live tracking & delay snapshot via `:8007` `GET /orders/{id}/tracking`.
  Future<ServiceOrderTrackingSnapshot?> syncOrderTrackingRemote(
    String orderId,
  ) async {
    final api = _apiService;
    if (api == null || !hasRemoteSupport) return null;
    try {
      final resolvedOrderId = findOrderById(orderId)?.id ?? orderId.trim();
      final snapshot = await api.fetchOrderTracking(resolvedOrderId);
      final idx = _indexOfOrder(resolvedOrderId) >= 0
          ? _indexOfOrder(resolvedOrderId)
          : _indexOfOrder(snapshot.orderId);

      if (idx >= 0) {
        final current = _orders[idx];
        final nextSub = snapshot.status.isNotEmpty
            ? parseServiceSubStatus(snapshot.status)
            : current.subStatus;
        final nextMain = snapshot.status.isNotEmpty
            ? resolveMainStatus(nextSub, snapshot.status)
            : current.mainStatus;
        final nextTrackingStatus = resolveTrackingStatus(
          snapshot.status.isNotEmpty ? snapshot.status : null,
          null,
        );
        final nextTrackingActive =
            !nextSub.isTerminal &&
            (nextSub == ServiceOrderSubStatus.workerOtw ||
                nextSub == ServiceOrderSubStatus.workerArrived);
        final updatedAtLabel = snapshot.workerLocationUpdatedAt != null
            ? DateFormatter.formatTimeWib(
                snapshot.workerLocationUpdatedAt!.toLocal(),
              )
            : DateFormatter.formatTimeWib(DateTime.now());
        final hasDelay =
            snapshot.delayMinutes != null && snapshot.delayMinutes! > 0;
        final delayedAtLabel = snapshot.delayedAt != null
            ? formatJasaTimestamp(snapshot.delayedAt)
            : null;

        _orders[idx] = current.copyWith(
          mainStatus: nextMain,
          subStatus: nextSub,
          trackingActive: nextTrackingActive,
          trackingStatus: nextTrackingStatus,
          trackingLat: snapshot.workerLat ?? current.trackingLat,
          trackingLng: snapshot.workerLng ?? current.trackingLng,
          destinationLat: snapshot.destinationLat ?? current.destinationLat,
          destinationLng: snapshot.destinationLng ?? current.destinationLng,
          trackingEtaMinutes: snapshot.etaMinutes ?? current.trackingEtaMinutes,
          trackingDistanceKm: snapshot.distanceKm ?? current.trackingDistanceKm,
          trackingLastUpdatedLabel: updatedAtLabel,
          isTelemetryStale: false,
          delayMinutes: hasDelay ? snapshot.delayMinutes : null,
          delayReason: hasDelay ? snapshot.delayReason : null,
          delayedAtLabel: hasDelay ? delayedAtLabel : null,
          clearDelay: !hasDelay,
        );
      }

      _syncError = null;
      _safeNotify();
      return snapshot;
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
      return null;
    }
  }

  /// Confirms a follow-up booking draft via `:8007` `POST /orders/{id}/follow-up-confirm`
  /// (or falls back to offline [createFollowUpBooking] when remote is disabled).
  Future<ServiceOrderModel?> confirmFollowUpBookingRemote({
    required String fromOrderId,
    required String dateLabel,
    required String timeSlot,
    required DateTime scheduledStartAt,
    DateTime? scheduledEndAt,
    String? notes,
  }) async {
    final api = _apiService;
    if (api == null || !hasRemoteSupport) {
      return createFollowUpBooking(
        fromOrderId: fromOrderId,
        dateLabel: dateLabel,
        timeSlot: timeSlot,
      );
    }

    try {
      final resolvedSourceId =
          findOrderById(fromOrderId)?.id ?? fromOrderId.trim();
      final created = await api.confirmFollowUpDraft(
        orderId: resolvedSourceId,
        scheduledStartAt: scheduledStartAt.toUtc().toIso8601String(),
        scheduledEndAt: scheduledEndAt?.toUtc().toIso8601String(),
        notes: notes,
      );

      final existingIdx = _indexOfOrder(created.id);
      if (existingIdx >= 0) {
        _orders.removeAt(existingIdx);
      }
      _orders.insert(0, created);

      final sourceIdx = _indexOfOrder(resolvedSourceId);
      if (sourceIdx >= 0) {
        _orders[sourceIdx] = _orders[sourceIdx].copyWith(
          clearFollowUpDraft: true,
        );
      }

      ServiceOrderDocHelpers.upsertDocsFromOrder(
        quotations: _quotations,
        proofReviews: _proofReviews,
        order: created,
      );
      _syncError = null;
      _safeNotify();
      return created;
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
      return null;
    }
  }
}
