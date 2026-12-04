import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppProgressIndicator extends StatelessWidget {
  final double progress;
  final String? label, valueLabel;
  final Color? color, backgroundColor;
  final double height;
  final bool showPercentage;
  const AppProgressIndicator({super.key, required this.progress, this.label, this.valueLabel,
    this.color, this.backgroundColor, this.height = 8, this.showPercentage = false})
    : assert(progress >= 0 && progress <= 1);
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    if (label != null || valueLabel != null || showPercentage) Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(children: [
        if (label != null) Expanded(child: Text(label!, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600))),
        if (valueLabel != null) Text(valueLabel!, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700))
        else if (showPercentage) Text('${(progress * 100).round()}%', style: TextStyle(fontWeight: FontWeight.w800, color: color ?? AppColors.primary)),
      ]),
    ),
    ClipRRect(borderRadius: BorderRadius.circular(20), child: LinearProgressIndicator(
      value: progress, minHeight: height, backgroundColor: backgroundColor ?? AppColors.border.withValues(alpha: .6),
      valueColor: AlwaysStoppedAnimation<Color>(color ?? AppColors.primary))),
  ]);
}
class AppCircularProgress extends StatelessWidget {
  final double progress, size, strokeWidth;
  final Color? color;
  final Widget? center;
  const AppCircularProgress({super.key, required this.progress, this.size = 64,
    this.strokeWidth = 6, this.color, this.center}) : assert(progress >= 0 && progress <= 1);
  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: Stack(alignment: Alignment.center, children: [
    SizedBox.expand(child: CircularProgressIndicator(value: progress, strokeWidth: strokeWidth,
      strokeCap: StrokeCap.round, backgroundColor: AppColors.border,
      valueColor: AlwaysStoppedAnimation<Color>(color ?? AppColors.primary))),
    center ?? Text('${(progress * 100).round()}%', style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w800)),
  ]));
}
class AppStepIndicator extends StatelessWidget {
  final int currentStep;
  final List<String> steps;
  final Color? activeColor, inactiveColor;
  const AppStepIndicator({super.key, required this.currentStep, required this.steps,
    this.activeColor, this.inactiveColor}) : assert(steps.length > 0),
    assert(currentStep >= 0 && currentStep < steps.length);
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context); final active = activeColor ?? AppColors.primary; final inactive = inactiveColor ?? AppColors.border;
    return Row(children: List.generate(steps.length, (i) {
      final done = i < currentStep, current = i == currentStep;
      return Expanded(child: Column(children: [
        Row(children: [
          Expanded(child: i == 0 ? const SizedBox() : Container(height: 3, color: done ? active : inactive)),
          Container(width: 30, height: 30, decoration: BoxDecoration(
            color: done || current ? active : Colors.transparent, shape: BoxShape.circle,
            border: Border.all(color: done || current ? active : inactive, width: 2)),
            child: Center(child: done ? const Icon(Icons.check_rounded, color: Colors.white, size: 17)
              : Text('${i + 1}', style: TextStyle(color: current ? Colors.white : theme.colorScheme.onSurfaceVariant, fontWeight: FontWeight.w800, fontSize: 11)))),
          Expanded(child: i == steps.length - 1 ? const SizedBox() : Container(height: 3, color: done ? active : inactive)),
        ]),
        const SizedBox(height: 9),
        Text(steps[i], textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(color: current ? active : theme.colorScheme.onSurfaceVariant,
            fontWeight: current ? FontWeight.w800 : FontWeight.w500)),
      ]));
    }));
  }
}
