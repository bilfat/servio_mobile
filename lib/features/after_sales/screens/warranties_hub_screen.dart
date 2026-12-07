import 'dart:async';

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

/// Hub Garansi & Pengembalian (`CUST-24`, `/warranties`).
/// Mirrors web split tabs: `Garansi Barang` | `Garansi Jasa` with 4 concise sub-tabs each.
class WarrantiesHubScreen extends StatefulWidget {
  const WarrantiesHubScreen({
    super.key,
    this.controller,
    this.initialTab = 0,
    this.initialCategory = AfterSalesCategory.product,
    this.onOpenChatPartner,
  });

  final AfterSalesController? controller;
  final int initialTab;
  final AfterSalesCategory initialCategory;
  final ValueChanged<WarrantyCardModel>? onOpenChatPartner;

  @override
  State<WarrantiesHubScreen> createState() => _WarrantiesHubScreenState();
}

class _WarrantiesHubScreenState extends State<WarrantiesHubScreen> {
  AfterSalesController? _ownedController;
  final TextEditingController _searchController = TextEditingController();
  late AfterSalesCategory _selectedCategory;
  late int _activeTab;
  WarrantyHistoryFilter _historyFilter = WarrantyHistoryFilter.all;

  AfterSalesController get _controller =>
      widget.controller ?? (_ownedController ??= AfterSalesController());

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
    _activeTab = widget.initialTab.clamp(0, 3);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _controller.hasRemoteSupport) {
        unawaited(_controller.syncFromRemote());
      }
    });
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

  void _jumpToNeedsAction(List<WarrantyClaimCaseModel> categorySubmissions) {
    final actionable = categorySubmissions.where((c) {
      return c.status.needsCustomerAction ||
          (c.isSlaOverdue && !c.escalatedToSupport) ||
          (c.replacementShipment?.shippingStatus == 'SHIPPED' &&
              !c.status.isTerminal);
    }).toList();
    if (actionable.isEmpty) return;

    final first = actionable.first;
    final targetTab = first.chosenSolution == ClaimSolutionType.refund ? 2 : 1;
    if (_searchController.text.isNotEmpty) {
      _searchController.clear();
      setState(() => _activeTab = targetTab);
      return;
    }
    if (_activeTab == targetTab) {
      _openDetail(first.id);
      return;
    }
    setState(() => _activeTab = targetTab);
  }

  @override
  Widget build(BuildContext context) {
    return FocusedPageScaffold(
      title: 'Garansi & Pengembalian',
      subtitle: 'Kelola perlindungan barang dan jasa dalam satu tempat',
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final isProduct = _selectedCategory == AfterSalesCategory.product;

          final pendingList = _controller.pendingActivationWarranties
              .where(
                (w) =>
                    w.category == _selectedCategory &&
                    _matchesQuery(w.title, w.partnerName, w.orderNumber),
              )
              .toList(growable: false);
          final activeList = _controller.activeWarranties
              .where(
                (w) =>
                    w.category == _selectedCategory &&
                    _matchesQuery(w.title, w.partnerName, w.orderNumber),
              )
              .toList(growable: false);

          final categorySubmissions = _controller.activeSubmissions
              .where((c) => c.category == _selectedCategory)
              .toList(growable: false);
          final solutionItems = categorySubmissions
              .where(
                (c) =>
                    c.chosenSolution != ClaimSolutionType.refund &&
                    _matchesQuery(c.itemTitle, c.partnerName, c.caseNumber),
              )
              .toList(growable: false);
          final refundItems = categorySubmissions
              .where(
                (c) =>
                    c.chosenSolution == ClaimSolutionType.refund &&
                    _matchesQuery(c.itemTitle, c.partnerName, c.caseNumber),
              )
              .toList(growable: false);

          final resolvedCases = _controller.resolvedCases
              .where(
                (c) =>
                    c.category == _selectedCategory &&
                    _matchesQuery(c.itemTitle, c.partnerName, c.caseNumber),
              )
              .toList(growable: false);
          final expiredList = _controller.expiredWarranties
              .where(
                (w) =>
                    w.category == _selectedCategory &&
                    _matchesQuery(w.title, w.partnerName, w.orderNumber),
              )
              .toList(growable: false);

          final productBadgeCount =
              _controller.pendingActivationWarranties
                  .where((w) => w.category == AfterSalesCategory.product)
                  .length +
              _controller.activeWarranties
                  .where((w) => w.category == AfterSalesCategory.product)
                  .length +
              _controller.activeSubmissions
                  .where((c) => c.category == AfterSalesCategory.product)
                  .length;
          final serviceBadgeCount =
              _controller.pendingActivationWarranties
                  .where((w) => w.category == AfterSalesCategory.service)
                  .length +
              _controller.activeWarranties
                  .where((w) => w.category == AfterSalesCategory.service)
                  .length +
              _controller.activeSubmissions
                  .where((c) => c.category == AfterSalesCategory.service)
                  .length;

          final needsActionCount =
              _controller.needsActionCountForCategory(_selectedCategory);
          final activeTabCount = pendingList.length + activeList.length;
          final historyCount = resolvedCases.length + expiredList.length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              _PrimaryCategoryTabBar(
                selected: _selectedCategory,
                productCount: productBadgeCount,
                serviceCount: serviceBadgeCount,
                onSelected: (cat) => setState(() => _selectedCategory = cat),
              ),
              if (needsActionCount > 0) ...[
                const SizedBox(height: AppSpacing.md),
                _NeedsActionBanner(
                  count: needsActionCount,
                  onTap: () => _jumpToNeedsAction(categorySubmissions),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              ServioTextField(
                controller: _searchController,
                hint: isProduct
                    ? 'Cari barang, toko, atau nomor klaim...'
                    : 'Cari jasa servis, mitra, atau nomor klaim...',
                prefixIcon: PhosphorIconsRegular.magnifyingGlass,
                onChanged: (_) => setState(() {}),
              ),
              if (isProduct) ...[
                const SizedBox(height: AppSpacing.sm),
                _ReturnEligibilityLinkRow(
                  onTap: () =>
                      Navigator.of(context).pushNamed(RouteNames.returnsNew),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              _SubTabSelectorRow(
                tabs: [
                  _SubTabSpec(
                    key: const ValueKey('warranty_subtab_active'),
                    label: 'Garansi Aktif',
                    count: activeTabCount,
                  ),
                  _SubTabSpec(
                    key: const ValueKey('warranty_subtab_solution'),
                    label: isProduct ? 'Retur & Tukar' : 'Perbaikan Ulang',
                    count: solutionItems.length,
                  ),
                  _SubTabSpec(
                    key: const ValueKey('warranty_subtab_refund'),
                    label: 'Refund Dana',
                    count: refundItems.length,
                  ),
                  _SubTabSpec(
                    key: const ValueKey('warranty_subtab_history'),
                    label: 'Riwayat',
                    count: historyCount,
                  ),
                ],
                selectedIndex: _activeTab,
                onSelected: (idx) => setState(() => _activeTab = idx),
              ),
              if (_activeTab == 3) ...[
                const SizedBox(height: AppSpacing.sm),
                _HistoryFilterRow(
                  selected: _historyFilter,
                  onSelected: (f) => setState(() => _historyFilter = f),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              if (_activeTab == 0)
                ..._buildActiveTab(pendingList, activeList)
              else if (_activeTab == 1)
                ..._buildClaimsList(
                  solutionItems,
                  emptyTitle: isProduct
                      ? 'Belum Ada Retur atau Tukar Unit'
                      : 'Belum Ada Perbaikan Ulang',
                  emptyMessage: isProduct
                      ? 'Pengajuan retur atau tukar unit baru yang aktif tampil di sini.'
                      : 'Jadwal perbaikan ulang teknisi yang aktif tampil di sini.',
                )
              else if (_activeTab == 2)
                ..._buildClaimsList(
                  refundItems,
                  emptyTitle: 'Belum Ada Pengajuan Refund',
                  emptyMessage:
                      'Pengajuan pengembalian dana ke S-Pay yang berjalan tampil di sini.',
                )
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
          message: 'Sertifikat garansi pesanan selesai Anda akan tampil di sini.',
          icon: PhosphorIconsRegular.shieldCheck,
        ),
      ];
    }
    return [
      for (final w in pendingItems) ...[
        PendingActivationWarrantyCard(
          warranty: w,
          onOpenDetail: () => _openDetail(w.id),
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
          onOpenDetail: () => _openDetail(w.id),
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

  List<Widget> _buildClaimsList(
    List<WarrantyClaimCaseModel> items, {
    required String emptyTitle,
    required String emptyMessage,
  }) {
    if (items.isEmpty) {
      return [
        EmptyStateView(
          title: emptyTitle,
          message: emptyMessage,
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
          onOpenDetail: () => _openDetail(w.id),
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
      onEscalate: () async {
        if (c.status == AfterSalesMainStatus.rejected) {
          WarrantyDecisionSheets.showReportIssue(
            context,
            controller: _controller,
            claimCase: c,
          );
          return;
        }
        if (_controller.hasRemoteSupport) {
          await _controller.escalateOrReportRejectedClaimRemote(
            c.id,
            reason: 'Keterlambatan respon mitra melewati 72 jam.',
          );
          if (!mounted) return;
        } else {
          _controller.escalateOverdueClaim(c.id);
        }
        FloatingToast.show(
          context,
          message: 'Klaim ${c.caseNumber} dilaporkan ke Dukungan Servio.',
          type: ToastType.warning,
        );
      },
      onAcceptProposal: () async {
        if (_controller.hasRemoteSupport) {
          await _controller.decideSolutionProposalRemote(c.id, accept: true);
          if (!mounted) return;
        } else {
          _controller.decideSolutionProposal(c.id, accept: true);
        }
        FloatingToast.show(
          context,
          message: 'Solusi alternatif ${c.caseNumber} disetujui.',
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
      onConfirmReplacement: () async {
        final done = _controller.hasRemoteSupport
            ? await _controller.confirmCaseCompletionRemote(c.id)
            : _controller.confirmReplacementReceived(c.id);
        if (!mounted || done == null) return;
        FloatingToast.show(
          context,
          message: 'Unit pengganti ${done.caseNumber} dikonfirmasi diterima.',
          type: ToastType.success,
        );
      },
    );
  }
}

class _PrimaryCategoryTabBar extends StatelessWidget {
  const _PrimaryCategoryTabBar({
    required this.selected,
    required this.productCount,
    required this.serviceCount,
    required this.onSelected,
  });

  final AfterSalesCategory selected;
  final int productCount;
  final int serviceCount;
  final ValueChanged<AfterSalesCategory> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _TopTabButton(
              key: const ValueKey('warranty_top_tab_product'),
              icon: PhosphorIconsBold.package,
              label: 'Garansi Barang',
              count: productCount,
              isSelected: selected == AfterSalesCategory.product,
              onTap: () => onSelected(AfterSalesCategory.product),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _TopTabButton(
              key: const ValueKey('warranty_top_tab_service'),
              icon: PhosphorIconsBold.wrench,
              label: 'Garansi Jasa',
              count: serviceCount,
              isSelected: selected == AfterSalesCategory.service,
              onTap: () => onSelected(AfterSalesCategory.service),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopTabButton extends StatelessWidget {
  const _TopTabButton({
    super.key,
    required this.icon,
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.xsAll,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: isSelected ? colors.surfaceCard : Colors.transparent,
          borderRadius: AppRadius.xsAll,
          border: Border.all(
            color: isSelected
                ? colors.primary.withValues(alpha: 0.35)
                : Colors.transparent,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? colors.primaryBright : colors.textMuted,
            ),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.caption.copyWith(
                  color: isSelected ? colors.primaryBright : colors.textSecondary,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: AppSpacing.xs),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isSelected ? colors.primary : colors.border,
                  borderRadius: AppRadius.pillAll,
                ),
                child: Text(
                  '$count',
                  style: AppTypography.tabularStyle(
                    textTheme.microLabel.copyWith(
                      color: isSelected
                          ? ServioColorTokens.onPrimary
                          : colors.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NeedsActionBanner extends StatelessWidget {
  const _NeedsActionBanner({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return InkWell(
      key: const ValueKey('warranty_needs_action_banner'),
      onTap: onTap,
      borderRadius: AppRadius.inputAll,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: colors.warningSubtle,
          borderRadius: AppRadius.inputAll,
          border: Border.all(color: colors.warning.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            Icon(
              PhosphorIconsFill.warningCircle,
              size: 18,
              color: colors.warning,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Butuh Respon Anda',
                    style: textTheme.caption.copyWith(
                      color: colors.warning,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '$count pengajuan menunggu konfirmasi atau resi dari Anda',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.microLabel.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Icon(
              PhosphorIconsBold.caretRight,
              size: 16,
              color: colors.warning,
            ),
          ],
        ),
      ),
    );
  }
}

class _ReturnEligibilityLinkRow extends StatelessWidget {
  const _ReturnEligibilityLinkRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.inputAll,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: colors.surfaceSoft,
          borderRadius: AppRadius.inputAll,
          border: Border.all(color: colors.border),
        ),
        child: Row(
          children: [
            Icon(
              PhosphorIconsRegular.clipboardText,
              size: 18,
              color: colors.primaryBright,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Cek Kelayakan Retur',
                style: textTheme.caption.copyWith(
                  color: colors.primaryBright,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const StatusBadge(
              label: 'Panduan Retur',
              tone: StatusBadgeTone.info,
              compact: true,
            ),
            const SizedBox(width: AppSpacing.xs),
            Icon(
              PhosphorIconsBold.caretRight,
              size: 14,
              color: colors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class _SubTabSpec {
  const _SubTabSpec({
    required this.key,
    required this.label,
    required this.count,
  });

  final Key key;
  final String label;
  final int count;
}

class _SubTabSelectorRow extends StatelessWidget {
  const _SubTabSelectorRow({
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<_SubTabSpec> tabs;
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
          for (var i = 0; i < tabs.length; i++) ...[
            InkWell(
              key: tabs[i].key,
              onTap: () => onSelected(i),
              borderRadius: AppRadius.pillAll,
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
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
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tabs[i].label,
                      style: textTheme.caption.copyWith(
                        color: i == selectedIndex
                            ? ServioColorTokens.onPrimary
                            : colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (tabs[i].count > 0) ...[
                      const SizedBox(width: AppSpacing.xs),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: i == selectedIndex
                              ? ServioColorTokens.onPrimary.withValues(alpha: 0.22)
                              : colors.surfaceSoft,
                          borderRadius: AppRadius.pillAll,
                        ),
                        child: Text(
                          '${tabs[i].count}',
                          style: AppTypography.tabularStyle(
                            textTheme.microLabel.copyWith(
                              color: i == selectedIndex
                                  ? ServioColorTokens.onPrimary
                                  : colors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (i < tabs.length - 1) const SizedBox(width: AppSpacing.xs),
          ],
        ],
      ),
    );
  }
}

class _HistoryFilterRow extends StatelessWidget {
  const _HistoryFilterRow({required this.selected, required this.onSelected});

  final WarrantyHistoryFilter selected;
  final ValueChanged<WarrantyHistoryFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final filter in WarrantyHistoryFilter.values) ...[
            InkWell(
              onTap: () => onSelected(filter),
              borderRadius: AppRadius.pillAll,
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: filter == selected
                      ? colors.skyLight
                      : colors.surfaceSoft,
                  borderRadius: AppRadius.pillAll,
                  border: Border.all(
                    color: filter == selected
                        ? colors.primaryBright
                        : colors.border,
                  ),
                ),
                child: Text(
                  filter.labelId,
                  style: textTheme.caption.copyWith(
                    color: filter == selected
                        ? colors.primaryBright
                        : colors.textSecondary,
                    fontWeight: filter == selected
                        ? FontWeight.w700
                        : FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
        ],
      ),
    );
  }
}
