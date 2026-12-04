import 'package:flutter/material.dart';
import '../constants/app_constants.dart';

class AppResponsive {
  AppResponsive._();
  static bool isMobile(BuildContext c) => MediaQuery.sizeOf(c).width < AppConstants.mobileBreakpoint;
  static bool isTablet(BuildContext c) {
    final w = MediaQuery.sizeOf(c).width;
    return w >= AppConstants.mobileBreakpoint && w < AppConstants.tabletBreakpoint;
  }
  static bool isDesktop(BuildContext c) => MediaQuery.sizeOf(c).width >= AppConstants.tabletBreakpoint;
  static double screenWidth(BuildContext c) => MediaQuery.sizeOf(c).width;
  static double screenHeight(BuildContext c) => MediaQuery.sizeOf(c).height;
  static int gridColumns(BuildContext c) {
    final w = screenWidth(c);
    if (w >= 1400) return 4;
    if (w >= 1000) return 3;
    if (w >= 600) return 2;
    return 1;
  }
  static double pagePadding(BuildContext c) {
    final w = screenWidth(c);
    if (w >= 1200) return 32;
    if (w >= 600) return 24;
    return 16;
  }
}

class AppResponsiveLayout extends StatelessWidget {
  final Widget mobile, desktop;
  final Widget? tablet;
  const AppResponsiveLayout({super.key, required this.mobile, this.tablet, required this.desktop});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, c) {
    if (c.maxWidth >= AppConstants.tabletBreakpoint) return desktop;
    if (c.maxWidth >= AppConstants.mobileBreakpoint) return tablet ?? desktop;
    return mobile;
  });
}

class AppResponsiveGrid extends StatelessWidget {
  final List<Widget> children;
  final double spacing, runSpacing, childAspectRatio;
  final int? mobileColumns, tabletColumns, desktopColumns;
  const AppResponsiveGrid({
    super.key, required this.children, this.spacing = 16, this.runSpacing = 16,
    this.mobileColumns = 1, this.tabletColumns = 2, this.desktopColumns = 4,
    this.childAspectRatio = 1.35,
  });
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, c) {
    final w = c.maxWidth;
    final count = (w >= 1200 ? desktopColumns : w >= AppConstants.tabletBreakpoint
        ? tabletColumns : w >= AppConstants.mobileBreakpoint ? tabletColumns : mobileColumns) ?? 1;
    return GridView.builder(
      shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: children.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: count, crossAxisSpacing: spacing, mainAxisSpacing: runSpacing,
        childAspectRatio: childAspectRatio,
      ),
      itemBuilder: (_, i) => children[i],
    );
  });
}

class AppMaxWidth extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final Alignment alignment;
  const AppMaxWidth({super.key, required this.child, this.maxWidth = 1400, this.alignment = Alignment.topCenter});
  @override
  Widget build(BuildContext context) => Align(
    alignment: alignment,
    child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth),
      child: SizedBox(width: double.infinity, child: child)),
  );
}
