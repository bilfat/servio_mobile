import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_count_badge.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../discovery/controllers/discovery_catalog_controller.dart';
import '../controllers/chat_controller.dart';
import '../models/chat_models.dart';
import 'chat_room_screen.dart';

/// Shared Realtime Chat Inbox screen supporting Customer (`/chat`) & Worker (`/worker/chat`) modes.
class ChatInboxScreen extends StatefulWidget {
  const ChatInboxScreen({
    super.key,
    this.controller,
    this.catalogController,
    this.isWorkerMode = false,
    this.showBackButton = true,
    this.initialQueryParams,
    this.onNavigateRoute,
  });

  final ChatController? controller;
  final DiscoveryCatalogController? catalogController;
  final bool isWorkerMode;
  final bool showBackButton;
  final Map<String, String>? initialQueryParams;
  final ValueChanged<String>? onNavigateRoute;

  @override
  State<ChatInboxScreen> createState() => _ChatInboxScreenState();
}

class _ChatInboxScreenState extends State<ChatInboxScreen> {
  ChatController? _ownedController;
  final TextEditingController _searchController = TextEditingController();
  ChatInboxFilter _selectedFilter = ChatInboxFilter.all;

  ChatController get _controller =>
      widget.controller ?? (_ownedController ??= ChatController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final params = widget.initialQueryParams;
      if (params != null && params.isNotEmpty) {
        _openDeepLink(params);
      } else if (_controller.hasRemoteSupport) {
        unawaited(_controller.syncInboxRemote());
      }
    });
  }

  Future<void> _openDeepLink(Map<String, String> params) async {
    if (_controller.hasRemoteSupport) {
      await _controller.syncInboxRemote();
      if (!mounted) return;
      final roomId = params['roomId']?.trim();
      if (roomId != null &&
          roomId.isNotEmpty &&
          _controller.findConversation(roomId) != null) {
        final conv = _controller.findConversation(roomId);
        if (conv != null) _openConversation(conv);
        return;
      }
      final partnerId = params['partnerId']?.trim();
      if (partnerId == null || partnerId.isEmpty) return;
      final roleRaw = params['partnerRole']?.trim().toLowerCase() ?? '';
      final role = switch (roleRaw) {
        'technician' || 'worker' => ChatPartnerRole.technician,
        'provider' => ChatPartnerRole.provider,
        'merchant' => ChatPartnerRole.merchant,
        _ => ChatPartnerRole.customer,
      };
      final convId = await _controller.openOrCreateConversationRemote(
        partnerId: partnerId,
        partnerName: params['partnerName']?.trim().isNotEmpty == true
            ? params['partnerName']!.trim()
            : 'Mitra Servio',
        partnerRole: role,
        organizationId: params['organizationId'],
        context: ChatController.parseContextFromParams(params),
      );
      if (!mounted || convId == null) return;
      final conv = _controller.findConversation(convId);
      if (conv != null) _openConversation(conv);
      return;
    }

    final targetId = _controller.openFromDeepLink(params);
    if (targetId == null) return;
    final conv = _controller.findConversation(targetId);
    if (conv != null) {
      _openConversation(conv);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _ownedController?.dispose();
    super.dispose();
  }

  void _openConversation(ChatConversationModel conversation) {
    if (_controller.hasRemoteSupport) {
      unawaited(_controller.markConversationReadRemote(conversation.id));
    } else {
      _controller.markConversationRead(conversation.id);
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatRoomScreen(
          conversationId: conversation.id,
          controller: _controller,
          catalogController: widget.catalogController,
          isWorkerMode: widget.isWorkerMode,
          onNavigateRoute: widget.onNavigateRoute,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final items = _controller.filteredConversations(
          query: _searchController.text,
          filter: _selectedFilter,
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ServioTextField(
                    key: const Key('chat_inbox_search_field'),
                    controller: _searchController,
                    hint: 'Cari nama mitra atau isi obrolan...',
                    prefixIcon: PhosphorIconsRegular.magnifyingGlass,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final filter in ChatInboxFilter.values) ...[
                          _InboxFilterPill(
                            label: filter.labelId,
                            selected: _selectedFilter == filter,
                            onTap: () => setState(() => _selectedFilter = filter),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? const Center(
                      child: EmptyStateView(
                        title: 'Belum Ada Obrolan',
                        message:
                            'Percakapan dengan teknisi, provider jasa, atau toko akan tampil di sini.',
                        icon: PhosphorIconsRegular.chatCircleDots,
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _controller.hasRemoteSupport
                          ? _controller.syncInboxRemote
                          : () async {},
                      child: ListView.separated(
                        padding: EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.sm,
                          AppSpacing.lg,
                          widget.showBackButton
                              ? AppSpacing.xxl
                              : AppSpacing.bottomNavClearance(context),
                        ),
                        itemCount: items.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) => _ConversationTile(
                          conversation: items[index],
                          onTap: () => _openConversation(items[index]),
                        ),
                      ),
                    ),
            ),
          ],
        );
      },
    );

    if (!widget.showBackButton) {
      return SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.isWorkerMode
                          ? 'Obrolan Teknisi'
                          : 'Obrolan Pelanggan',
                      style: context.servioText.h1.copyWith(
                        color: context.servioColors.textPrimary,
                      ),
                    ),
                  ),
                  const StatusBadge(
                    label: 'Live',
                    tone: StatusBadgeTone.success,
                    compact: true,
                  ),
                ],
              ),
            ),
            Expanded(child: content),
          ],
        ),
      );
    }

    return FocusedPageScaffold(
      title: widget.isWorkerMode ? 'Obrolan Teknisi' : 'Obrolan Pelanggan',
      actions: const [
        Padding(
          padding: EdgeInsets.only(right: AppSpacing.md),
          child: Center(
            child: StatusBadge(
              label: 'Live',
              tone: StatusBadgeTone.success,
              compact: true,
            ),
          ),
        ),
      ],
      body: content,
    );
  }
}

