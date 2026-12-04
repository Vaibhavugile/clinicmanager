import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppNetworkImage extends StatelessWidget {
  final String? imageUrl;
  final double? width, height;
  final BoxFit fit;
  final double borderRadius;
  final Widget? placeholder, errorWidget;
  final Color? backgroundColor;
  final Alignment alignment;
  final bool showLoadingIndicator;
  const AppNetworkImage({super.key, required this.imageUrl, this.width, this.height,
    this.fit = BoxFit.cover, this.borderRadius = 12, this.placeholder, this.errorWidget,
    this.backgroundColor, this.alignment = Alignment.center, this.showLoadingIndicator = true});

  @override
  Widget build(BuildContext context) {
    Widget fallback(bool error) => SizedBox(width: width, height: height,
      child: error ? (errorWidget ?? _fallbackIcon(Icons.broken_image_outlined))
        : (placeholder ?? (showLoadingIndicator
          ? const Center(child: SizedBox(width: 23, height: 23, child: CircularProgressIndicator(strokeWidth: 2)))
          : _fallbackIcon(Icons.image_outlined))));
    final valid = imageUrl?.trim().isNotEmpty == true;
    return ClipRRect(borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(width: width, height: height,
        child: !valid ? fallback(true) : Image.network(imageUrl!, width: width, height: height,
          fit: fit, alignment: alignment, filterQuality: FilterQuality.medium,
          loadingBuilder: (_, child, progress) => progress == null ? child : fallback(false),
          errorBuilder: (_, __, ___) => fallback(true))));
  }
  Widget _fallbackIcon(IconData icon) => Container(
    width: width, height: height, color: backgroundColor ?? AppColors.border.withValues(alpha: .4),
    alignment: Alignment.center, child: Icon(icon, color: AppColors.textSecondary, size: 28));
}

class AppProfileImage extends StatelessWidget {
  final String? imageUrl, initials;
  final double size;
  final Color? backgroundColor;
  const AppProfileImage({super.key, this.imageUrl, this.size = 60, this.initials, this.backgroundColor});
  @override
  Widget build(BuildContext context) {
    final valid = imageUrl?.trim().isNotEmpty == true;
    return ClipOval(child: SizedBox(width: size, height: size,
      child: valid ? Image.network(imageUrl!, fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _initials())
        : _initials()));
  }
  Widget _initials() => Container(color: backgroundColor ?? AppColors.primary.withValues(alpha: .10),
    alignment: Alignment.center, child: Text(initials?.isNotEmpty == true ? initials! : 'U',
      style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: size * .32)));
}
