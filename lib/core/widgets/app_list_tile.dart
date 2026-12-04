import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppListTile extends StatelessWidget {
  final String title;
  final String? subtitle, trailingText;
  final Widget? leading, trailing;
  final VoidCallback? onTap;
  final bool dense;
  const AppListTile({super.key, required this.title, this.subtitle, this.trailingText,
    this.leading, this.trailing, this.onTap, this.dense = false});
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: dense ? 8 : 12, horizontal: 4),
        child: Row(children: [
          if (leading != null) ...[leading!, const SizedBox(width: 12)],
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
            if (subtitle != null) ...[const SizedBox(height: 4), Text(subtitle!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary))],
          ])),
          if (trailing != null) trailing!
          else if (trailingText != null) Text(trailingText!, style: const TextStyle(fontWeight: FontWeight.w700)),
          if (onTap != null) const Padding(padding: EdgeInsets.only(left: 6), child: Icon(Icons.chevron_right_rounded)),
        ]),
      ),
    ),
  );
}
