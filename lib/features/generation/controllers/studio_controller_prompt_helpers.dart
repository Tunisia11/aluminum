part of 'studio_controller.dart';

extension StudioControllerPromptHelpers on StudioController {
  String previewEffective3dPrompt(String prompt) {
    return _buildEffective3dPrompt(prompt);
  }

  String previewEffectiveVideoPrompt(String prompt) {
    return _buildEffectiveVideoPrompt(prompt);
  }

  void setPromptControls(
    StudioPromptControls next, {
    bool announceInChat = false,
  }) {
    final normalized = _normalizePromptControls(next);
    if (_samePromptControls(_promptControls, normalized)) {
      return;
    }

    _promptControls = normalized;

    if (announceInChat) {
      final summary = _activePromptControlSummary(normalized);
      _append(
        role: ChatRole.system,
        content: summary == null
            ? 'Prompt Settings reset. Using raw user prompts for 3D and video.'
            : 'Prompt Settings updated: $summary',
      );
    } else {
      _notify();
      _schedulePersistHistory();
    }
  }

  void resetPromptControls({bool announceInChat = false}) {
    setPromptControls(
      const StudioPromptControls(),
      announceInChat: announceInChat,
    );
  }

  String _buildEffective3dPrompt(String prompt) {
    return _applyPromptProfile(
      basePrompt: prompt,
      prefix: _promptControls.threeDPrefix,
      suffix: _promptControls.threeDSuffix,
      overrideTemplate: _promptControls.threeDOverride,
    );
  }

  String _buildEffectiveVideoPrompt(String prompt) {
    return _applyPromptProfile(
      basePrompt: prompt,
      prefix: _promptControls.videoPrefix,
      suffix: _promptControls.videoSuffix,
      overrideTemplate: _promptControls.videoOverride,
    );
  }

  StudioPromptControls _normalizePromptControls(StudioPromptControls value) {
    return StudioPromptControls(
      threeDPrefix: value.threeDPrefix.trim(),
      threeDSuffix: value.threeDSuffix.trim(),
      threeDOverride: value.threeDOverride.trim(),
      videoPrefix: value.videoPrefix.trim(),
      videoSuffix: value.videoSuffix.trim(),
      videoOverride: value.videoOverride.trim(),
    );
  }

  bool _samePromptControls(
    StudioPromptControls left,
    StudioPromptControls right,
  ) {
    return left.threeDPrefix == right.threeDPrefix &&
        left.threeDSuffix == right.threeDSuffix &&
        left.threeDOverride == right.threeDOverride &&
        left.videoPrefix == right.videoPrefix &&
        left.videoSuffix == right.videoSuffix &&
        left.videoOverride == right.videoOverride;
  }

  String _applyPromptProfile({
    required String basePrompt,
    required String prefix,
    required String suffix,
    required String overrideTemplate,
  }) {
    final safeBase = basePrompt.trim();
    final safePrefix = prefix.trim();
    final safeSuffix = suffix.trim();
    final safeOverride = overrideTemplate.trim();

    if (safeOverride.isNotEmpty) {
      if (safeOverride.contains('{{prompt}}')) {
        return safeOverride.replaceAll('{{prompt}}', safeBase);
      }
      return safeOverride;
    }

    if (safePrefix.isEmpty && safeSuffix.isEmpty) {
      return safeBase;
    }

    return <String>[
      if (safePrefix.isNotEmpty) safePrefix,
      safeBase,
      if (safeSuffix.isNotEmpty) safeSuffix,
    ].join('\n\n');
  }

  String? _activePromptControlSummary(StudioPromptControls controls) {
    final active = <String>[];
    if (controls.threeDPrefix.isNotEmpty) {
      active.add('3D prefix');
    }
    if (controls.threeDSuffix.isNotEmpty) {
      active.add('3D suffix');
    }
    if (controls.threeDOverride.isNotEmpty) {
      active.add('3D override');
    }
    if (controls.videoPrefix.isNotEmpty) {
      active.add('Video prefix');
    }
    if (controls.videoSuffix.isNotEmpty) {
      active.add('Video suffix');
    }
    if (controls.videoOverride.isNotEmpty) {
      active.add('Video override');
    }
    if (active.isEmpty) {
      return null;
    }
    return active.join(', ');
  }
}
