import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../../../core/utils/app_currency.dart';
import '../../domain/entities/combo.dart';
import '../../domain/entities/product.dart';

// Genera un PDF de catálogo con productos y combos seleccionados, convirtiendo WebP a PNG para pdf
class CatalogPdfService {
  static final _currency = AppCurrency.formatter;

  static Future<pw.MemoryImage?> _loadPdfImage(String? path, {int targetWidth = 360}) async {
    if (path == null || path.isEmpty) return null;
    final file = File(path);
    if (!await file.exists()) return null;
    try {
      final rawBytes = await file.readAsBytes();
      final codec = await ui.instantiateImageCodec(rawBytes, targetWidth: targetWidth);
      final frame = await codec.getNextFrame();
      final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      frame.image.dispose();
      codec.dispose();
      if (data == null) return null;
      return pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      return null;
    }
  }

  static Future<Uint8List> generateCatalogPdf({
    required List<Product> products,
    required List<Combo> combos,
    required Map<int, Product> productsById,
    String businessName = '',
    String businessLogoPath = '',
  }) async {
    final pdf = pw.Document();
    final logoImage = await _loadPdfImage(businessLogoPath, targetWidth: 200);
    final productImages = <int, pw.MemoryImage?>{};
    for (final product in products) {
      if (product.id != null) {
        productImages[product.id!] = await _loadPdfImage(product.imagePath);
      }
    }
    final comboImages = <int, pw.MemoryImage?>{};
    for (final combo in combos) {
      if (combo.id == null) continue;
      final firstWithPhoto = combo.items
          .map((i) => productsById[i.productId]?.imagePath)
          .firstWhere((path) => path != null && path.isNotEmpty, orElse: () => null);
      comboImages[combo.id!] = await _loadPdfImage(firstWithPhoto);
    }

    final displayBusiness = businessName.trim().isNotEmpty ? businessName.trim() : 'Ventiux';
    final dateStr = DateFormat('dd/MM/yyyy', 'es').format(DateTime.now());

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (_) => [
          pw.Row(
            children: [
              if (logoImage != null) ...[
                pw.ClipRRect(
                  horizontalRadius: 8,
                  verticalRadius: 8,
                  child: pw.Image(logoImage, width: 48, height: 48, fit: pw.BoxFit.cover),
                ),
                pw.SizedBox(width: 12),
              ],
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(displayBusiness, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: PdfColors.green900)),
                    pw.Text('Catálogo · $dateStr', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Divider(color: PdfColors.grey300, thickness: 1),
          if (products.isNotEmpty) ...[
            pw.SizedBox(height: 10),
            pw.Text('PRODUCTOS (${products.length})', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800)),
            pw.SizedBox(height: 8),
            pw.Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final product in products) _buildProductCard(product, productImages[product.id]),
              ],
            ),
          ],
          if (combos.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            pw.Text('COMBOS (${combos.length})', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800)),
            pw.SizedBox(height: 8),
            for (final combo in combos) _buildComboRow(combo, productsById, comboImages[combo.id]),
          ],
        ],
      ),
    );

    return pdf.save();
  }

  static pw.Widget _buildProductCard(Product product, pw.MemoryImage? image) {
    return pw.Container(
      width: 264,
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: PdfColors.grey300, width: 0.8),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Container(
            width: 68,
            height: 68,
            decoration: pw.BoxDecoration(color: PdfColors.grey200, borderRadius: pw.BorderRadius.circular(6)),
            child: image != null
                ? pw.ClipRRect(
                    horizontalRadius: 6,
                    verticalRadius: 6,
                    child: pw.Image(image, fit: pw.BoxFit.cover),
                  )
                : pw.Center(child: pw.Text('Sin foto', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600))),
          ),
          pw.SizedBox(width: 10),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(product.name, maxLines: 2, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColors.grey900)),
                pw.SizedBox(height: 2),
                pw.Text(product.category, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
                pw.SizedBox(height: 4),
                pw.Text(_currency.format(product.salePrice), style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.grey900)),
                if (product.hasBundle)
                  pw.Text(
                    'Paquete: ${product.bundleQuantity}× ${_currency.format(product.bundlePrice)}',
                    style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.green800),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildComboRow(Combo combo, Map<int, Product> productsById, pw.MemoryImage? image) {
    final includes = combo.items
        .map((i) => '${i.quantity}x ${productsById[i.productId]?.name ?? "Producto"}')
        .join(', ');
    final savings = combo.savings(productsById);

    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 8),
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: PdfColors.grey300, width: 0.8),
      ),
      child: pw.Row(
        children: [
          pw.Container(
            width: 56,
            height: 56,
            decoration: pw.BoxDecoration(color: PdfColors.grey200, borderRadius: pw.BorderRadius.circular(6)),
            child: image != null
                ? pw.ClipRRect(
                    horizontalRadius: 6,
                    verticalRadius: 6,
                    child: pw.Image(image, fit: pw.BoxFit.cover),
                  )
                : pw.Center(child: pw.Text('Combo', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600))),
          ),
          pw.SizedBox(width: 10),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(combo.name, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColors.grey900)),
                pw.SizedBox(height: 2),
                pw.Text('Incluye: $includes', maxLines: 2, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
              ],
            ),
          ),
          pw.SizedBox(width: 8),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(_currency.format(combo.salePrice), style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.grey900)),
              if (savings > 0)
                pw.Text(
                  'Descuento ${_currency.format(savings)}',
                  style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: PdfColors.green800),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
