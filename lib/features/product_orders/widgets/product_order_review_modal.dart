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
import '../../service_orders/models/product_order_summary_model.dart';
import '../controllers/product_order_controller.dart';
import '../models/product_order_models.dart';

/// Opens `OrderReviewModal` (submit form or permanent read-only view with Business Reply).
Future<bool?> showOrderReviewModal(
  BuildContext context, {
  required ProductOrderController controller,
  required ProductOrderModel order,
}) {
  return ServioBottomSheet.show<bool>(
    context,
    title: order.isReviewed ? 'Detail Ulasan Produk' : 'Beri Ulasan Produk',
    subtitle: '${order.orderNumber} · ${order.merchantName}',
    child: OrderReviewModal(controller: controller, order: order),
  );
}

/// Multi-target deduplicated product & merchant review modal (`05A`).
class OrderReviewModal extends StatefulWidget {
  const OrderReviewModal({
    super.key,
    required this.controller,
    required this.order,
  });

  final ProductOrderController controller;
  final ProductOrderModel order;

  @override
  State<OrderReviewModal> createState() => _OrderReviewModalState();
}

class _OrderReviewModalState extends State<OrderReviewModal> {
  late final List<ProductOrderLineSummary> _distinctItems;
  final Map<String, int> _itemRatings = <String, int>{};
  final Map<String, TextEditingController> _itemCommentControllers =
      <String, TextEditingController>{};
  final TextEditingController _merchantCommentController =
      TextEditingController();
  int _merchantRating = 5;
  final Set<String> _selectedTags = <String>{};
  final List<String> _photoLabels = <String>[];

  @override
  void initState() {
    super.initState();
    final seen = <String>{};
    final distinct = <ProductOrderLineSummary>[];
    for (final item in widget.order.items) {
      final key = item.productId.trim().isNotEmpty
          ? item.productId.trim()
          : item.title.trim();
      if (key.isEmpty || !seen.add(key)) continue;
      distinct.add(item);
      _itemRatings[key] = 5;
      _itemCommentControllers[key] = TextEditingController();
    }
    if (distinct.isEmpty) {
      _itemRatings['default-item'] = 5;
      _itemCommentControllers['default-item'] = TextEditingController();
    }
    _distinctItems = distinct;
  }

  @override
  void dispose() {
    for (final ctrl in _itemCommentControllers.values) {
      ctrl.dispose();
    }
    _merchantCommentController.dispose();
    super.dispose();
  }

  String _itemKey(ProductOrderLineSummary item) =>
      item.productId.trim().isNotEmpty
          ? item.productId.trim()
          : item.title.trim();

  void _addPhoto() {
    if (_photoLabels.length >= 3) return;
    setState(() {
      _photoLabels.add('foto_produk_${_photoLabels.length + 1}.jpg');
    });
  }

