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
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/after_sales_controller.dart';
import '../models/after_sales_models.dart';
import '../widgets/return_shipping_form_sheet.dart';
import '../widgets/warranty_claim_sheet.dart';
import '../widgets/warranty_decision_sheets.dart';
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

  @override
  Widget build(BuildContext context) {
    return FocusedPageScaffold(
      title: 'Pusat Garansi & Klaim',
      subtitle: 'Pantau masa aktif garansi, retur, dan SLA 72 jam',
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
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
          final history = _controller.historyWarranties
              .where((w) {
                if (_categoryFilter != null && w.category != _categoryFilter) {
                  return false;
                }
                if (_historyFilter == WarrantyHistoryFilter.claimed &&
                    !w.hasClaimHistory) {
                  return false;
                }
                if (_historyFilter == WarrantyHistoryFilter.expired &&
                    w.isActive) {
                  return false;
                }
                return _matchesQuery(w.title, w.partnerName, w.orderNumber);
              })
              .toList(growable: false);

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              _KpiSection(
                activeCount: _controller.activeWarranties.length,
                submissionsCount: _controller.activeSubmissions.length,
                needsActionCount: _controller.needsActionCount,
                historyCount: _controller.historyWarranties.length,
                onTapKpi: (tabIdx) => setState(() => _activeTab = tabIdx),
              ),
              const SizedBox(height: AppSpacing.md),
              ServioButton.outline(
                label: 'Cek Kelayakan Retur',
                icon: PhosphorIconsRegular.clipboardText,
                onPressed: () =>
                    Navigator.of(context).pushNamed(RouteNames.returnsNew),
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
                labels: const ['Garansi Aktif', 'Sedang Diajukan', 'Riwayat Garansi'],
                selectedIndex: _activeTab,
                onSelected: (idx) => setState(() => _activeTab = idx),
              ),
              const SizedBox(height: AppSpacing.sm),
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
                  selectedIndex: WarrantyHistoryFilter.values.indexOf(_historyFilter),
                  onSelected: (idx) => setState(
                    () => _historyFilter = WarrantyHistoryFilter.values[idx],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              if (_activeTab == 0)
                ..._buildActiveTab(activeList)
              else if (_activeTab == 1)
                ..._buildSubmissionsTab(submissions)
              else
                ..._buildHistoryTab(history),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _buildActiveTab(List<WarrantyCardModel> items) {
    if (items.isEmpty) {
      return const [
        EmptyStateView(
          title: 'Tidak Ada Garansi Aktif',
          message: 'Sertifikat garansi order selesai Anda akan tampil di sini.',
          icon: PhosphorIconsRegular.shieldCheck,
        ),
      ];
    }
    return [
      for (final w in items) ...[
        _ActiveWarrantyCard(
          warranty: w,
          onChat: () {
            if (widget.onOpenChatPartner != null) {
              widget.onOpenChatPartner!(w);
            } else {
              Navigator.of(context).pushNamed(RouteNames.chat);
            }
          },
          onCertificate: () =>
              WarrantyDecisionSheets.showCertificate(context, warranty: w),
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
          message: 'Klaim garansi atau retur yang sedang diproses akan muncul di sini.',
          icon: PhosphorIconsRegular.clockCountdown,
        ),
      ];
    }
    return [
      for (final c in items) ...[
        () {
          final linkedReturn = _controller.findReturnForCase(c);
          return _SubmissionCaseCard(
            claimCase: c,
            onOpenDetail: () => _openDetail(c.id),
            onOpenReturnDetail: linkedReturn != null
                ? () => Navigator.of(
                    context,
                  ).pushNamed(RouteNames.returnDetail(linkedReturn.id))
                : null,
            onEscalate: () {
              _controller.escalateOverdueClaim(c.id);
              FloatingToast.show(
                context,
                message:
                    'Klaim ${c.caseNumber} dieskalasikan ke Dukungan Servio.',
                type: ToastType.warning,
              );
            },
            onDecideProposal: () => WarrantyDecisionSheets.showSolutionDecision(
              context,
              controller: _controller,
              claimCase: c,
            ),
            onFillShipping: () => ReturnShippingFormSheet.show(
              context,
              controller: _controller,
              claimCase: c,
            ),
          );
        }(),
        const SizedBox(height: AppSpacing.md),
      ],
    ];
  }

  List<Widget> _buildHistoryTab(List<WarrantyCardModel> items) {
    if (items.isEmpty) {
      return const [
        EmptyStateView(
          title: 'Riwayat Garansi Kosong',
          message: 'Garansi yang telah selesai diklaim atau berakhir tampil di sini.',
          icon: PhosphorIconsRegular.archive,
        ),
      ];
    }
    return [
      for (final w in items) ...[
        _ActiveWarrantyCard(
          warranty: w,
          isHistory: true,
          onChat: () => Navigator.of(context).pushNamed(RouteNames.chat),
          onCertificate: () =>
              WarrantyDecisionSheets.showCertificate(context, warranty: w),
          onOpenCase: w.hasClaimHistory ? () => _openDetail(w.id) : null,
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    ];
  }
}

class _KpiSection extends StatelessWidget {
  const _KpiSection({
    required this.activeCount,
    required this.submissionsCount,
    required this.needsActionCount,
    required this.historyCount,
    required this.onTapKpi,
  });

  final int activeCount;
  final int submissionsCount;
  final int needsActionCount;
  final int historyCount;
  final ValueChanged<int> onTapKpi;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        _KpiChip(label: 'Garansi Aktif', count: activeCount, onTap: () => onTapKpi(0)),
        _KpiChip(label: 'Pengajuan Berjalan', count: submissionsCount, onTap: () => onTapKpi(1)),
        _KpiChip(label: 'Butuh Respon Anda', count: needsActionCount, onTap: () => onTapKpi(1)),
        _KpiChip(label: 'Riwayat Garansi', count: historyCount, onTap: () => onTapKpi(2)),
      ],
    );
  }
}

class _KpiChip extends StatelessWidget {
  const _KpiChip({required this.label, required this.count, required this.onTap});

  final String label;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.inputAll,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: colors.surfaceCard,
          borderRadius: AppRadius.inputAll,
          border: Border.all(color: colors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$count',
              style: AppTypography.tabularStyle(
                textTheme.h3.copyWith(color: colors.primaryBright),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: textTheme.microLabel.copyWith(color: colors.textSecondary),
            ),
          ],
        ),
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

class _ActiveWarrantyCard extends StatelessWidget {
  const _ActiveWarrantyCard({
    required this.warranty,
    required this.onChat,
    required this.onCertificate,
    this.onClaim,
    this.onOpenCase,
    this.isHistory = false,
  });

  final WarrantyCardModel warranty;
  final VoidCallback onChat;
  final VoidCallback onCertificate;
  final VoidCallback? onClaim;
  final VoidCallback? onOpenCase;
  final bool isHistory;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Text(
                  '${warranty.orderNumber} · ${warranty.category.labelId}',
                  style: textTheme.microLabel.copyWith(color: colors.textMuted),
                ),
                StatusBadge(
                  label: isHistory
                      ? (warranty.hasClaimHistory ? 'Sudah Diklaim' : 'Kedaluwarsa')
                      : warranty.validUntilLabel,
                  tone: isHistory ? StatusBadgeTone.neutral : StatusBadgeTone.success,
                  compact: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            warranty.title,
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${warranty.partnerName}${warranty.quantity > 1 ? ' · Qty ${warranty.quantity}' : ''}',
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              ServioButton.outline(
                label: 'Chat Mitra',
                icon: PhosphorIconsRegular.chatCircle,
                isExpanded: false,
                onPressed: onChat,
              ),
              ServioButton.outline(
                label: 'Lihat Sertifikat',
                icon: PhosphorIconsRegular.certificate,
                isExpanded: false,
                onPressed: onCertificate,
              ),
            ],
          ),
          if (onClaim != null) ...[
            const SizedBox(height: AppSpacing.sm),
            ServioButton.primary(
              label: 'Ajukan Klaim Garansi',
              icon: PhosphorIconsBold.shieldPlus,
              onPressed: onClaim,
            ),
          ],
          if (onOpenCase != null) ...[
            const SizedBox(height: AppSpacing.sm),
            ServioButton.secondary(
              label: 'Lihat Detail Klaim',
              onPressed: onOpenCase,
            ),
          ],
        ],
      ),
    );
  }
}

