import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_photo_preview_art.dart';
import '../controllers/chat_controller.dart';
import '../models/chat_models.dart';
import '../widgets/camera_capture_sheet.dart';
import '../widgets/chat_context_card.dart';
import '../widgets/chat_message_bubble.dart';

/// Active chat room with security banner, 6 context cards, quick templates & live camera (`CUST-23`).
class ChatRoomScreen extends StatefulWidget {
  const ChatRoomScreen({
    super.key,
    required this.conversationId,
    this.controller,
    this.isWorkerMode = false,
    this.onNavigateRoute,
  });

  final String conversationId;
  final ChatController? controller;
  final bool isWorkerMode;
  final ValueChanged<String>? onNavigateRoute;

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  static const List<String> _quickTemplates = [
    'Apakah sudah dekat?',
    'Saya di depan rumah',
    'Mohon info estimasi biaya',
    'Terima kasih banyak',
  ];

  final TextEditingController _inputController = TextEditingController();
  ChatController? _ownedController;
  bool _safetyBannerDismissed = false;

  ChatController get _controller =>
      widget.controller ?? (_ownedController ??= ChatController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.markConversationRead(widget.conversationId);
    });
  }

  @override
  void dispose() {
    _inputController.dispose();
    _ownedController?.dispose();
    super.dispose();
  }

  void _navigateTarget(String route) {
    if (widget.onNavigateRoute != null) {
      widget.onNavigateRoute!(route);
      return;
    }
    var resolved = route;
    if (widget.isWorkerMode &&
        route.startsWith('/orders/') &&
        !route.startsWith('/orders/products/')) {
      final jobId = route.replaceFirst('/orders/', '');
      resolved = '/worker/jobs/$jobId';
    }
    Navigator.of(context).pushNamed(resolved);
  }

  void _sendText() {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;
    _controller.sendMessage(
      conversationId: widget.conversationId,
      text: text,
      senderName: widget.isWorkerMode ? 'Ahmad Teknisi' : 'Rina Pelanggan',
    );
    _inputController.clear();
  }

  void _pickGalleryPhoto() {
    _controller.sendMessage(
      conversationId: widget.conversationId,
      imageLabel: 'galeri_unit_ac_01.webp',
      senderName: widget.isWorkerMode ? 'Ahmad Teknisi' : 'Rina Pelanggan',
    );
    FloatingToast.show(
      context,
      message: 'Foto dari galeri dikirim.',
      type: ToastType.success,
    );
  }

  Future<void> _openCamera() async {
    final captured = await CameraCaptureSheet.show(context);
    if (captured == null || !mounted) return;
    _controller.sendMessage(
      conversationId: widget.conversationId,
      imageLabel: captured,
      senderName: widget.isWorkerMode ? 'Ahmad Teknisi' : 'Rina Pelanggan',
    );
  }

  void _openPhoneCallDialog(ChatConversationModel conv) {
    final colors = context.servioColors;
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: colors.surfaceElevated,
        title: Text('Hubungi ${conv.partnerName}'),
        content: Text(
          'Nomor tersamarkan Servio Masking (+62 812-8800-4411) untuk koordinasi ${conv.partnerRole.labelId}. Tetap jaga pembayaran di dalam aplikasi.',
          style: context.servioText.bodySecondary.copyWith(
            color: colors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Batal'),
          ),
          ServioButton.primary(
            label: 'Simulasikan Panggilan',
            icon: PhosphorIconsRegular.phoneCall,
            isExpanded: false,
            onPressed: () {
              Navigator.of(dialogCtx).pop();
              FloatingToast.show(
                context,
                message: 'Memulai panggilan masked ke ${conv.partnerName}...',
                type: ToastType.info,
              );
            },
          ),
        ],
      ),
    );
  }

  void _openLightbox(String imageLabel) {
    final colors = context.servioColors;
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: colors.surfaceElevated,
        title: const Text('Pratinjau Foto Lampiran'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ServioPhotoPreviewArt(
              label: imageLabel,
              kind: ServioPhotoArtKind.after,
              height: 180,
              showFooterLabel: true,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              imageLabel,
              style: context.servioText.caption.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          ServioButton.primary(
            label: 'Tutup',
            onPressed: () => Navigator.of(dialogCtx).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final conv = _controller.findConversation(widget.conversationId);
        if (conv == null) {
          return FocusedPageScaffold(
            title: 'Ruang Obrolan',
            body: Center(
              child: EmptyStateView(
                title: 'Obrolan Tidak Ditemukan',
                message: 'Percakapan tidak tersedia atau sudah ditutup.',
                actionLabel: 'Kembali',
                onAction: () => Navigator.of(context).maybePop(),
              ),
            ),
          );
        }

        final colors = context.servioColors;
        final textTheme = context.servioText;
        final subtitle = conv.organizationName != null
            ? '${conv.partnerRole.labelId} · ${conv.organizationName}'
            : conv.partnerRole.labelId;

        return FocusedPageScaffold(
          title: conv.partnerName,
          subtitle: subtitle,
          actions: [
            if (conv.pendingContext != null)
              IconButton(
                key: const ValueKey('chat_header_detail_btn'),
                tooltip: 'Detail Konteks',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: () =>
                    _navigateTarget(conv.pendingContext!.targetRoute),
                icon: Icon(
                  PhosphorIconsRegular.arrowSquareOut,
                  size: 20,
                  color: colors.textPrimary,
                ),
              ),
            IconButton(
              key: const ValueKey('chat_header_phone_btn'),
              tooltip: 'Hubungi Partner',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: () => _openPhoneCallDialog(conv),
              icon: Icon(
                PhosphorIconsRegular.phone,
                size: 20,
                color: colors.textPrimary,
              ),
            ),
            PopupMenuButton<String>(
              key: const ValueKey('chat_header_options_btn'),
              tooltip: 'Opsi Obrolan',
              icon: Icon(
                PhosphorIconsBold.dotsThreeVertical,
                size: 20,
                color: colors.textPrimary,
              ),
              onSelected: (value) {
                if (value == 'clear_context') {
                  _controller.dismissPendingContext(conv.id);
                  FloatingToast.show(
                    context,
                    message: 'Konteks obrolan dibersihkan.',
                    type: ToastType.info,
                  );
                } else if (value == 'report_mediation') {
                  _navigateTarget(RouteNames.complaintDetail('disp-901'));
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'clear_context',
                  child: Text('Bersihkan Konteks'),
                ),
                PopupMenuItem(
                  value: 'report_mediation',
                  child: Text('Laporkan / Mediasi'),
                ),
              ],
            ),
          ],
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!_safetyBannerDismissed)
                Container(
                  key: const ValueKey('chat_safety_notice_banner'),
                  margin: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    0,
                  ),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.xs,
                    AppSpacing.xs,
                    AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: colors.warningSubtle,
                    borderRadius: AppRadius.inputAll,
                    border: Border.all(
                      color: colors.warning.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        PhosphorIconsFill.shieldWarning,
                        size: 18,
                        color: colors.warning,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Jangan bagikan PIN/Password atau transfer di luar sistem Servio.',
                          style: textTheme.microLabel.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('chat_dismiss_safety_btn'),
                        tooltip: 'Tutup peringatan keamanan',
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        onPressed: () =>
                            setState(() => _safetyBannerDismissed = true),
                        icon: Icon(
                          PhosphorIconsBold.x,
                          size: 16,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              if (conv.pendingContext != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    0,
                  ),
                  child: ChatContextCard(
                    payload: conv.pendingContext!,
                    isFloatingBar: true,
                    onViewTarget: () =>
                        _navigateTarget(conv.pendingContext!.targetRoute),
                    onSendContext: () => _controller.sendMessage(
                      conversationId: conv.id,
                      context: conv.pendingContext,
                      senderName: widget.isWorkerMode
                          ? 'Ahmad Teknisi'
                          : 'Rina Pelanggan',
                    ),
                    onDismiss: () => _controller.dismissPendingContext(conv.id),
                  ),
                ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: conv.messages.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) => ChatMessageBubble(
                    message: conv.messages[index],
                    onImageTap: _openLightbox,
                    onContextTap: (payload) =>
                        _navigateTarget(payload.targetRoute),
                  ),
                ),
              ),
              _ChatComposerBar(
                controller: _inputController,
                quickTemplates: _quickTemplates,
                onSelectTemplate: (template) =>
                    setState(() => _inputController.text = template),
                onPickGallery: _pickGalleryPhoto,
                onOpenCamera: _openCamera,
                onSend: _sendText,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ChatComposerBar extends StatelessWidget {
  const _ChatComposerBar({
    required this.controller,
    required this.quickTemplates,
    required this.onSelectTemplate,
    required this.onPickGallery,
    required this.onOpenCamera,
    required this.onSend,
  });

  final TextEditingController controller;
  final List<String> quickTemplates;
  final ValueChanged<String> onSelectTemplate;
  final VoidCallback onPickGallery;
  final VoidCallback onOpenCamera;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final template in quickTemplates) ...[
                    InkWell(
                      onTap: () => onSelectTemplate(template),
                      borderRadius: AppRadius.pillAll,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs + 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceSoft,
                          borderRadius: AppRadius.pillAll,
                          border: Border.all(color: colors.border),
                        ),
                        child: Text(
                          template,
                          style: textTheme.microLabel.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                IconButton(
                  onPressed: onPickGallery,
                  tooltip: 'Galeri Foto',
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: Icon(
                    PhosphorIconsRegular.image,
                    size: 22,
                    color: colors.textSecondary,
                  ),
                ),
                IconButton(
                  onPressed: onOpenCamera,
                  tooltip: 'Kamera Langsung',
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: Icon(
                    PhosphorIconsRegular.camera,
                    size: 22,
                    color: colors.primaryBright,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: controller,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => onSend(),
                    style: textTheme.bodyPrimary.copyWith(
                      color: colors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Tulis pesan...',
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm + 2,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: AppRadius.inputAll,
                        borderSide: BorderSide(color: colors.border),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                IconButton(
                  onPressed: onSend,
                  tooltip: 'Kirim pesan',
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: Icon(
                    PhosphorIconsFill.paperPlaneRight,
                    size: 22,
                    color: colors.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
