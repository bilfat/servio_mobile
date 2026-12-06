import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../features/chat/controllers/chat_controller.dart';
import '../../../features/chat/models/chat_models.dart';
import '../../../features/chat/screens/chat_room_screen.dart';
import '../../../features/service_orders/models/service_order_models.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../controllers/worker_portal_controller.dart';
import '../models/worker_portal_enums.dart';
import '../models/worker_portal_models.dart';
import '../widgets/complete_warranty_rework_sheet.dart';
import '../widgets/reject_assignment_sheet.dart';
import '../widgets/worker_service_order_card.dart';
import '../widgets/worker_warranty_rework_card.dart';

/// Complete 6-Tab Worker Jobs Hub (`WORK-02`, `/worker/jobs`).
class WorkerJobsScreen extends StatefulWidget {
  const WorkerJobsScreen({
    super.key,
    this.controller,
    this.chatController,
    this.initialTab = WorkerJobTab.incoming,
    this.onOpenJobDetail,
  });

  final WorkerPortalController? controller;
  final ChatController? chatController;
  final WorkerJobTab initialTab;
  final ValueChanged<String>? onOpenJobDetail;

  @override
  State<WorkerJobsScreen> createState() => _WorkerJobsScreenState();
}

class _WorkerJobsScreenState extends State<WorkerJobsScreen> {
  WorkerPortalController? _ownedController;
  ChatController? _ownedChatController;
  final TextEditingController _searchController = TextEditingController();
  late WorkerJobTab _selectedTab;

  WorkerPortalController get _controller =>
      widget.controller ?? (_ownedController ??= WorkerPortalController());

