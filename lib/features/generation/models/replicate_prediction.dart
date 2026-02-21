class ReplicatePrediction {
  const ReplicatePrediction({
    required this.id,
    required this.status,
    required this.output,
    this.error,
    this.logs,
    required this.raw,
  });

  factory ReplicatePrediction.fromJson(Map<String, dynamic> json) {
    return ReplicatePrediction(
      id: (json['id'] ?? '') as String,
      status: (json['status'] ?? '') as String,
      output: json['output'],
      error: json['error'] as String?,
      logs: json['logs'] as String?,
      raw: json,
    );
  }

  final String id;
  final String status;
  final dynamic output;
  final String? error;
  final String? logs;
  final Map<String, dynamic> raw;

  bool get isTerminal {
    return switch (status) {
      'succeeded' => true,
      'failed' => true,
      'canceled' => true,
      _ => false,
    };
  }

  bool get isSucceeded => status == 'succeeded';

  List<String> get outputUrls {
    final urls = <String>[];
    _extractUrls(output, urls);
    return urls;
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
}
