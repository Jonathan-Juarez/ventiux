import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../../../core/utils/app_currency.dart';
import '../../domain/entities/sale.dart';
import '../../domain/entities/sales_event.dart';

// Genera el reporte PDF de jornada alineado con el balance real (cobrado, por cobrar e inversión)
class PdfReportService {
  static final NumberFormat _currencyFormat = AppCurrency.formatter;
  static final DateFormat _dateFormat = DateFormat('dd/MM/yyyy HH:mm', 'es');
  static final DateFormat _dayFormat = DateFormat('dd/MM/yyyy', 'es');

  static Future<Uint8List> generateEventReportPdf({
    required SalesEvent event,
    required List<Sale> sales,
    required double totalSales,
    double collectedTotal = 0.0,
    required double totalExpenses,
    List<({String productName, int quantity, double totalCost})> soldProductCosts = const [],
    required double netProfit,
    required double cashTotal,
    required double cardTotal,
    double cardFeesTotal = 0.0,
    required double transferTotal,
    double pendingApartadosTotal = 0.0,
    String businessName = '',
  }) async {
    final pdf = pw.Document();
    final productQuantities = <String, int>{};
    final productTotals = <String, double>{};
    var totalItemsSold = 0;
    final totalDiscounts = sales.fold<double>(0.0, (sum, s) => sum + s.discountAmount);
    final totalExtraProfit = sales.fold<double>(0.0, (sum, s) => sum + s.extraProfit);
    final effectiveCollected = collectedTotal > 0 ? collectedTotal : (cashTotal + cardTotal + transferTotal);

    for (final sale in sales) {
      for (final item in sale.items) {
        productQuantities[item.productName] = (productQuantities[item.productName] ?? 0) + item.quantity;
        productTotals[item.productName] = (productTotals[item.productName] ?? 0) + item.subtotal;
        totalItemsSold += item.quantity;
      }
    }

    final sortedProducts = productQuantities.keys.toList()
      ..sort((a, b) => (productQuantities[b] ?? 0).compareTo(productQuantities[a] ?? 0));

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      businessName.trim().isNotEmpty ? businessName.trim() : 'Ventiux',
                      style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: PdfColors.green900),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Reporte de jornada · ${event.name}',
                      style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800),
                    ),
                    if (event.description != null && event.description!.trim().isNotEmpty)
                      pw.Text(event.description!.trim(), style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
                    if (event.discountPercent > 0)
                      pw.Text(
                        'Descuento del evento: ${event.discountPercent.toStringAsFixed(event.discountPercent % 1 == 0 ? 0 : 1)}%',
                        style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.green800),
                      ),
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: pw.BoxDecoration(
                      color: event.isActive ? PdfColors.green50 : PdfColors.orange50,
                      borderRadius: pw.BorderRadius.circular(6),
                      border: pw.Border.all(color: event.isActive ? PdfColors.green700 : PdfColors.orange700, width: 0.8),
                    ),
                    child: pw.Text(
                      event.isActive ? 'ACTIVA' : 'FINALIZADA',
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                        color: event.isActive ? PdfColors.green900 : PdfColors.orange900,
                      ),
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text('Fecha: ${_dayFormat.format(event.createdAt)}', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 14),
          // Resumen protagonista equivalente a la tarjeta de Jornada
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(color: PdfColors.green900, borderRadius: pw.BorderRadius.circular(10)),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('TOTAL COBRADO', style: const pw.TextStyle(fontSize: 8, color: PdfColors.green100)),
                pw.SizedBox(height: 2),
                pw.Text(_currencyFormat.format(effectiveCollected), style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: PdfColors.white)),
                if (pendingApartadosTotal > 0) ...[
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'Total vendido: ${_currencyFormat.format(totalSales)}  ·  Por cobrar: ${_currencyFormat.format(pendingApartadosTotal)}',
                    style: const pw.TextStyle(fontSize: 9, color: PdfColors.amber100),
                  ),
                ],
                pw.SizedBox(height: 10),
                pw.Divider(color: PdfColors.green700, thickness: 0.8),
                pw.SizedBox(height: 8),
                pw.Row(
                  children: [
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('Ganancia neta', style: const pw.TextStyle(fontSize: 8, color: PdfColors.green100)),
                          pw.SizedBox(height: 2),
                          pw.Text(_currencyFormat.format(netProfit), style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: PdfColors.white)),
                        ],
                      ),
                    ),
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('Inversión total', style: const pw.TextStyle(fontSize: 8, color: PdfColors.green100)),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            totalExpenses > 0 ? '-${_currencyFormat.format(totalExpenses)}' : _currencyFormat.format(totalExpenses),
                            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: PdfColors.white),
                          ),
                        ],
                      ),
                    ),
                    if (totalExtraProfit > 0)
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('Ganancia extra', style: const pw.TextStyle(fontSize: 8, color: PdfColors.green100)),
                            pw.SizedBox(height: 2),
                            pw.Text('+${_currencyFormat.format(totalExtraProfit)}', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: PdfColors.white)),
                          ],
                        ),
                      ),
                    if (cardFeesTotal > 0)
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('Comisión terminal', style: const pw.TextStyle(fontSize: 8, color: PdfColors.green100)),
                            pw.SizedBox(height: 2),
                            pw.Text('-${_currencyFormat.format(cardFeesTotal)}', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: PdfColors.white)),
                          ],
                        ),
                      ),
                    if (totalDiscounts > 0)
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('Descuentos otorgados', style: const pw.TextStyle(fontSize: 8, color: PdfColors.green100)),
                            pw.SizedBox(height: 2),
                            pw.Text('-${_currencyFormat.format(totalDiscounts)}', style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: PdfColors.white)),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Text('COBRADO POR MÉTODO', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.grey700)),
          pw.SizedBox(height: 4),
          pw.Row(
            children: [
              _buildMetricBox('Efectivo', _currencyFormat.format(cashTotal)),
              pw.SizedBox(width: 8),
              _buildMetricBox(
                'Tarjeta',
                cardFeesTotal > 0
                    ? '${_currencyFormat.format(cardTotal)} (Neto ${_currencyFormat.format(cardTotal - cardFeesTotal)})'
                    : _currencyFormat.format(cardTotal),
              ),
              pw.SizedBox(width: 8),
              _buildMetricBox('Transferencia', _currencyFormat.format(transferTotal)),
            ],
          ),
          if (event.cashCounted != null) ...[
            pw.SizedBox(height: 10),
            pw.Text('CIERRE DE CAJA', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.grey700)),
            pw.SizedBox(height: 4),
            pw.Row(
              children: [
                _buildMetricBox('Efectivo esperado', _currencyFormat.format(cashTotal)),
                pw.SizedBox(width: 8),
                _buildMetricBox('Efectivo contado', _currencyFormat.format(event.cashCounted!)),
                pw.SizedBox(width: 8),
                _buildMetricBox(
                  'Diferencia',
                  (event.cashCounted! - cashTotal).abs() < 0.01
                      ? 'Exacto'
                      : '${event.cashCounted! > cashTotal ? "+" : "-"}${_currencyFormat.format((event.cashCounted! - cashTotal).abs())}',
                ),
              ],
            ),
          ],
          pw.SizedBox(height: 14),
          pw.Text('PRODUCTOS VENDIDOS ($totalItemsSold unidades)', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800)),
          pw.SizedBox(height: 6),
          if (sortedProducts.isEmpty)
            pw.Text('No se registraron ventas de productos.', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600))
          else
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    _tableHeader('Producto'),
                    _tableHeader('Cant.', align: pw.TextAlign.center),
                    _tableHeader('Subtotal', align: pw.TextAlign.right),
                  ],
                ),
                ...sortedProducts.map((pName) => pw.TableRow(
                      children: [
                        _tableCell(pName),
                        _tableCell('${productQuantities[pName] ?? 0}', align: pw.TextAlign.center),
                        _tableCell(_currencyFormat.format(productTotals[pName] ?? 0.0), align: pw.TextAlign.right),
                      ],
                    )),
              ],
            ),
          pw.SizedBox(height: 14),
          pw.Text('INVERSIÓN (${soldProductCosts.length + event.expenses.length} conceptos)', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800)),
          pw.SizedBox(height: 6),
          if (event.expenses.isEmpty && soldProductCosts.isEmpty)
            pw.Text('Sin inversión ni gastos registrados.', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600))
          else
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    _tableHeader('Concepto'),
                    _tableHeader('Tipo', align: pw.TextAlign.center),
                    _tableHeader('Monto', align: pw.TextAlign.right),
                  ],
                ),
                ...soldProductCosts.map((c) => pw.TableRow(
                      children: [
                        _tableCell('${c.productName} (${c.quantity} ${c.quantity == 1 ? "vendido" : "vendidos"})'),
                        _tableCell('Automático', align: pw.TextAlign.center),
                        _tableCell('-${_currencyFormat.format(c.totalCost)}', align: pw.TextAlign.right),
                      ],
                    )),
                ...event.expenses.map((expense) => pw.TableRow(
                      children: [
                        _tableCell(expense.description),
                        _tableCell('Extra', align: pw.TextAlign.center),
                        _tableCell('-${_currencyFormat.format(expense.amount)}', align: pw.TextAlign.right),
                      ],
                    )),
              ],
            ),
          pw.SizedBox(height: 14),
          pw.Text('HISTORIAL DE TICKETS (${sales.length})', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800)),
          pw.SizedBox(height: 6),
          if (sales.isEmpty)
            pw.Text('Sin tickets registrados en esta jornada.', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600))
          else
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    _tableHeader('Folio'),
                    _tableHeader('Fecha'),
                    _tableHeader('Cliente'),
                    _tableHeader('Estado'),
                    _tableHeader('Pagado', align: pw.TextAlign.right),
                    _tableHeader('Pend.', align: pw.TextAlign.right),
                    _tableHeader('Total', align: pw.TextAlign.right),
                  ],
                ),
                ...sales.map((sale) => pw.TableRow(
                      children: [
                        _tableCell(sale.id != null ? '#${sale.id.toString().padLeft(4, '0')}' : '-'),
                        _tableCell(_dateFormat.format(sale.dateTime)),
                        _tableCell(sale.customerName?.isNotEmpty == true ? sale.customerName! : 'Cliente general'),
                        _tableCell(sale.status),
                        _tableCell(_currencyFormat.format(sale.totalPaid), align: pw.TextAlign.right),
                        _tableCell(
                          sale.pendingBalance > 0 ? _currencyFormat.format(sale.pendingBalance) : '-',
                          align: pw.TextAlign.right,
                        ),
                        _tableCell(_currencyFormat.format(sale.totalAmount), align: pw.TextAlign.right),
                      ],
                    )),
              ],
            ),
        ],
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildMetricBox(String title, String value) => pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 10),
          decoration: pw.BoxDecoration(
            color: PdfColors.grey100,
            borderRadius: pw.BorderRadius.circular(6),
            border: pw.Border.all(color: PdfColors.grey300, width: 0.6),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(title, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
              pw.SizedBox(height: 2),
              pw.Text(value, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.grey900)),
            ],
          ),
        ),
      );

  static pw.Widget _tableHeader(String text, {pw.TextAlign align = pw.TextAlign.left}) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 4),
        child: pw.Text(text, textAlign: align, style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800)),
      );

  static pw.Widget _tableCell(String text, {pw.TextAlign align = pw.TextAlign.left}) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 3.5),
        child: pw.Text(text, textAlign: align, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey800)),
      );
}
