import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

/// [FilePicker.saveFile], returning the saved file's name, or null when the
/// user cancelled. A browser just downloads the file and reports no path, so on
/// the web this is always [fileName].
Future<String?> saveFile({
  required String fileName,
  required Uint8List bytes,
  required String mimeType,
  String? initialDirectory,
}) async {
  final saved = await FilePicker.saveFile(
    fileName: fileName,
    bytes: bytes,
    mimeType: mimeType,
    initialDirectory: initialDirectory,
  );
  if (kIsWeb) return fileName;
  return saved?.pathSegments.last;
}