class _SubmissionCaseCard extends StatelessWidget {
  const _SubmissionCaseCard({
    required this.claimCase,
    required this.onOpenDetail,
    required this.onEscalate,
    required this.onDecideProposal,
    required this.onFillShipping,
    this.onOpenReturnDetail,
  });

  final WarrantyClaimCaseModel claimCase;
  final VoidCallback onOpenDetail;
  final VoidCallback onEscalate;
  final VoidCallback onDecideProposal;
  final VoidCallback onFillShipping;
  final VoidCallback? onOpenReturnDetail;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final doneCount = claimCase.timelineSteps.where((s) => s.isCompleted).length;
    final totalCount = claimCase.timelineSteps.isEmpty ? 4 : claimCase.timelineSteps.length;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Text(
                  claimCase.caseNumber,
                  style: textTheme.caption.copyWith(
                    color: colors.primaryBright,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                StatusBadge(
                  label: claimCase.status.labelId,
                  tone: claimCase.isSlaOverdue
                      ? StatusBadgeTone.error
                      : StatusBadgeTone.info,
                  compact: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            claimCase.itemTitle,
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${claimCase.chosenSolution.labelId} · ${claimCase.slaCountdownLabel}',
            style: textTheme.caption.copyWith(
              color: claimCase.isSlaOverdue ? colors.error : colors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          LinearProgressIndicator(value: doneCount / totalCount),
          const SizedBox(height: AppSpacing.md),
          if (claimCase.isSlaOverdue && !claimCase.escalatedToSupport) ...[
            ServioButton.secondary(
              label: 'Laporkan ke Dukungan',
              icon: PhosphorIconsBold.warningCircle,
              onPressed: onEscalate,
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          if (claimCase.status == AfterSalesMainStatus.awaitingCustomerConsent &&
              claimCase.proposal != null) ...[
            ServioButton.primary(
              label: 'Tanggapi Tawaran Solusi',
              onPressed: onDecideProposal,
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          if (claimCase.status == AfterSalesMainStatus.awaitingReturn) ...[
            ServioButton.primary(
              label: 'Isi Data & Resi Retur Fisik',
              onPressed: onFillShipping,
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          if (onOpenReturnDetail != null) ...[
            ServioButton.outline(
              label: 'Detail Pengembalian',
              icon: PhosphorIconsRegular.package,
              onPressed: onOpenReturnDetail,
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          ServioButton.outline(
            label: 'Lihat Detail & Timeline',
            onPressed: onOpenDetail,
          ),
        ],
      ),
    );
  }
}
