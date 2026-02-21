part of 'studio_controller.dart';

class StudioRunPreflightSummary {
  const StudioRunPreflightSummary({
    required this.runType,
    required this.rawPrompt,
    required this.effectivePrompt,
    required this.estimatedCostUsd,
    required this.imageAttachmentCount,
    required this.selectedImageBudget,
    required this.warnings,
    required this.errors,
    required this.providerPlan,
    required this.strictProductMode,
  });

  final String runType;
  final String rawPrompt;
  final String effectivePrompt;
  final double estimatedCostUsd;
  final int imageAttachmentCount;
  final int selectedImageBudget;
  final List<String> warnings;
  final List<String> errors;
  final String providerPlan;
  final bool strictProductMode;

  bool get canRun => errors.isEmpty;
}

extension StudioControllerSettingsHelpers on StudioController {
  void setGenerationSettings(
    StudioGenerationSettings settings, {
    bool announceInChat = false,
  }) {
    final normalized = _normalizeGenerationSettings(settings);
    if (_sameGenerationSettings(_generationSettings, normalized)) {
      return;
    }

    _generationSettings = normalized;
    if (announceInChat) {
      _append(
        role: ChatRole.system,
        content:
            'Generation Settings updated: preflight ${normalized.requirePreflightConfirmation ? 'on' : 'off'}, '
            'strict product ${normalized.strictProductMatchMode ? 'on' : 'off'}, '
            'max images ${normalized.maxReferenceImages}, '
            'retry ${normalized.enableAutoRetry ? 'on' : 'off'} (${normalized.maxRetryAttempts}x).',
      );
    } else {
      _notify();
      _schedulePersistHistory();
    }
  }

  void resetGenerationSettings({bool announceInChat = false}) {
    setGenerationSettings(
      const StudioGenerationSettings(),
      announceInChat: announceInChat,
    );
  }

  StudioRunPreflightSummary build3dPreflight({
    required String prompt,
    required List<ChatAttachment> attachments,
  }) {
    final cleaned = prompt.trim();
    final effective = _buildEffective3dPrompt(cleaned);
    final imageAttachments = attachments.where((item) => item.isImage).length;
    final selectedBudget =
        imageAttachments < _generationSettings.maxReferenceImages
        ? imageAttachments
        : _generationSettings.maxReferenceImages;
    final warnings = <String>[];
    final errors = <String>[];

    if (cleaned.isEmpty) {
      errors.add('Prompt is empty.');
    }
    if (!config.is3dReady) {
      errors.add(
        '3D generation is not configured (${config.missing3dKeys.join(', ')}).',
      );
    }
    if (_generationSettings.strictProductMatchMode &&
        _catalogProducts.isEmpty) {
      warnings.add(
        'Strict product mode is enabled, but catalog is empty. Add products for better matching.',
      );
    }
    if (imageAttachments == 0) {
      warnings.add(
        'No image references attached. Geometry/textures may drift.',
      );
    }
    if (_generationSettings.enableAutoRetry) {
      warnings.add(
        'Auto retry is enabled and may trigger extra paid generation attempts.',
      );
    }

    return StudioRunPreflightSummary(
      runType: '3d',
      rawPrompt: cleaned,
      effectivePrompt: effective,
      estimatedCostUsd: _generationSettings.estimated3dCostUsd,
      imageAttachmentCount: imageAttachments,
      selectedImageBudget: selectedBudget,
      warnings: warnings,
      errors: errors,
      providerPlan: _providerPlanLabel(),
      strictProductMode: _generationSettings.strictProductMatchMode,
    );
  }

