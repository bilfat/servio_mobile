import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../discovery/widgets/catalog_hero_visual.dart';
import '../models/chat_models.dart';
import 'chat_context_card.dart';

/// Chat message bubble supporting text, image preview Lightbox, context card, and delivery ticks (`CUST-23`).
class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({
    super.key,
    required this.message,
    this.onImageTap,
    this.onContextTap,
  });

  final ChatMessageItem message;
  final ValueChanged<String>? onImageTap;
  final ValueChanged<ChatContextPayload>? onContextTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final isMe = message.isFromMe;

    final bubbleColor = isMe ? colors.primary : colors.surfaceCard;
    final fgColor = isMe ? ServioColorTokens.onPrimary : colors.textPrimary;
    final metaColor = isMe
        ? ServioColorTokens.onPrimary.withValues(alpha: 0.78)
        : colors.textMuted;

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: AppRadius.cardAll,
            border: isMe ? null : Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (message.contextPayload != null) ...[
                ChatContextCard(
                  payload: message.contextPayload!,
                  onViewTarget: onContextTap == null
                      ? null
                      : () => onContextTap!(message.contextPayload!),
                ),
                if (message.text != null || message.imageAssetOrLabel != null)
                  const SizedBox(height: AppSpacing.sm),
              ],
              if (message.imageAssetOrLabel != null) ...[
                InkWell(
                  onTap: onImageTap == null
                      ? null
                      : () => onImageTap!(message.imageAssetOrLabel!),
                  borderRadius: AppRadius.inputAll,
                  child: CatalogHeroVisual.isImageUrl(message.imageAssetOrLabel!)
                      ? ClipRRect(
                          borderRadius: AppRadius.inputAll,
                          child: Image.network(
                            message.imageAssetOrLabel!.trim(),
                            height: 156,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              padding: AppSpacing.cardPadding,
                              decoration: BoxDecoration(
                                color: isMe
                                    ? colors.primaryDark
                                    : colors.surfaceSoft,
                                borderRadius: AppRadius.inputAll,
                                border: Border.all(color: colors.border),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    PhosphorIconsFill.image,
                                    size: 22,
                                    color: fgColor,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      message.imageAssetOrLabel!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.caption.copyWith(
                                        color: fgColor,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : Container(
                          padding: AppSpacing.cardPadding,
                          decoration: BoxDecoration(
                            color: isMe
                                ? colors.primaryDark
                                : colors.surfaceSoft,
                            borderRadius: AppRadius.inputAll,
                            border: Border.all(color: colors.border),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                PhosphorIconsFill.image,
                                size: 22,
                                color: fgColor,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  message.imageAssetOrLabel!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.caption.copyWith(
                                    color: fgColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
                if (message.text != null) const SizedBox(height: AppSpacing.sm),
              ],
              if (message.text != null)
                Text(
                  message.text!,
                  style: textTheme.bodyPrimary.copyWith(color: fgColor),
                ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    message.timeLabel,
                    style: textTheme.microLabel.copyWith(color: metaColor),
                  ),
                  if (isMe) ...[
                    const SizedBox(width: AppSpacing.xs),
                    _DeliveryTicks(status: message.status, fallbackColor: metaColor),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DeliveryTicks extends StatelessWidget {
  const _DeliveryTicks({required this.status, required this.fallbackColor});

  final ChatDeliveryStatus status;
  final Color fallbackColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    return switch (status) {
      ChatDeliveryStatus.pending => Icon(
        PhosphorIconsRegular.clock,
        size: 13,
        color: fallbackColor,
      ),
      ChatDeliveryStatus.sent => Icon(
        PhosphorIconsBold.check,
        size: 13,
        color: fallbackColor,
      ),
      ChatDeliveryStatus.delivered => Icon(
        PhosphorIconsBold.checks,
        size: 14,
        color: fallbackColor,
      ),
      ChatDeliveryStatus.read => Icon(
        PhosphorIconsBold.checks,
        size: 14,
        color: colors.success,
      ),
    };
  }
}
