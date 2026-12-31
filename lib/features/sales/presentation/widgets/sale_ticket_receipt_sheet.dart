import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/controls/button_format.dart';
import '../../../../core/widgets/layout/container_format.dart';
import '../../../../core/widgets/overlays/snack_bar_format.dart';
import '../../domain/entities/sale.dart';

// Tintas fijas de papel térmico para mantener el recibo siempre claro y legible
const _paperBg = Color(0xFFFFFFFF);
const _inkPrimary = Color(0xFF0F172A);
const _inkSecondary = Color(0xFF4B5563);
const _inkDivider = Color(0xFFD1D5DB);
const _inkSuccess = Color(0xFF1B5E20);
const _inkWarning = Color(0xFFF57C00);
const _inkOrder = AppColor.statusOrder;
const _inkError = Color(0xFFC62828);

// Ticket con efecto de impresora térmica en papel siempre claro y compartido PNG
class SaleTicketReceiptSheet {
  static Future<void> show({
    required BuildContext context,
    required Sale sale,
    required NumberFormat currencyFormatter,
    String businessName = '',
    String businessLogoPath = '',
    List<String> loyaltyLines = const [],
  }) {
    return showDialog<void>(
      context: context,
      barrierColor: AppColor.glassBarrierColor(context),
      builder: (ctx) => _ThermalTicketDialog(
        sale: sale,
        currencyFormatter: currencyFormatter,
        businessName: businessName,
        businessLogoPath: businessLogoPath,
        loyaltyLines: loyaltyLines,
      ),
    );
  }
}

class _ThermalTicketDialog extends StatefulWidget {
  final Sale sale;
  final NumberFormat currencyFormatter;
  final String businessName;
  final String businessLogoPath;
  final List<String> loyaltyLines;

  const _ThermalTicketDialog({
    required this.sale,
    required this.currencyFormatter,
    required this.businessName,
    required this.businessLogoPath,
    this.loyaltyLines = const [],
  });

  @override
  State<_ThermalTicketDialog> createState() => _ThermalTicketDialogState();
}

