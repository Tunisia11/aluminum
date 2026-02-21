class TripoTask {
  const TripoTask({
    required this.taskId,
    required this.status,
    required this.raw,
    this.progress,
    this.errorCode,
    this.errorMessage,
    this.output = const <String, dynamic>{},
  });

  factory TripoTask.fromApi(Map<String, dynamic> json) {
    final node = json['data'];
    final data = node is Map<String, dynamic> ? node : json;
    final outputNode = data['output'];
    final output = outputNode is Map<String, dynamic>
        ? outputNode
        : <String, dynamic>{};

    return TripoTask(
      taskId: (data['task_id'] ?? data['id'] ?? '').toString().trim(),
      status: (data['status'] ?? '').toString().trim().toLowerCase(),
      raw: data,
      progress: _asInt(data['progress']),
      errorCode: _asInt(data['error_code']),
      errorMessage: (data['error_msg'] ?? '').toString().trim().isEmpty
          ? null
          : (data['error_msg'] ?? '').toString().trim(),
      output: output,
    );
  }

  final String taskId;
  final String status;
  final int? progress;
  final int? errorCode;
  final String? errorMessage;
  final Map<String, dynamic> output;
  final Map<String, dynamic> raw;

  bool get isTerminal {
    return switch (status) {
      'success' => true,
      'failed' => true,
      'cancelled' => true,
      'canceled' => true,
      'expired' => true,
      'banned' => true,
      _ => false,
    };
  }

  bool get isSucceeded => status == 'success';

  String? get pbrModelUrl => _readString(output, 'pbr_model');

  String? get baseModelUrl => _readString(output, 'base_model');

  String? get modelUrl =>
      pbrModelUrl ?? _readString(output, 'model') ?? baseModelUrl;

  String? get renderedImageUrl =>
      _readString(output, 'rendered_image') ??
      _readString(raw, 'thumbnail') ??
      outputUrls.cast<String?>().firstWhere(
        (url) => url != null && _looksLikeImage(url),
        orElse: () => null,
      );

  List<String> get outputUrls {
    final urls = <String>[];
    _extractUrls(output, urls);
    return urls;
  }

  String? get bestError {
    if (errorMessage != null && errorMessage!.isNotEmpty) {
      return errorMessage;
    }
    final message = _readString(raw, 'message');
    if (message != null && message.isNotEmpty) {
      return message;
    }
    return null;
  }

  static void _extractUrls(dynamic node, List<String> sink) {
    if (node == null) {
      return;
    }

    if (node is String) {
      if (node.startsWith('http://') || node.startsWith('https://')) {
        sink.add(node);
      }
      return;
    }

    if (node is List<dynamic>) {
      for (final item in node) {
        _extractUrls(item, sink);
      }
      return;
    }

    if (node is Map<String, dynamic>) {
      for (final value in node.values) {
        _extractUrls(value, sink);
      }
      return;
    }

    if (node is Map<dynamic, dynamic>) {
      for (final value in node.values) {
        _extractUrls(value, sink);
      }
    }
  }

  static String? _readString(Map<String, dynamic> source, String key) {
    final raw = source[key];
    if (raw is! String) {
      return null;
    }
    final value = raw.trim();
    if (value.isEmpty) {
      return null;
    }
    return value;
  }

  static bool _looksLikeImage(String url) {
    final lower = url.toLowerCase();
    return lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.webp');
  }

  static int? _asInt(dynamic value) {
    if (value is int) {
      return value;
    }
    return int.tryParse('$value');
  }
}
