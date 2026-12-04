import 'package:flutter/material.dart';
import 'app_card.dart';
import 'app_section_header.dart';

class AppSectionCard extends StatelessWidget {
  final String title;
  final String? subtitle, actionLabel;
  final VoidCallback? onAction;
  final Widget child;
  final EdgeInsetsGeometry padding;
  const AppSectionCard({super.key, required this.title, required this.child,
    this.subtitle, this.actionLabel, this.onAction, this.padding = const EdgeInsets.all(18)});
  @override
  Widget build(BuildContext context) => AppCard(padding: padding, child: Column(
    crossAxisAlignment: CrossAxisAlignment.start, children: [
      AppSectionHeader(title: title, subtitle: subtitle, actionLabel: actionLabel, onAction: onAction,
        padding: EdgeInsets.zero),
      const SizedBox(height: 12), child,
    ],
  ));
}
