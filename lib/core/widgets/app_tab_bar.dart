import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppTabBar extends StatelessWidget {
  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final bool isScrollable, showDivider;
  final double height;
  const AppTabBar({super.key, required this.tabs, required this.selectedIndex,
    required this.onChanged, this.isScrollable = true, this.showDivider = true, this.height = 48})
    : assert(tabs.length > 0), assert(selectedIndex >= 0), assert(selectedIndex < tabs.length);
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(height: height, child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: isScrollable ? const BouncingScrollPhysics() : const NeverScrollableScrollPhysics(),
        child: Row(mainAxisSize: MainAxisSize.min, children: List.generate(tabs.length, (i) {
          final selected = selectedIndex == i;
          return GestureDetector(onTap: () => onChanged(i), behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(border: Border(bottom: BorderSide(
                color: selected ? AppColors.primary : Colors.transparent, width: 2.5))),
              alignment: Alignment.center,
              child: Text(tabs[i], style: theme.textTheme.bodyMedium?.copyWith(
                color: selected ? AppColors.primary : theme.colorScheme.onSurfaceVariant,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600)),
            ),
          );
        })),
      )),
      if (showDivider) Divider(height: 1, color: AppColors.border),
    ]);
  }
}

class AppTabView extends StatelessWidget {
  final List<String> tabs;
  final List<Widget> children;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final Duration animationDuration;
  const AppTabView({super.key, required this.tabs, required this.children,
    required this.selectedIndex, required this.onChanged,
    this.animationDuration = const Duration(milliseconds: 250)})
    : assert(tabs.length == children.length && tabs.length > 0),
      assert(selectedIndex >= 0 && selectedIndex < tabs.length);
  @override
  Widget build(BuildContext context) => Column(children: [
    AppTabBar(tabs: tabs, selectedIndex: selectedIndex, onChanged: onChanged),
    Expanded(child: AnimatedSwitcher(duration: animationDuration,
      child: KeyedSubtree(key: ValueKey(selectedIndex), child: children[selectedIndex]))),
  ]);
}
