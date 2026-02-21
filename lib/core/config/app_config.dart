class AppConfig {
  const AppConfig({
    required this.companyName,
    this.tripoApiKey = '',
    this.tripoApiBaseUrl = 'https://api.tripo3d.ai/v2/openapi/',
    this.tripoModelVersion = 'v2.5-20250123',
    this.tripoTextureQuality = 'detailed',
    this.tripoGeometryQuality = 'detailed',
    this.tripoTextureAlignment = 'original_image',
    this.tripoEnableTexture = true,
    this.tripoEnablePbr = true,
    this.tripoEnableAutoSize = true,
    this.tripoEnableTexturePromptRefinement = true,
    required this.replicateApiToken,
    required this.replicateApiBaseUrl,
    required this.replicate3dVersion,
    this.replicate3dModel = 'tencent/hunyuan-3d-3.1',
    required this.replicateVideoVersion,
    required this.replicate3dPromptKey,
    required this.replicate3dImageKey,
    required this.replicate3dFileKey,
    required this.replicate3dOutputFormatKey,
    required this.replicate3dOutputFormatValue,
    required this.replicate3dQualityKey,
    required this.replicate3dQualityValue,
    this.replicate3dMaxImages = 5,
    required this.replicateVideoPromptKey,
    required this.replicateVideoModelUrlKey,
    this.replicateVideoDurationKey = 'duration',
    this.replicateVideoDurationSeconds = 8,
    this.replicateVideoEndImageKey = '',
    this.replicateVideoCameraFixedKey = '',
    this.replicateVideoCameraFixedValue = false,
    this.replicateVideoNegativePromptKey = '',
    this.replicateVideoNegativePromptValue = '',
    required this.enableVideoGeneration,
    required this.pollIntervalMs,
    required this.predictionTimeoutMs,
  });

  final String companyName;
  final String tripoApiKey;
  final String tripoApiBaseUrl;
  final String tripoModelVersion;
  final String tripoTextureQuality;
  final String tripoGeometryQuality;
  final String tripoTextureAlignment;
  final bool tripoEnableTexture;
  final bool tripoEnablePbr;
  final bool tripoEnableAutoSize;
  final bool tripoEnableTexturePromptRefinement;
  final String replicateApiToken;
  final String replicateApiBaseUrl;
  final String replicate3dVersion;
  final String replicate3dModel;
  final String replicateVideoVersion;
  final String replicate3dPromptKey;
  final String replicate3dImageKey;
  final String replicate3dFileKey;
  final String replicate3dOutputFormatKey;
  final String replicate3dOutputFormatValue;
  final String replicate3dQualityKey;
  final String replicate3dQualityValue;
  final int replicate3dMaxImages;
  final String replicateVideoPromptKey;
  final String replicateVideoModelUrlKey;
  final String replicateVideoDurationKey;
  final int replicateVideoDurationSeconds;
  final String replicateVideoEndImageKey;
  final String replicateVideoCameraFixedKey;
  final bool replicateVideoCameraFixedValue;
  final String replicateVideoNegativePromptKey;
  final String replicateVideoNegativePromptValue;
  final bool enableVideoGeneration;
  final int pollIntervalMs;
  final int predictionTimeoutMs;

  List<String> get missing3dKeys {
    if (is3dReady) {
      return const <String>[];
    }

    final missing = <String>[];
    if (!_isConfiguredValue(replicateApiToken)) {
      missing.add('REPLICATE_API_TOKEN');
    }
    if (!hasReplicate3dVersion && !hasReplicate3dModel) {
      missing.add('REPLICATE_3D_VERSION or REPLICATE_3D_MODEL');
    }
    if (!_isConfiguredValue(tripoApiKey)) {
      missing.add('TRIPO_API_KEY (fallback)');
    }
    return missing;
  }

  bool get hasReplicate3dVersion {
    final version = replicate3dVersion.trim();
    if (!_isConfiguredValue(version)) {
      return false;
    }
    return !version.contains('/');
  }

  bool get hasReplicate3dModel => _isConfiguredValue(replicate3dModel);

  bool get isReplicate3dReady =>
      _isConfiguredValue(replicateApiToken) &&
      (hasReplicate3dVersion || hasReplicate3dModel);

  bool get isTripo3dReady => _isConfiguredValue(tripoApiKey);

  bool get is3dReady => isReplicate3dReady || isTripo3dReady;

  bool get hasVideoModel => _isConfiguredValue(replicateVideoVersion);

  bool get isReplicateVideoReady =>
      _isConfiguredValue(replicateApiToken) && hasVideoModel;

  bool get isVideoReady => enableVideoGeneration && isReplicateVideoReady;

  // Backward-compatible aliases.
  List<String> get missingReplicateKeys => missing3dKeys;
  bool get isReplicateReady => is3dReady;

  Uri get tripoApiBaseUri => Uri.parse(
    _normalizeBaseUrl(
      tripoApiBaseUrl,
      fallback: 'https://api.tripo3d.ai/v2/openapi/',
    ),
  );

  Uri get replicateApiBaseUri => Uri.parse(
    _normalizeBaseUrl(
      replicateApiBaseUrl,
      fallback: 'https://api.replicate.com/v1/',
    ),
  );

  Duration get pollInterval => Duration(milliseconds: pollIntervalMs);

  Duration get predictionTimeout => Duration(milliseconds: predictionTimeoutMs);

  static AppConfig fromEnvironment() {
    final tripoMaxImages = const String.fromEnvironment('TRIPO_3D_MAX_IMAGES');
    final legacyMaxImages = const String.fromEnvironment(
      'REPLICATE_3D_MAX_IMAGES',
      defaultValue: '5',
    );
    final maxImagesSource = tripoMaxImages.trim().isNotEmpty
        ? tripoMaxImages
        : legacyMaxImages;

    return AppConfig(
      companyName: const String.fromEnvironment(
        'COMPANY_NAME',
        defaultValue: 'Aluminum Co.',
      ),
      tripoApiKey: const String.fromEnvironment('TRIPO_API_KEY'),
      tripoApiBaseUrl: const String.fromEnvironment(
        'TRIPO_API_BASE_URL',
        defaultValue: 'https://api.tripo3d.ai/v2/openapi/',
      ),
      tripoModelVersion: const String.fromEnvironment(
        'TRIPO_3D_MODEL_VERSION',
        defaultValue: 'v2.5-20250123',
      ),
      tripoTextureQuality: const String.fromEnvironment(
        'TRIPO_3D_TEXTURE_QUALITY',
        defaultValue: 'detailed',
      ),
      tripoGeometryQuality: const String.fromEnvironment(
        'TRIPO_3D_GEOMETRY_QUALITY',
        defaultValue: 'detailed',
      ),
      tripoTextureAlignment: const String.fromEnvironment(
        'TRIPO_3D_TEXTURE_ALIGNMENT',
        defaultValue: 'original_image',
      ),
      tripoEnableTexture: _boolFromEnv(
        const String.fromEnvironment(
          'TRIPO_3D_ENABLE_TEXTURE',
          defaultValue: 'true',
        ),
      ),
      tripoEnablePbr: _boolFromEnv(
        const String.fromEnvironment(
          'TRIPO_3D_ENABLE_PBR',
          defaultValue: 'true',
        ),
      ),
      tripoEnableAutoSize: _boolFromEnv(
        const String.fromEnvironment(
          'TRIPO_3D_AUTO_SIZE',
          defaultValue: 'true',
        ),
      ),
      tripoEnableTexturePromptRefinement: _boolFromEnv(
        const String.fromEnvironment(
          'TRIPO_ENABLE_TEXTURE_PROMPT_REFINEMENT',
          defaultValue: 'true',
        ),
      ),
      replicateApiToken: const String.fromEnvironment('REPLICATE_API_TOKEN'),
      replicateApiBaseUrl: const String.fromEnvironment(
        'REPLICATE_API_BASE_URL',
        defaultValue: 'https://api.replicate.com/v1/',
      ),
      replicate3dVersion: const String.fromEnvironment('REPLICATE_3D_VERSION'),
      replicate3dModel: const String.fromEnvironment(
        'REPLICATE_3D_MODEL',
        defaultValue: 'tencent/hunyuan-3d-3.1',
      ),
      replicateVideoVersion: const String.fromEnvironment(
        'REPLICATE_VIDEO_VERSION',
      ),
      replicate3dPromptKey: const String.fromEnvironment(
        'REPLICATE_3D_PROMPT_KEY',
        defaultValue: 'prompt',
      ),
      replicate3dImageKey: const String.fromEnvironment(
        'REPLICATE_3D_IMAGE_KEY',
        defaultValue: 'image',
      ),
      replicate3dFileKey: const String.fromEnvironment(
        'REPLICATE_3D_FILE_KEY',
        defaultValue: '',
      ),
      replicate3dOutputFormatKey: const String.fromEnvironment(
        'REPLICATE_3D_OUTPUT_FORMAT_KEY',
        defaultValue: '',
      ),
      replicate3dOutputFormatValue: const String.fromEnvironment(
        'REPLICATE_3D_OUTPUT_FORMAT_VALUE',
        defaultValue: '',
      ),
      replicate3dQualityKey: const String.fromEnvironment(
        'REPLICATE_3D_QUALITY_KEY',
        defaultValue: '',
      ),
      replicate3dQualityValue: const String.fromEnvironment(
        'REPLICATE_3D_QUALITY_VALUE',
        defaultValue: '',
      ),
      replicate3dMaxImages: _intFromEnv(maxImagesSource, fallback: 5),
      replicateVideoPromptKey: const String.fromEnvironment(
        'REPLICATE_VIDEO_PROMPT_KEY',
        defaultValue: 'prompt',
      ),
      replicateVideoModelUrlKey: const String.fromEnvironment(
        'REPLICATE_VIDEO_MODEL_URL_KEY',
        defaultValue: 'model_url',
      ),
      replicateVideoDurationKey: const String.fromEnvironment(
        'REPLICATE_VIDEO_DURATION_KEY',
        defaultValue: 'duration',
      ),
      replicateVideoDurationSeconds: _intFromEnv(
        const String.fromEnvironment(
          'REPLICATE_VIDEO_DURATION_SECONDS',
          defaultValue: '8',
        ),
        fallback: 8,
      ),
      replicateVideoEndImageKey: const String.fromEnvironment(
        'REPLICATE_VIDEO_END_IMAGE_KEY',
        defaultValue: '',
      ),
      replicateVideoCameraFixedKey: const String.fromEnvironment(
        'REPLICATE_VIDEO_CAMERA_FIXED_KEY',
        defaultValue: '',
      ),
      replicateVideoCameraFixedValue: _boolFromEnv(
        const String.fromEnvironment(
          'REPLICATE_VIDEO_CAMERA_FIXED_VALUE',
          defaultValue: 'false',
        ),
      ),
      replicateVideoNegativePromptKey: const String.fromEnvironment(
        'REPLICATE_VIDEO_NEGATIVE_PROMPT_KEY',
        defaultValue: '',
      ),
      replicateVideoNegativePromptValue: const String.fromEnvironment(
        'REPLICATE_VIDEO_NEGATIVE_PROMPT_VALUE',
        defaultValue: '',
      ),
      enableVideoGeneration: _boolFromEnv(
        const String.fromEnvironment(
          'ENABLE_VIDEO_GENERATION',
          defaultValue: 'true',
        ),
      ),
      pollIntervalMs: _intFromEnv(
        const String.fromEnvironment('REPLICATE_POLL_MS', defaultValue: '3500'),
        fallback: 3500,
      ),
      predictionTimeoutMs: _intFromEnv(
        const String.fromEnvironment(
          'REPLICATE_TIMEOUT_MS',
          defaultValue: '900000',
        ),
        fallback: 900000,
      ),
    );
  }

  static bool _boolFromEnv(String value) {
    switch (value.toLowerCase().trim()) {
      case '1':
      case 'true':
      case 'yes':
      case 'on':
        return true;
      case '0':
      case 'false':
      case 'no':
      case 'off':
        return false;
      default:
        return false;
    }
  }

  static int _intFromEnv(String value, {required int fallback}) {
    final parsed = int.tryParse(value.trim());
    if (parsed == null || parsed <= 0) {
      return fallback;
    }
    return parsed;
  }

  static bool _isConfiguredValue(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      return false;
    }
    if (normalized.startsWith('<') && normalized.endsWith('>')) {
      return false;
    }
    return true;
  }

  static String _normalizeBaseUrl(String value, {required String fallback}) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return fallback;
    }

    if (trimmed.endsWith('/')) {
      return trimmed;
    }

    return '$trimmed/';
  }
}
