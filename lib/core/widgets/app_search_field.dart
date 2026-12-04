import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppSearchField extends StatefulWidget {
  final TextEditingController? controller;
  final String hintText;
  final ValueChanged<String>? onChanged, onSubmitted;
  final VoidCallback? onFilterTap, onClear;
  final bool showFilter, autofocus, enabled;
  final FocusNode? focusNode;
  const AppSearchField({
    super.key, this.controller, this.hintText = 'Search...', this.onChanged,
    this.onSubmitted, this.onFilterTap, this.onClear, this.showFilter = false,
    this.autofocus = false, this.enabled = true, this.focusNode,
  });
  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField> {
  late final TextEditingController _internal = TextEditingController();
  TextEditingController get _controller => widget.controller ?? _internal;
  @override
  void initState() { super.initState(); _controller.addListener(_refresh); }
  @override
  void didUpdateWidget(covariant AppSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_refresh);
      _controller.addListener(_refresh);
    }
  }
  void _refresh() { if (mounted) setState(() {}); }
  @override
  void dispose() { _controller.removeListener(_refresh); _internal.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(children: [
      Expanded(child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: theme.inputDecorationTheme.fillColor ?? AppColors.surface,
          borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border),
        ),
        child: TextField(
          controller: _controller, focusNode: widget.focusNode,
          enabled: widget.enabled, autofocus: widget.autofocus,
          onChanged: widget.onChanged, onSubmitted: widget.onSubmitted,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: widget.hintText, prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _controller.text.isEmpty ? null : IconButton(
              tooltip: 'Clear search', onPressed: () {
                _controller.clear(); widget.onChanged?.call(''); widget.onClear?.call();
              }, icon: const Icon(Icons.close_rounded),
            ),
            border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      )),
      if (widget.showFilter) ...[
        const SizedBox(width: 10),
        Material(
          color: AppColors.primary.withValues(alpha: .09),
          borderRadius: BorderRadius.circular(14),
          child: InkWell(onTap: widget.onFilterTap, borderRadius: BorderRadius.circular(14),
            child: const SizedBox(width: 50, height: 50, child: Icon(Icons.tune_rounded, color: AppColors.primary))),
        ),
      ],
    ]);
  }
}
