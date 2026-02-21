import 'dart:convert';

import 'package:aluminum/features/generation/models/replicate_prediction.dart';
import 'package:http/http.dart' as http;

class ReplicateClient {
  ReplicateClient({
    required String apiToken,
    http.Client? httpClient,
    Uri? baseUri,
  }) : _apiToken = apiToken,
       _httpClient = httpClient ?? http.Client(),
       _baseUri = baseUri ?? Uri.parse('https://api.replicate.com/v1/');

  final String _apiToken;
  final http.Client _httpClient;
  final Uri _baseUri;

  Future<ReplicatePrediction> createPrediction({
    required String version,
    required Map<String, dynamic> input,
  }) async {
    final payload = <String, dynamic>{'version': version, 'input': input};

    http.Response response;
    try {
      response = await _httpClient.post(
        _baseUri.resolve('predictions'),
        headers: _headers,
        body: jsonEncode(payload),
      );
    } catch (error) {
      throw ReplicateException(_networkErrorMessage(error));
    }

    final data = _decodeJson(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ReplicateException(
        'Failed to create prediction. '
        'status=${response.statusCode} body=${response.body}',
      );
    }

    if (data is! Map<String, dynamic>) {
      throw ReplicateException(
        'Unexpected prediction response: ${response.body}',
      );
    }

    return ReplicatePrediction.fromJson(data);
  }

  Future<ReplicatePrediction> createPredictionFromModel({
    required String model,
    required Map<String, dynamic> input,
  }) async {
    final parts = model
        .trim()
        .split('/')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
    if (parts.length != 2) {
      throw ReplicateException(
        'Invalid REPLICATE_3D_MODEL format. Expected owner/name, got "$model".',
      );
    }
    final owner = Uri.encodeComponent(parts[0]);
    final name = Uri.encodeComponent(parts[1]);
    final payload = <String, dynamic>{'input': input};

    http.Response response;
    try {
      response = await _httpClient.post(
        _baseUri.resolve('models/$owner/$name/predictions'),
        headers: _headers,
        body: jsonEncode(payload),
      );
    } catch (error) {
      throw ReplicateException(_networkErrorMessage(error));
    }

    final data = _decodeJson(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ReplicateException(
        'Failed to create model prediction. '
        'model=$model status=${response.statusCode} body=${response.body}',
      );
    }

    if (data is! Map<String, dynamic>) {
      throw ReplicateException(
        'Unexpected model prediction response: ${response.body}',
      );
    }

    return ReplicatePrediction.fromJson(data);
  }

  Future<ReplicatePrediction> getPrediction(String predictionId) async {
    http.Response response;
    try {
      response = await _httpClient.get(
        _baseUri.resolve('predictions/$predictionId'),
        headers: _headers,
      );
    } catch (error) {
      throw ReplicateException(_networkErrorMessage(error));
    }

    final data = _decodeJson(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ReplicateException(
        'Failed to fetch prediction $predictionId. '
        'status=${response.statusCode} body=${response.body}',
      );
    }

    if (data is! Map<String, dynamic>) {
      throw ReplicateException('Unexpected status response: ${response.body}');
    }

    return ReplicatePrediction.fromJson(data);
  }

  Future<ReplicatePrediction> waitForCompletion(
    String predictionId, {
    required Duration timeout,
    required Duration pollInterval,
    void Function(ReplicatePrediction prediction)? onPoll,
  }) async {
    final deadline = DateTime.now().add(timeout);

    while (true) {
      final prediction = await getPrediction(predictionId);
      onPoll?.call(prediction);

      if (prediction.isTerminal) {
        return prediction;
      }

      if (DateTime.now().isAfter(deadline)) {
        final latest = await getPrediction(predictionId);
        onPoll?.call(latest);
        if (latest.isTerminal) {
          return latest;
        }
        throw ReplicateException(
          'Prediction still processing after ${timeout.inSeconds}s: '
          '$predictionId. Increase REPLICATE_TIMEOUT_MS or retry later.',
        );
      }

      await Future.delayed(pollInterval);
    }
  }

  Map<String, String> get _headers {
    return <String, String>{
      'Authorization': 'Token $_apiToken',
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
        _baseUri.host == 'api.replicate.com') {
      return 'Browser blocked direct Replicate API calls (CORS). '
          'For Flutter Web, route requests through a backend/proxy and set '
          'REPLICATE_API_BASE_URL to that proxy.';
    }

    return source;
  }
}

class ReplicateException implements Exception {
  const ReplicateException(this.message);

  final String message;

  @override
  String toString() => message;
}
