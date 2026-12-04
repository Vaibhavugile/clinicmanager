import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

class AppTextField extends StatefulWidget {
  final TextEditingController? controller;
  final String? initialValue, labelText, hintText, helperText;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged, onFieldSubmitted;
  final VoidCallback? onTap;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText, isPassword, enabled, readOnly, autofocus, filled, requiredField;
  final TextInputType keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final int maxLines, minLines;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final AutovalidateMode autovalidateMode;
  final FocusNode? focusNode;
  final double borderRadius;

  const AppTextField({
    super.key, this.controller, this.initialValue, this.labelText, this.hintText,
    this.helperText, this.validator, this.onChanged, this.onFieldSubmitted,
    this.onTap, this.prefixIcon, this.suffixIcon, this.obscureText = false,
    this.isPassword = false, this.enabled = true, this.readOnly = false,
    this.autofocus = false, this.filled = true, this.requiredField = false,
    this.keyboardType = TextInputType.text, this.textInputAction,
    this.textCapitalization = TextCapitalization.none, this.maxLines = 1,
    this.minLines = 1, this.maxLength, this.inputFormatters,
    this.autovalidateMode = AutovalidateMode.onUserInteraction,
    this.focusNode, this.borderRadius = 12,
  }) : assert(controller == null || initialValue == null);

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = widget.requiredField && widget.labelText != null
        ? '${widget.labelText} *' : widget.labelText;
    final decoration = OutlineInputBorder(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      borderSide: const BorderSide(color: AppColors.border),
    );
    return TextFormField(
      controller: widget.controller,
      initialValue: widget.initialValue,
      focusNode: widget.focusNode,
      validator: widget.validator,
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onFieldSubmitted,
      onTap: widget.onTap,
      obscureText: widget.isPassword ? !_visible : widget.obscureText,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      autofocus: widget.autofocus,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      textCapitalization: widget.textCapitalization,
      maxLines: widget.isPassword ? 1 : widget.maxLines,
      minLines: widget.isPassword ? 1 : widget.minLines,
      maxLength: widget.maxLength,
      inputFormatters: widget.inputFormatters,
      autovalidateMode: widget.autovalidateMode,
      style: theme.textTheme.bodyLarge,
      decoration: InputDecoration(
        labelText: label,
        hintText: widget.hintText,
        helperText: widget.helperText,
        filled: widget.filled,
        prefixIcon: widget.prefixIcon == null ? null : Icon(widget.prefixIcon),
        suffixIcon: widget.isPassword
            ? IconButton(
                tooltip: _visible ? 'Hide password' : 'Show password',
                onPressed: () => setState(() => _visible = !_visible),
                icon: Icon(_visible ? Icons.visibility_off_outlined : Icons.visibility_outlined),
              )
            : widget.suffixIcon,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
        border: decoration,
        enabledBorder: decoration,
        focusedBorder: decoration.copyWith(
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
    );
  }
}
