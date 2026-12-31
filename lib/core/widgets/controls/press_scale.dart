import 'dart:async';
import 'package:flutter/material.dart';

// Compresión táctil sutil centralizada con pulso mínimo para notarse en taps rápidos
class PressScale extends StatefulWidget {
  final Widget child;
  final double scale;
  final bool enabled;

  const PressScale({
    super.key,
    required this.child,
    this.scale = 0.97,
    this.enabled = true,
  });

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;
  DateTime? _downAt;
  Timer? _releaseTimer;

  @override
  void dispose() {
    _releaseTimer?.cancel();
    super.dispose();
  }

  void _onDown(PointerDownEvent _) {
    if (!widget.enabled || MediaQuery.disableAnimationsOf(context)) return;
    _releaseTimer?.cancel();
    _downAt = DateTime.now();
    if (!_pressed) setState(() => _pressed = true);
  }

  void _onUp() {
    if (!_pressed) return;
    final elapsed = DateTime.now().difference(_downAt ?? DateTime.now()).inMilliseconds;
    final remaining = 90 - elapsed;
    if (remaining > 0) {
      _releaseTimer?.cancel();
      _releaseTimer = Timer(Duration(milliseconds: remaining), () {
        if (mounted) setState(() => _pressed = false);
      });
    } else {
      setState(() => _pressed = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final disabled = !widget.enabled || MediaQuery.disableAnimationsOf(context);
    return Listener(
      onPointerDown: disabled ? null : _onDown,
      onPointerUp: disabled ? null : (_) => _onUp(),
      onPointerCancel: disabled ? null : (_) => _onUp(),
      child: AnimatedScale(
        scale: (_pressed && !disabled) ? widget.scale : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
