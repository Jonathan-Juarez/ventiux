import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../theme/app_color.dart';

// Selecciona, recorta en 1:1 y comprime a WebP en el directorio interno de la app
class ImageStorageHelper {
  static Future<String?> pickCropAndSaveWebp({
    required BuildContext context,
    required ImageSource source,
    required String folderName,
    required String filePrefix,
    int maxDimension = 800,
    int quality = 80,
  }) async {
    final picked = await ImagePicker().pickImage(source: source, maxWidth: 1600, maxHeight: 1600, imageQuality: 90);
    if (picked == null || !context.mounted) return null;

    final primaryColor = context.colorScheme.primary;
    final cropped = await ImageCropper().cropImage(
      sourcePath: picked.path,
      aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
      compressQuality: 90,
      maxWidth: maxDimension,
      maxHeight: maxDimension,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Encuadrar foto',
          toolbarColor: primaryColor,
          toolbarWidgetColor: AppColor.white,
          lockAspectRatio: true,
          hideBottomControls: false,
        ),
        IOSUiSettings(
          title: 'Encuadrar foto',
          aspectRatioLockEnabled: true,
          resetAspectRatioEnabled: false,
        ),
      ],
    );
    if (cropped == null) return null;

    final docsDir = await getApplicationDocumentsDirectory();
    final targetDir = Directory(p.join(docsDir.path, folderName));
    if (!await targetDir.exists()) await targetDir.create(recursive: true);

    final baseName = '${filePrefix}_${DateTime.now().millisecondsSinceEpoch}';
    final webpPath = p.join(targetDir.path, '$baseName.webp');

    if (Platform.isAndroid || Platform.isIOS) {
      final compressed = await FlutterImageCompress.compressAndGetFile(
        cropped.path,
        webpPath,
        format: CompressFormat.webp,
        quality: quality,
        minWidth: maxDimension,
        minHeight: maxDimension,
      );
      if (compressed != null) return compressed.path;
    }

    final ext = p.extension(cropped.path).isEmpty ? '.jpg' : p.extension(cropped.path);
    final fallbackPath = p.join(targetDir.path, '$baseName$ext');
    await File(cropped.path).copy(fallbackPath);
    return fallbackPath;
  }
}
