import 'package:flutter/material.dart';
import 'app_empty_state.dart';

/// Backward-compatible alias for screens that prefer a placeholder name.
class AppEmptyPlaceholder extends StatelessWidget {
  final String title, description;
  final IconData icon;
  const AppEmptyPlaceholder({super.key, required this.title, required this.description, this.icon = Icons.inbox_outlined});
  @override
  Widget build(BuildContext context) => AppEmptyState(title: title, description: description, icon: icon);
}
