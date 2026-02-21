import 'dart:convert';
import 'dart:typed_data';

import 'package:aluminum/features/generation/models/tripo_task.dart';
import 'package:http/http.dart' as http;

class TripoClient {
  TripoClient({required String apiKey, Uri? baseUri, http.Client? httpClient})
    : _apiKey = apiKey,
      _baseUri = baseUri ?? Uri.parse('https://api.tripo3d.ai/v2/openapi/'),
      _httpClient = httpClient ?? http.Client();

  final String _apiKey;
  final Uri _baseUri;
  final http.Client _httpClient;

  Future<String> uploadImage({
    required Uint8List bytes,
    required String filename,
  }) async {
    final request = http.MultipartRequest('POST', _baseUri.resolve('upload'));
    request.headers.addAll(_authHeaders);
    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: filename.trim().isEmpty ? 'reference.jpg' : filename,
      ),
    );

    http.StreamedResponse streamed;
    try {
      streamed = await _httpClient.send(request);
    } catch (error) {
      throw TripoException(_networkErrorMessage(error));
    }

    final response = await http.Response.fromStream(streamed);
    final data = _decodeJson(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw TripoException(
        'Failed to upload image. status=${response.statusCode} '
        'body=${response.body}',
      );
    }

    if (data is! Map<String, dynamic>) {
      throw TripoException('Unexpected upload response: ${response.body}');
    }

    final payload = data['data'];
    if (payload is! Map<String, dynamic>) {
      throw TripoException('Unexpected upload data: ${response.body}');
    }

    final token = (payload['image_token'] ?? '').toString().trim();
    if (token.isEmpty) {
      throw TripoException('Upload succeeded but no image token was returned.');
    }

    return token;
  }

  Future<String> createTask(Map<String, dynamic> taskData) async {
    http.Response response;
    try {
      response = await _httpClient.post(
        _baseUri.resolve('task'),
        headers: _jsonHeaders,
        body: jsonEncode(taskData),
      );
    } catch (error) {
      throw TripoException(_networkErrorMessage(error));
    }

    final data = _decodeJson(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw TripoException(
        'Failed to create Tripo task. status=${response.statusCode} '
        'body=${response.body}',
      );
    }

    if (data is! Map<String, dynamic>) {
      throw TripoException('Unexpected task response: ${response.body}');
    }

    final payload = data['data'];
    if (payload is! Map<String, dynamic>) {
      throw TripoException('Unexpected task payload: ${response.body}');
    }

    final taskId = (payload['task_id'] ?? payload['id'] ?? '')
        .toString()
        .trim();
    if (taskId.isEmpty) {
      throw TripoException(
        'Tripo task was created but no task id was returned.',
      );
    }

    return taskId;
  }

  Future<TripoTask> getTask(String taskId) async {
    http.Response response;
    try {
      response = await _httpClient.get(
        _baseUri.resolve('task/$taskId'),
        headers: _authHeaders,
      );
    } catch (error) {
      throw TripoException(_networkErrorMessage(error));
    }

    final data = _decodeJson(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw TripoException(
        'Failed to fetch Tripo task $taskId. status=${response.statusCode} '
        'body=${response.body}',
      );
    }
    if (data is! Map<String, dynamic>) {
      throw TripoException('Unexpected task status response: ${response.body}');
    }

    return TripoTask.fromApi(data);
  }

  Future<TripoTask> waitForCompletion(
    String taskId, {
    required Duration timeout,
    required Duration pollInterval,
    void Function(TripoTask task)? onPoll,
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (true) {
      final task = await getTask(taskId);
      onPoll?.call(task);

      if (task.isTerminal) {
        return task;
      }

      if (DateTime.now().isAfter(deadline)) {
        final latest = await getTask(taskId);
        onPoll?.call(latest);
        if (latest.isTerminal) {
          return latest;
        }
        throw TripoException(
          'Tripo task still processing after ${timeout.inSeconds}s: $taskId. '
          'Increase REPLICATE_TIMEOUT_MS or retry later.',
        );
      }

      await Future.delayed(pollInterval);
    }
  }

  Map<String, String> get _authHeaders {
    return <String, String>{'Authorization': 'Bearer $_apiKey'};
  }

  Map<String, String> get _jsonHeaders {
    return <String, String>{
      ..._authHeaders,
      'Content-Type': 'application/json',
    };
  }

  dynamic _decodeJson(String source) {
    if (source.trim().isEmpty) {
      return null;
    }
    try {
      return jsonDecode(source);
    } catch (_) {
      return null;
    }
  }

  String _networkErrorMessage(Object error) {
    final source = error.toString();
    if (source.contains('Failed to fetch') &&
        _baseUri.host == 'api.tripo3d.ai') {
      return 'Browser blocked direct Tripo API calls (CORS). '
          'Run desktop/macOS or route requests through a backend proxy.';
    }
    return source;
  }
}

class TripoException implements Exception {
  const TripoException(this.message);

  final String message;

  @override
  String toString() => message;
}
