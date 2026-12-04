import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../theme/app_theme.dart';

class AppScaffold extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget body;
  final List<Widget>? actions;
  final Widget? floatingActionButton, bottomNavigationBar, drawer, endDrawer;
  final bool showAppBar, showBackButton, centerTitle, scrollable, showDivider;
  final EdgeInsetsGeometry? contentPadding;
  final Color? backgroundColor;
  final PreferredSizeWidget? bottom;
  final Widget? leading;
  final double? maxContentWidth;

  const AppScaffold({
    super.key, required this.title, required this.body, this.subtitle, this.actions,
    this.floatingActionButton, this.bottomNavigationBar, this.drawer, this.endDrawer,
    this.showAppBar = true, this.showBackButton = false, this.centerTitle = false,
    this.scrollable = true, this.showDivider = false, this.contentPadding,
    this.backgroundColor, this.bottom, this.leading, this.maxContentWidth = 1400,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: backgroundColor ?? theme.scaffoldBackgroundColor,
      drawer: drawer, endDrawer: endDrawer, floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomNavigationBar,
      appBar: showAppBar ? AppBar(
        automaticallyImplyLeading: showBackButton, leading: leading, centerTitle: centerTitle,
        titleSpacing: 20,
        title: Column(crossAxisAlignment: centerTitle ? CrossAxisAlignment.center : CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min, children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            if (subtitle != null) Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ]),
        actions: actions,
        bottom: bottom ?? (showDivider ? PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ) : null),
      ) : null,
      body: SafeArea(
        top: !showAppBar,
        child: LayoutBuilder(builder: (context, constraints) {
          final h = constraints.maxWidth >= AppConstants.tabletBreakpoint ? 28.0
              : constraints.maxWidth >= AppConstants.mobileBreakpoint ? 20.0 : 16.0;
          final content = Padding(
            padding: contentPadding ?? EdgeInsets.symmetric(horizontal: h, vertical: 20),
            child: body,
          );
          final centered = Center(child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxContentWidth ?? double.infinity),
            child: SizedBox(width: double.infinity, child: content),
          ));
          if (scrollable) return SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: centered,
          );
          return centered;
        }),
      ),
    );
  }
}
