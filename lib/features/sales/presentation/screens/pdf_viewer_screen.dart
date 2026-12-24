import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/layout/scaffold_format.dart';

// Vista previa de reporte PDF con acciones nativas de compartir e imprimir
class PdfViewerScreen extends StatelessWidget {
  final Uint8List pdfBytes;
  final String title;
  final String fileName;

  const PdfViewerScreen({
    super.key,
    required this.pdfBytes,
    required this.title,
    required this.fileName,
  });

  @override
  Widget build(BuildContext context) {
    return ScaffoldFormat(
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      actions: [
        IconButton(
          tooltip: 'Compartir PDF',
          icon: const AppIcon(AppIcons.share, size: 20),
          onPressed: () => Printing.sharePdf(bytes: pdfBytes, filename: fileName),
        ),
        IconButton(
          tooltip: 'Imprimir reporte',
          icon: const AppIcon(AppIcons.printer, size: 20),
          onPressed: () => Printing.layoutPdf(onLayout: (_) async => pdfBytes, name: fileName),
        ),
      ],
      body: ColoredBox(
        color: AppColor.tonalBg(context),
        child: PdfPreview(
          build: (_) async => pdfBytes,
          canChangeOrientation: false,
          canChangePageFormat: false,
          canDebug: false,
          allowPrinting: false,
          allowSharing: false,
          maxPageWidth: 700,
          loadingWidget: const Center(child: CircularProgressIndicator()),
          pdfFileName: fileName,
        ),
      ),
    );
  }
}
