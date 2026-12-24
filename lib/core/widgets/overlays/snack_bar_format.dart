import 'dart:async';
import 'package:flutter/material.dart';
import '../../../app.dart';
import '../../theme/app_color.dart';
import '../../theme/app_spacing.dart';
import '../app_icon.dart';

// Toast superior en Overlay raíz para verse incluso sobre BottomSheetFormat y DialogFormat
class SnackBarFormat {
  static OverlayEntry? _entry;
  static Timer? _timer;

  void show(BuildContext context, String message, {bool isError = false}) {
    final overlay = rootNavigatorKey.currentState?.overlay ?? Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    _timer?.cancel();
    _entry?.remove();

    final bgColor = isError ? context.colorScheme.error : AppColor.primaryLight;
    _entry = OverlayEntry(
      builder: (_) => Positioned(
        top: 10,
        left: 16,
        right: 16,
        child: SafeArea(
          bottom: false,
          child: IgnorePointer(
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: AppSpacing.borderMedium,
                ),
                child: Row(
                  children: [
                    AppIcon(isError ? AppIcons.info : AppIcons.check, color: AppColor.white, size: 20),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        message,
                        style: const TextStyle(color: AppColor.white, fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(_entry!);
    _timer = Timer(const Duration(milliseconds: 4000), () {
      _entry?.remove();
      _entry = null;
    });
  }
}
