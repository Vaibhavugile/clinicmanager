import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppLoading extends StatelessWidget {
  final String? message;
  final double size;
  final bool fullScreen;
  const AppLoading({super.key, this.message, this.size = 34, this.fullScreen = false});

  @override
  Widget build(BuildContext context) {
    final content = Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(width: size, height: size,
        child: const CircularProgressIndicator(strokeWidth: 3, color: AppColors.primary)),
      if (message != null) ...[
        const SizedBox(height: 16),
        Text(message!, textAlign: TextAlign.center),
      ],
    ]);
    return fullScreen ? Scaffold(body: Center(child: content))
        : Center(child: Padding(padding: const EdgeInsets.all(24), child: content));
  }
}

class AppInlineLoading extends StatelessWidget {
  final String? message;
  const AppInlineLoading({super.key, this.message});
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    const SizedBox(width: 18, height: 18,
      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary)),
    if (message != null) ...[const SizedBox(width: 12), Flexible(child: Text(message!))],
  ]);
}

class AppSkeleton extends StatefulWidget {
  final double? width;
  final double height, borderRadius;
  final BoxShape shape;
  const AppSkeleton({super.key, this.width, this.height = 16, this.borderRadius = 8, this.shape = BoxShape.rectangle});
  @override
  State<AppSkeleton> createState() => _AppSkeletonState();
}

class _AppSkeletonState extends State<AppSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);
  }
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (_, child) => Opacity(opacity: .45 + _controller.value * .45, child: child),
    child: Container(
      width: widget.width, height: widget.height,
      decoration: BoxDecoration(
        color: AppColors.border, shape: widget.shape,
        borderRadius: widget.shape == BoxShape.circle ? null : BorderRadius.circular(widget.borderRadius),
      ),
    ),
  );
}

class AppListSkeleton extends StatelessWidget {
  final int itemCount;
  const AppListSkeleton({super.key, this.itemCount = 5});
  @override
  Widget build(BuildContext context) => ListView.separated(
    shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: itemCount,
    separatorBuilder: (_, __) => const SizedBox(height: 12),
    itemBuilder: (_, __) => Row(children: [
      const AppSkeleton(width: 48, height: 48, shape: BoxShape.circle),
      const SizedBox(width: 14),
      const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AppSkeleton(width: 150, height: 14), SizedBox(height: 9), AppSkeleton(width: 120, height: 11),
      ])),
    ]),
  );
}
