import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum AppStatusType {
  scheduled, confirmed, completed, cancelled, pending, inProgress,
  paid, unpaid, partiallyPaid, overdue, active, inactive, draft,
  rejected, refunded, lowStock, outOfStock,
}

class AppStatusBadge extends StatelessWidget {
  final AppStatusType status;
  final String? label;
  final bool showDot;
  final double fontSize;
  final EdgeInsetsGeometry padding;
  const AppStatusBadge({
    super.key, required this.status, this.label, this.showDot = true,
    this.fontSize = 11, this.padding = const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
  });

  Color _color() => switch (status) {
    AppStatusType.completed || AppStatusType.paid || AppStatusType.active => AppColors.success,
    AppStatusType.confirmed || AppStatusType.scheduled || AppStatusType.inProgress => AppColors.info,
    AppStatusType.pending || AppStatusType.partiallyPaid || AppStatusType.lowStock || AppStatusType.draft => AppColors.warning,
    AppStatusType.cancelled || AppStatusType.rejected || AppStatusType.overdue || AppStatusType.outOfStock => AppColors.error,
    AppStatusType.unpaid || AppStatusType.inactive => AppColors.textSecondary,
    AppStatusType.refunded => AppColors.secondary,
  };

  String _text() => label ?? switch (status) {
    AppStatusType.scheduled => 'Scheduled',
    AppStatusType.confirmed => 'Confirmed',
    AppStatusType.completed => 'Completed',
    AppStatusType.cancelled => 'Cancelled',
    AppStatusType.pending => 'Pending',
    AppStatusType.inProgress => 'In Progress',
    AppStatusType.paid => 'Paid',
    AppStatusType.unpaid => 'Unpaid',
    AppStatusType.partiallyPaid => 'Partially Paid',
    AppStatusType.overdue => 'Overdue',
    AppStatusType.active => 'Active',
    AppStatusType.inactive => 'Inactive',
    AppStatusType.draft => 'Draft',
    AppStatusType.rejected => 'Rejected',
    AppStatusType.refunded => 'Refunded',
    AppStatusType.lowStock => 'Low Stock',
    AppStatusType.outOfStock => 'Out of Stock',
  };

  @override
  Widget build(BuildContext context) {
    final color = _color();
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: color.withValues(alpha: .18)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (showDot) ...[
          Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
        ],
        Text(_text(), style: TextStyle(color: color, fontSize: fontSize, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}
