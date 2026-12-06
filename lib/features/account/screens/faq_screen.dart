import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/mock/mock_account_features.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';

/// Public FAQ screen with 6 filter pills, 4 protection pillars, 3 claim steps & 12 FAQs (`/faq`, `CUST-27`).
class FaqScreen extends StatefulWidget {
  const FaqScreen({super.key});

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCat = 'ALL';

  static const _pills = [
    ('ALL', 'Semua'),
    ('WARRANTY', 'Garansi'),
    ('ESCROW', 'Escrow'),
    ('SERVICE', 'Layanan'),
    ('PARTS', 'Sparepart'),
    ('PARTNERS', 'Mitra'),
  ];

  static const _pillars = [
    'Escrow Aman',
    'Diagnosa Transparan',
    'Garansi Resmi',
    'SLA 72 Jam',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final q = _searchController.text.trim().toLowerCase();
    final faqs = MockAccountFeatures.createFaqItems().where((f) {
      if (_selectedCat != 'ALL' && f.categoryCode != _selectedCat) return false;
      if (q.isEmpty) return true;
      return f.question.toLowerCase().contains(q) ||
          f.answer.toLowerCase().contains(q);
    }).toList(growable: false);

    return FocusedPageScaffold(
      title: 'Pertanyaan Umum (FAQ)',
      subtitle: 'Pilar perlindungan konsumen, klaim garansi & aturan platform',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final p in _pillars)
                StatusBadge(
                  label: p,
                  tone: StatusBadgeTone.info,
                  icon: PhosphorIconsFill.shieldCheck,
                  compact: true,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          GlassContainer(
            tier: GlassTier.solid,
            borderRadius: AppRadius.cardAll,
            padding: AppSpacing.cardPadding,
            child: Text(
              '3 Langkah Klaim Garansi: 1) Ajukan Klaim & Bukti di Pusat Garansi · '
              '2) Tinjauan Mitra maks 72 jam · 3) Perbaikan Ulang / Tukar Unit / Refund S-Pay.',
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ServioTextField(
            controller: _searchController,
            hint: 'Cari pertanyaan FAQ...',
            prefixIcon: PhosphorIconsRegular.magnifyingGlass,
            onChanged: (_) => setState(() {}),
          ),
          if (_searchController.text.isNotEmpty || _selectedCat != 'ALL') ...[
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: const ValueKey('faq_reset_filter_btn'),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _selectedCat = 'ALL');
                },
                icon: const Icon(PhosphorIconsRegular.arrowCounterClockwise, size: 16),
                label: const Text('Reset Filter'),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final pill in _pills)
                ChoiceChip(
                  label: Text(pill.$2),
                  selected: _selectedCat == pill.$1,
                  onSelected: (_) => setState(() => _selectedCat = pill.$1),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (faqs.isEmpty)
            GlassContainer(
              tier: GlassTier.solid,
              borderRadius: AppRadius.cardAll,
              padding: AppSpacing.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Tidak ada pertanyaan yang cocok.',
                    style: textTheme.bodyPrimary.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ServioButton.outline(
                    label: 'Reset Filter FAQ',
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _selectedCat = 'ALL');
                    },
                  ),
                ],
              ),
            )
          else
            for (final faq in faqs) ...[
              GlassContainer(
                tier: GlassTier.solid,
                borderRadius: AppRadius.inputAll,
                child: ExpansionTile(
                  title: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StatusBadge(
                        label: faq.categoryLabel,
                        tone: StatusBadgeTone.info,
                        compact: true,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        faq.question,
                        style: textTheme.bodyPrimary.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  children: [
                    Text(
                      faq.answer,
                      style: textTheme.bodySecondary.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          const SizedBox(height: AppSpacing.md),
          GlassContainer(
            key: const ValueKey('faq_contact_cta_banner'),
            tier: GlassTier.solid,
            borderRadius: AppRadius.cardAll,
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Masih butuh bantuan lebih lanjut?',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Kirim tiket kendala atau terhubung langsung dengan tim support SERVIO.',
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ServioButton.primary(
                  label: 'Hubungi Kami',
                  icon: PhosphorIconsBold.headset,
                  onPressed: () =>
                      Navigator.of(context).pushNamed(RouteNames.contact),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
