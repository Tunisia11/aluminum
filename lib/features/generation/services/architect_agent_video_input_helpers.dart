part of 'architect_agent.dart';

extension ArchitectAgentVideoInputHelpers on ArchitectAgent {
  List<Map<String, dynamic>> _buildVideoInputCandidates({
    required String prompt,
    required String modelUrl,
    required String? startFrameImage,
    required String? endFrameImage,
    int? durationSecondsOverride,
  }) {
    final candidates = <Map<String, dynamic>>[];
    final seen = <String>{};

    void addCandidate(Map<String, dynamic> input) {
      final signature = jsonEncode(input);
      if (!seen.add(signature)) {
        return;
      }
      candidates.add(input);
    }

    addCandidate(
      _buildVideoInput(
        prompt,
        modelUrl,
        startFrameImage: startFrameImage,
        endFrameImage: endFrameImage,
        includeEndFrameKey: true,
        durationSecondsOverride: durationSecondsOverride,
      ),
    );

    if (endFrameImage != null && endFrameImage.trim().isNotEmpty) {
      addCandidate(
        _buildVideoInput(
          prompt,
          modelUrl,
          endFrameImage: endFrameImage,
          includeEndFrameKey: false,
          durationSecondsOverride: durationSecondsOverride,
        ),
      );
    }

    if (startFrameImage != null && startFrameImage.trim().isNotEmpty) {
      addCandidate(
        _buildVideoInput(
          prompt,
          modelUrl,
          startFrameImage: startFrameImage,
          includeEndFrameKey: false,
          durationSecondsOverride: durationSecondsOverride,
        ),
      );
    }

    addCandidate(
      _buildVideoInput(
        prompt,
        modelUrl,
        includeEndFrameKey: false,
        durationSecondsOverride: durationSecondsOverride,
      ),
    );
    addCandidate(
      _buildVideoInput(
        prompt,
        modelUrl,
        startFrameImage: startFrameImage,
        endFrameImage: endFrameImage,
        includeEndFrameKey: false,
        includeOptionalKeys: false,
        durationSecondsOverride: durationSecondsOverride,
      ),
    );
    return candidates;
  }

  Map<String, dynamic> _buildVideoInput(
    String prompt,
    String modelUrl, {
    String? startFrameImage,
    String? endFrameImage,
    bool includeEndFrameKey = true,
    bool includeOptionalKeys = true,
    int? durationSecondsOverride,
  }) {
    final input = <String, dynamic>{config.replicateVideoPromptKey: prompt};

    if (config.replicateVideoModelUrlKey.isEmpty) {
      return input;
    }

    final start = startFrameImage?.trim();
    final end = endFrameImage?.trim();
    if (end != null && end.isNotEmpty) {
      input[config.replicateVideoModelUrlKey] =
          (start != null && start.isNotEmpty) ? start : end;
      if (includeEndFrameKey && config.replicateVideoEndImageKey.isNotEmpty) {
        input[config.replicateVideoEndImageKey] = end;
      }
      if (includeOptionalKeys) {
        _applyVideoOptionalInput(
          input,
          durationSecondsOverride: durationSecondsOverride,
        );
      }
      return input;
    }

    if (start != null && start.isNotEmpty) {
      input[config.replicateVideoModelUrlKey] = start;
      if (includeOptionalKeys) {
        _applyVideoOptionalInput(
          input,
          durationSecondsOverride: durationSecondsOverride,
        );
      }
      return input;
    }

    if (_looksLikeMediaReference(modelUrl)) {
      input[config.replicateVideoModelUrlKey] = modelUrl;
    }
    if (includeOptionalKeys) {
      _applyVideoOptionalInput(
        input,
        durationSecondsOverride: durationSecondsOverride,
      );
    }

    return input;
  }

  void _applyVideoOptionalInput(
    Map<String, dynamic> input, {
    int? durationSecondsOverride,
  }) {
    if (config.replicateVideoDurationKey.isNotEmpty) {
      final selectedDuration =
          durationSecondsOverride ?? config.replicateVideoDurationSeconds;
      input[config.replicateVideoDurationKey] = _normalizedVideoDurationSeconds(
        selectedDuration,
      );
    }
    if (config.replicateVideoCameraFixedKey.isNotEmpty) {
      input[config.replicateVideoCameraFixedKey] =
          config.replicateVideoCameraFixedValue;
    }
    if (config.replicateVideoNegativePromptKey.isNotEmpty &&
        config.replicateVideoNegativePromptValue.isNotEmpty) {
      input[config.replicateVideoNegativePromptKey] =
          config.replicateVideoNegativePromptValue;
    } else if (config.replicateVideoNegativePromptKey.isNotEmpty) {
      input[config.replicateVideoNegativePromptKey] =
          'unrelated scene, different building, static final building from first frame, no workers, no construction activity, drone-only flyaround, stock footage look, blank background, ghost wireframe overlay, xray transparent shell, low detail';
    }
  }

  int _normalizedVideoDurationSeconds(int value) {
    if (value < 2) {
      return 2;
    }
    if (value > 12) {
      return 12;
    }
    return value;
  }

  String? _pickVideoEndFrameImage({
    required ChatAttachment? referenceImage,
    required String? modelPreviewImageUrl,
    required String modelUrl,
  }) {
    if (referenceImage != null && referenceImage.isImage) {
      return _toDataUri(referenceImage);
    }

    final preview = modelPreviewImageUrl?.trim() ?? '';
    if (preview.isNotEmpty && _looksLikeMediaReference(preview)) {
      return preview;
    }

    if (_looksLikeMediaReference(modelUrl)) {
      return modelUrl;
    }
    return null;
  }
}