  StudioRunPreflightSummary buildVideoPreflight({String? promptHint}) {
    final modelUrl = _currentModelUrl?.trim() ?? '';
    final cleaned = (promptHint ?? '').trim().isNotEmpty
        ? promptHint!.trim()
        : (_latestUserPrompt() ??
              'Create a realistic staged construction timelapse from this 3D model.');
    final effective = _buildEffectiveVideoPrompt(cleaned);
    final warnings = <String>[];
    final errors = <String>[];

    if (!config.isReplicateVideoReady) {
      errors.add(
        'Video generation is not configured (REPLICATE_API_TOKEN + REPLICATE_VIDEO_VERSION required).',
      );
    }
    if (modelUrl.isEmpty) {
      errors.add('No 3D model is available. Generate 3D first.');
    }
    if (_generationSettings.enableAutoRetry) {
      warnings.add(
        'Auto retry is enabled and may trigger extra paid video attempts.',
      );
    }
    warnings.add(
      'Current video settings: ${_generationSettings.videoDurationSeconds}s, camera ${_generationSettings.videoCameraMode}, stage ${_generationSettings.videoStagePlan}.',
    );

    return StudioRunPreflightSummary(
      runType: 'video',
      rawPrompt: cleaned,
      effectivePrompt: effective,
      estimatedCostUsd: _generationSettings.estimatedVideoCostUsd,
      imageAttachmentCount: _pickVideoReferenceImage() == null ? 0 : 1,
      selectedImageBudget: _pickVideoReferenceImage() == null ? 0 : 1,
      warnings: warnings,
      errors: errors,
      providerPlan: 'Replicate video',
      strictProductMode: _generationSettings.strictProductMatchMode,
    );
  }

  bool get requiresPreflightConfirmation =>
      _generationSettings.requirePreflightConfirmation;

  StudioGenerationSettings _normalizeGenerationSettings(
    StudioGenerationSettings settings,
  ) {
    int clampInt(int value, int min, int max) {
      if (value < min) {
        return min;
      }
      if (value > max) {
        return max;
      }
      return value;
    }

    double clampDouble(double value, double min, double max) {
      if (value < min) {
        return min;
      }
      if (value > max) {
        return max;
      }
      return value;
    }

    final camera = settings.videoCameraMode.trim().isEmpty
        ? 'orbital'
        : settings.videoCameraMode.trim();
    final stage = settings.videoStagePlan.trim().isEmpty
        ? 'foundation_to_finish'
        : settings.videoStagePlan.trim();

    return StudioGenerationSettings(
      requirePreflightConfirmation: settings.requirePreflightConfirmation,
      strictProductMatchMode: settings.strictProductMatchMode,
      maxReferenceImages: clampInt(settings.maxReferenceImages, 1, 12),
      enableImageRanking: settings.enableImageRanking,
      enableAutoRetry: settings.enableAutoRetry,
      maxRetryAttempts: clampInt(settings.maxRetryAttempts, 1, 3),
      preferReplicateFirst: settings.preferReplicateFirst,
      enableComparisonPane: settings.enableComparisonPane,
      estimated3dCostUsd: clampDouble(settings.estimated3dCostUsd, 0.0, 100.0),
      estimatedVideoCostUsd: clampDouble(
        settings.estimatedVideoCostUsd,
        0.0,
        100.0,
      ),
      videoDurationSeconds: clampInt(settings.videoDurationSeconds, 2, 12),
      videoCameraMode: camera,
      videoStagePlan: stage,
    );
  }

  bool _sameGenerationSettings(
    StudioGenerationSettings left,
    StudioGenerationSettings right,
  ) {
    return left.requirePreflightConfirmation ==
            right.requirePreflightConfirmation &&
        left.strictProductMatchMode == right.strictProductMatchMode &&
        left.maxReferenceImages == right.maxReferenceImages &&
        left.enableImageRanking == right.enableImageRanking &&
        left.enableAutoRetry == right.enableAutoRetry &&
        left.maxRetryAttempts == right.maxRetryAttempts &&
        left.preferReplicateFirst == right.preferReplicateFirst &&
        left.enableComparisonPane == right.enableComparisonPane &&
        left.estimated3dCostUsd == right.estimated3dCostUsd &&
        left.estimatedVideoCostUsd == right.estimatedVideoCostUsd &&
        left.videoDurationSeconds == right.videoDurationSeconds &&
        left.videoCameraMode == right.videoCameraMode &&
        left.videoStagePlan == right.videoStagePlan;
  }

  String _providerPlanLabel() {
    if (config.isReplicate3dReady && config.isTripo3dReady) {
      return _generationSettings.preferReplicateFirst
          ? 'Replicate -> Tripo fallback'
          : 'Tripo -> Replicate fallback';
    }
    if (config.isReplicate3dReady) {
      return 'Replicate 3D';
    }
    if (config.isTripo3dReady) {
      return 'Tripo 3D';
    }
    return 'No provider configured';
  }
}