class _InboxFilterPill extends StatelessWidget {
  const _InboxFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.pillAll,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? colors.primary : colors.surfaceCard,
          borderRadius: AppRadius.pillAll,
          border: Border.all(color: selected ? colors.primary : colors.border),
        ),
        child: Text(
          label,
          maxLines: 1,
          style: textTheme.caption.copyWith(
            color: selected ? ServioColorTokens.onPrimary : colors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({required this.conversation, required this.onTap});

  final ChatConversationModel conversation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final initial = conversation.partnerName.isNotEmpty
        ? conversation.partnerName[0].toUpperCase()
        : '?';

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.cardAll,
      child: GlassContainer(
        tier: GlassTier.solid,
        borderRadius: AppRadius.cardAll,
        padding: AppSpacing.cardPadding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: colors.skyLight,
                  child: Text(
                    initial,
                    style: textTheme.h3.copyWith(color: colors.primaryBright),
                  ),
                ),
                if (conversation.isOnline)
                  Positioned(
                    right: -1,
                    bottom: -1,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: colors.success,
                        borderRadius: AppRadius.pillAll,
                        border: Border.all(
                          color: colors.surfaceCard,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        Text(
                          conversation.partnerName,
                          style: textTheme.bodyPrimary.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          conversation.lastTimeLabel,
                          style: textTheme.microLabel.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      StatusBadge(
                        label: conversation.partnerRole.labelId,
                        tone: StatusBadgeTone.info,
                        compact: true,
                      ),
                      if (conversation.partnerRole ==
                              ChatPartnerRole.technician &&
                          conversation.organizationName != null)
                        StatusBadge(
                          label: 'Naungan: ${conversation.organizationName!}',
                          tone: StatusBadgeTone.primary,
                          compact: true,
                        )
                      else if (conversation.organizationName != null)
                        StatusBadge(
                          label: conversation.organizationName!,
                          tone: StatusBadgeTone.neutral,
                          compact: true,
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          conversation.lastMessagePreview,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySecondary.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                      if (conversation.unreadCount > 0) ...[
                        const SizedBox(width: AppSpacing.sm),
                        ServioCountBadge(count: conversation.unreadCount),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