class _ThermalTicketDialogState extends State<_ThermalTicketDialog>
    with SingleTickerProviderStateMixin {
  final GlobalKey _receiptKey = GlobalKey();
  late final AnimationController _printController;
  late final CurvedAnimation _printCurve;
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();
    _printController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _printCurve = CurvedAnimation(
      parent: _printController,
      curve: Curves.easeOutCubic,
    );
    HapticFeedback.lightImpact();
    _printController.forward();
  }

  @override
  void dispose() {
    _printCurve.dispose();
    _printController.dispose();
    super.dispose();
  }

  Future<void> _shareAsImage() async {
    final boundary =
        _receiptKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null) return;
    setState(() => _isSharing = true);
    try {
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (byteData == null) throw StateError('No se pudo generar la imagen');
      final bytes = byteData.buffer.asUint8List();
      final tempDir = await getTemporaryDirectory();
      final folio = widget.sale.id != null
          ? widget.sale.id.toString().padLeft(4, '0')
          : 'venta';
      final filePath = p.join(tempDir.path, 'ticket_$folio.png');
      await File(filePath).writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(filePath, mimeType: 'image/png')],
          subject: 'Ticket #$folio',
        ),
      );
    } catch (_) {
      if (mounted) {
        SnackBarFormat().show(
          context,
          'No se pudo compartir la imagen del ticket.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sale = widget.sale;
    final customer = sale.customerName?.isNotEmpty == true
        ? sale.customerName!
        : 'Cliente general';
    final dateStr = DateFormat('dd/MM/yyyy HH:mm', 'es').format(sale.dateTime);
    final folio = sale.id != null
        ? '#${sale.id.toString().padLeft(4, '0')}'
        : '';
    final hasLogo = widget.businessLogoPath.isNotEmpty;
    final dotColor = sale.isPedido
        ? _inkOrder
        : (sale.isApartado ? _inkWarning : _inkSuccess);

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xl,
      ),
      child: RepaintBoundary(
        child: ClipRRect(
          borderRadius: AppSpacing.borderLarge,
          child: GlassSurface(
            padding: const EdgeInsets.all(AppSpacing.md),
            borderRadius: AppSpacing.borderLarge,
            child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Ranura superior de impresora térmica
                    Container(
                      height: 18,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1F2937),
                        borderRadius: AppSpacing.borderPill,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: Color(0xFF66BB6A),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Container(
                              height: 3,
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.65),
                                borderRadius: AppSpacing.borderPill,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: AnimatedBuilder(
                        animation: _printCurve,
                        builder: (_, child) => ClipRect(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            heightFactor: _printCurve.value.clamp(0.0, 1.0),
                            child: child,
                          ),
                        ),
                        child: RepaintBoundary(
                          key: _receiptKey,
                          child: ClipPath(
                            clipper: const _ZigzagBottomClipper(),
                            child: Container(
                              color: _paperBg,
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.md,
                                AppSpacing.md,
                                AppSpacing.md,
                                AppSpacing.lg + 6,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Center(
                                    child: hasLogo
                                        ? ClipRRect(
                                            borderRadius:
                                                AppSpacing.borderSmall,
                                            child: Image.file(
                                              File(widget.businessLogoPath),
                                              width: 56,
                                              height: 56,
                                              cacheWidth: 200,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, _, _) => Image.asset('assets/ventiux_light.png', height: 40, fit: BoxFit.contain),
                                            ),
                                          )
                                        : Image.asset(
                                            'assets/ventiux_light.png',
                                            height: 40,
                                            fit: BoxFit.contain,
                                          ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    widget.businessName.trim().isNotEmpty
                                        ? widget.businessName.trim()
                                        : 'Ventiux',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: _inkPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    folio.isNotEmpty
                                        ? 'Ticket $folio · $dateStr'
                                        : dateStr,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: _inkSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  const _DashedDivider(color: _inkDivider),
                                  const SizedBox(height: AppSpacing.sm),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          customer,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: _inkPrimary,
                                          ),
                                        ),
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 7,
                                            height: 7,
                                            decoration: BoxDecoration(
                                              color: dotColor,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            sale.status,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: _inkSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  for (final item in sale.items)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 2,
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${item.quantity}x ${item.productName}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                color: _inkPrimary,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            widget.currencyFormatter.format(
                                              item.subtotal,
                                            ),
                                            style: const TextStyle(
                                              fontSize: 13,
                                              color: _inkPrimary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  if (sale.discountSummary != null &&
                                      sale.discountSummary!.trim().isNotEmpty) ...[
                                    const SizedBox(height: AppSpacing.xs),
                                    for (final line
                                        in sale.discountSummary!.split('\n'))
                                      Builder(
                                        builder: (_) {
                                          final parts = line.split('|');
                                          final label = parts.first;
                                          final amount = parts.length > 1
                                              ? (double.tryParse(parts[1]) ??
                                                    0.0)
                                              : 0.0;
                                          return Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 1.5,
                                            ),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    label,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      color: _inkSuccess,
                                                    ),
                                                  ),
                                                ),
                                                Text(
                                                  '-${widget.currencyFormatter.format(amount)}',
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                    color: _inkSuccess,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        },
                                      ),
                                  ] else if (sale.discountAmount > 0) ...[
                                    const SizedBox(height: AppSpacing.xs),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          'Descuento aplicado',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: _inkSuccess,
                                          ),
                                        ),
                                        Text(
                                          '-${widget.currencyFormatter.format(sale.discountAmount)}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: _inkSuccess,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  if (sale.extraProfit > 0) ...[
                                    const SizedBox(height: AppSpacing.xs),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          'Ganancia extra',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: _inkPrimary,
                                          ),
                                        ),
                                        Text(
                                          '+${widget.currencyFormatter.format(sale.extraProfit)}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: _inkSuccess,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  const SizedBox(height: AppSpacing.sm),
                                  const _DashedDivider(color: _inkDivider),
                                  const SizedBox(height: AppSpacing.sm),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'Total',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: _inkPrimary,
                                        ),
                                      ),
                                      Text(
                                        widget.currencyFormatter.format(
                                          sale.totalAmount,
                                        ),
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w700,
                                          color: _inkPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'Pagado',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: _inkSecondary,
                                        ),
                                      ),
                                      Text(
                                        widget.currencyFormatter.format(
                                          sale.totalPaid,
                                        ),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: _inkSuccess,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (sale.pendingBalance > 0) ...[
                                    const SizedBox(height: 2),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          'Saldo pendiente',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: _inkSecondary,
                                          ),
                                        ),
                                        Text(
                                          widget.currencyFormatter.format(
                                            sale.pendingBalance,
                                          ),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: _inkError,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  if (sale.payments.isNotEmpty) ...[
                                    const SizedBox(height: AppSpacing.sm),
                                    const _DashedDivider(color: _inkDivider),
                                    const SizedBox(height: AppSpacing.xs),
                                    const Text(
                                      'Pagos registrados',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: _inkSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    for (final payment in sale.payments)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 1.5,
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                '${payment.paymentMethod} · ${DateFormat('dd/MM HH:mm', 'es').format(payment.dateTime)}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: _inkSecondary,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              widget.currencyFormatter.format(
                                                payment.amount,
                                              ),
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: _inkPrimary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                  if (widget.loyaltyLines.isNotEmpty) ...[
                                    const SizedBox(height: AppSpacing.sm),
                                    const _DashedDivider(color: _inkDivider),
                                    const SizedBox(height: AppSpacing.xs),
                                    const Text(
                                      'Tarjeta de lealtad',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: _inkSuccess,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    for (final line in widget.loyaltyLines)
                                      Text(
                                        line,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: _inkPrimary,
                                        ),
                                      ),
                                  ],
                                  if (sale.notes != null &&
                                      sale.notes!.isNotEmpty) ...[
                                    const SizedBox(height: AppSpacing.sm),
                                    Text(
                                      'Nota: ${sale.notes}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: _inkSecondary,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                  const SizedBox(height: AppSpacing.sm),
                                  const Text(
                                    '¡Gracias por tu compra!',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: _inkSecondary,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: ButtonFormat(
                            label: 'Cerrar ticket',
                            variant: ButtonFormatVariant.secondary,
                            isExpanded: true,
                            onPressed: () => Navigator.pop(context),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: ButtonFormat(
                            label: 'Compartir ticket',
                            isLoading: _isSharing,
                            isExpanded: true,
                            onPressed: _isSharing ? null : _shareAsImage,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ZigzagBottomClipper extends CustomClipper<Path> {
  const _ZigzagBottomClipper();

  @override
  Path getClip(Size size) {
    const toothWidth = 12.0;
    const toothHeight = 7.0;
    final path = Path()..lineTo(0, size.height - toothHeight);
    var x = 0.0;
    while (x < size.width) {
      path.lineTo(x + toothWidth / 2, size.height);
      path.lineTo(x + toothWidth, size.height - toothHeight);
      x += toothWidth;
    }
    path
      ..lineTo(size.width, 0)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _DashedDivider extends StatelessWidget {
  final Color color;
  const _DashedDivider({required this.color});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, constraints) {
        final count = (constraints.maxWidth / 8).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            count,
            (_) => Container(width: 4, height: 1, color: color),
          ),
        );
      },
    );
  }
}
