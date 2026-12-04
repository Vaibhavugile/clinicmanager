import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppDivider extends StatelessWidget {
  final double thickness, indent, endIndent, verticalSpacing;
  final Color? color;
  const AppDivider({super.key, this.thickness = 1, this.indent = 0, this.endIndent = 0,
    this.color, this.verticalSpacing = 12});
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: verticalSpacing),
    child: Divider(thickness: thickness, indent: indent, endIndent: endIndent,
      color: color ?? AppColors.border, height: thickness),
  );
}
class AppVerticalSpace extends StatelessWidget {
  final double height;
  const AppVerticalSpace(this.height, {super.key});
  @override
  Widget build(BuildContext context) => SizedBox(height: height);
}
class AppHorizontalSpace extends StatelessWidget {
  final double width;
  const AppHorizontalSpace(this.width, {super.key});
  @override
  Widget build(BuildContext context) => SizedBox(width: width);
}
class AppVerticalDivider extends StatelessWidget {
  final double height, width;
  final Color? color;
  const AppVerticalDivider({super.key, this.height = 24, this.width = 1, this.color});
  @override
  Widget build(BuildContext context) => Container(width: width, height: height, color: color ?? AppColors.border);
}
