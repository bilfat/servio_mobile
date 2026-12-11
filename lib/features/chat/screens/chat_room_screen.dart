import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_photo_preview_art.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../discovery/controllers/discovery_catalog_controller.dart';
import '../../discovery/widgets/catalog_hero_visual.dart';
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
    this.catalogController,
    this.isWorkerMode = false,
    this.onNavigateRoute,
  });

  final String conversationId;
  final ChatController? controller;
  final DiscoveryCatalogController? catalogController;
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

  static const List<String> _workerQuickTemplates = [
    'Sedang dalam perjalanan (OTW)',
    'Sudah tiba di lokasi',
    'Sedang melakukan diagnosa unit',
    'Mohon cek rincian estimasi di aplikasi',
  ];

  static const List<String> _gallerySamples = [
    'galeri_unit_ac_01.webp',
    'foto_kapasitor_outdoor_02.jpg',
    'foto_hasil_uji_suhu_03.jpg',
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
      if (!mounted) return;
      if (_controller.hasRemoteSupport) {
        unawaited(_controller.attachRoomRealtime(widget.conversationId));
      } else {
        _controller.markConversationRead(widget.conversationId);
      }
    });
  }

  @override
  void dispose() {
    if (_controller.hasRemoteSupport) {
      unawaited(_controller.detachRoomRealtime(widget.conversationId));
    }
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
    _inputController.clear();
    if (_controller.hasRemoteSupport) {
      unawaited(
        _controller.sendMessageRemote(
          conversationId: widget.conversationId,
          text: text,
        ),
      );
      return;
    }
    _controller.sendMessage(
      conversationId: widget.conversationId,
      text: text,
      senderName: widget.isWorkerMode ? 'Ahmad Teknisi' : 'Rina Pelanggan',
    );
  }

  Future<void> _pickGalleryPhoto() async {
    final selected = <String>{_gallerySamples.first};
    final chosen = await ServioBottomSheet.show<List<String>>(
      context,
      title: 'Pilih Foto Galeri (Multi-Foto)',
      subtitle: 'Pilih 1–3 dokumentasi untuk dikirim sekaligus',
      child: StatefulBuilder(
        builder: (sheetCtx, setSheetState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final sample in _gallerySamples)
              CheckboxListTile(
                value: selected.contains(sample),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(sample),
                secondary: SizedBox(
                  width: 44,
                  height: 44,
                  child: ServioPhotoPreviewArt(
                    label: sample,
                    kind: ServioPhotoArtKind.after,
                    height: 44,
                  ),
                ),
                onChanged: (checked) {
                  setSheetState(() {
                    if (checked == true) {
                      selected.add(sample);
                    } else {
                      selected.remove(sample);
                    }
                  });
                },
              ),
            const SizedBox(height: AppSpacing.md),
            ServioButton.primary(
              key: const Key('chat_send_multi_photos_btn'),
              label: 'Kirim ${selected.length} Foto Terpilih',
              icon: PhosphorIconsRegular.images,
              onPressed: selected.isEmpty
                  ? null
                  : () => Navigator.of(sheetCtx).pop(selected.toList()),
            ),
            const SizedBox(height: AppSpacing.xs),
            ServioButton.outline(
              key: const Key('chat_pick_device_gallery_btn'),
              label: 'Pilih dari Galeri Perangkat',
              icon: PhosphorIconsRegular.image,
              onPressed: () async {
                final picked = await CameraCaptureSheet.pickImageBytes(
                  ImageSource.gallery,
                );
                if (!sheetCtx.mounted) return;
                if (picked.unsupported ||
                    picked.bytes == null ||
                    picked.name == null) {
                  return;
                }
                final uploaded = await _controller.uploadMediaRemote(
                  bytes: picked.bytes!,
                  fileName: picked.name!,
                );
                if (sheetCtx.mounted && uploaded != null && uploaded.isNotEmpty) {
                  Navigator.of(sheetCtx).pop(<String>[uploaded]);
                }
              },
            ),
          ],
        ),
      ),
    );
    if (chosen == null || chosen.isEmpty || !mounted) return;
    if (_controller.hasRemoteSupport) {
      for (final label in chosen) {
        await _controller.sendMessageRemote(
          conversationId: widget.conversationId,
          imageLabel: label,
        );
      }
    } else {
      _controller.sendMultipleImages(
        conversationId: widget.conversationId,
        imageLabels: chosen,
        senderName: widget.isWorkerMode ? 'Ahmad Teknisi' : 'Rina Pelanggan',
      );
    }
    if (!mounted) return;
    FloatingToast.show(
      context,
      message: '${chosen.length} foto dari galeri dikirim.',
      type: ToastType.success,
    );
  }

  Future<void> _openCamera() async {
    final captured = await CameraCaptureSheet.show(
      context,
      onUploadBytes: _controller.hasRemoteSupport
          ? (bytes, name) =>
                _controller.uploadMediaRemote(bytes: bytes, fileName: name)
          : null,
    );
    if (captured == null || !mounted) return;
    if (_controller.hasRemoteSupport) {
      await _controller.sendMessageRemote(
        conversationId: widget.conversationId,
        imageLabel: captured,
      );
      return;
    }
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
            if (CatalogHeroVisual.isImageUrl(imageLabel))
              ClipRRect(
                borderRadius: AppRadius.cardAll,
                child: Image.network(
                  imageLabel.trim(),
                  height: 220,
                  width: 280,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => ServioPhotoPreviewArt(
                    label: imageLabel,
                    kind: ServioPhotoArtKind.after,
                    height: 180,
                    showFooterLabel: true,
                  ),
                ),
              )
            else ...[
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

  Future<void> _openCatalogPicker() async {
    final catalog = widget.catalogController;
    if (catalog == null) return;
    if (catalog.useRemoteApi &&
        (!catalog.hasLoadedInitial ||
            (catalog.services.isEmpty && catalog.products.isEmpty)) &&
        !catalog.isLoading) {
      unawaited(catalog.loadInitialCatalog());
    }

    var tabIndex = 0; // 0 = Jasa, 1 = Produk
    final chosen = await ServioBottomSheet.show<ChatContextPayload>(
      context,
      title: 'Kirim Katalog ke Obrolan',
      subtitle: 'Pilih layanan jasa atau produk sparepart untuk ditanyakan',
      child: StatefulBuilder(
        builder: (sheetCtx, setSheetState) => AnimatedBuilder(
          animation: catalog,
          builder: (_, _) {
            final colors = sheetCtx.servioColors;
            final textTheme = sheetCtx.servioText;
            final services = catalog.services;
            final products = catalog.products;

            Widget buildThumb(String? url, IconData fallbackIcon) {
              if (url != null && CatalogHeroVisual.isImageUrl(url)) {
                return ClipRRect(
                  borderRadius: AppRadius.inputAll,
                  child: Image.network(
                    url.trim(),
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: colors.skyLight,
                        borderRadius: AppRadius.inputAll,
                      ),
                      child: Icon(
                        fallbackIcon,
                        size: 20,
                        color: colors.primaryBright,
                      ),
                    ),
                  ),
                );
              }
              return Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colors.skyLight,
                  borderRadius: AppRadius.inputAll,
                ),
                child: Icon(
                  fallbackIcon,
                  size: 20,
                  color: colors.primaryBright,
                ),
              );
            }

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: tabIndex == 0
                          ? ServioButton.primary(
                              label: 'Layanan (${services.length})',
                              onPressed: () => setSheetState(() => tabIndex = 0),
                            )
                          : ServioButton.outline(
                              label: 'Layanan (${services.length})',
                              onPressed: () => setSheetState(() => tabIndex = 0),
                            ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: tabIndex == 1
                          ? ServioButton.primary(
                              label: 'Produk (${products.length})',
                              onPressed: () => setSheetState(() => tabIndex = 1),
                            )
                          : ServioButton.outline(
                              label: 'Produk (${products.length})',
                              onPressed: () => setSheetState(() => tabIndex = 1),
                            ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                if (catalog.isLoading &&
                    ((tabIndex == 0 && services.isEmpty) ||
                        (tabIndex == 1 && products.isEmpty)))
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (tabIndex == 0 && services.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                    child: Text(
                      'Belum ada katalog layanan tersedia.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodySecondary.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  )
                else if (tabIndex == 1 && products.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                    child: Text(
                      'Belum ada katalog produk tersedia.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodySecondary.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  )
                else if (tabIndex == 0)
                  for (final s in services.take(15))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: buildThumb(
                        s.imageIconKey,
                        PhosphorIconsFill.wrench,
                      ),
                      title: Text(
                        s.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyPrimary.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        '${s.providerName} · ${CurrencyFormatter.formatIdr(s.minPrice)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      onTap: () => Navigator.of(sheetCtx).pop(
                        ChatContextPayload(
                          type: ChatContextType.catalogJasa,
                          targetId: s.id,
                          title: s.title,
                          subtitle: 'Mitra: ${s.providerName}',
                          targetRoute: RouteNames.serviceDetail(s.id),
                          priceLabel: CurrencyFormatter.formatIdr(s.minPrice),
                          thumbnailUrl:
                              CatalogHeroVisual.isImageUrl(s.imageIconKey)
                              ? s.imageIconKey
                              : null,
                        ),
                      ),
                    )
                else
                  for (final p in products.take(15))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: buildThumb(
                        p.primaryImageUrl,
                        PhosphorIconsFill.package,
                      ),
                      title: Text(
                        p.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyPrimary.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        '${p.merchantName} · ${CurrencyFormatter.formatIdr(p.minPrice)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      onTap: () => Navigator.of(sheetCtx).pop(
                        ChatContextPayload(
                          type: ChatContextType.catalogBarang,
                          targetId: p.id,
                          title: p.title,
                          subtitle: 'Toko: ${p.merchantName}',
                          targetRoute: RouteNames.productDetail(p.id),
                          priceLabel: CurrencyFormatter.formatIdr(p.minPrice),
                          thumbnailUrl: p.primaryImageUrl,
                        ),
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );
    if (chosen == null || !mounted) return;
    if (_controller.hasRemoteSupport) {
      await _controller.sendMessageRemote(
        conversationId: widget.conversationId,
        context: chosen,
      );
      return;
    }
    _controller.sendMessage(
      conversationId: widget.conversationId,
      context: chosen,
      senderName: widget.isWorkerMode ? 'Ahmad Teknisi' : 'Rina Pelanggan',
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
        final statusLabel = conv.isOnline ? 'Online' : 'Offline';
        final subtitle = conv.partnerRole == ChatPartnerRole.technician &&
                conv.organizationName != null
            ? 'Teknisi Lapangan · Naungan: ${conv.organizationName} · $statusLabel'
            : (conv.organizationName != null
                  ? '${conv.partnerRole.labelId} · ${conv.organizationName} · $statusLabel'
                  : '${conv.partnerRole.labelId} · $statusLabel');

        final templates = <String>[
          if (conv.pendingContext != null)
            conv.pendingContext!.type.defaultIntroMessage,
          ...(widget.isWorkerMode ? _workerQuickTemplates : _quickTemplates),
        ];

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
                    onSendContext: () {
                      if (_controller.hasRemoteSupport) {
                        unawaited(
                          _controller.sendMessageRemote(
                            conversationId: conv.id,
                            context: conv.pendingContext,
                          ),
                        );
                        return;
                      }
                      _controller.sendMessage(
                        conversationId: conv.id,
                        context: conv.pendingContext,
                        senderName: widget.isWorkerMode
                            ? 'Ahmad Teknisi'
                            : 'Rina Pelanggan',
                      );
                    },
                    onDismiss: () => _controller.dismissPendingContext(conv.id),
                  ),
                ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: conv.messages.length + 1,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusBadge(
                            label: conv.isOnline ? '● Online' : '○ Offline',
                            tone: conv.isOnline
                                ? StatusBadgeTone.success
                                : StatusBadgeTone.neutral,
                            compact: true,
                          ),
                          StatusBadge(
                            label: conv.partnerRole.labelId,
                            tone: StatusBadgeTone.info,
                            compact: true,
                          ),
                          if (conv.partnerRole == ChatPartnerRole.technician &&
                              conv.organizationName != null)
                            StatusBadge(
                              label: 'Naungan: ${conv.organizationName!}',
                              tone: StatusBadgeTone.primary,
                              compact: true,
                            ),
                        ],
                      );
                    }
                    return ChatMessageBubble(
                      message: conv.messages[index - 1],
                      onImageTap: _openLightbox,
                      onContextTap: (payload) =>
                          _navigateTarget(payload.targetRoute),
                    );
                  },
                ),
              ),
              _ChatComposerBar(
                controller: _inputController,
                quickTemplates: templates,
                onSelectTemplate: (template) =>
                    setState(() => _inputController.text = template),
                onPickGallery: _pickGalleryPhoto,
                onOpenCamera: _openCamera,
                onPickCatalog: widget.catalogController != null
                    ? _openCatalogPicker
                    : null,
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
    this.onPickCatalog,
    required this.onSend,
  });

  final TextEditingController controller;
  final List<String> quickTemplates;
  final ValueChanged<String> onSelectTemplate;
  final VoidCallback onPickGallery;
  final VoidCallback onOpenCamera;
  final VoidCallback? onPickCatalog;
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
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 48),
                  icon: Icon(
                    PhosphorIconsRegular.image,
                    size: 21,
                    color: colors.textSecondary,
                  ),
                ),
                IconButton(
                  onPressed: onOpenCamera,
                  tooltip: 'Kamera Langsung',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 42, minHeight: 48),
                  icon: Icon(
                    PhosphorIconsRegular.camera,
                    size: 21,
                    color: colors.primaryBright,
                  ),
                ),
                if (onPickCatalog != null)
                  IconButton(
                    key: const ValueKey('chat_pick_catalog_btn'),
                    onPressed: onPickCatalog,
                    tooltip: 'Kirim Katalog Jasa/Produk',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 42, minHeight: 48),
                    icon: Icon(
                      PhosphorIconsRegular.storefront,
                      size: 21,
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
