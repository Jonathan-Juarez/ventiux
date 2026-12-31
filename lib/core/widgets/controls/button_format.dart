import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../theme/app_color.dart';
import '../../theme/app_spacing.dart';
import '../app_icon.dart';
import 'press_scale.dart';

enum ButtonFormatVariant { primary, secondary, text, danger }

// Botón estandarizado con variantes semánticas y animación de feedback al terminar carga
class ButtonFormat extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final Widget? icon;
  final ButtonFormatVariant variant;
  final bool isLoading;
  final bool isError;
  final bool isExpanded;
  final bool isCompact;

  const ButtonFormat({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = ButtonFormatVariant.primary,
    this.isLoading = false,
    this.isError = false,
    this.isExpanded = false,
    this.isCompact = false,
  });

  @override
  State<ButtonFormat> createState() => _ButtonFormatState();
}

class _ButtonFormatState extends State<ButtonFormat> {
  String _feedback = 'idle';
  Timer? _timer;

  @override
  void didUpdateWidget(covariant ButtonFormat oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isLoading && !widget.isLoading) {
      _timer?.cancel();
      setState(() => _feedback = widget.isError ? 'error' : 'success');
      _timer = Timer(Duration(milliseconds: widget.isError ? 380 : 650), () {
        if (mounted) setState(() => _feedback = 'idle');
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isSuccess = _feedback == 'success' && !widget.isLoading;
    final effectiveOnPressed = widget.isLoading ? null : widget.onPressed;

    final Widget content = AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      switchInCurve: Curves.easeOutBack,
      child: widget.isLoading
          ? const SizedBox(
              key: ValueKey('loading'),
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : isSuccess
              ? const AppIcon(AppIcons.check, key: ValueKey('success'), size: 18, color: AppColor.white)
              : Row(
                  key: const ValueKey('idle'),
                  mainAxisSize: widget.isExpanded ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.icon != null) ...[
                      widget.icon!,
                      const SizedBox(width: AppSpacing.xs),
                    ],
                    Flexible(child: Text(widget.label, maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ],
                ),
    );

    final compactPadding = widget.isCompact
        ? const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 6)
        : null;
    final compactSize = widget.isCompact ? const Size(0, 36) : null;
    final button = switch (widget.variant) {
      ButtonFormatVariant.primary => ElevatedButton(
          onPressed: effectiveOnPressed,
          style: isSuccess
              ? ElevatedButton.styleFrom(
                  backgroundColor: AppColor.primaryLight,
                  foregroundColor: AppColor.white,
                  minimumSize: compactSize,
                  padding: compactPadding,
                )
              : (widget.isCompact ? ElevatedButton.styleFrom(minimumSize: compactSize, padding: compactPadding) : null),
          child: content,
        ),
      ButtonFormatVariant.secondary => OutlinedButton(
          onPressed: effectiveOnPressed,
          style: isSuccess
              ? OutlinedButton.styleFrom(
                  backgroundColor: AppColor.primaryLight,
                  foregroundColor: AppColor.white,
                  side: BorderSide.none,
                  minimumSize: compactSize,
                  padding: compactPadding,
                )
              : OutlinedButton.styleFrom(
                  backgroundColor: AppColor.tonalBg(context),
                  side: BorderSide(color: AppColor.tonalBorder(context)),
                  minimumSize: compactSize,
                  padding: compactPadding,
                ),
          child: content,
        ),
      ButtonFormatVariant.text => TextButton(
          onPressed: effectiveOnPressed,
          style: widget.isCompact ? TextButton.styleFrom(minimumSize: compactSize, padding: compactPadding) : null,
          child: content,
        ),
      ButtonFormatVariant.danger => FilledButton(
          onPressed: effectiveOnPressed,
          style: FilledButton.styleFrom(
            backgroundColor: context.colorScheme.error,
            foregroundColor: AppColor.white,
            minimumSize: compactSize,
            padding: compactPadding,
          ),
          child: content,
        ),
    };

    Widget result = widget.isExpanded ? SizedBox(width: double.infinity, child: button) : button;
    if (_feedback == 'error') {
      result = TweenAnimationBuilder<double>(
        key: const ValueKey('btn_error'),
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 340),
        builder: (_, t, child) => Transform.translate(
          offset: Offset(math.sin(t * math.pi * 4) * 6, 0),
          child: child,
        ),
        child: result,
      );
    } else if (isSuccess) {
      result = TweenAnimationBuilder<double>(
        key: const ValueKey('btn_success'),
        tween: Tween(begin: 0.96, end: 1.0),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
        child: result,
      );
    }
    return PressScale(enabled: effectiveOnPressed != null, child: result);
  }
}
