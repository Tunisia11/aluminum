import 'dart:convert';
import 'dart:io';

Future<String?> readLocalFileAsDataUriImpl(
  String path, {
  required String mimeType,
  required int maxBytes,
}) async {
  final normalized = path.trim();
  if (normalized.isEmpty) {
    return null;
  }

  final file = File(normalized);
  if (!await file.exists()) {
    return null;
  }

  final stat = await file.stat();
  if (stat.size <= 0 || stat.size > maxBytes) {
    return null;
  }

  final bytes = await file.readAsBytes();
  if (bytes.isEmpty || bytes.length > maxBytes) {
    return null;
  }
  final encoded = base64Encode(bytes);
  return 'data:$mimeType;base64,$encoded';
}
