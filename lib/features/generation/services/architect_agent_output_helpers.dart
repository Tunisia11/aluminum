part of 'architect_agent.dart';

extension ArchitectAgentOutputHelpers on ArchitectAgent {
  String? _pickTripoModelUrl(TripoTask task) {
    final pbr = task.pbrModelUrl;
    if (pbr != null && pbr.isNotEmpty && _looksLikePreferredViewerModel(pbr)) {
      return pbr;
    }

    final primary = task.modelUrl;
    if (primary != null &&
        primary.isNotEmpty &&
        _looksLikePreferredViewerModel(primary)) {
      return primary;
    }

    final urls = task.outputUrls;
    final preferredGlb = urls.cast<String?>().firstWhere(
      (url) => url != null && _looksLikePreferredViewerModel(url),
      orElse: () => null,
    );
    if (preferredGlb != null && preferredGlb.isNotEmpty) {
      return preferredGlb;
    }

    final preferredGltf = urls.cast<String?>().firstWhere(
      (url) => url != null && _looksLikeSecondaryViewerModel(url),
      orElse: () => null,
    );
    if (preferredGltf != null && preferredGltf.isNotEmpty) {
      return preferredGltf;
    }

    if (pbr != null && pbr.isNotEmpty) {
      return pbr;
    }

    if (primary != null && primary.isNotEmpty) {
      return primary;
    }

    if (urls.isEmpty) {
      return null;
    }
    final fallbackModel = urls.cast<String?>().firstWhere(
      (url) => url != null && _looksLikeAnyModelFile(url),
      orElse: () => null,
    );
    return fallbackModel ?? urls.first;
  }

  String? _pickVideoUrl(ReplicatePrediction prediction) {
    final urls = prediction.outputUrls;
    if (urls.isEmpty) {
      return null;
    }

    final preferred = urls.cast<String?>().firstWhere(
      (url) => url != null && _looksLikeVideo(url),
      orElse: () => null,
    );

    return preferred ?? urls.first;
  }

  bool _looksLikePreferredViewerModel(String url) {
    final lowerPath = _normalizedPath(url);
    return lowerPath.endsWith('.glb');
  }

  bool _looksLikeSecondaryViewerModel(String url) {
    final lowerPath = _normalizedPath(url);
    return lowerPath.endsWith('.gltf');
  }

  bool _looksLikeAnyModelFile(String url) {
    final lowerPath = _normalizedPath(url);
    return lowerPath.endsWith('.glb') ||
        lowerPath.endsWith('.gltf') ||
        lowerPath.endsWith('.usdz') ||
        lowerPath.endsWith('.obj') ||
        lowerPath.endsWith('.fbx') ||
        lowerPath.endsWith('.stl');
  }

  bool _looksLikeVideo(String url) {
    final lowerPath = _normalizedPath(url);
    return lowerPath.endsWith('.mp4') ||
        lowerPath.endsWith('.mov') ||
        lowerPath.endsWith('.webm');
  }

  bool _looksLikeMediaReference(String value) {
    final lower = value.toLowerCase();
    if (lower.startsWith('data:image/')) {
      return true;
    }

    final lowerPath = _normalizedPath(value);
    return lowerPath.endsWith('.png') ||
        lowerPath.endsWith('.jpg') ||
        lowerPath.endsWith('.jpeg') ||
        lowerPath.endsWith('.webp') ||
        lowerPath.endsWith('.gif');
  }

  String _normalizedPath(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return '';
    }
    final uri = Uri.tryParse(trimmed);
    return (uri?.path ?? trimmed).toLowerCase();
  }

  String _toDataUri(ChatAttachment attachment) {
    final mimeType =
        attachment.mimeType ??
        lookupMimeType(attachment.name, headerBytes: attachment.bytes) ??
        'application/octet-stream';
    final encoded = base64Encode(attachment.bytes);
    return 'data:$mimeType;base64,$encoded';
  }
}
