import 'dart:convert';

import 'package:file_picker/file_picker.dart';

abstract interface class BackupFiles {
  Future<bool> save(String fileName, String content);

  Future<String?> open();
}

final class PickerBackupFiles with _PickedBackup implements BackupFiles {
  const PickerBackupFiles();

  @override
  Future<bool> save(String fileName, String content) async =>
      await _saveWithPicker(fileName, content) != null;
}

final class DownloadBackupFiles with _PickedBackup implements BackupFiles {
  const DownloadBackupFiles();

  @override
  Future<bool> save(String fileName, String content) async {
    await _saveWithPicker(fileName, content);
    return true;
  }
}

const _jsonMimeType = 'application/json';
const int _maxBytes = 20 * 1024 * 1024;

Future<Uri?> _saveWithPicker(String fileName, String content) =>
    FilePicker.saveFile(
      fileName: fileName,
      bytes: utf8.encode(content),
      mimeType: _jsonMimeType,
    );

mixin _PickedBackup {
  Future<String?> open() async {
    try {
      final files = await FilePicker.pickFiles();
      if (files.isEmpty) return null;
      final file = files.first;
      final length = await file.length();
      if (length == null || length > _maxBytes) {
        throw const FormatException('The file is unreadable or too large');
      }
      return utf8.decode(await file.readAsBytes());
    } finally {
      await FilePicker.clearTemporaryFiles();
    }
  }
}
