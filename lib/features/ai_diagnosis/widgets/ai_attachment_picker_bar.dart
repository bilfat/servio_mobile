import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../models/ai_diagnosis_models.dart';

/// Bottom multimodal composer strip with simulated Foto/Video/Audio pickers,
/// `N / 8` tabular attachment counter, staged chip removal, and send button (`CUST-10`).
class AiAttachmentPickerBar extends StatelessWidget {
  const AiAttachmentPickerBar({
    super.key,
    required this.textController,
    required this.pendingAttachments,
    required this.maxAttachments,
    required this.isThinking,
    required this.onAddAttachment,
    required this.onRemoveAttachment,
    required this.onSend,
    this.limitWarningMessage,
  });

  final TextEditingController textController;
  final List<AiAttachmentItem> pendingAttachments;
  final int maxAttachments;
  final bool isThinking;
  final ValueChanged<AiAttachmentType> onAddAttachment;
  final ValueChanged<String> onRemoveAttachment;
  final VoidCallback onSend;
  final String? limitWarningMessage;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final atLimit = pendingAttachments.length >= maxAttachments;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (pendingAttachments.isNotEmpty) ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final item in pendingAttachments) ...[
                    _StagedAttachmentChip(
                      item: item,
                      onRemove: () => onRemoveAttachment(item.id),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (limitWarningMessage != null) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Row(
                children: [
                  Icon(
                    PhosphorIconsFill.warningCircle,
                    size: 14,
                    color: colors.warning,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      limitWarningMessage!,
                      style: textTheme.caption.copyWith(
                        color: colors.warning,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    _MediaPickPill(
                      buttonKey: const ValueKey('ai_add_photo_button'),
                      icon: PhosphorIconsRegular.camera,
                      label: 'Foto',
                      onTap: () => onAddAttachment(AiAttachmentType.photo),
                    ),
                    _MediaPickPill(
                      buttonKey: const ValueKey('ai_add_video_button'),
                      icon: PhosphorIconsRegular.videoCamera,
                      label: 'Video',
                      onTap: () =>
                          onAddAttachment(AiAttachmentType.videoKeyframe),
                    ),
                    _MediaPickPill(
                      buttonKey: const ValueKey('ai_add_audio_button'),
                      icon: PhosphorIconsRegular.microphone,
                      label: 'Audio',
                      onTap: () => onAddAttachment(AiAttachmentType.audio),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: atLimit ? colors.warningSubtle : colors.surfaceSoft,
                  borderRadius: AppRadius.pillAll,
                  border: Border.all(
                    color: atLimit ? colors.warning : colors.border,
                  ),
                ),
                child: Text(
                  '${pendingAttachments.length} / $maxAttachments',
                  style: AppTypography.tabularStyle(
                    textTheme.caption.copyWith(
                      color: atLimit ? colors.warning : colors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: ServioTextField(
                  key: const ValueKey('ai_composer_text_field'),
                  controller: textController,
                  hint: 'Tulis keluhan perangkat Anda...',
                  textInputAction: TextInputAction.send,
                  onFieldSubmitted: (_) => onSend(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: textController,
                builder: (context, value, _) {
                  final canSend = !isThinking &&
                      (value.text.trim().isNotEmpty ||
                          pendingAttachments.isNotEmpty);
                  return ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      borderRadius: AppRadius.inputAll,
                      child: Ink(
                        decoration: BoxDecoration(
                          color: canSend ? colors.primary : colors.surfaceSoft,
                          borderRadius: AppRadius.inputAll,
                        ),
                        child: InkWell(
                          key: const ValueKey('ai_send_button'),
                          onTap: canSend ? onSend : null,
                          borderRadius: AppRadius.inputAll,
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Icon(
                              PhosphorIconsFill.paperPlaneRight,
                              size: 20,
                              color: canSend
                                  ? ServioColorTokens.onPrimary
                                  : colors.textDisabled,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MediaPickPill extends StatelessWidget {
  const _MediaPickPill({
    required this.buttonKey,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final Key buttonKey;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.pillAll,
        child: Ink(
          decoration: BoxDecoration(
            color: colors.surfaceSoft,
            borderRadius: AppRadius.pillAll,
            border: Border.all(color: colors.border),
          ),
          child: InkWell(
            key: buttonKey,
            onTap: onTap,
            borderRadius: AppRadius.pillAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 16, color: colors.primaryBright),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    label,
                    style: textTheme.caption.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StagedAttachmentChip extends StatelessWidget {
  const _StagedAttachmentChip({
    required this.item,
    required this.onRemove,
  });

  final AiAttachmentItem item;
  final VoidCallback onRemove;

  IconData _iconForType(AiAttachmentType type) => switch (type) {
        AiAttachmentType.photo => PhosphorIconsFill.image,
        AiAttachmentType.videoKeyframe => PhosphorIconsFill.videoCamera,
        AiAttachmentType.audio => PhosphorIconsFill.microphone,
      };

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: const EdgeInsets.only(left: AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.skyLight,
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: colors.primaryBright.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_iconForType(item.type), size: 14, color: colors.primaryBright),
          const SizedBox(width: AppSpacing.xs),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 190),
            child: Text(
              item.sourceLabel != null
                  ? '${item.name} · ${item.sourceLabel}'
                  : item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.microLabel.copyWith(color: colors.textPrimary),
            ),
          ),
          Tooltip(
            message: 'Hapus lampiran',
            child: InkWell(
              key: ValueKey('remove_attachment_${item.id}'),
              onTap: onRemove,
              borderRadius: AppRadius.pillAll,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: Center(
                  child: Icon(
                    PhosphorIconsBold.x,
                    size: 14,
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
