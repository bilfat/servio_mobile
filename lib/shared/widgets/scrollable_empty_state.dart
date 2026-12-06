import 'package:flutter/material.dart';

import 'empty_state_view.dart';

/// Scroll-safe [EmptyStateView] wrapper that centers in tall viewports and
/// scrolls without overflow in constrained heights (e.g. 600px test viewports
/// or open soft keyboards).
class ScrollableEmptyState extends StatelessWidget {
  const ScrollableEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon,
    this.actionLabel,
    this.onAction,
    this.padding = EdgeInsets.zero,
  });

  final String title;
  final String message;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: padding,
              child: EmptyStateView(
                title: title,
                message: message,
                icon: icon,
                actionLabel: actionLabel,
                onAction: onAction,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
