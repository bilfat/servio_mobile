import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';

/// Full-focus scaffold for screens where the floating bottom bar is hidden (`navigasi-menu.md` 3).
class FocusedPageScaffold extends StatelessWidget {
  const FocusedPageScaffold({
    super.key,
    required this.title,
    required this.body,
    this.subtitle,
    this.actions,
    this.bottomBar,
    this.onBack,
    this.showBackButton = true,
    this.backgroundColor,
    this.floatingActionButton,
  });

  final String title;
  final Widget body;
  final String? subtitle;
  final List<Widget>? actions;
  final Widget? bottomBar;
  final VoidCallback? onBack;
  final bool showBackButton;
  final Color? backgroundColor;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return Scaffold(
      backgroundColor: backgroundColor ?? colors.pageCanvas(context.isDarkMode),
      floatingActionButton: floatingActionButton,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: showBackButton
            ? IconButton(
                onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                tooltip: 'Kembali',
                icon: Icon(
                  PhosphorIconsRegular.arrowLeft,
                  size: 22,
                  color: colors.textPrimary,
                ),
              )
            : null,
        titleSpacing: showBackButton ? AppSpacing.xs : AppSpacing.lg,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.servioText.h2.copyWith(color: colors.textPrimary),
            ),
            if (subtitle != null)
              Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.servioText.caption.copyWith(
                  color: colors.textSecondary,
                ),
              ),
          ],
        ),
        actions: actions,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: colors.border),
        ),
      ),
      body: body,
      bottomNavigationBar: bottomBar != null
          ? Container(
              decoration: BoxDecoration(
                color: colors.surfaceCard,
                border: Border(top: BorderSide(color: colors.border)),
              ),
              child: SafeArea(top: false, child: bottomBar!),
            )
          : null,
    );
  }
}
