import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../utils/app_helpers.dart';

class AppAvatar extends StatelessWidget {
  final String? name, imageUrl;
  final double radius;
  final double? size;
  final Color? backgroundColor, foregroundColor, borderColor;
  final bool showOnlineIndicator, isOnline, showBorder;
  final Widget? placeholder;
  final VoidCallback? onTap;

  const AppAvatar({
    super.key, this.name, this.imageUrl, this.radius = 24, this.size,
    this.backgroundColor, this.foregroundColor, this.showOnlineIndicator = false,
    this.isOnline = false, this.showBorder = false, this.borderColor,
    this.placeholder, this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final d = size ?? radius * 2;
    final initials = AppHelpers.getInitials(name?.trim().isNotEmpty == true ? name!.trim() : 'User');
    final valid = imageUrl?.trim().isNotEmpty == true;
    final avatar = Container(
      width: d, height: d,
      decoration: BoxDecoration(
        shape: BoxShape.circle, color: backgroundColor ?? AppColors.primary.withValues(alpha: .12),
        border: showBorder ? Border.all(color: borderColor ?? AppColors.border, width: 2) : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: placeholder != null && !valid ? placeholder! : valid
          ? Image.network(imageUrl!, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _initials(initials, d),
              loadingBuilder: (_, child, progress) => progress == null ? child : _initials(initials, d))
          : _initials(initials, d),
    );
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(width: d + (showOnlineIndicator ? 8 : 0), height: d + (showOnlineIndicator ? 8 : 0),
        child: Stack(clipBehavior: Clip.none, children: [
          avatar,
          if (showOnlineIndicator) Positioned(right: 0, bottom: 0,
            child: Container(width: d * .27, height: d * .27,
              decoration: BoxDecoration(
                color: isOnline ? AppColors.success : AppColors.textSecondary,
                shape: BoxShape.circle,
                border: Border.all(color: Theme.of(context).scaffoldBackgroundColor, width: 2),
              ),
            )),
        ]),
      ),
    );
  }

  Widget _initials(String value, double d) => Center(child: Text(value,
    style: TextStyle(color: foregroundColor ?? AppColors.primary, fontSize: d * .34, fontWeight: FontWeight.w800)));
}
