import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../product_orders/controllers/product_order_controller.dart';
import '../../service_orders/controllers/service_order_controller.dart';
import '../controllers/after_sales_controller.dart';
import '../models/after_sales_models.dart';
import '../widgets/review_shared_widgets.dart';
import '../widgets/star_rating_picker.dart';

/// Permanent 1x multi-target rating & review screen (`/reviews/:orderId`, `CUST-26`).
class OrderReviewScreen extends StatefulWidget {
  const OrderReviewScreen({
    super.key,
    required this.orderId,
    this.controller,
    this.productOrderController,
    this.serviceOrderController,
  });

  final String orderId;
  final AfterSalesController? controller;
  final ProductOrderController? productOrderController;
  final ServiceOrderController? serviceOrderController;

  @override
  State<OrderReviewScreen> createState() => _OrderReviewScreenState();
}

class _OrderReviewScreenState extends State<OrderReviewScreen> {
  AfterSalesController? _ownedController;
  final TextEditingController _commentController = TextEditingController();
  int _itemRating = 5;
  int _partnerRating = 5;
  int _techRating = 5;
  final Set<String> _selectedTags = <String>{};
  final List<String> _photoLabels = <String>[];

  AfterSalesController get _controller =>
      widget.controller ?? (_ownedController ??= AfterSalesController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _controller.hasRemoteSupport) {
        unawaited(_controller.syncFromRemote());
      }
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    _ownedController?.dispose();
    super.dispose();
  }

  void _addPhoto() {
    if (_photoLabels.length >= 3) return;
    setState(() {
      _photoLabels.add('foto_ulasan_${_photoLabels.length + 1}.jpg');
    });
  }

  ({
    bool isService,
    String? sourceItemId,
    String? partnerId,
    String? workerId,
    String? technicianName,
    String? orderNumber,
    String? partnerName,
    String? title,
  })
  _resolveOrderContext() {
    final serviceOrder = widget.serviceOrderController?.findOrderById(
      widget.orderId,
    );
    if (serviceOrder != null) {
      return (
        isService: true,
        sourceItemId: serviceOrder.serviceId,
        partnerId: serviceOrder.providerId,
        workerId: serviceOrder.workerId,
        technicianName: serviceOrder.workerName,
        orderNumber: serviceOrder.orderNumber,
        partnerName: serviceOrder.providerName,
        title: serviceOrder.serviceTitle,
      );
    }
    final productOrder = widget.productOrderController?.findOrderById(
      widget.orderId,
    );
    if (productOrder != null) {
      final firstItem = productOrder.items.isNotEmpty
          ? productOrder.items.first
          : null;
      return (
        isService: false,
        sourceItemId: firstItem?.productId ?? firstItem?.orderItemId,
        partnerId: productOrder.merchantId,
        workerId: null,
        technicianName: null,
        orderNumber: productOrder.orderNumber,
        partnerName: productOrder.merchantName,
        title: firstItem?.title ?? 'Pembelian Produk',
      );
    }
    return (
      isService: !widget.orderId.startsWith('prd-'),
      sourceItemId: null,
      partnerId: null,
      workerId: null,
      technicianName: null,
      orderNumber: null,
      partnerName: null,
      title: null,
    );
  }

  Future<void> _submit(OrderReviewRecordModel record) async {
    final ctx = _resolveOrderContext();
    if (_controller.hasRemoteSupport) {
      final saved = await _controller.submitOrderReviewRemote(
        orderId: record.orderId,
        isService: ctx.isService,
        sourceItemId: ctx.sourceItemId,
        partnerId: ctx.partnerId,
        workerId: ctx.workerId,
        itemRating: _itemRating,
        partnerRating: _partnerRating,
        technicianRating:
            (record.technicianName ?? ctx.technicianName) != null &&
                (ctx.workerId?.isNotEmpty ?? false)
            ? _techRating
            : 0,
        tags: _selectedTags.toList(growable: false),
        comment: _commentController.text,
        photoLabels: _photoLabels,
      );
      if (!mounted) return;
      if (saved == null) {
        FloatingToast.show(
          context,
          message: _controller.syncError ?? 'Gagal menyimpan ulasan.',
          type: ToastType.error,
        );
        return;
      }
      FloatingToast.show(
        context,
        message: 'Terima kasih! Ulasan terverifikasi Anda telah tersimpan permanen.',
        type: ToastType.success,
      );
      return;
    }

    final saved = _controller.submitOrderReview(
      orderId: record.orderId,
      itemRating: _itemRating,
      partnerRating: _partnerRating,
      technicianRating: record.technicianName != null ? _techRating : 0,
      tags: _selectedTags.toList(growable: false),
      comment: _commentController.text,
      photoLabels: _photoLabels,
    );
    if (saved == null) return;
    FloatingToast.show(
      context,
      message: 'Terima kasih! Ulasan terverifikasi Anda telah tersimpan permanen.',
      type: ToastType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final rawRecord = _controller.findOrCreateReview(widget.orderId);
        final ctx = _resolveOrderContext();
        final record = (!rawRecord.isSubmitted && ctx.orderNumber != null)
            ? OrderReviewRecordModel(
                orderId: rawRecord.orderId,
                orderNumber: ctx.orderNumber!,
                title: ctx.title ?? rawRecord.title,
                partnerName: ctx.partnerName ?? rawRecord.partnerName,
                isServiceOrder: ctx.isService,
                orderedAtLabel: rawRecord.orderedAtLabel,
                technicianName: ctx.technicianName ?? rawRecord.technicianName,
                itemRating: rawRecord.itemRating,
                partnerRating: rawRecord.partnerRating,
                technicianRating: rawRecord.technicianRating,
                selectedTags: rawRecord.selectedTags,
                comment: rawRecord.comment,
                photoLabels: rawRecord.photoLabels,
                submittedAtLabel: rawRecord.submittedAtLabel,
                partnerReply: rawRecord.partnerReply,
              )
            : rawRecord;
        final colors = context.servioColors;
        final textTheme = context.servioText;

        return FocusedPageScaffold(
          title: 'Rating & Ulasan',
          subtitle: '${record.orderNumber} · ${record.partnerName}',
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              GlassContainer(
                tier: GlassTier.solid,
                borderRadius: AppRadius.cardAll,
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      record.title,
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      record.partnerName,
                      style: textTheme.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ReviewTimestampsStrip(
                      orderedAtLabel: record.orderedAtLabel,
                      submittedAtLabel: record.isSubmitted
                          ? record.submittedAtLabel
                          : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (record.isSubmitted)
                _ReadOnlyReviewView(record: record)
              else
                GlassContainer(
                  tier: GlassTier.solid,
                  borderRadius: AppRadius.cardAll,
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      StarRatingPicker(
                        label: record.isServiceOrder
                            ? 'Kualitas Layanan Jasa'
                            : 'Kualitas Produk',
                        rating: _itemRating,
                        onChanged: (val) => setState(() => _itemRating = val),
                      ),
                      StarRatingPicker(
                        label: record.isServiceOrder
                            ? 'Pelayanan Bengkel / Provider'
                            : 'Pelayanan Toko',
                        rating: _partnerRating,
                        onChanged: (val) => setState(() => _partnerRating = val),
                      ),
                      if (record.technicianName != null)
                        StarRatingPicker(
                          label: 'Kinerja Teknisi (${record.technicianName})',
                          rating: _techRating,
                          onChanged: (val) => setState(() => _techRating = val),
                        ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Kelebihan yang Paling Menonjol (Tag Cepat)',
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
                      ServioTextField(
                        key: const Key('order_review_comment_field'),
                        controller: _commentController,
                        label: 'Ulasan Anda (Opsional)',
                        hint: 'Ceritakan pengalaman Anda dengan layanan atau produk ini...',
                        maxLines: 3,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Pratinjau Foto Dokumentasi',
                        style: textTheme.caption.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      ReviewPhotoThumbnailGrid(
                        photoLabels: _photoLabels,
                        onRemoveAt: (idx) =>
                            setState(() => _photoLabels.removeAt(idx)),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ServioButton.outline(
                        label: 'Tambah Foto Ulasan (${_photoLabels.length}/3)',
                        icon: PhosphorIconsRegular.camera,
                        onPressed: _photoLabels.length < 3 ? _addPhoto : null,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      ServioButton.primary(
                        label: 'Kirim Ulasan Permanen',
                        icon: PhosphorIconsBold.paperPlaneRight,
                        onPressed: () => _submit(record),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ReadOnlyReviewView extends StatelessWidget {
  const _ReadOnlyReviewView({required this.record});

  final OrderReviewRecordModel record;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const StatusBadge(
            label: 'Ulasan Anda Telah Terverifikasi',
            icon: PhosphorIconsFill.sealCheck,
            tone: StatusBadgeTone.success,
          ),
          const SizedBox(height: AppSpacing.md),
          StarRatingPicker(
            label: 'Penilaian Produk / Jasa',
            rating: record.itemRating,
            readOnly: true,
          ),
          StarRatingPicker(
            label: 'Pelayanan Mitra',
            rating: record.partnerRating,
            readOnly: true,
          ),
          if (record.technicianName != null)
            StarRatingPicker(
              label: 'Teknisi (${record.technicianName})',
              rating: record.technicianRating,
              readOnly: true,
            ),
          if (record.selectedTags.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            ReviewPresetTagSelector(
              selectedTags: record.selectedTags,
              readOnly: true,
            ),
          ],
          if (record.comment.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              record.comment,
              style: textTheme.bodyPrimary.copyWith(color: colors.textPrimary),
            ),
          ],
          if (record.photoLabels.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            ReviewPhotoThumbnailGrid(photoLabels: record.photoLabels),
          ],
          if (record.partnerReply != null) ...[
            const SizedBox(height: AppSpacing.md),
            ReviewBusinessReplyCard(
              partnerName: record.partnerName,
              replyText: record.partnerReply!,
            ),
          ],
        ],
      ),
    );
  }
}
