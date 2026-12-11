// Reference controls (input, pill button, chip, sheet) for the auth screens.
import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../core/widgets/comfy_ui.dart';
import 'reference_theme.dart';

/// Text field matching the reference `.in` class: 56dp tall, 16dp radius,
/// 1px outline that becomes a 2px primary focus ring.
class CgRefField extends StatefulWidget {
  // Phase 1 · Foundation and UI (20 Sep – 4 Oct 2026): project setup, theme, routes, widgets, mock-data screens.
  const CgRefField({
    super.key,
    required this.controller,
    required this.hint,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.enabled = true,
    this.error = false,
    this.autofillHints,
    this.onSubmitted,
    this.onChanged,
    this.showObscureToggle = false,
  });

  final TextEditingController controller;
  final String hint;
  final bool obscure;

  /// Shows an eye button that reveals / hides an obscured password.
  final bool showObscureToggle;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool enabled;
  final bool error;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;

  @override
  State<CgRefField> createState() => _CgRefFieldState();
}

class _CgRefFieldState extends State<CgRefField> {
  late final FocusNode _focusNode = FocusNode()..addListener(_onFocus);
  bool _focused = false;
  late bool _obscured = widget.obscure;

  void _onFocus() {
    if (_focused != _focusNode.hasFocus) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_onFocus)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = widget.error
        ? CgRefColors.danger
        : _focused
        ? Colors.white
        : Colors.white.withValues(alpha: .55);
    // True frosted glass over the backdrop photo: mostly transparent dark
    // tint + strong blur, so the photo shows through the field instead of
    // a solid grey block.
    final fill = const Color(0xFF0F2B20)
        .withValues(alpha: widget.enabled ? .28 : .18);

    return ClipRRect(
      borderRadius: BorderRadius.circular(CgRefRadii.input),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: 56),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(CgRefRadii.input),
            border: Border.all(
              color: borderColor,
              width: _focused || widget.error ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focusNode,
                  enabled: widget.enabled,
                  obscureText: widget.obscure && _obscured,
                  keyboardType: widget.keyboardType,
                  textInputAction: widget.textInputAction,
                  autofillHints: widget.autofillHints,
                  onSubmitted: widget.onSubmitted,
                  onChanged: widget.onChanged,
                  cursorColor: Colors.white,
                  style: CgRefType.body.copyWith(color: Colors.white),
                  decoration: InputDecoration.collapsed(
                    hintText: widget.hint,
                    hintStyle: CgRefType.body.copyWith(
                      color: Colors.white.withValues(alpha: .62),
                    ),
                  ),
                ),
              ),
              if (widget.obscure && widget.showObscureToggle)
                IconButton(
                  key: const Key('password-visibility-toggle'),
                  onPressed: widget.enabled
                      ? () => setState(() => _obscured = !_obscured)
                      : null,
                  tooltip: _obscured ? 'Show password' : 'Hide password',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  icon: Icon(
                    _obscured
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 20,
                    color: Colors.white.withValues(alpha: .85),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gradient pill button matching the reference `.btn` class.
class CgRefButton extends StatelessWidget {
  const CgRefButton({
    super.key,
    required this.child,
    this.onTap,
    this.loading = false,
    this.expand = false,
    this.height = 52,
    this.padding = const EdgeInsets.symmetric(horizontal: 24),
    this.semanticLabel,
    this.gradient,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool loading;
  final bool expand;
  final double height;
  final EdgeInsetsGeometry padding;
  final String? semanticLabel;

  /// Frosted glass pill so the CTA reads on the photo backdrop.
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    final c = CgRefColors.of(context);
    final Widget content = loading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              valueColor: AlwaysStoppedAnimation(c.onPrimary),
            ),
          )
        : DefaultTextStyle.merge(
            style: CgRefType.button.copyWith(color: c.onPrimary),
            textAlign: TextAlign.center,
            child: child,
          );

    return Semantics(
      button: true,
      label: semanticLabel,
      child: CgPressable(
        onTap: loading ? null : onTap,
        child: Container(
          height: height,
          width: expand ? double.infinity : null,
          padding: padding,
          decoration: BoxDecoration(
            gradient: gradient ?? c.gMain,
            borderRadius: BorderRadius.circular(CgRefRadii.pill),
            border: Border.all(color: Colors.white.withValues(alpha: .35)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .35),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          // `widthFactor` keeps the pill at its intrinsic width when it sits
          // in a loose row/wrap; `expand` handles the full-width case.
          child: Center(
            widthFactor: expand ? null : 1,
            heightFactor: 1,
            child: content,
          ),
        ),
      ),
    );
  }
}

/// Filter/role chip matching the reference `.chip` / `.chip.on` classes.
class CgRefChip extends StatelessWidget {
  const CgRefChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = CgRefColors.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: CgPressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            gradient: selected ? c.gMain : null,
            color: selected ? null : Colors.white.withValues(alpha: .16),
            borderRadius: BorderRadius.circular(CgRefRadii.pill),
            border: Border.all(
              color: selected
                  ? Colors.transparent
                  : Colors.white.withValues(alpha: .45),
            ),
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: CgRefType.chip.copyWith(
                color: selected ? c.onPrimary : Colors.white,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// White form sheet with the reference 28dp top corners and `--sh2` shadow.
/// (Kept for non-photo pages; auth no longer uses it — see [CgAuthPage].)
class CgRefSheet extends StatelessWidget {
  const CgRefSheet({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(24, 28, 24, 32),
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Defaults to the theme surface; the auth page uses a slightly translucent
  /// surface so the background photo shows through the whole form.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = CgRefColors.of(context);
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? c.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(CgRefRadii.sheet),
        ),
        boxShadow: c.shadow2,
      ),
      child: child,
    );
  }
}

/// Small bold inline link used for the "New to ComfyGo?" style rows.
class CgRefLink extends StatelessWidget {
  const CgRefLink({
    super.key,
    required this.label,
    required this.onTap,
    this.color,
    this.minHeight = 32,
  });

  final String label;
  final VoidCallback? onTap;
  final Color? color;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: CgPressable(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              style: CgRefType.bodyS.copyWith(
                fontWeight: FontWeight.w700,
                color: color ?? Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Inline validation message, matching the app's error ink.
class CgRefError extends StatelessWidget {
  const CgRefError({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.error_outline_rounded,
          size: 16,
          color: Color(0xFFFF8A7A),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            message,
            style: CgRefType.label.copyWith(
              color: const Color(0xFFFFB3A7),
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
