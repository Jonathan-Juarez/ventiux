import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

// Captura el frame previo y anima la transición circular expansiva al cambiar de tema
class ThemeRevealOverlay extends StatefulWidget {
  final Widget child;
  const ThemeRevealOverlay({super.key, required this.child});

  static ThemeRevealOverlayState? of(BuildContext context) =>
      context.findAncestorStateOfType<ThemeRevealOverlayState>();

  @override
  State<ThemeRevealOverlay> createState() => ThemeRevealOverlayState();
}

class ThemeRevealOverlayState extends State<ThemeRevealOverlay> with SingleTickerProviderStateMixin {
  final GlobalKey _boundaryKey = GlobalKey();
  late final AnimationController _controller;
  late final CurvedAnimation _curved;
  ui.Image? _snapshot;
  Offset _origin = Offset.zero;
  bool _isAnimating = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 480))
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _clearSnapshot();
      });
    _curved = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
  }

  @override
  void dispose() {
    _snapshot?.dispose();
    _snapshot = null;
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _clearSnapshot() {
    final old = _snapshot;
    _snapshot = null;
    if (mounted) {
      setState(() => _isAnimating = false);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => old?.dispose());
  }

  Future<void> animateChange({required Offset origin, required Future<void> Function() applyTheme}) async {
    final boundary = _boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null || _isAnimating) {
      await applyTheme();
      return;
    }

    try {
      final ratio = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 2.0);
      final captured = await boundary.toImage(pixelRatio: ratio);
      if (!mounted) {
        captured.dispose();
        await applyTheme();
        return;
      }
      _snapshot?.dispose();
      _snapshot = captured;
      _origin = origin;
      _controller.value = 0.0;
      setState(() => _isAnimating = true);
      await applyTheme();
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || !_isAnimating) return;
      await _controller.forward(from: 0.0);
    } catch (_) {
      _clearSnapshot();
      await applyTheme();
    }
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _snapshot;
    return Stack(
      alignment: Alignment.topLeft,
      fit: StackFit.expand,
      children: [
        RepaintBoundary(key: _boundaryKey, child: widget.child),
        if (_isAnimating && snapshot != null)
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _curved,
              builder: (context, child) {
                final size = MediaQuery.sizeOf(context);
                final maxRadius = _maxDistanceToCorner(_origin, size);
                return ClipPath(
                  clipper: _InvertedCircleClipper(center: _origin, radius: maxRadius * _curved.value),
                  child: child,
                );
              },
              child: RawImage(image: snapshot, fit: BoxFit.cover),
            ),
          ),
      ],
    );
  }

  double _maxDistanceToCorner(Offset origin, Size size) {
    final corners = [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ];
    return corners.map((c) => (c - origin).distance).reduce(math.max);
  }
}

class _InvertedCircleClipper extends CustomClipper<Path> {
  final Offset center;
  final double radius;

  const _InvertedCircleClipper({required this.center, required this.radius});

  @override
  Path getClip(Size size) {
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addOval(Rect.fromCircle(center: center, radius: radius));
  }

  @override
  bool shouldReclip(_InvertedCircleClipper oldClipper) =>
      oldClipper.center != center || oldClipper.radius != radius;
}