  ChatController get _chat =>
      widget.chatController ?? (_ownedChatController ??= ChatController.forWorker());

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab;
  }

  @override
  void dispose() {
    _searchController.dispose();
    _ownedController?.dispose();
    _ownedChatController?.dispose();
    super.dispose();
  }

  void _openJob(String jobId) {
    if (widget.onOpenJobDetail != null) {
      widget.onOpenJobDetail!(jobId);
      return;
    }
    Navigator.of(context).pushNamed(RouteNames.workerJobDetail(jobId));
  }

  void _openOrderChat(
    ServiceOrderModel order, {
    required bool isProvider,
  }) {
    final convId = _chat.openOrCreateConversation(
      partnerId: isProvider ? order.providerId : 'cust-${order.id}',
      partnerName: isProvider ? order.providerName : 'Pelanggan ${order.orderNumber}',
      partnerRole: isProvider ? ChatPartnerRole.provider : ChatPartnerRole.customer,
      organizationName: isProvider ? 'Bengkel Induk' : order.cityLabel,
      context: ChatContextPayload(
        type: ChatContextType.orderJasa,
        targetId: order.id,
        title: 'Order Jasa ${order.orderNumber}',
        subtitle: order.serviceTitle,
        targetRoute: RouteNames.workerJobDetail(order.id),
        statusLabel: order.subStatus.labelId,
      ),
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatRoomScreen(
          conversationId: convId,
          controller: _chat,
          isWorkerMode: true,
        ),
      ),
    );
  }

  Future<void> _handleReject(ServiceOrderModel order) async {
    final reason = await RejectAssignmentSheet.show(
      context,
      orderNumber: order.orderNumber,
    );
    if (reason == null || !mounted) return;
    _controller.rejectAssignment(order.id, reason: reason);
    FloatingToast.show(
      context,
      message: 'Penugasan ${order.orderNumber} ditolak dan masuk Riwayat.',
      type: ToastType.info,
    );
  }

  Future<void> _handleCompleteRework(WorkerWarrantyReworkModel rework) async {
    final payload = await CompleteWarrantyReworkSheet.show(
      context,
      caseNumber: rework.caseNumber,
    );
    if (payload == null || !mounted) return;
    _controller.completeRework(
      rework.id,
      completionPhoto: payload.photo,
      completionNote: payload.note,
    );
    FloatingToast.show(
      context,
      message: 'Laporan selesai garansi ${rework.caseNumber} terkirim.',
      type: ToastType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final query = _searchController.text.trim().toLowerCase();
        final reworks = _controller
            .reworksForTab(_selectedTab)
            .where(
              (r) =>
                  query.isEmpty ||
                  r.caseNumber.toLowerCase().contains(query) ||
                  r.orderNumber.toLowerCase().contains(query) ||
                  r.customerName.toLowerCase().contains(query) ||
                  r.cityLabel.toLowerCase().contains(query) ||
                  r.serviceTitle.toLowerCase().contains(query),
            )
            .toList(growable: false);
        final orders = _controller
            .jobsForTab(_selectedTab)
            .where(
              (o) =>
                  query.isEmpty ||
                  o.orderNumber.toLowerCase().contains(query) ||
                  o.serviceTitle.toLowerCase().contains(query) ||
                  o.cityLabel.toLowerCase().contains(query) ||
                  o.providerName.toLowerCase().contains(query),
            )
            .toList(growable: false);

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.xs,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _WorkerMetricsStrip(controller: _controller),
                  const SizedBox(height: AppSpacing.sm),
                  ServioTextField(
                    key: const Key('worker_jobs_search_field'),
                    controller: _searchController,
                    hint: 'Cari #order, #klaim garansi, atau kecamatan...',
                    prefixIcon: PhosphorIconsRegular.magnifyingGlass,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final tab in WorkerJobTab.values) ...[
                          _JobStatusTabPill(
                            label: tab.labelId,
                            count: _controller.jobsForTab(tab).length +
                                _controller.reworksForTab(tab).length,
                            selected: _selectedTab == tab,
                            onTap: () => setState(() => _selectedTab = tab),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.bottomNavClearance(context),
                ),
                children: [
                  if (reworks.isEmpty && orders.isEmpty)
                    EmptyStateView(
                      title: 'Kosong di Tab ${ _selectedTab.labelId }',
                      message:
                          'Belum ada tugas atau klaim garansi rework pada kategori ini.',
                      icon: PhosphorIconsRegular.wrench,
                    )
                  else ...[
                    if (reworks.isNotEmpty) ...[
                      Text(
                        'Pekerjaan Garansi Rework (${reworks.length})',
                        style: textTheme.h3.copyWith(color: colors.warning),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      for (final rework in reworks) ...[
                        WorkerWarrantyReworkCard(
                          rework: rework,
                          onAdvanceStatus: () {
                            _controller.advanceRework(rework.id);
                            FloatingToast.show(
                              context,
                              message:
                                  'Status ${rework.caseNumber} diperbarui.',
                              type: ToastType.success,
                            );
                          },
                          onOpenCompleteModal: () =>
                              _handleCompleteRework(rework),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                    ],
                    for (final order in orders) ...[
                      WorkerServiceOrderCard(
                        order: order,
                        onOpenDetail: () => _openJob(order.id),
                        onAccept: () {
                          _controller.acceptAssignment(order.id);
                          FloatingToast.show(
                            context,
                            message:
                                'Tugas ${order.orderNumber} diterima.',
                            type: ToastType.success,
                          );
                        },
                        onReject: () => _handleReject(order),
                        onStartTrip: () {
                          _controller.startTrip(order.id);
                          FloatingToast.show(
                            context,
                            message: 'Status OTW dimulai untuk ${order.orderNumber}.',
                            type: ToastType.success,
                          );
                        },
                        onArrive: () {
                          _controller.arriveAtLocation(order.id);
                          FloatingToast.show(
                            context,
                            message: 'Tiba di lokasi tercatat.',
                            type: ToastType.success,
                          );
                        },
                        onChatCustomer: () =>
                            _openOrderChat(order, isProvider: false),
                        onChatProvider: () =>
                            _openOrderChat(order, isProvider: true),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _WorkerMetricsStrip extends StatelessWidget {
  const _WorkerMetricsStrip({required this.controller});

  final WorkerPortalController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final incoming = controller.jobsForTab(WorkerJobTab.incoming).length +
        controller.reworksForTab(WorkerJobTab.incoming).length;
    final ready = controller.jobsForTab(WorkerJobTab.today).length +
        controller.jobsForTab(WorkerJobTab.scheduled).length;
    final ongoing = controller.jobsForTab(WorkerJobTab.ongoing).length +
        controller.reworksForTab(WorkerJobTab.ongoing).length;
    final done = controller.jobsForTab(WorkerJobTab.completed).length +
        controller.reworksForTab(WorkerJobTab.completed).length;

    final metrics = [
      ('Tugas Masuk', incoming),
      ('Siap Jadwal', ready),
      ('Berlangsung', ongoing),
      ('Tuntas', done),
    ];

    return Row(
      children: [
        for (var i = 0; i < metrics.length; i++) ...[
          Expanded(
            child: GlassContainer(
              tier: GlassTier.solid,
              borderRadius: AppRadius.cardAll,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs + 2,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${metrics[i].$2}',
                    style: AppTypography.tabularStyle(
                      textTheme.h3.copyWith(color: colors.primaryBright),
                    ),
                  ),
                  Text(
                    metrics[i].$1,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.microLabel.copyWith(color: colors.textMuted),
                  ),
                ],
              ),
            ),
          ),
          if (i < metrics.length - 1) const SizedBox(width: AppSpacing.xs),
        ],
      ],
    );
  }
}

class _JobStatusTabPill extends StatelessWidget {
  const _JobStatusTabPill({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.pillAll,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? colors.skyLight : colors.surfaceCard,
            borderRadius: AppRadius.pillAll,
            border: Border.all(
              color: selected ? colors.primaryBright : colors.border,
            ),
          ),
          child: Text(
            '$label ($count)',
            style: textTheme.caption.copyWith(
              color: selected ? colors.primaryBright : colors.textSecondary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

