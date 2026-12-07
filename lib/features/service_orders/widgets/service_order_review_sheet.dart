import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../after_sales/controllers/after_sales_controller.dart';
import '../../after_sales/widgets/review_shared_widgets.dart';
import '../controllers/service_order_controller.dart';
import '../models/service_order_models.dart';

/// Opens the multi-target service rating & review modal (`OrderReviewModal`).
Future<bool?> showOrderReviewSheet(
  BuildContext context, {
  required ServiceOrderController controller,
  required String orderId,
  AfterSalesController? afterSalesController,
}) {
  final order = controller.findOrderById(orderId);
  final isReviewed = order?.isReviewed ?? false;
  final sheetKey = GlobalKey<OrderReviewSheetState>();
  return ServioBottomSheet.show<bool>(
    context,
    title: isReviewed ? 'Detail Ulasan Layanan' : 'Beri Ulasan Layanan',
    subtitle: isReviewed
        ? '${order?.orderNumber ?? ''} · ${order?.providerName ?? ''}'
        : 'Bagikan pengalaman Anda bersama mitra & teknisi',
    stickyFooter: isReviewed
        ? null
        : ServioButton.primary(
            label: 'Kirim Ulasan',
            icon: PhosphorIconsRegular.paperPlaneTilt,
            onPressed: () => sheetKey.currentState?.submitFromFooter(),
          ),
    child: OrderReviewSheet(
      key: sheetKey,
      controller: controller,
      orderId: orderId,
      afterSalesController: afterSalesController,
    ),
  );
}

/// Interactive multi-target (Service + Provider + Technician) rating & review sheet (`05B`).
class OrderReviewSheet extends StatefulWidget {
  const OrderReviewSheet({
    super.key,
    required this.controller,
    required this.orderId,
    this.afterSalesController,
  });

  final ServiceOrderController controller;
  final String orderId;
  final AfterSalesController? afterSalesController;

  @override
  State<OrderReviewSheet> createState() => OrderReviewSheetState();
}

class OrderReviewSheetState extends State<OrderReviewSheet> {
  final TextEditingController _commentController = TextEditingController();
  final TextEditingController _providerCommentController =
      TextEditingController();
  final TextEditingController _workerCommentController =
      TextEditingController();
  int _serviceRating = 5;
  int _providerRating = 5;
  int _workerRating = 5;
  final Set<String> _selectedTags = <String>{};
  final List<String> _photoLabels = <String>[];

  @override
  void dispose() {
    _commentController.dispose();
    _providerCommentController.dispose();
    _workerCommentController.dispose();
    super.dispose();
  }

  void _addPhoto() {
    if (_photoLabels.length >= 3) return;
    setState(() {
      _photoLabels.add('foto_servis_${_photoLabels.length + 1}.jpg');
    });
  }

  /// Submits the form when triggered from the sticky bottom sheet CTA.
  void submitFromFooter() => _submit(widget.controller.findOrderById(widget.orderId));

