import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/mock/mock_after_sales.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/after_sales_controller.dart';
import '../models/after_sales_models.dart';
import '../widgets/star_rating_picker.dart';

/// Permanent 1x multi-target rating & review screen (`/reviews/:orderId`, `CUST-26`).
class OrderReviewScreen extends StatefulWidget {
  const OrderReviewScreen({
    super.key,
    required this.orderId,
    this.controller,
  });

  final String orderId;
  final AfterSalesController? controller;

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

  void _submit(OrderReviewRecordModel record) {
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
        final record = _controller.findOrCreateReview(widget.orderId);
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
                        'Tag Cepat',
                        style: textTheme.caption.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          for (final tag in MockAfterSales.reviewPresetTags)
                            FilterChip(
                              label: Text(tag),
                              selected: _selectedTags.contains(tag),
                              onSelected: (selected) {
                                setState(() {
                                  if (selected) {
                                    _selectedTags.add(tag);
                                  } else {
                                    _selectedTags.remove(tag);
                                  }
                                });
                              },
                            ),
                        ],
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
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          for (var i = 0; i < _photoLabels.length; i++)
                            Chip(
                              label: Text(_photoLabels[i]),
                              onDeleted: () =>
                                  setState(() => _photoLabels.removeAt(i)),
                            ),
                        ],
                      ),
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
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final t in record.selectedTags) Chip(label: Text(t)),
              ],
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
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                for (final p in record.photoLabels) Chip(label: Text(p)),
              ],
            ),
          ],
          if (record.partnerReply != null) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: AppSpacing.cardPadding,
              decoration: BoxDecoration(
                color: colors.skyLight,
                borderRadius: AppRadius.inputAll,
                border: Border.all(color: colors.sky.withValues(alpha: 0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Balasan Resmi Mitra',
                    style: textTheme.caption.copyWith(
                      color: colors.primaryBright,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    record.partnerReply!,
                    style: textTheme.bodySecondary.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
