part of 'architect_agent.dart';

extension ArchitectAgentTripoHelpers on ArchitectAgent {
  List<Map<String, dynamic>> _buildTripoGenerationTaskCandidates({
    required List<String> prompts,
    required List<String> imageTokens,
    required bool preferTextScene,
    required bool sceneIntent,
  }) {
    final baseOptions = <String, dynamic>{
      'model_version': config.tripoModelVersion,
      'texture': config.tripoEnableTexture,
      'pbr': config.tripoEnablePbr,
      'auto_size': config.tripoEnableAutoSize,
      if (config.tripoGeometryQuality.trim().isNotEmpty)
        'geometry_quality': config.tripoGeometryQuality,
    };
    final imageDetailedOptions = <String, dynamic>{
      ...baseOptions,
      if (config.tripoTextureQuality.trim().isNotEmpty)
        'texture_quality': config.tripoTextureQuality,
      if (config.tripoTextureAlignment.trim().isNotEmpty)
        'texture_alignment': config.tripoTextureAlignment,
    };
    final textCandidates = _textToModelCandidates(
      prompts,
      baseOptions: baseOptions,
      sceneIntent: sceneIntent,
    );

    if (imageTokens.isEmpty) {
      return textCandidates;
    }

    final imageCandidates = _imageToModelCandidates(
      imageTokens.first,
      baseOptions: baseOptions,
      detailedOptions: imageDetailedOptions,
    );
    if (preferTextScene) {
      return <Map<String, dynamic>>[...textCandidates, ...imageCandidates];
    }

    if (imageTokens.length == 1) {
      return <Map<String, dynamic>>[...imageCandidates, ...textCandidates];
    }

    final files = _normalizeMultiviewTokens(
      imageTokens,
    ).map(_tripoFileToken).toList(growable: false);
    if (files.length < 2) {
      return <Map<String, dynamic>>[...imageCandidates, ...textCandidates];
    }

    return <Map<String, dynamic>>[
      <String, dynamic>{'type': 'multiview_to_model', 'files': files},
      <String, dynamic>{
        'type': 'multiview_to_model',
        'files': files,
        ...baseOptions,
      },
      <String, dynamic>{
        'type': 'multiview_to_model',
        'files': files,
        ...imageDetailedOptions,
      },
      ...imageCandidates,
      ...textCandidates,
    ];
  }

  Map<String, dynamic> _buildTripoTextureRefinementTask({
    required String originalModelTaskId,
    required String textPrompt,
    required String? imagePromptToken,
    required String? styleImageToken,
  }) {
    final task = <String, dynamic>{
      'type': 'texture_model',
      'original_model_task_id': originalModelTaskId,
      'model_version': config.tripoModelVersion,
      'texture': config.tripoEnableTexture,
      'pbr': config.tripoEnablePbr,
      if (config.tripoTextureQuality.trim().isNotEmpty)
        'texture_quality': config.tripoTextureQuality,
      if (config.tripoTextureAlignment.trim().isNotEmpty)
        'texture_alignment': config.tripoTextureAlignment,
    };
    final trimmedText = textPrompt.trim();
    final imageToken = imagePromptToken?.trim();
    final styleToken = styleImageToken?.trim();
    if (trimmedText.isNotEmpty ||
        (imageToken != null && imageToken.isNotEmpty) ||
        (styleToken != null && styleToken.isNotEmpty)) {
      task['texture_prompt'] = <String, dynamic>{
        if (trimmedText.isNotEmpty) 'text': trimmedText,
        if (imageToken != null && imageToken.isNotEmpty)
          'image': _tripoFileToken(imageToken),
        if (styleToken != null && styleToken.isNotEmpty)
          'style_image': _tripoFileToken(styleToken),
      };
    }
    return task;
  }

  Map<String, dynamic> _tripoFileToken(String token) {
    return <String, dynamic>{'file_token': token};
  }

  List<Map<String, dynamic>> _imageToModelCandidates(
    String token, {
    required Map<String, dynamic> baseOptions,
    required Map<String, dynamic> detailedOptions,
  }) {
    final file = _tripoFileToken(token);
    return <Map<String, dynamic>>[
      <String, dynamic>{'type': 'image_to_model', 'file': file},
      <String, dynamic>{'type': 'image_to_model', 'file': file, ...baseOptions},
      <String, dynamic>{
        'type': 'image_to_model',
        'file': file,
        ...detailedOptions,
      },
    ];
  }

  List<Map<String, dynamic>> _textToModelCandidates(
    List<String> prompts, {
    required Map<String, dynamic> baseOptions,
    required bool sceneIntent,
  }) {
    final seen = <String>{};
    final normalizedPrompts = <String>[];
    for (final raw in prompts) {
      final normalized = _normalizePromptForTask(raw, maxLength: 420);
      if (normalized.isEmpty || !seen.add(normalized)) {
        continue;
      }
      normalizedPrompts.add(normalized);
    }
    if (normalizedPrompts.isEmpty) {
      normalizedPrompts.add(
        'Generate a complete modern residential house 3D scene with realistic aluminum windows and doors.',
      );
    }

    final candidates = <Map<String, dynamic>>[];
    final negativePrompt = sceneIntent
        ? 'isolated window, isolated door, floating object, close-up product only, no building shell, malformed geometry, low detail'
        : 'blurry, malformed geometry, low detail';
    for (final prompt in normalizedPrompts) {
      candidates.add(<String, dynamic>{
        'type': 'text_to_model',
        'prompt': prompt,
      });
      candidates.add(<String, dynamic>{
        'type': 'text_to_model',
        'prompt': prompt,
        'negative_prompt': negativePrompt,
        ...baseOptions,
      });
    }
    return candidates;
  }

  List<String> _normalizeMultiviewTokens(List<String> imageTokens) {
    if (imageTokens.length <= 4) {
      return imageTokens;
    }
    return imageTokens.take(4).toList(growable: false);
  }

  Future<List<String>> _uploadCatalogImageTokens(
    List<CatalogProduct> catalogProducts, {
    required int maxCount,
    AgentProgressCallback? onProgress,
  }) async {
    if (maxCount <= 0) {
      return const <String>[];
    }
    final uploaded = <String>[];
    final visitedPaths = <String>{};

    for (final product in catalogProducts) {
      for (final asset in product.imageAssets) {
        final path = asset.path.trim();
        if (path.isEmpty || visitedPaths.contains(path)) {
          continue;
        }
        visitedPaths.add(path);

        final file = File(path);
        if (!await file.exists()) {
          continue;
        }
        try {
          final bytes = await file.readAsBytes();
          if (bytes.isEmpty) {
            continue;
          }
          onProgress?.call(
            'Agent: using catalog image reference from ${product.code}...',
          );
          final token = await tripoClient.uploadImage(
            bytes: bytes,
            filename: file.uri.pathSegments.isEmpty
                ? '${product.code}.jpg'
                : file.uri.pathSegments.last,
          );
          uploaded.add(token);
          if (uploaded.length >= maxCount) {
            return uploaded;
          }
        } catch (_) {
          // Try next asset.
        }
      }
    }
    return uploaded;
  }

  bool _looksLikeTripoParameterError(TripoException error) {
    final message = error.toString().toLowerCase();
    return message.contains('status=400') &&
        (message.contains('"code":1004') ||
            message.contains('parameter is invalid') ||
            message.contains('parameter requirements'));
  }
}
