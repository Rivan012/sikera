import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:path_provider/path_provider.dart';

class PickedAdminFile {
  final String name;
  final Uint8List bytes;
  final int sizeBytes;

  const PickedAdminFile({
    required this.name,
    required this.bytes,
    required this.sizeBytes,
  });

  String get readableSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}

class PickFileOutcome {
  final PickedAdminFile? file;
  final String? error;
  final bool canceled;

  const PickFileOutcome({
    this.file,
    this.error,
    this.canceled = false,
  });
}

class SaveFileOutcome {
  final bool success;
  final bool canceled;
  final String? location;
  final String? error;

  const SaveFileOutcome({
    required this.success,
    this.canceled = false,
    this.location,
    this.error,
  });
}

class AdminFileHelper {
  AdminFileHelper._();

  @visibleForTesting
  static Future<PickFileOutcome> Function({
    required List<String> allowedExtensions,
    required int maxBytes,
    required String dialogTitle,
  })?
  testPickHandler;

  @visibleForTesting
  static Future<SaveFileOutcome> Function({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  })?
  testSaveHandler;

  static Future<PickFileOutcome> pickPdf({int maxMb = 20}) => _pick(
    allowedExtensions: const ['pdf'],
    maxBytes: maxMb * 1024 * 1024,
    dialogTitle: 'Pilih berkas PDF materi',
  );

  static Future<PickFileOutcome> pickBannerImage({int maxMb = 5}) => _pick(
    allowedExtensions: const ['jpeg', 'jpg', 'png', 'gif', 'svg', 'webp'],
    maxBytes: maxMb * 1024 * 1024,
    dialogTitle: 'Pilih gambar banner modul',
  );

  static Future<PickFileOutcome> pickPosterImage({int maxMb = 5}) => _pick(
    allowedExtensions: const ['jpeg', 'jpg', 'png', 'webp'],
    maxBytes: maxMb * 1024 * 1024,
    dialogTitle: 'Pilih gambar poster Kaspro',
  );

  static Future<PickFileOutcome> pickExcel({
    int maxMb = 15,
    bool allowLegacyXls = true,
  }) => _pick(
    allowedExtensions: allowLegacyXls ? const ['xlsx', 'xls'] : const ['xlsx'],
    maxBytes: maxMb * 1024 * 1024,
    dialogTitle: 'Pilih berkas Excel (.xlsx)',
  );

  static Future<PickFileOutcome> _pick({
    required List<String> allowedExtensions,
    required int maxBytes,
    required String dialogTitle,
  }) async {
    if (testPickHandler != null) {
      return testPickHandler!(
        allowedExtensions: allowedExtensions,
        maxBytes: maxBytes,
        dialogTitle: dialogTitle,
      );
    }

    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: dialogTitle,
        type: FileType.custom,
        allowedExtensions: allowedExtensions,
      );
      if (picked == null) {
        return const PickFileOutcome(canceled: true);
      }

      final bytes = await picked.readAsBytes();
      if (bytes.isEmpty) {
        return const PickFileOutcome(
          error: 'Berkas kosong atau tidak dapat dibaca.',
        );
      }
      if (bytes.length > maxBytes) {
        final maxMb = (maxBytes / (1024 * 1024)).round();
        return PickFileOutcome(
          error: 'Ukuran berkas melebihi batas maksimal $maxMb MB.',
        );
      }

      final ext = picked.extension?.trim().toLowerCase() ?? '';
      if (ext.isNotEmpty && !allowedExtensions.contains(ext)) {
        return PickFileOutcome(
          error:
              'Format berkas tidak didukung. Gunakan: ${allowedExtensions.join(', ')}.',
        );
      }

      return PickFileOutcome(
        file: PickedAdminFile(
          name: picked.name,
          bytes: bytes,
          sizeBytes: bytes.length,
        ),
      );
    } catch (e) {
      return PickFileOutcome(error: 'Gagal memilih berkas: $e');
    }
  }

  static Future<SaveFileOutcome> saveExcel({
    required String fileName,
    required Uint8List bytes,
  }) async {
    const mime =
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
    if (testSaveHandler != null) {
      return testSaveHandler!(fileName: fileName, bytes: bytes, mimeType: mime);
    }

    try {
      final uri = await FilePicker.saveFile(
        dialogTitle: 'Simpan berkas Excel',
        fileName: fileName,
        bytes: bytes,
        mimeType: mime,
      );
      if (uri != null) {
        final display = uri.scheme == 'file'
            ? uri.toFilePath()
            : uri.toString();
        return SaveFileOutcome(success: true, location: display);
      }

      // On platforms where save dialog is canceled, respect user cancellation.
      return const SaveFileOutcome(success: false, canceled: true);
    } catch (_) {
      if (kIsWeb) {
        return const SaveFileOutcome(
          success: false,
          error: 'Gagal menyimpan berkas pada browser.',
        );
      }
      try {
        final dir = await getApplicationDocumentsDirectory();
        final file = File('${dir.path}${Platform.pathSeparator}$fileName');
        await file.writeAsBytes(bytes, flush: true);
        return SaveFileOutcome(success: true, location: file.path);
      } catch (e) {
        return SaveFileOutcome(
          success: false,
          error: 'Gagal menyimpan berkas: $e',
        );
      }
    }
  }
}
