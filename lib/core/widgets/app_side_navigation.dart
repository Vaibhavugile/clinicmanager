import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../theme/app_theme.dart';

class AppSideNavigation extends StatelessWidget {
  final String selectedRoute;
  final ValueChanged<String> onNavigate;
  final List<AppNavigationGroup> groups;
  final bool collapsed;
  final VoidCallback? onToggle;
  final String clinicName;
  final String? clinicSubtitle, clinicLogoUrl;
  final Widget? footer;
  const AppSideNavigation({super.key, required this.selectedRoute, required this.onNavigate,
    required this.groups, this.collapsed = false, this.onToggle, this.clinicName = 'ClinicOS',
    this.clinicSubtitle = 'Clinic Management', this.clinicLogoUrl, this.footer});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedContainer(duration: const Duration(milliseconds: 250),
      width: collapsed ? AppConstants.collapsedSidebarWidth : AppConstants.sidebarWidth,
      decoration: BoxDecoration(color: theme.colorScheme.surface,
        border: Border(right: BorderSide(color: AppColors.border))),
      child: Column(children: [
        SizedBox(height: 76, child: Padding(
          padding: EdgeInsets.symmetric(horizontal: collapsed ? 12 : 18),
          child: Row(children: [
            Container(width: 42, height: 42, decoration: BoxDecoration(
              color: AppColors.primary, borderRadius: BorderRadius.circular(13)),
              clipBehavior: Clip.antiAlias,
              child: clinicLogoUrl?.isNotEmpty == true ? Image.network(clinicLogoUrl!, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(Icons.local_hospital_rounded, color: Colors.white))
                : const Icon(Icons.local_hospital_rounded, color: Colors.white)),
            if (!collapsed) ...[
              const SizedBox(width: 12),
              Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(clinicName, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                if (clinicSubtitle != null) Text(clinicSubtitle!, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              ])),
            ],
          ]),
        )),
        Divider(height: 1, color: AppColors.border),
        Expanded(child: ListView(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16), children: [
          for (final group in groups) ...[
            if (!collapsed && group.title != null) Padding(
              padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
              child: Text(group.title!.toUpperCase(), style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant, fontWeight: FontWeight.w800, letterSpacing: 1))),
            for (final item in group.items) _navItem(context, item),
          ],
        ])),
        if (footer != null) footer!,
        if (onToggle != null) Padding(padding: const EdgeInsets.all(12), child: IconButton(
          tooltip: collapsed ? 'Expand sidebar' : 'Collapse sidebar', onPressed: onToggle,
          icon: Icon(collapsed ? Icons.keyboard_double_arrow_right_rounded : Icons.keyboard_double_arrow_left_rounded))),
      ]),
    );
  }

  Widget _navItem(BuildContext context, AppSideNavigationItem item) {
    final theme = Theme.of(context); final selected = selectedRoute == item.route;
    final color = selected ? AppColors.primary : theme.colorScheme.onSurfaceVariant;
    return Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Tooltip(
      message: collapsed ? item.label : '',
      child: Material(color: selected ? AppColors.primary.withValues(alpha: .10) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(onTap: item.enabled ? () => onNavigate(item.route) : null,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(height: 46, child: Padding(
            padding: EdgeInsets.symmetric(horizontal: collapsed ? 13 : 14),
            child: Row(children: [
              Icon(selected ? item.activeIcon ?? item.icon : item.icon, size: 21, color: color),
              if (!collapsed) ...[
                const SizedBox(width: 13),
                Expanded(child: Text(item.label, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(color: color, fontWeight: selected ? FontWeight.w800 : FontWeight.w600))),
                if (item.badgeCount > 0) Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(color: AppColors.error, borderRadius: BorderRadius.circular(20)),
                  child: Text(item.badgeCount > 99 ? '99+' : '${item.badgeCount}',
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800))),
              ],
            ]),
          )),
        ),
      ),
    ));
  }
}
class AppNavigationGroup {
  final String? title;
  final List<AppSideNavigationItem> items;
  const AppNavigationGroup({this.title, required this.items});
}
class AppSideNavigationItem {
  final String label, route;
  final IconData icon;
  final IconData? activeIcon;
  final int badgeCount;
  final bool enabled;
  const AppSideNavigationItem({required this.label, required this.route, required this.icon,
    this.activeIcon, this.badgeCount = 0, this.enabled = true});
}
