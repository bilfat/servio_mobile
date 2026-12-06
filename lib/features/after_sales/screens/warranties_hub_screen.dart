import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/after_sales_controller.dart';
import '../models/after_sales_models.dart';
import '../widgets/return_shipping_form_sheet.dart';
import '../widgets/warranty_certificate_sheet.dart';
import '../widgets/warranty_claim_sheet.dart';
import '../widgets/warranty_decision_sheets.dart';
import '../widgets/warranty_hub_cards.dart';
import 'warranty_detail_screen.dart';

/// Hub Garansi & After-Sales (`CUST-24`, `/warranties`).
class WarrantiesHubScreen extends StatefulWidget {
  const WarrantiesHubScreen({
    super.key,
    this.controller,
    this.initialTab = 0,
    this.onOpenChatPartner,
  });

  final AfterSalesController? controller;
  final int initialTab;
  final ValueChanged<WarrantyCardModel>? onOpenChatPartner;

  @override
  State<WarrantiesHubScreen> createState() => _WarrantiesHubScreenState();
}

class _WarrantiesHubScreenState extends State<WarrantiesHubScreen> {
  AfterSalesController? _ownedController;
  final TextEditingController _searchController = TextEditingController();
  late int _activeTab;
  AfterSalesCategory? _categoryFilter;
  WarrantyHistoryFilter _historyFilter = WarrantyHistoryFilter.all;

