import 'package:servio_mobile/features/service_orders/controllers/service_order_transitions.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_models.dart';

/// Pure builders for initial and Rp 0 survey-free follow-up `05B` [ServiceOrderModel] instances.
class ServiceOrderBookingFactory {
  const ServiceOrderBookingFactory._();

  static ServiceOrderModel buildNewBooking({
    required int sequence,
    required String serviceId,
    required String serviceTitle,
    required String providerId,
    required String providerName,
    required String brand,
    required String issueDetails,
    required List<String> attachmentNames,
    required String addressStreet,
    required String addressNotes,
    required String cityCode,
    required String cityLabel,
    required String scheduleMode,
    required String scheduledDateLabel,
    required String scheduledTimeLabel,
    required int surveyFee,
    required int platformFee,
    ServicePaymentMethod? paymentMethod,
    required bool markSurveyPaid,
  }) {
    final orderId = 'ord-$sequence';
    final orderNumber = '#SRV-2026-$sequence';
    final needsSurveyPayment = surveyFee > 0 && !markSurveyPaid;
    final mainStatus = needsSurveyPayment
        ? ServiceOrderMainStatus.pendingPayment
        : ServiceOrderMainStatus.scheduled;
    final subStatus = needsSurveyPayment
        ? ServiceOrderSubStatus.diagnosisPending
        : ServiceOrderSubStatus.unassigned;

    return ServiceOrderModel(
      id: orderId,
      orderNumber: orderNumber,
      mainStatus: mainStatus,
      subStatus: subStatus,
      serviceId: serviceId,
      serviceTitle: serviceTitle,
      providerId: providerId,
      providerName: providerName,
      brand: brand.trim(),
      issueDetails: issueDetails.trim(),
      attachmentNames: List<String>.unmodifiable(attachmentNames),
      addressStreet: addressStreet.trim(),
      addressNotes: addressNotes.trim(),
      cityCode: cityCode,
      cityLabel: cityLabel,
      scheduleMode: scheduleMode,
      scheduledDateLabel: scheduledDateLabel,
      scheduledTimeLabel: scheduledTimeLabel,
      surveyFee: surveyFee,
      platformFee: platformFee,
      paymentMethod: paymentMethod,
      isSurveyPaid: !needsSurveyPayment,
      paymentDeadline: needsSurveyPayment
          ? DateTime.now().add(const Duration(minutes: 30))
          : null,
      timeline: List<ServiceOrderTimelineEvent>.unmodifiable([
        ServiceOrderTransitions.event(
          id: 'tl-$sequence-1',
          title: needsSurveyPayment
              ? 'Pesanan Dibuat (Menunggu Bayar Survei)'
              : 'Pesanan Dibuat & Diteruskan ke Mitra',
          description: needsSurveyPayment
              ? 'Silakan selesaikan biaya survei untuk menjadwalkan teknisi.'
              : 'Mitra $providerName sedang menugaskan teknisi terbaik.',
          actor: 'Customer',
          subStatus: subStatus,
        ),
      ]),
    );
  }

  static ServiceOrderModel buildFollowUpBooking({
    required int sequence,
    required ServiceOrderModel source,
    required String dateLabel,
    required String timeSlot,
  }) {
    return ServiceOrderModel(
      id: 'ord-$sequence',
      orderNumber: '#SRV-2026-$sequence',
      mainStatus: ServiceOrderMainStatus.scheduled,
      subStatus: ServiceOrderSubStatus.unassigned,
      serviceId: source.serviceId,
      serviceTitle: source.serviceTitle,
      providerId: source.providerId,
      providerName: source.providerName,
      brand: source.brand,
      issueDetails: source.issueDetails,
      attachmentNames: List<String>.unmodifiable(source.attachmentNames),
      addressStreet: source.addressStreet,
      addressNotes: source.addressNotes,
      cityCode: source.cityCode,
      cityLabel: source.cityLabel,
      scheduleMode: 'NANTI',
      scheduledDateLabel: dateLabel.trim(),
      scheduledTimeLabel: timeSlot.trim(),
      surveyFee: 0,
      isSurveyPaid: true,
      warrantyDays: source.warrantyDays,
      rebookFromOrderId: source.id,
      timeline: List<ServiceOrderTimelineEvent>.unmodifiable([
        ServiceOrderTransitions.event(
          id: 'tl-$sequence-1',
          title: 'Booking Lanjutan Bebas Survei (Rp 0)',
          description:
              'Dibuat dari ${source.orderNumber} untuk jadwal $dateLabel pukul $timeSlot.',
          actor: 'Customer',
          subStatus: ServiceOrderSubStatus.unassigned,
        ),
      ]),
    );
  }
}
