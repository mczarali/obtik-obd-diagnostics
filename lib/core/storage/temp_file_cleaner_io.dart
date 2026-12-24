import 'dart:io';

void deleteTempImportFileIfExists(String path) {
  try {
    final f = File(path);
    if (f.existsSync()) f.deleteSync();
  } catch (_) {}
}
