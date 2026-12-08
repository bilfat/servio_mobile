import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../models/ai_diagnosis_constants.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../discovery/controllers/discovery_catalog_controller.dart';
import '../controllers/ai_diagnosis_controller.dart';
import '../models/ai_diagnosis_models.dart';
import '../widgets/ai_attachment_picker_bar.dart';
import '../widgets/ai_guest_gate_card.dart';
import '../widgets/ai_header_bar.dart';
import '../widgets/ai_message_bubble.dart';

/// Complete `Tanya AI` Smart Discovery screen/tab inside Customer Shell (`CUST-10`).
class AiDiscoveryTab extends StatefulWidget {
  const AiDiscoveryTab({
    super.key,
    required this.session,
    this.controller,
    this.catalogController,
    this.onBackToHome,
    this.initialQuery,
    this.onInitialQueryConsumed,
  });

  final AppSessionController session;
  final AiDiagnosisController? controller;
  final DiscoveryCatalogController? catalogController;
  final VoidCallback? onBackToHome;
  final String? initialQuery;
  final VoidCallback? onInitialQueryConsumed;

  @override
  State<AiDiscoveryTab> createState() => _AiDiscoveryTabState();
}

class _AiDiscoveryTabState extends State<AiDiscoveryTab> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  AiDiagnosisController? _ownedController;
  String? _lastConsumedInitialQuery;

  AiDiagnosisController get _controller =>
      widget.controller ?? (_ownedController ??= AiDiagnosisController());

  @override
  void initState() {
    super.initState();
    _consumeInitialQuery();
    _controller.restoreSession();
    if (_controller.messages.length > 1) {
      _scrollToBottom();
    }
  }

  @override
  void didUpdateWidget(covariant AiDiscoveryTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialQuery != oldWidget.initialQuery) {
      _consumeInitialQuery();
    }
  }

  void _consumeInitialQuery() {
    final query = widget.initialQuery?.trim();
    if (query == null || query.isEmpty || query == _lastConsumedInitialQuery) {
      return;
    }
    _lastConsumedInitialQuery = query;
    _textController.text = query;
    if (widget.onInitialQueryConsumed != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.onInitialQueryConsumed?.call();
        }
      });
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _ownedController?.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _handleAddAttachment(AiAttachmentType type) {
    final added = _controller.addSimulatedAttachment(type);
    if (!added && mounted) {
      FloatingToast.show(
        context,
        message:
            'Maksimal ${AiDiagnosisController.maxAttachments} lampiran per pesan',
        type: ToastType.warning,
      );
    }
  }

  Future<void> _handleSendCurrentText() async {
    final text = _textController.text;
    _textController.clear();
    await _controller.sendMessage(text);
    _scrollToBottom();
  }

  Future<void> _handleQuickSymptom(String chip) async {
    await _controller.sendMessage(chip);
    _scrollToBottom();
  }

  Future<void> _handleQuickReply(String prompt) async {
    await _controller.sendQuickReply(prompt);
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;

    return ColoredBox(
      color: colors.pageCanvas(isDark),
      child: ListenableBuilder(
        listenable: Listenable.merge([widget.session, _controller]),
        builder: (context, _) {
          if (!widget.session.isAuthenticated || widget.session.isGuest) {
            return SafeArea(
              bottom: false,
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.bottomNavClearance(context),
                ),
                children: [
                  AiGuestGateCard(
                    onLoginTap: () =>
                        Navigator.of(context).pushNamed(RouteNames.login),
                    onRegisterTap: () =>
                        Navigator.of(context).pushNamed(RouteNames.register),
                    onBackToHomeTap: widget.onBackToHome ??
                        () => Navigator.of(context).maybePop(),
                    onExploreCatalogTap: () =>
                        Navigator.of(context).pushNamed(RouteNames.services),
                  ),
                ],
              ),
            );
          }

          final bottomComposerInset = AppSpacing.bottomNavClearance(context);

          return SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    AppSpacing.xs,
                  ),
                  child: AiHeaderBar(
                    activeDeviceCategory: _controller.activeDeviceCategory,
                    onResetTap: () {
                      _textController.clear();
                      _controller.startNewConsultation();
                    },
                  ),
                ),
                SizedBox(
                  height: 48,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    itemCount: AiDiagnosisConstants.quickSymptomChips.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: AppSpacing.xs),
                    itemBuilder: (context, index) {
                      final chip = AiDiagnosisConstants.quickSymptomChips[index];
                      return _QuickSymptomChip(
                        key: ValueKey('ai_quick_chip_$index'),
                        label: chip,
                        onTap: () => _handleQuickSymptom(chip),
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                if (_controller.remoteErrorMessage != null ||
                    _controller.fallbackNotice != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.xs,
                    ),
                    child: _AiNoticeBanner(
                      message:
                          _controller.remoteErrorMessage ??
                          _controller.fallbackNotice!,
                      isWarning: _controller.remoteErrorMessage != null,
                      onDismiss: _controller.dismissRemoteNotice,
                    ),
                  ),
                Expanded(
                  child: ListView.separated(
                    key: const ValueKey('ai_chat_list'),
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      AppSpacing.md,
                    ),
                    itemCount:
                        _controller.messages.length +
                        (_controller.isThinking ? 1 : 0),
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, index) {
                      if (index >= _controller.messages.length) {
                        return const _AiThinkingIndicator();
                      }
                      final message = _controller.messages[index];
                      return AiMessageBubble(
                        message: message,
                        catalogController: widget.catalogController,
                        onFeedbackVote: _controller.toggleFeedback,
                        onQuickReplyTap: _handleQuickReply,
                        onServiceTap: (service) => Navigator.of(context).pushNamed(
                          RouteNames.serviceDetail(service.id),
                        ),
                        onProductTap: (product) => Navigator.of(context).pushNamed(
                          RouteNames.productDetail(product.id),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    bottomComposerInset,
                  ),
                  child: AiAttachmentPickerBar(
                    textController: _textController,
                    pendingAttachments: _controller.pendingAttachments,
                    maxAttachments: AiDiagnosisController.maxAttachments,
                    isThinking: _controller.isThinking,
                    onAddAttachment: _handleAddAttachment,
                    onRemoveAttachment: _controller.removePendingAttachment,
                    onSend: _handleSendCurrentText,
                    limitWarningMessage: _controller.attachmentLimitWarning,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _QuickSymptomChip extends StatelessWidget {
  const _QuickSymptomChip({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  static ({String domainKey, IconData icon}) _resolveTopicStyle(String text) {
    final normalized = text.toLowerCase();
    if (normalized.contains('ac') || normalized.contains('pendingin')) {
      return (domainKey: 'ac', icon: PhosphorIconsFill.wind);
    }
    if (normalized.contains('mcb') || normalized.contains('listrik')) {
      return (domainKey: 'listrik', icon: PhosphorIconsFill.lightning);
    }
    if (normalized.contains('kulkas') || normalized.contains('freezer')) {
      return (domainKey: 'maintenance', icon: PhosphorIconsFill.wrench);
    }
    if (normalized.contains('ban') ||
        normalized.contains('mobil') ||
        normalized.contains('otomotif')) {
      return (domainKey: 'otomotif', icon: PhosphorIconsFill.car);
    }
    if (normalized.contains('kebersihan') ||
        normalized.contains('bersih') ||
        normalized.contains('sofa')) {
      return (domainKey: 'cleaning', icon: PhosphorIconsFill.broom);
    }
    if (normalized.contains('bangunan') ||
        normalized.contains('pipa') ||
        normalized.contains('rumah')) {
      return (domainKey: 'home', icon: PhosphorIconsFill.houseLine);
    }
    if (normalized.contains('sparepart') || normalized.contains('produk')) {
      return (domainKey: 'sparepart', icon: PhosphorIconsFill.package);
    }
    return (domainKey: 'repair', icon: PhosphorIconsFill.sparkle);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final topic = _resolveTopicStyle(label);
    final palette = ServioDomainPalette.resolve(colors, topic.domainKey);

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.pillAll,
        child: Ink(
          decoration: BoxDecoration(
            color: palette.background,
            borderRadius: AppRadius.pillAll,
            border: Border.all(color: palette.border),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.pillAll,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(topic.icon, size: 15, color: palette.foreground),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      label,
                      style: textTheme.caption.copyWith(
                        color: palette.foreground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AiNoticeBanner extends StatelessWidget {
  const _AiNoticeBanner({
    required this.message,
    required this.isWarning,
    required this.onDismiss,
  });

  final String message;
  final bool isWarning;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final accent = isWarning ? colors.warning : colors.info;
    final bg = isWarning ? colors.warningSubtle : colors.infoSubtle;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Icon(
            isWarning
                ? PhosphorIconsFill.warningCircle
                : PhosphorIconsFill.info,
            size: 16,
            color: accent,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              message,
              style: textTheme.caption.copyWith(color: colors.textPrimary),
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            tooltip: 'Tutup',
            icon: Icon(
              PhosphorIconsRegular.x,
              size: 16,
              color: colors.textSecondary,
            ),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }
}

class _AiThinkingIndicator extends StatelessWidget {
  const _AiThinkingIndicator();

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Align(
      alignment: Alignment.centerLeft,
      child: GlassContainer(
        tier: GlassTier.solid,
        borderRadius: AppRadius.cardAll,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: colors.primaryBright,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              'Menganalisa gejala & lampiran...',
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