  Future<void> _submit(ServiceOrderModel? order) async {
    AppMotion.mediumHaptic();
    final hasWorker = order?.workerName != null && order!.workerName!.isNotEmpty;
    final afterSales = widget.afterSalesController;
    if (afterSales != null && afterSales.hasRemoteSupport && order != null) {
      final saved = await afterSales.submitOrderReviewRemote(
        orderId: order.id,
        isService: true,
        sourceItemId: order.serviceId,
        partnerId: order.providerId,
        workerId: order.workerId,
        itemRating: _serviceRating,
        partnerRating: _providerRating,
        technicianRating:
            hasWorker && (order.workerId?.trim().isNotEmpty ?? false)
            ? _workerRating
            : 0,
        tags: _selectedTags.toList(growable: false),
        comment: _commentController.text,
        photoLabels: _photoLabels,
      );
      if (!mounted) return;
      if (saved == null) {
        FloatingToast.show(
          context,
          message: afterSales.syncError ?? 'Gagal mengirim ulasan layanan.',
          type: ToastType.error,
        );
        return;
      }
      widget.controller.submitOrderReview(
        widget.orderId,
        rating: _serviceRating,
        review: _commentController.text,
        providerRating: _providerRating,
        workerRating: hasWorker ? _workerRating : null,
        providerReview: _providerCommentController.text.trim(),
        workerReview: hasWorker ? _workerCommentController.text.trim() : null,
        tags: _selectedTags.toList(growable: false),
        photoLabels: _photoLabels,
      );
      FloatingToast.show(
        context,
        message: 'Terima kasih! Ulasan $_serviceRating★ berhasil dikirim.',
        type: ToastType.success,
      );
      Navigator.of(context).pop(true);
      return;
    }

    final updated = widget.controller.submitOrderReview(
      widget.orderId,
      rating: _serviceRating,
      review: _commentController.text,
      providerRating: _providerRating,
      workerRating: hasWorker ? _workerRating : null,
      providerReview: _providerCommentController.text.trim(),
      workerReview: hasWorker ? _workerCommentController.text.trim() : null,
      tags: _selectedTags.toList(growable: false),
      photoLabels: _photoLabels,
    );
    if (!mounted) return;
    if (updated == null) {
      FloatingToast.show(
        context,
        message: 'Ulasan hanya dapat dikirim untuk pesanan yang selesai.',
        type: ToastType.error,
      );
      return;
    }
    FloatingToast.show(
      context,
      message: 'Terima kasih! Ulasan $_serviceRating★ berhasil dikirim.',
      type: ToastType.success,
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final order = widget.controller.findOrderById(widget.orderId);

    if (order != null && order.isReviewed) {
      return _ReadOnlyServiceReviewBody(order: order);
    }

    final hasWorker = order?.workerName != null && order!.workerName!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (order != null) ...[
          ReviewTimestampsStrip(orderedAtLabel: order.createdAtLabel),
          const SizedBox(height: AppSpacing.md),
        ],
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.surfaceSoft,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '1. Kualitas Hasil Layanan Jasa',
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (order != null)
                Text(
                  order.serviceTitle,
                  style: textTheme.caption.copyWith(color: colors.textSecondary),
                ),
              const SizedBox(height: AppSpacing.xs),
              ReviewStarRow(
                rating: _serviceRating,
                tooltipPrefix: 'Bintang',
                onChanged: (val) => setState(() => _serviceRating = val),
              ),
              const SizedBox(height: AppSpacing.sm),
              ServioTextField(
                controller: _commentController,
                label: 'Ulasan Anda (Opsional)',
                hint: 'Ceritakan ketepatan waktu, kerapian kerja, & hasil perbaikan',
                maxLines: 3,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.surfaceSoft,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '2. Reputasi Penyedia Jasa (${order?.providerName ?? 'Mitra'})',
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              ReviewStarRow(
                rating: _providerRating,
                tooltipPrefix: 'Bintang Penyedia',
                onChanged: (val) => setState(() => _providerRating = val),
              ),
              const SizedBox(height: AppSpacing.sm),
              ServioTextField(
                controller: _providerCommentController,
                label: 'Catatan untuk Penyedia Jasa (Opsional)',
                hint: 'Kejelasan koordinasi jadwal & kepatuhan SOP...',
                maxLines: 2,
              ),
            ],
          ),
        ),
        if (hasWorker) ...[
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: AppRadius.cardAll,
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '3. Kinerja Teknisi (${order.workerName})',
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                ReviewStarRow(
                  rating: _workerRating,
                  tooltipPrefix: 'Bintang Teknisi',
                  onChanged: (val) => setState(() => _workerRating = val),
                ),
                const SizedBox(height: AppSpacing.sm),
                ServioTextField(
                  controller: _workerCommentController,
                  label: 'Catatan untuk Teknisi (Opsional)',
                  hint: 'Keramahan, ketepatan waktu, dan kecermatan di lokasi...',
                  maxLines: 2,
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        Text(
          'Tag Cepat',
          style: textTheme.caption.copyWith(
            color: colors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        ReviewPresetTagSelector(
          selectedTags: _selectedTags.toList(growable: false),
          onToggle: (tag) {
            setState(() {
              if (_selectedTags.contains(tag)) {
                _selectedTags.remove(tag);
              } else {
                _selectedTags.add(tag);
              }
            });
          },
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Dokumentasi Foto (${_photoLabels.length}/3)',
          style: textTheme.caption.copyWith(
            color: colors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        ReviewPhotoThumbnailGrid(
          photoLabels: _photoLabels,
          onAddPhoto: _addPhoto,
          onRemoveAt: (idx) => setState(() => _photoLabels.removeAt(idx)),
        ),
      ],
    );
  }
}

class _ReadOnlyServiceReviewBody extends StatelessWidget {
  const _ReadOnlyServiceReviewBody({required this.order});

  final ServiceOrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final providerRating =
        order.customerProviderRating ?? order.customerRating ?? 5;
    final workerRating =
        order.customerWorkerRating ?? order.customerRating ?? 5;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: StatusBadge(
            label: 'Ulasan Permanen Terverifikasi',
            icon: PhosphorIconsFill.sealCheck,
            tone: StatusBadgeTone.success,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ReviewTimestampsStrip(
          orderedAtLabel: order.createdAtLabel,
          submittedAtLabel: order.customerReviewedAtLabel ?? 'Tersimpan',
        ),
        const SizedBox(height: AppSpacing.md),
        _ReadOnlyTargetCard(
          title: 'Kualitas Layanan · ${order.serviceTitle}',
          rating: order.customerRating ?? 5,
          comment: order.customerReview,
        ),
        const SizedBox(height: AppSpacing.sm),
        _ReadOnlyTargetCard(
          title: 'Penyedia Jasa · ${order.providerName}',
          rating: providerRating,
          comment: order.customerProviderReview,
        ),
        if (order.workerName != null && order.workerName!.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          _ReadOnlyTargetCard(
            title: 'Teknisi Pelaksana · ${order.workerName}',
            rating: workerRating,
            comment: order.customerWorkerReview,
          ),
        ],
        if (order.customerReviewTags.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          ReviewPresetTagSelector(
            selectedTags: order.customerReviewTags,
            readOnly: true,
          ),
        ],
        if (order.customerReviewPhotos.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          ReviewPhotoThumbnailGrid(photoLabels: order.customerReviewPhotos),
        ],
        if (order.partnerReviewReply != null) ...[
          const SizedBox(height: AppSpacing.md),
          ReviewBusinessReplyCard(
            partnerName: order.providerName,
            replyText: order.partnerReviewReply!,
            replyAtLabel: order.partnerReviewReplyAtLabel,
          ),
        ],
        if (order.customerReview == null && order.partnerReviewReply == null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Penilaian bersifat permanen (1x per pesanan selesai).',
            style: textTheme.caption.copyWith(color: colors.textMuted),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        ServioButton.outline(
          label: 'Tutup',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

class _ReadOnlyTargetCard extends StatelessWidget {
  const _ReadOnlyTargetCard({
    required this.title,
    required this.rating,
    this.comment,
  });

  final String title;
  final int rating;
  final String? comment;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: textTheme.bodySecondary.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          ReviewStarRow(rating: rating, readOnly: true),
          if (comment != null && comment!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              comment!,
              style: textTheme.bodySecondary.copyWith(color: colors.textPrimary),
            ),
          ],
        ],
      ),
    );
  }
}
