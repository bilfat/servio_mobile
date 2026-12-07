import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_photo_preview_art.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../discovery/controllers/discovery_catalog_controller.dart';
import '../../discovery/models/product_model.dart';
import '../../discovery/models/service_model.dart';
import '../models/ai_diagnosis_models.dart';
import 'ai_structured_result_card.dart';

/// Chat bubble rendering user symptoms/attachments or AI diagnosis & feedback (`CUST-10`).
class AiMessageBubble extends StatelessWidget {
  const AiMessageBubble({
    super.key,
    required this.message,
    required this.onFeedbackVote,
    required this.onQuickReplyTap,
    required this.onServiceTap,
    required this.onProductTap,
    this.catalogController,
  });

  final AiChatMessage message;
  final void Function(String messageId, AiFeedbackVote vote) onFeedbackVote;
  final ValueChanged<String> onQuickReplyTap;
  final ValueChanged<ServiceItemModel> onServiceTap;
  final ValueChanged<ProductItemModel> onProductTap;
  final DiscoveryCatalogController? catalogController;

  @override
  Widget build(BuildContext context) {
    final isUser = message.sender == AiChatSender.user;
    if (isUser) {
      return _UserChatBubble(message: message);
    }
    return _AssistantChatBubble(
      message: message,
      onFeedbackVote: onFeedbackVote,
      onQuickReplyTap: onQuickReplyTap,
      onServiceTap: onServiceTap,
      onProductTap: onProductTap,
      catalogController: catalogController,
    );
  }
}

class _UserChatBubble extends StatelessWidget {
  const _UserChatBubble({required this.message});

  final AiChatMessage message;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 310),
        child: Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: AppRadius.cardAll,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (message.attachments.isNotEmpty) ...[
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: message.attachments
                      .map((att) => _AttachmentBadge(attachment: att, onPrimary: true))
                      .toList(growable: false),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: message.attachments
                      .where((a) => a.type != AiAttachmentType.audio)
                      .take(3)
                      .map(
                        (att) => Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.xs),
                          child: SizedBox(
                            width: 40,
                            height: 40,
                            child: ServioPhotoPreviewArt(
                              label: att.name,
                              kind: att.type == AiAttachmentType.videoKeyframe
                                  ? ServioPhotoArtKind.damage
                                  : ServioPhotoArtKind.before,
                              height: 40,
                            ),
                          ),
                        ),
                      )
                      .toList(growable: false),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              Text(
                message.text,
                style: textTheme.bodyPrimary.copyWith(
                  color: ServioColorTokens.onPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                DateFormatter.formatTimeWib(message.timestamp),
                style: AppTypography.tabularStyle(
                  textTheme.microLabel.copyWith(
                    color: ServioColorTokens.onPrimary.withValues(alpha: 0.78),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AssistantChatBubble extends StatelessWidget {
  const _AssistantChatBubble({
    required this.message,
    required this.onFeedbackVote,
    required this.onQuickReplyTap,
    required this.onServiceTap,
    required this.onProductTap,
    this.catalogController,
  });

  final AiChatMessage message;
  final void Function(String messageId, AiFeedbackVote vote) onFeedbackVote;
  final ValueChanged<String> onQuickReplyTap;
  final ValueChanged<ServiceItemModel> onServiceTap;
  final ValueChanged<ProductItemModel> onProductTap;
  final DiscoveryCatalogController? catalogController;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Align(
      alignment: Alignment.centerLeft,
      child: GlassContainer(
        tier: GlassTier.solid,
        borderRadius: AppRadius.cardAll,
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const StatusBadge(
                  label: 'Servio AI',
                  icon: PhosphorIconsFill.sparkle,
                  tone: StatusBadgeTone.secondary,
                  compact: true,
                ),
                Text(
                  DateFormatter.formatTimeWib(message.timestamp),
                  style: AppTypography.tabularStyle(
                    textTheme.microLabel.copyWith(color: colors.textMuted),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message.text,
              style: textTheme.bodyPrimary.copyWith(color: colors.textPrimary),
            ),
            if (message.diagnosis != null) ...[
              AiStructuredResultCard(
                diagnosis: message.diagnosis!,
                catalogController: catalogController,
                onQuickReplyTap: onQuickReplyTap,
                onServiceTap: onServiceTap,
                onProductTap: onProductTap,
              ),
              const SizedBox(height: AppSpacing.sm),
              _FeedbackRow(
                messageId: message.id,
                currentVote: message.feedbackVote,
                onVote: (vote) => onFeedbackVote(message.id, vote),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AttachmentBadge extends StatelessWidget {
  const _AttachmentBadge({
    required this.attachment,
    required this.onPrimary,
  });

  final AiAttachmentItem attachment;
  final bool onPrimary;

  IconData _iconForType(AiAttachmentType type) => switch (type) {
        AiAttachmentType.photo => PhosphorIconsFill.image,
        AiAttachmentType.videoKeyframe => PhosphorIconsFill.videoCamera,
        AiAttachmentType.audio => PhosphorIconsFill.microphone,
      };

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final fg = onPrimary ? ServioColorTokens.onPrimary : colors.textPrimary;
    final bg = onPrimary
        ? ServioColorTokens.onPrimary.withValues(alpha: 0.16)
        : colors.surfaceSoft;

    final label = attachment.sourceLabel != null
        ? '${attachment.name} (${attachment.sourceLabel})'
        : attachment.name;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.xsAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_iconForType(attachment.type), size: 13, color: fg),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.microLabel.copyWith(color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedbackRow extends StatelessWidget {
  const _FeedbackRow({
    required this.messageId,
    required this.currentVote,
    required this.onVote,
  });

  final String messageId;
  final AiFeedbackVote? currentVote;
  final ValueChanged<AiFeedbackVote> onVote;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      children: [
        _FeedbackButton(
          buttonKey: ValueKey('ai_feedback_up_$messageId'),
          label: 'Membantu',
          icon: currentVote == AiFeedbackVote.up
              ? PhosphorIconsFill.thumbsUp
              : PhosphorIconsRegular.thumbsUp,
          selected: currentVote == AiFeedbackVote.up,
          isPositive: true,
          onTap: () => onVote(AiFeedbackVote.up),
        ),
        _FeedbackButton(
          buttonKey: ValueKey('ai_feedback_down_$messageId'),
          label: 'Kurang Tepat',
          icon: currentVote == AiFeedbackVote.down
              ? PhosphorIconsFill.thumbsDown
              : PhosphorIconsRegular.thumbsDown,
          selected: currentVote == AiFeedbackVote.down,
          isPositive: false,
          onTap: () => onVote(AiFeedbackVote.down),
        ),
      ],
    );
  }
}

class _FeedbackButton extends StatelessWidget {
  const _FeedbackButton({
    required this.buttonKey,
    required this.label,
    required this.icon,
    required this.selected,
    required this.isPositive,
    required this.onTap,
  });

  final Key buttonKey;
  final String label;
  final IconData icon;
  final bool selected;
  final bool isPositive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final activeColor = isPositive ? colors.success : colors.error;
    final activeBg = isPositive ? colors.successSubtle : colors.errorSubtle;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.pillAll,
        child: Ink(
          decoration: BoxDecoration(
            color: selected ? activeBg : colors.surfaceSoft,
            borderRadius: AppRadius.pillAll,
            border: Border.all(
              color: selected ? activeColor : colors.border,
            ),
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
                  Icon(
                    icon,
                    size: 16,
                    color: selected ? activeColor : colors.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    label,
                    style: textTheme.caption.copyWith(
                      color: selected ? activeColor : colors.textSecondary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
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
