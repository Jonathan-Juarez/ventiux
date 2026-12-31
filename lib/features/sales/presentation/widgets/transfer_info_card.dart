import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/app_currency.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/controls/button_format.dart';
import '../../../../core/widgets/layout/container_format.dart';
import '../../../../core/widgets/overlays/snack_bar_format.dart';
import '../../../settings/presentation/providers/settings_provider.dart';

// Agrupa dígitos en bloques de cuatro para lectura rápida de CLABE o tarjeta
String _groupAccountDigits(String raw) {
  final digits = raw.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return '';
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && i % 4 == 0) buf.write(' ');
    buf.write(digits[i]);
  }
  return buf.toString();
}

// Tarjeta bancaria visual reutilizable en Ajustes (vista previa) y al cobrar
class BankTransferCard extends StatelessWidget {
  final String bankName;
  final String accountHolder;
  final String accountNumber;
  final String note;
  final Widget? trailing;

  const BankTransferCard({
    super.key,
    required this.bankName,
    required this.accountHolder,
    required this.accountNumber,
    this.note = '',
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final bank = bankName.trim();
    final holder = accountHolder.trim();
    final grouped = _groupAccountDigits(accountNumber);
    final noteText = note.trim();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgStart = isDark ? const Color(0xFF143526) : const Color(0xFF145338);
    final bgEnd = isDark ? const Color(0xFF0E241A) : const Color(0xFF1F6E4A);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: AppSpacing.borderMedium,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [bgStart, bgEnd],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.account_balance_rounded, size: 18, color: Colors.white.withValues(alpha: 0.9)),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  bank.isNotEmpty ? bank.toUpperCase() : 'BANCO',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.labelMedium?.copyWith(
                    color: Colors.white.withValues(alpha: bank.isNotEmpty ? 0.95 : 0.55),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            grouped.isNotEmpty ? grouped : '0000 0000 0000 0000',
            style: context.textTheme.titleMedium?.copyWith(
              color: Colors.white.withValues(alpha: grouped.isNotEmpty ? 1.0 : 0.45),
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            holder.isNotEmpty ? holder.toUpperCase() : 'TITULAR DE LA CUENTA',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.labelSmall?.copyWith(
              color: Colors.white.withValues(alpha: holder.isNotEmpty ? 0.9 : 0.5),
              letterSpacing: 0.6,
            ),
          ),
          if (noteText.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.2),
                borderRadius: AppSpacing.borderSmall,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.sticky_note_2_outlined, size: 14, color: Colors.white.withValues(alpha: 0.85)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      noteText,
                      style: context.textTheme.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.95)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// Muestra la tarjeta bancaria al cobrar por transferencia con copia rápida y QR local
class TransferInfoCard extends ConsumerWidget {
  final double? amount;
  const TransferInfoCard({super.key, this.amount});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    if (!settings.hasTransferInfo) {
      return ContainerFormat(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          children: [
            AppIcon(AppIcons.info, size: 16, color: context.colorScheme.onSurfaceVariant),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                'Agrega tu CLABE o tarjeta en Ajustes para mostrarla aquí al cobrar.',
                style: context.textTheme.bodySmall,
              ),
            ),
          ],
        ),
      );
    }

    final amountLine = (amount != null && amount! > 0) ? '\nMonto: ${AppCurrency.format(amount)}' : '';
    final payload = '${settings.copyableTransferText}$amountLine';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BankTransferCard(
          bankName: settings.bankName,
          accountHolder: settings.accountHolder,
          accountNumber: settings.transferAccount,
          note: settings.transferNote,
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Expanded(
              child: ButtonFormat(
                label: 'Copiar datos',
                variant: ButtonFormatVariant.secondary,
                icon: AppIcon(AppIcons.copy, size: 16, color: context.colorScheme.onSurface),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: payload));
                  if (!context.mounted) return;
                  SnackBarFormat().show(context, 'Datos de transferencia copiados.');
                },
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: ButtonFormat(
                label: 'Ver QR',
                variant: ButtonFormatVariant.secondary,
                icon: Icon(Icons.qr_code_rounded, size: 17, color: context.colorScheme.onSurface),
                onPressed: () => showDialog<void>(
                  context: context,
                  barrierColor: AppColor.glassBarrierColor(context),
                  builder: (ctx) => _TransferQrDialog(
                    payload: payload,
                    amount: amount,
                    bankName: settings.bankName,
                    note: settings.transferNote,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TransferQrDialog extends StatelessWidget {
  final String payload;
  final double? amount;
  final String bankName;
  final String note;

  const _TransferQrDialog({
    required this.payload,
    this.amount,
    required this.bankName,
    required this.note,
  });

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final qrSize = (screenHeight * 0.42).clamp(120.0, 196.0);
    return AlertDialog(
      title: Text(bankName.trim().isNotEmpty ? 'Transferencia · ${bankName.trim()}' : 'Datos de transferencia'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: AppSpacing.borderSmall,
              ),
              child: SizedBox(
                width: qrSize,
                height: qrSize,
                child: CustomPaint(painter: _QrPainter(data: payload)),
              ),
            ),
            if (amount != null && amount! > 0) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Monto: ${AppCurrency.format(amount)}',
                style: context.textTheme.titleMedium?.copyWith(color: context.colorScheme.primary),
              ),
            ],
            const SizedBox(height: AppSpacing.xxs),
            Text(
              note.trim().isNotEmpty
                  ? 'Escanea para ver los datos.\n${note.trim()}'
                  : 'Escanea con la cámara para ver y copiar los datos.',
              textAlign: TextAlign.center,
              style: context.textTheme.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cerrar')),
      ],
    );
  }
}

// Dibuja un código QR local usando el generador integrado de pdf sin paquetes adicionales
class _QrPainter extends CustomPainter {
  final String data;
  const _QrPainter({required this.data});

  @override
  void paint(Canvas canvas, Size size) {
    final elements = pw.Barcode.qrCode().make(data, width: size.width, height: size.height);
    final paint = Paint()..color = const Color(0xFF000000);
    for (final el in elements) {
      if (el is pw.BarcodeBar && el.black) {
        canvas.drawRect(Rect.fromLTWH(el.left, el.top, el.width + 0.2, el.height + 0.2), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrPainter oldDelegate) => oldDelegate.data != data;
}
