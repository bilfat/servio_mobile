import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/mock/mock_auth_users.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../models/app_user.dart';

/// Quick 1-tap demo role switcher card for prototype Customer and Worker testing.
class DemoRoleQuickAccess extends StatefulWidget {
  const DemoRoleQuickAccess({
    super.key,
    required this.onSelectRole,
    this.isLoading = false,
  });

  final ValueChanged<ServioRole> onSelectRole;
  final bool isLoading;

  @override
  State<DemoRoleQuickAccess> createState() => _DemoRoleQuickAccessState();
}

class _DemoRoleQuickAccessState extends State<DemoRoleQuickAccess> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return GlassContainer(
      tier: GlassTier.solid,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                children: [
                  Icon(
                    PhosphorIconsRegular.lightning,
                    size: 18,
                    color: colors.primaryBright,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Akses Cepat Demo (Prototipe)',
                      style: context.servioText.caption.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(
                    _expanded
                        ? PhosphorIconsRegular.caretUp
                        : PhosphorIconsRegular.caretDown,
                    size: 16,
                    color: colors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          if (_expanded) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Uji langsung alur Pelanggan (${MockAuthUsers.demoCustomerEmail}) '
              'atau Teknisi (${MockAuthUsers.demoWorkerEmail}).',
              style: context.servioText.caption.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ServioButton.outline(
              label: 'Masuk sebagai Pelanggan Demo',
              icon: PhosphorIconsRegular.user,
              isLoading: widget.isLoading,
              onPressed: widget.isLoading
                  ? null
                  : () => widget.onSelectRole(ServioRole.customer),
            ),
            const SizedBox(height: AppSpacing.sm),
            ServioButton.outline(
              label: 'Masuk sebagai Teknisi Demo',
              icon: PhosphorIconsRegular.wrench,
              isLoading: widget.isLoading,
              onPressed: widget.isLoading
                  ? null
                  : () => widget.onSelectRole(ServioRole.worker),
            ),
          ],
        ],
      ),
    );
  }
}
