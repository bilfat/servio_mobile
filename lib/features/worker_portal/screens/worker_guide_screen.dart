import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/mock/mock_worker_sop_guide.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/worker_portal_enums.dart';
import '../widgets/sop_step_accordion_card.dart';

/// Four-Tab Worker SOP Pocket Book & Authority Limits (`/worker/guide`, `WORK-05`).
class WorkerGuideScreen extends StatefulWidget {
  const WorkerGuideScreen({super.key});

  @override
  State<WorkerGuideScreen> createState() => _WorkerGuideScreenState();
}

class _WorkerGuideScreenState extends State<WorkerGuideScreen> {
  final TextEditingController _searchController = TextEditingController();
  WorkerGuideTab _activeTab = WorkerGuideTab.steps;
  final Set<int> _expandedSteps = <int>{1};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return FocusedPageScaffold(
      title: 'Buku Saku Panduan SOP',
      subtitle: 'v2.6 Locked Flow · Standar Layanan Teknisi',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        children: [
          GlassContainer(
            tier: GlassTier.solid,
            borderRadius: AppRadius.cardAll,
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const StatusBadge(
                  label: 'v2.6 Locked Flow · 8 Node Siklus',
                  tone: StatusBadgeTone.primary,
                  compact: true,
                ),
                const SizedBox(height: AppSpacing.sm),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (var i = 0; i < MockWorkerSopGuide.flowNodes.length; i++) ...[
                        StatusBadge(
                          label: '${i + 1}. ${MockWorkerSopGuide.flowNodes[i]}',
                          tone: StatusBadgeTone.neutral,
                          compact: true,
                        ),
                        if (i < MockWorkerSopGuide.flowNodes.length - 1)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xs,
                            ),
                            child: Icon(
                              PhosphorIconsRegular.arrowRight,
                              size: 14,
                              color: colors.primaryBright,
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final tab in WorkerGuideTab.values) ...[
                  ChoiceChip(
                    label: Text(tab.labelId),
                    selected: _activeTab == tab,
                    onSelected: (_) => setState(() => _activeTab = tab),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          switch (_activeTab) {
            WorkerGuideTab.steps => _buildStepsTab(colors, textTheme),
            WorkerGuideTab.roleLock => _buildRoleLockTab(colors, textTheme),
            WorkerGuideTab.costMaterial => _buildCostMaterialTab(
              colors,
              textTheme,
            ),
            WorkerGuideTab.postService => _buildPostServiceTab(colors, textTheme),
          },
        ],
      ),
    );
  }

  Widget _buildStepsTab(ServioColorTokens colors, TextTheme textTheme) {
    final q = _searchController.text.trim().toLowerCase();
    final steps = MockWorkerSopGuide.sopSteps
        .where(
          (s) =>
              q.isEmpty ||
              s.title.toLowerCase().contains(q) ||
              s.purpose.toLowerCase().contains(q) ||
              s.absoluteRule.toLowerCase().contains(q),
        )
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ServioTextField(
          key: const Key('guide_sop_search_field'),
          controller: _searchController,
          hint: 'Cari langkah SOP, aturan mutlak, atau tips...',
          prefixIcon: PhosphorIconsRegular.magnifyingGlass,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            ServioButton.outline(
              label: 'Buka Semua',
              isExpanded: false,
              onPressed: () => setState(() {
                _expandedSteps.addAll(
                  MockWorkerSopGuide.sopSteps.map((s) => s.stepNumber),
                );
              }),
            ),
            ServioButton.outline(
              label: 'Tutup Semua',
              isExpanded: false,
              onPressed: () => setState(() => _expandedSteps.clear()),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        for (final step in steps) ...[
          SopStepAccordionCard(
            step: step,
            expanded: _expandedSteps.contains(step.stepNumber),
            onToggle: () => setState(() {
              if (!_expandedSteps.add(step.stepNumber)) {
                _expandedSteps.remove(step.stepNumber);
              }
            }),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }

  Widget _buildRoleLockTab(ServioColorTokens colors, TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassContainer(
          tier: GlassTier.solid,
          borderRadius: AppRadius.cardAll,
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const StatusBadge(
                label: '10 HAK & WEWENANG SAH (BOLEH)',
                tone: StatusBadgeTone.success,
                compact: true,
              ),
              const SizedBox(height: AppSpacing.sm),
              for (var i = 0; i < MockWorkerSopGuide.workerRights.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Text(
                    '${i + 1}. ${MockWorkerSopGuide.workerRights[i]}',
                    style: textTheme.caption.copyWith(color: colors.textPrimary),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        GlassContainer(
          tier: GlassTier.solid,
          borderRadius: AppRadius.cardAll,
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const StatusBadge(
                label: '10 LARANGAN MUTLAK TEKNISI (TIDAK BOLEH)',
                tone: StatusBadgeTone.error,
                compact: true,
              ),
              const SizedBox(height: AppSpacing.sm),
              for (var i = 0;
                  i < MockWorkerSopGuide.workerProhibitions.length;
                  i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Text(
                    '${i + 1}. ${MockWorkerSopGuide.workerProhibitions[i]}',
                    style: textTheme.caption.copyWith(color: colors.textPrimary),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCostMaterialTab(
    ServioColorTokens colors,
    TextTheme textTheme,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassContainer(
          tier: GlassTier.solid,
          borderRadius: AppRadius.cardAll,
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const StatusBadge(
                label: 'Customer as Exclusive Approval Owner',
                tone: StatusBadgeTone.warning,
                compact: true,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Seluruh perubahan harga/material wajib disetujui pelanggan via IN_PERSON consent atau aplikasi REMOTE. Pembelian wajib yang ditolak atau stok kosong memicu MANDATORY_PART_BLOCKED dengan opsi jadwal ulang Rp 0.',
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final src in MockWorkerSopGuide.sparepartSources) ...[
          GlassContainer(
            tier: GlassTier.solid,
            borderRadius: AppRadius.cardAll,
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  src.title,
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  src.summary,
                  style: textTheme.caption.copyWith(color: colors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }

  Widget _buildPostServiceTab(
    ServioColorTokens colors,
    TextTheme textTheme,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final card in MockWorkerSopGuide.postServiceCards) ...[
          GlassContainer(
            tier: GlassTier.solid,
            borderRadius: AppRadius.cardAll,
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  card.title,
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  card.detail,
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}
