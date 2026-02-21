import 'dart:typed_data';

class ChatAttachment {
  const ChatAttachment({
    required this.id,
    required this.name,
    required this.bytes,
    required this.sizeBytes,
    this.mimeType,
    this.extension,
  });

  final String id;
  final String name;
  final Uint8List bytes;
  final int sizeBytes;
  final String? mimeType;
  final String? extension;

  bool get isImage => (mimeType ?? '').startsWith('image/');

  String get prettySize {
    if (sizeBytes < 1024) {
      return '$sizeBytes B';
    }
    final kib = sizeBytes / 1024;
    if (kib < 1024) {
      return '${kib.toStringAsFixed(1)} KB';
    }
    final mib = kib / 1024;
    return '${mib.toStringAsFixed(1)} MB';
  }
}
