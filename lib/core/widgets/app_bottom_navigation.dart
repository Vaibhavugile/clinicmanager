import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppBottomNavigation extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final List<AppNavigationItem> items;
  const AppBottomNavigation({super.key, required this.selectedIndex, required this.onChanged, required this.items})
    : assert(items.length > 0), assert(selectedIndex >= 0), assert(selectedIndex < items.length);
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(color: theme.colorScheme.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .035), blurRadius: 16, offset: const Offset(0, -4))]),
      child: SafeArea(top: false, child: SizedBox(height: 68, child: Row(
        children: List.generate(items.length, (i) {
          final item = items[i]; final selected = selectedIndex == i;
          return Expanded(child: InkWell(onTap: item.enabled ? () => onChanged(i) : null,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Stack(clipBehavior: Clip.none, children: [
                AnimatedContainer(duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                  decoration: BoxDecoration(color: selected ? AppColors.primary.withValues(alpha: .11) : Colors.transparent,
                    borderRadius: BorderRadius.circular(20)),
                  child: Icon(selected ? item.activeIcon ?? item.icon : item.icon, size: 22,
                    color: selected ? AppColors.primary : theme.colorScheme.onSurfaceVariant)),
                if (item.badgeCount > 0) Positioned(top: -4, right: 4, child: Container(
                  constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(color: AppColors.error, borderRadius: BorderRadius.circular(20)),
                  alignment: Alignment.center,
                  child: Text(item.badgeCount > 99 ? '99+' : '${item.badgeCount}',
                    style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800)))),
              ]),
              const SizedBox(height: 4),
              Text(item.label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10, fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? AppColors.primary : theme.colorScheme.onSurfaceVariant)),
            ]),
          ));
        }),
      ))),
    );
  }
}
class AppNavigationItem {
  final String label;
  final IconData icon;
  final IconData? activeIcon;
  final int badgeCount;
  final bool enabled;
  const AppNavigationItem({required this.label, required this.icon, this.activeIcon, this.badgeCount = 0, this.enabled = true});
}
