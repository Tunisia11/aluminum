part of 'architect_agent.dart';

extension ArchitectAgentReplicateHelpers on ArchitectAgent {
  List<_Replicate3dInputCandidate> _buildReplicate3dInputCandidates({
    required List<String> promptCandidates,
    required List<ChatAttachment> selectedImages,
  }) {
    final candidates = <_Replicate3dInputCandidate>[];
    final seen = <String>{};

    void addCandidate(Map<String, dynamic> input, {required bool usesImage}) {
      if (input.isEmpty) {
        return;
      }
      final signature = jsonEncode(input);
      if (!seen.add(signature)) {
        return;
      }
      candidates.add(
        _Replicate3dInputCandidate(input: input, usesImage: usesImage),
      );
    }

    for (final image in selectedImages.take(3)) {
      addCandidate(
        _buildReplicate3dInput(imageAttachment: image),
        usesImage: true,
      );
    }

    for (final prompt in promptCandidates) {
      addCandidate(
        _buildReplicate3dInput(promptText: prompt),
        usesImage: false,
      );
    }

    if (candidates.isEmpty) {
      addCandidate(
        _buildReplicate3dInput(
          promptText:
              'Generate a complete, realistic architectural 3D building model with aluminum windows and doors.',
        ),
        usesImage: false,
      );
    }

    return candidates;
  }

  Map<String, dynamic> _buildReplicate3dInput({
    String? promptText,
    ChatAttachment? imageAttachment,
  }) {
    final input = <String, dynamic>{};
    final promptKey = config.replicate3dPromptKey.trim().isEmpty
        ? 'prompt'
        : config.replicate3dPromptKey.trim();
    final imageKey = config.replicate3dImageKey.trim().isEmpty
        ? 'image'
        : config.replicate3dImageKey.trim();

    final image = imageAttachment;
    final prompt = promptText?.trim() ?? '';
    if (image != null) {
      final imageDataUri = _toDataUri(image);
      input[imageKey] = imageDataUri;
      final fileKey = config.replicate3dFileKey.trim();
      if (fileKey.isNotEmpty && fileKey != imageKey) {
        input[fileKey] = imageDataUri;
      }
    } else if (prompt.isNotEmpty) {
      input[promptKey] = prompt;
    }

    final isHunyuan31 = config.replicate3dModel.toLowerCase().contains(
      'hunyuan-3d-3.1',
    );
    if (!isHunyuan31) {
      if (config.replicate3dOutputFormatKey.trim().isNotEmpty &&
          config.replicate3dOutputFormatValue.trim().isNotEmpty) {
        input[config.replicate3dOutputFormatKey.trim()] = config
            .replicate3dOutputFormatValue
            .trim();
      }
      if (config.replicate3dQualityKey.trim().isNotEmpty &&
          config.replicate3dQualityValue.trim().isNotEmpty) {
        input[config.replicate3dQualityKey.trim()] = config
            .replicate3dQualityValue
            .trim();
      }
    }

    return input;
  }

  Future<ReplicatePrediction> _createReplicate3dPrediction(
    Map<String, dynamic> input,
  ) {
    if (config.hasReplicate3dVersion) {
      return replicateClient.createPrediction(
        version: config.replicate3dVersion.trim(),
        input: input,
      );
    }
    return replicateClient.createPredictionFromModel(
      model: config.replicate3dModel.trim(),
      input: input,
    );
  }

  String? _pickReplicateModelUrl(ReplicatePrediction prediction) {
    final output = prediction.output;
    if (output is String && output.trim().isNotEmpty) {
      return output.trim();
    }

    final urls = prediction.outputUrls;
    if (urls.isEmpty) {
      return null;
    }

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

    final fallbackModel = urls.cast<String?>().firstWhere(
      (url) => url != null && _looksLikeAnyModelFile(url),
      orElse: () => null,
    );
    return fallbackModel ?? urls.first;
  }

  bool _looksLikeReplicateInputError(ReplicateException error) {
    final message = error.toString().toLowerCase();
    final badStatus =
        message.contains('status=400') || message.contains('status=422');
    if (!badStatus) {
      return false;
    }
    return message.contains('invalid') ||
        message.contains('parameter') ||
        message.contains('input') ||
        message.contains('schema');
  }
}
