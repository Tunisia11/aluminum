import 'package:aluminum/core/utils/local_data_uri_stub.dart'
    if (dart.library.io) 'package:aluminum/core/utils/local_data_uri_io.dart';

Future<String?> readLocalFileAsDataUri(
  String path, {
  required String mimeType,
  int maxBytes = 40 * 1024 * 1024,
}) {
  return readLocalFileAsDataUriImpl(
    path,
    mimeType: mimeType,
    maxBytes: maxBytes,
  );
}
