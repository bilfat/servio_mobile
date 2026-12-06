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

/// Guest-accessible Support Hub 24/7 (`/support`, `CUST-27`).
class SupportHubScreen extends StatefulWidget {
  const SupportHubScreen({super.key});

  @override
  State<SupportHubScreen> createState() => _SupportHubScreenState();
}

class _SupportHubScreenState extends State<SupportHubScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCat = 'ALL';

  static const _categories = [
    ('ALL', 'Semua'),
    ('WARRANTY', 'Garansi'),
    ('ESCROW', 'Escrow'),
    ('SERVICE', 'Layanan'),
    ('PARTS', 'Sparepart'),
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
      title: 'Pusat Bantuan 24/7',
      subtitle: 'Temukan jawaban cepat atau hubungi tim dukungan Servio',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        children: [
          ServioTextField(
            controller: _searchController,
            hint: 'Cari topik bantuan atau FAQ...',
            prefixIcon: PhosphorIconsRegular.magnifyingGlass,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final cat in _categories)
                ChoiceChip(
                  label: Text(cat.$2),
                  selected: _selectedCat == cat.$1,
                  onSelected: (_) => setState(() => _selectedCat = cat.$1),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          for (final faq in faqs.take(4)) ...[
            GlassContainer(
              tier: GlassTier.solid,
              borderRadius: AppRadius.inputAll,
              child: ExpansionTile(
                title: Text(
                  faq.question,
                  style: textTheme.bodyPrimary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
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
          Text(
            'Saluran Bantuan Lainnya',
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              ServioButton.primary(
                key: const ValueKey('support_channel_chat'),
                label: 'Live Chat Bantuan',
                icon: PhosphorIconsBold.chatCircleDots,
                isExpanded: false,
                onPressed: () =>
                    Navigator.of(context).pushNamed(RouteNames.chat),
              ),
              ServioButton.secondary(
                label: 'Kirim Tiket Bantuan',
                icon: PhosphorIconsBold.envelopeSimple,
                isExpanded: false,
                onPressed: () =>
                    Navigator.of(context).pushNamed(RouteNames.contact),
              ),
              ServioButton.outline(
                key: const ValueKey('support_channel_mediation'),
                label: 'Pusat Mediasi & Sengketa',
                icon: PhosphorIconsRegular.scales,
                isExpanded: false,
                onPressed: () => Navigator.of(
                  context,
                ).pushNamed(RouteNames.complaintDetail('disp-901')),
              ),
              ServioButton.outline(
                key: const ValueKey('support_channel_call'),
                label: 'Call Center 1500-789',
                icon: PhosphorIconsRegular.phoneCall,
                isExpanded: false,
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (dialogCtx) => AlertDialog(
                    title: const Text('Hubungi Call Center 1500-789'),
                    content: const Text(
                      'Layanan telepon resmi SERVIO beroperasi Senin-Sabtu 08:00-20:00 WIB.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(dialogCtx).pop(),
                        child: const Text('Tutup'),
                      ),
                    ],
                  ),
                ),
              ),
              ServioButton.outline(
                label: 'Lihat Semua FAQ',
                isExpanded: false,
                onPressed: () =>
                    Navigator.of(context).pushNamed(RouteNames.faq),
              ),
              ServioButton.outline(
                label: 'Cara Kerja SOP',
                isExpanded: false,
                onPressed: () =>
                    Navigator.of(context).pushNamed(RouteNames.howItWorks),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