  AfterSalesController get _controller =>
      widget.controller ?? (_ownedController ??= AfterSalesController());

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab.clamp(0, 2);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _ownedController?.dispose();
    super.dispose();
  }

  bool _matchesQuery(String title, String partner, String orderNo) {
    final q = _searchController.text.trim().toLowerCase();
    if (q.isEmpty) return true;
    return title.toLowerCase().contains(q) ||
        partner.toLowerCase().contains(q) ||
        orderNo.toLowerCase().contains(q);
  }

  void _openDetail(String id) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WarrantyDetailScreen(
          warrantyId: id,
          controller: _controller,
        ),
      ),
    );
  }

  void _openNewClaimFromHeader() {
    final active = _controller.activeWarranties;
    if (active.isEmpty) {
      FloatingToast.show(
        context,
        message: 'Tidak ada garansi aktif yang siap diklaim saat ini.',
        type: ToastType.info,
      );
      return;
    }
    WarrantyClaimSheet.show(
      context,
      controller: _controller,
      warranty: active.first,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FocusedPageScaffold(
      title: 'Pusat Garansi & Klaim',
      subtitle: 'Pantau masa aktif garansi, retur, dan SLA 72 jam',
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final pendingList = _controller.pendingActivationWarranties
              .where(
                (w) =>
                    (_categoryFilter == null || w.category == _categoryFilter) &&
                    _matchesQuery(w.title, w.partnerName, w.orderNumber),
              )
              .toList(growable: false);
          final activeList = _controller.activeWarranties
              .where(
                (w) =>
                    (_categoryFilter == null || w.category == _categoryFilter) &&
                    _matchesQuery(w.title, w.partnerName, w.orderNumber),
              )
              .toList(growable: false);
          final submissions = _controller.activeSubmissions
              .where(
                (c) =>
                    (_categoryFilter == null || c.category == _categoryFilter) &&
                    _matchesQuery(c.itemTitle, c.partnerName, c.caseNumber),
              )
              .toList(growable: false);
          final resolvedCases = _controller.resolvedCases
              .where(
                (c) =>
                    (_categoryFilter == null || c.category == _categoryFilter) &&
                    _matchesQuery(c.itemTitle, c.partnerName, c.caseNumber),
              )
              .toList(growable: false);
          final expiredList = _controller.expiredWarranties
              .where(
                (w) =>
                    (_categoryFilter == null || w.category == _categoryFilter) &&
                    _matchesQuery(w.title, w.partnerName, w.orderNumber),
              )
              .toList(growable: false);
          final totalHistoryCount =
              _controller.resolvedCases.length +
              _controller.expiredWarranties.length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              WarrantyKpiSection(
                activeCount: _controller.activeWarranties.length,
                submissionsCount: _controller.activeSubmissions.length,
                needsActionCount: _controller.needsActionCount,
                historyCount: totalHistoryCount,
                onTapKpi: (tabIdx) => setState(() => _activeTab = tabIdx),
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  ServioButton.primary(
                    label: 'Ajukan Klaim / Retur Baru',
                    icon: PhosphorIconsBold.shieldPlus,
                    isExpanded: false,
                    onPressed: _openNewClaimFromHeader,
                  ),
                  ServioButton.outline(
                    label: 'Cek Kelayakan Retur',
                    icon: PhosphorIconsRegular.clipboardText,
                    isExpanded: false,
                    onPressed: () =>
                        Navigator.of(context).pushNamed(RouteNames.returnsNew),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              ServioTextField(
                controller: _searchController,
                hint: 'Cari produk, jasa, mitra, atau nomor klaim...',
                prefixIcon: PhosphorIconsRegular.magnifyingGlass,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: AppSpacing.md),
              _PillSelectorRow(
                labels: const [
                  'Garansi Aktif',
                  'Sedang Diajukan',
                  'Riwayat Garansi',
                ],
                selectedIndex: _activeTab,
                onSelected: (idx) => setState(() => _activeTab = idx),
              ),
              const SizedBox(height: AppSpacing.xs),
              _WarrantyProtectionAnchorStrip(
                activeCount: _controller.activeWarranties.length,
              ),
              const SizedBox(height: AppSpacing.xs),
              _CategoryFilterRow(
                selected: _categoryFilter,
                onSelected: (cat) => setState(() => _categoryFilter = cat),
              ),
              if (_activeTab == 2) ...[
                const SizedBox(height: AppSpacing.sm),
                _PillSelectorRow(
                  labels: [
                    for (final f in WarrantyHistoryFilter.values) f.labelId,
                  ],
                  selectedIndex: WarrantyHistoryFilter.values.indexOf(
                    _historyFilter,
                  ),
                  onSelected: (idx) => setState(
                    () => _historyFilter = WarrantyHistoryFilter.values[idx],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              if (_activeTab == 0)
                ..._buildActiveTab(pendingList, activeList)
              else if (_activeTab == 1)
                ..._buildSubmissionsTab(submissions)
              else
                ..._buildHistoryTab(resolvedCases, expiredList),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _buildActiveTab(
    List<WarrantyCardModel> pendingItems,
    List<WarrantyCardModel> activeItems,
  ) {
    if (pendingItems.isEmpty && activeItems.isEmpty) {
      return const [
        EmptyStateView(
          title: 'Tidak Ada Garansi Aktif',
          message: 'Sertifikat garansi order selesai Anda akan tampil di sini.',
          icon: PhosphorIconsRegular.shieldCheck,
        ),
      ];
    }
    return [
      for (final w in pendingItems) ...[
        PendingActivationWarrantyCard(
          warranty: w,
          onActivate: () {
            final activated = _controller.activateProductWarranty(w.id);
            if (activated == null) return;
            FloatingToast.show(
              context,
              message: 'Garansi ${activated.title} berhasil diaktifkan.',
              type: ToastType.success,
            );
          },
          onCertificate: () =>
              WarrantyCertificateSheet.show(context, warranty: w),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
      for (final w in activeItems) ...[
        ActiveWarrantyCard(
          warranty: w,
          onChat: () {
            if (widget.onOpenChatPartner != null) {
              widget.onOpenChatPartner!(w);
            } else {
              Navigator.of(context).pushNamed(RouteNames.chat);
            }
          },
          onCertificate: () => WarrantyCertificateSheet.show(
            context,
            warranty: w,
            onClaim: () => WarrantyClaimSheet.show(
              context,
              controller: _controller,
              warranty: w,
            ),
          ),
          onClaim: () => WarrantyClaimSheet.show(
            context,
            controller: _controller,
            warranty: w,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    ];
  }

  List<Widget> _buildSubmissionsTab(List<WarrantyClaimCaseModel> items) {
    if (items.isEmpty) {
      return const [
        EmptyStateView(
          title: 'Belum Ada Pengajuan Berjalan',
          message:
              'Klaim garansi atau retur yang sedang diproses akan muncul di sini.',
          icon: PhosphorIconsRegular.clockCountdown,
        ),
      ];
    }
    return [
      for (final c in items) ...[
        _buildCaseCard(c),
        const SizedBox(height: AppSpacing.md),
      ],
    ];
  }

  List<Widget> _buildHistoryTab(
    List<WarrantyClaimCaseModel> resolvedCases,
    List<WarrantyCardModel> expiredItems,
  ) {
    final showClaimed =
        _historyFilter == WarrantyHistoryFilter.all ||
        _historyFilter == WarrantyHistoryFilter.claimed;
    final showExpired =
        _historyFilter == WarrantyHistoryFilter.all ||
        _historyFilter == WarrantyHistoryFilter.expired;
    final visibleCases = showClaimed
        ? resolvedCases
        : const <WarrantyClaimCaseModel>[];
    final visibleExpired = showExpired
        ? expiredItems
        : const <WarrantyCardModel>[];

    if (visibleCases.isEmpty && visibleExpired.isEmpty) {
      return const [
        EmptyStateView(
          title: 'Riwayat Garansi Kosong',
          message:
              'Garansi yang telah selesai diklaim atau berakhir tampil di sini.',
          icon: PhosphorIconsRegular.archive,
        ),
      ];
    }
    return [
      for (final c in visibleCases) ...[
        _buildCaseCard(c),
        const SizedBox(height: AppSpacing.md),
      ],
      for (final w in visibleExpired) ...[
        ActiveWarrantyCard(
          warranty: w,
          isHistory: true,
          onChat: () => Navigator.of(context).pushNamed(RouteNames.chat),
          onCertificate: () =>
              WarrantyCertificateSheet.show(context, warranty: w),
          onOpenCase: w.hasClaimHistory ? () => _openDetail(w.id) : null,
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    ];
  }

  Widget _buildCaseCard(WarrantyClaimCaseModel c) {
    final linkedReturn = _controller.findReturnForCase(c);
    return SubmissionCaseCard(
      claimCase: c,
      onOpenDetail: () => _openDetail(c.id),
      onOpenReturnDetail: linkedReturn != null
          ? () => Navigator.of(
              context,
            ).pushNamed(RouteNames.returnDetail(linkedReturn.id))
          : null,
      onEscalate: () {
        if (c.status == AfterSalesMainStatus.rejected) {
          WarrantyDecisionSheets.showReportIssue(
            context,
            controller: _controller,
            claimCase: c,
          );
          return;
        }
        _controller.escalateOverdueClaim(c.id);
        FloatingToast.show(
          context,
          message: 'Klaim ${c.caseNumber} dieskalasikan ke Dukungan Servio.',
          type: ToastType.warning,
        );
      },
      onAcceptProposal: () {
        _controller.decideSolutionProposal(c.id, accept: true);
        FloatingToast.show(
          context,
          message: 'Tawaran solusi alternatif ${c.caseNumber} disetujui.',
          type: ToastType.success,
        );
      },
      onRejectProposal: () => WarrantyDecisionSheets.showSolutionDecision(
        context,
        controller: _controller,
        claimCase: c,
      ),
      onFillShipping: () => ReturnShippingFormSheet.show(
        context,
        controller: _controller,
        claimCase: c,
      ),
      onConfirmReplacement: () {
        final done = _controller.confirmReplacementReceived(c.id);
        if (done == null) return;
        FloatingToast.show(
          context,
          message: 'Unit pengganti ${done.caseNumber} dikonfirmasi diterima.',
          type: ToastType.success,
        );
      },
    );
  }
}

class _WarrantyProtectionAnchorStrip extends StatelessWidget {
  const _WarrantyProtectionAnchorStrip({required this.activeCount});

  final int activeCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final palette = ServioDomainPalette.resolve(colors, 'cleaning');

    return Container(
      key: const ValueKey('warranty_protection_anchor_strip'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: colors.surfaceCard,
              borderRadius: AppRadius.xsAll,
              border: Border.all(color: palette.border),
            ),
            alignment: Alignment.center,
            child: Icon(
              PhosphorIconsFill.shieldCheck,
              size: 16,
              color: palette.foreground,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Proteksi Escrow & Garansi · $activeCount aktif',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.tabularStyle(
                textTheme.caption.copyWith(
                  color: palette.foreground,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          const StatusBadge(
            label: 'SLA 72 Jam',
            tone: StatusBadgeTone.success,
            compact: true,
          ),
        ],
      ),
    );
  }
}

class _PillSelectorRow extends StatelessWidget {
  const _PillSelectorRow({
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            InkWell(
              onTap: () => onSelected(i),
              borderRadius: AppRadius.pillAll,
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: i == selectedIndex ? colors.primary : colors.surfaceCard,
                  borderRadius: AppRadius.pillAll,
                  border: Border.all(
                    color: i == selectedIndex ? colors.primary : colors.border,
                  ),
                ),
                child: Text(
                  labels[i],
                  style: textTheme.caption.copyWith(
                    color: i == selectedIndex
                        ? ServioColorTokens.onPrimary
                        : colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            if (i < labels.length - 1) const SizedBox(width: AppSpacing.xs),
          ],
        ],
      ),
    );
  }
}

class _CategoryFilterRow extends StatelessWidget {
  const _CategoryFilterRow({required this.selected, required this.onSelected});

  final AfterSalesCategory? selected;
  final ValueChanged<AfterSalesCategory?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        ChoiceChip(
          label: const Text('Semua'),
          selected: selected == null,
          onSelected: (_) => onSelected(null),
        ),
        for (final cat in AfterSalesCategory.values)
          ChoiceChip(
            label: Text(cat.labelId),
            selected: selected == cat,
            onSelected: (_) => onSelected(cat),
          ),
      ],
    );
  }
}
