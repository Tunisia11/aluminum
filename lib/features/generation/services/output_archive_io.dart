import 'dart:convert';
import 'dart:io';

import 'package:aluminum/features/generation/models/generation_result.dart';
import 'package:aluminum/features/generation/services/output_archive.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

OutputArchive createPlatformOutputArchive() {
  return IoOutputArchive();
}

class IoOutputArchive implements OutputArchive {
  IoOutputArchive({http.Client? httpClient})
    : _httpClient = httpClient ?? http.Client();

  static const _indexFileName = 'index.json';
  final http.Client _httpClient;

  @override
  Future<ArchivedOutputs> save(GenerationResult result) async {
    final directory = await _outputDirectory();
    final indexFile = File('${directory.path}/$_indexFileName');
    final index = await _readIndex(indexFile);
    var changed = false;

    final modelPath = await _saveUrl(
      url: result.modelUrl,
      label: 'model',
      fallbackExtension: '.glb',
      directory: directory,
      index: index,
      onIndexChanged: () => changed = true,
    );

    final videoPath = await _saveUrl(
      url: result.videoUrl,
      label: 'video',
      fallbackExtension: '.mp4',
      directory: directory,
      index: index,
      onIndexChanged: () => changed = true,
    );

    if (changed) {
      await indexFile.writeAsString(jsonEncode(index), flush: true);
    }

    return ArchivedOutputs(
      modelPath: modelPath,
      videoPath: videoPath,
      directoryPath: directory.path,
    );
  }

  Future<Directory> _outputDirectory() async {
    final base = await getApplicationSupportDirectory();
    final directory = Directory('${base.path}/generated_outputs');
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  Future<Map<String, String>> _readIndex(File indexFile) async {
    if (!await indexFile.exists()) {
      return <String, String>{};
    }

    try {
      final raw = await indexFile.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return <String, String>{};
      }

      final map = <String, String>{};
      decoded.forEach((key, value) {
        if (value is String && key.isNotEmpty) {
          map[key] = value;
        }
      });
      return map;
    } catch (_) {
      return <String, String>{};
    }
  }

  Future<String?> _saveUrl({
    required String? url,
    required String label,
    required String fallbackExtension,
    required Directory directory,
    required Map<String, String> index,
    required void Function() onIndexChanged,
  }) async {
    final source = url?.trim() ?? '';
    if (source.isEmpty) {
      return null;
    }

    final existingPath = index[source];
    if (existingPath != null && existingPath.isNotEmpty) {
      final existingFile = File(existingPath);
      if (await existingFile.exists()) {
        return existingPath;
      }
      index.remove(source);
      onIndexChanged();
    }

    final uri = Uri.tryParse(source);
    if (uri == null || !uri.isAbsolute) {
      return null;
    }

    final response = await _httpClient.get(uri);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      return null;
    }

    final extension = _pickExtension(uri, fallbackExtension);
    final fileName =
        '${DateTime.now().millisecondsSinceEpoch}_${_safeLabel(label)}$extension';
    final file = File('${directory.path}/$fileName');
    await file.writeAsBytes(response.bodyBytes, flush: true);

    index[source] = file.path;
    onIndexChanged();
    return file.path;
  }

  String _pickExtension(Uri uri, String fallback) {
    final path = uri.path.trim();
    if (path.isEmpty || !path.contains('.')) {
      return fallback;
    }

    final dot = path.lastIndexOf('.');
    if (dot < 0 || dot == path.length - 1) {
      return fallback;
    }

    final ext = path.substring(dot).toLowerCase();
    if (ext.contains('/') || ext.length > 8) {
      return fallback;
    }
    return ext;
  }

  String _safeLabel(String value) {
    return value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
  }
}