  Future<void> _submit() async {
    AppMotion.mediumHaptic();
    final ratingsSum = _itemRatings.values.fold<int>(0, (a, b) => a + b);
    final avgItemRating =
        (_itemRatings.isEmpty ? 5 : (ratingsSum / _itemRatings.length).round())
            .clamp(1, 5);
    final itemReviews = <String, String>{};
    for (final entry in _itemCommentControllers.entries) {
      final text = entry.value.text.trim();
      if (text.isNotEmpty) itemReviews[entry.key] = text;
    }
    final primaryComment = _distinctItems.isNotEmpty
        ? _itemCommentControllers[_itemKey(_distinctItems.first)]?.text.trim() ??
              ''
        : _itemCommentControllers['default-item']?.text.trim() ?? '';
    final fullComment = primaryComment.isNotEmpty
        ? primaryComment
        : itemReviews.values.join('\n');

    final afterSales = widget.controller.afterSalesController;
    if (afterSales != null && afterSales.hasRemoteSupport) {
      final primaryItemId = _distinctItems.isNotEmpty
          ? (_distinctItems.first.productId.trim().isNotEmpty
                ? _distinctItems.first.productId.trim()
                : _distinctItems.first.orderItemId)
          : null;
      final saved = await afterSales.submitOrderReviewRemote(
        orderId: widget.order.id,
        isService: false,
        sourceItemId: primaryItemId,
        partnerId: widget.order.merchantId,
        itemRating: avgItemRating,
        partnerRating: _merchantRating,
        tags: _selectedTags.toList(growable: false),
        comment: fullComment,
        photoLabels: _photoLabels,
      );
      if (!mounted) return;
      if (saved == null) {
        FloatingToast.show(
          context,
          message: afterSales.syncError ?? 'Gagal mengirim ulasan produk.',
          type: ToastType.error,
        );
        return;
      }
      widget.controller.submitOrderReview(
        widget.order.id,
        rating: avgItemRating,
        comment: fullComment,
        merchantRating: _merchantRating,
        merchantReview: _merchantCommentController.text.trim(),
        itemRatings: _itemRatings,
        itemReviews: itemReviews,
        tags: _selectedTags.toList(growable: false),
        photoLabels: _photoLabels,
      );
      FloatingToast.show(
        context,
        message: 'Terima kasih! Ulasan $avgItemRating★ berhasil dikirim.',
        type: ToastType.success,
      );
      Navigator.of(context).pop(true);
      return;
    }

    final updated = widget.controller.submitOrderReview(
      widget.order.id,
      rating: avgItemRating,
      comment: fullComment,
      merchantRating: _merchantRating,
      merchantReview: _merchantCommentController.text.trim(),
      itemRatings: _itemRatings,
      itemReviews: itemReviews,
      tags: _selectedTags.toList(growable: false),
      photoLabels: _photoLabels,
    );
    if (!mounted) return;
    if (updated == null) {
      FloatingToast.show(
        context,
        message: 'Ulasan hanya dapat dikirim pada pesanan selesai.',
        type: ToastType.error,
      );
      return;
    }
    FloatingToast.show(
      context,
      message: 'Terima kasih! Ulasan $avgItemRating★ berhasil dikirim.',
      type: ToastType.success,
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final currentOrder =
        widget.controller.findOrderById(widget.order.id) ?? widget.order;
    if (currentOrder.isReviewed) {
      return _ReadOnlyProductReviewBody(
        order: currentOrder,
        distinctItems: _distinctItems,
      );
    }

    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ReviewTimestampsStrip(
          orderedAtLabel: currentOrder.orderedAtLabel.isNotEmpty
              ? currentOrder.orderedAtLabel
              : '-',
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          '1. Nilai Kualitas Produk (${_distinctItems.length} Item)',
          style: textTheme.caption.copyWith(
            color: colors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (var idx = 0; idx < _distinctItems.length; idx++) ...[
          _ProductItemRatingCard(
            item: _distinctItems[idx],
            rating: _itemRatings[_itemKey(_distinctItems[idx])] ?? 5,
            tooltipPrefix: idx == 0 ? 'Bintang' : 'Bintang Item ${idx + 1}',
            commentController:
                _itemCommentControllers[_itemKey(_distinctItems[idx])]!,
            onRatingChanged: (val) => setState(
              () => _itemRatings[_itemKey(_distinctItems[idx])] = val,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        const SizedBox(height: AppSpacing.sm),
        Text(
          '2. Nilai Reputasi Toko / Merchant',
          style: textTheme.caption.copyWith(
            color: colors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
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
              Row(
                children: [
                  Icon(
                    PhosphorIconsDuotone.storefront,
                    size: 18,
                    color: colors.primaryBright,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      currentOrder.merchantName,
                      style: textTheme.bodyPrimary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              ReviewStarRow(
                rating: _merchantRating,
                tooltipPrefix: 'Bintang Toko',
                onChanged: (val) => setState(() => _merchantRating = val),
              ),
              const SizedBox(height: AppSpacing.sm),
              ServioTextField(
                controller: _merchantCommentController,
                label: 'Ulasan untuk Toko (Opsional)',
                hint: 'Kecepatan respon, pengemasan, dan layanan merchant...',
                maxLines: 2,
              ),
            ],
          ),
        ),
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
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Kirim Ulasan',
          icon: PhosphorIconsRegular.paperPlaneTilt,
          onPressed: _submit,
        ),
      ],
    );
  }
}

class _ProductItemRatingCard extends StatelessWidget {
  const _ProductItemRatingCard({
    required this.item,
    required this.rating,
    required this.tooltipPrefix,
    required this.commentController,
    required this.onRatingChanged,
  });

  final ProductOrderLineSummary item;
  final int rating;
  final String tooltipPrefix;
  final TextEditingController commentController;
  final ValueChanged<int> onRatingChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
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
            item.title,
            style: textTheme.bodyPrimary.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            '${item.quantity}x${item.variantName.isNotEmpty ? ' · ${item.variantName}' : ''}',
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          ReviewStarRow(
            rating: rating,
            tooltipPrefix: tooltipPrefix,
            onChanged: onRatingChanged,
          ),
          const SizedBox(height: AppSpacing.sm),
          ServioTextField(
            controller: commentController,
            label: 'Ulasan Produk (Opsional)',
            hint: 'Bagikan kualitas produk dan kesesuaian deskripsi...',
            maxLines: 2,
          ),
        ],
      ),
    );
  }
}

class _ReadOnlyProductReviewBody extends StatelessWidget {
  const _ReadOnlyProductReviewBody({
    required this.order,
    required this.distinctItems,
  });

  final ProductOrderModel order;
  final List<ProductOrderLineSummary> distinctItems;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final merchantRating = order.customerMerchantRating ?? order.customerRating ?? 5;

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
          orderedAtLabel:
              order.orderedAtLabel.isNotEmpty ? order.orderedAtLabel : '-',
          submittedAtLabel: order.customerReviewedAtLabel ?? 'Tersimpan',
        ),
        const SizedBox(height: AppSpacing.md),
        for (final item in distinctItems) ...[
          Container(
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
                  item.title,
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                ReviewStarRow(
                  rating: order.customerItemRatings[item.productId] ??
                      order.customerRating ??
                      5,
                  readOnly: true,
                ),
                if ((order.customerItemReviews[item.productId] ?? '').isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(
                      order.customerItemReviews[item.productId]!,
                      style: textTheme.bodySecondary.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Container(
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
                'Pelayanan Toko · ${order.merchantName}',
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              ReviewStarRow(rating: merchantRating, readOnly: true),
              if (order.customerMerchantReview != null &&
                  order.customerMerchantReview!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  order.customerMerchantReview!,
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (order.customerReview != null && order.customerReview!.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            order.customerReview!,
            style: textTheme.bodyPrimary.copyWith(color: colors.textPrimary),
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
            partnerName: order.merchantName,
            replyText: order.partnerReviewReply!,
            replyAtLabel: order.partnerReviewReplyAtLabel,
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
