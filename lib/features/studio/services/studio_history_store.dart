import 'package:aluminum/features/chat/models/chat_message.dart';
import 'package:aluminum/features/generation/models/generation_history_entry.dart';
import 'package:aluminum/features/studio/services/studio_history_store_stub.dart'
    if (dart.library.io) 'package:aluminum/features/studio/services/studio_history_store_io.dart';

class StudioPromptControls {
  const StudioPromptControls({
    this.threeDPrefix = '',
    this.threeDSuffix = '',
    this.threeDOverride = '',
    this.videoPrefix = '',
    this.videoSuffix = '',
    this.videoOverride = '',
  });

  final String threeDPrefix;
  final String threeDSuffix;
  final String threeDOverride;
  final String videoPrefix;
  final String videoSuffix;
  final String videoOverride;

  StudioPromptControls copyWith({
    String? threeDPrefix,
    String? threeDSuffix,
    String? threeDOverride,
    String? videoPrefix,
    String? videoSuffix,
    String? videoOverride,
  }) {
    return StudioPromptControls(
      threeDPrefix: threeDPrefix ?? this.threeDPrefix,
      threeDSuffix: threeDSuffix ?? this.threeDSuffix,
      threeDOverride: threeDOverride ?? this.threeDOverride,
      videoPrefix: videoPrefix ?? this.videoPrefix,
      videoSuffix: videoSuffix ?? this.videoSuffix,
      videoOverride: videoOverride ?? this.videoOverride,
    );
  }

  bool get has3dControls {
    return threeDPrefix.trim().isNotEmpty ||
        threeDSuffix.trim().isNotEmpty ||
        threeDOverride.trim().isNotEmpty;
  }

  bool get hasVideoControls {
    return videoPrefix.trim().isNotEmpty ||
        videoSuffix.trim().isNotEmpty ||
        videoOverride.trim().isNotEmpty;
  }

  bool get hasAny {
    return threeDPrefix.trim().isNotEmpty ||
        threeDSuffix.trim().isNotEmpty ||
        threeDOverride.trim().isNotEmpty ||
        videoPrefix.trim().isNotEmpty ||
        videoSuffix.trim().isNotEmpty ||
        videoOverride.trim().isNotEmpty;
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'threeDPrefix': threeDPrefix,
      'threeDSuffix': threeDSuffix,
      'threeDOverride': threeDOverride,
      'videoPrefix': videoPrefix,
      'videoSuffix': videoSuffix,
      'videoOverride': videoOverride,
    };
  }

  factory StudioPromptControls.fromJson(Map<String, dynamic> json) {
    return StudioPromptControls(
      threeDPrefix: (json['threeDPrefix'] ?? '').toString(),
      threeDSuffix: (json['threeDSuffix'] ?? '').toString(),
      threeDOverride: (json['threeDOverride'] ?? '').toString(),
      videoPrefix: (json['videoPrefix'] ?? '').toString(),
      videoSuffix: (json['videoSuffix'] ?? '').toString(),
      videoOverride: (json['videoOverride'] ?? '').toString(),
    );
  }
}

class StudioGenerationSettings {
  const StudioGenerationSettings({
    this.requirePreflightConfirmation = true,
    this.strictProductMatchMode = false,
    this.maxReferenceImages = 4,
    this.enableImageRanking = true,
    this.enableAutoRetry = false,
    this.maxRetryAttempts = 1,
    this.preferReplicateFirst = true,
    this.enableComparisonPane = true,
    this.estimated3dCostUsd = 0.30,
    this.estimatedVideoCostUsd = 0.40,
    this.videoDurationSeconds = 8,
    this.videoCameraMode = 'orbital',
    this.videoStagePlan = 'foundation_to_finish',
  });

  final bool requirePreflightConfirmation;
  final bool strictProductMatchMode;
  final int maxReferenceImages;
  final bool enableImageRanking;
  final bool enableAutoRetry;
  final int maxRetryAttempts;
  final bool preferReplicateFirst;
  final bool enableComparisonPane;
  final double estimated3dCostUsd;
  final double estimatedVideoCostUsd;
  final int videoDurationSeconds;
  final String videoCameraMode;
  final String videoStagePlan;

  StudioGenerationSettings copyWith({
    bool? requirePreflightConfirmation,
    bool? strictProductMatchMode,
    int? maxReferenceImages,
    bool? enableImageRanking,
    bool? enableAutoRetry,
    int? maxRetryAttempts,
    bool? preferReplicateFirst,
    bool? enableComparisonPane,
    double? estimated3dCostUsd,
    double? estimatedVideoCostUsd,
    int? videoDurationSeconds,
    String? videoCameraMode,
    String? videoStagePlan,
  }) {
    return StudioGenerationSettings(
      requirePreflightConfirmation:
          requirePreflightConfirmation ?? this.requirePreflightConfirmation,
      strictProductMatchMode:
          strictProductMatchMode ?? this.strictProductMatchMode,
      maxReferenceImages: maxReferenceImages ?? this.maxReferenceImages,
      enableImageRanking: enableImageRanking ?? this.enableImageRanking,
      enableAutoRetry: enableAutoRetry ?? this.enableAutoRetry,
      maxRetryAttempts: maxRetryAttempts ?? this.maxRetryAttempts,
      preferReplicateFirst: preferReplicateFirst ?? this.preferReplicateFirst,
      enableComparisonPane: enableComparisonPane ?? this.enableComparisonPane,
      estimated3dCostUsd: estimated3dCostUsd ?? this.estimated3dCostUsd,
      estimatedVideoCostUsd:
          estimatedVideoCostUsd ?? this.estimatedVideoCostUsd,
      videoDurationSeconds: videoDurationSeconds ?? this.videoDurationSeconds,
      videoCameraMode: videoCameraMode ?? this.videoCameraMode,
      videoStagePlan: videoStagePlan ?? this.videoStagePlan,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'requirePreflightConfirmation': requirePreflightConfirmation,
      'strictProductMatchMode': strictProductMatchMode,
      'maxReferenceImages': maxReferenceImages,
      'enableImageRanking': enableImageRanking,
      'enableAutoRetry': enableAutoRetry,
      'maxRetryAttempts': maxRetryAttempts,
      'preferReplicateFirst': preferReplicateFirst,
      'enableComparisonPane': enableComparisonPane,
      'estimated3dCostUsd': estimated3dCostUsd,
      'estimatedVideoCostUsd': estimatedVideoCostUsd,
      'videoDurationSeconds': videoDurationSeconds,
      'videoCameraMode': videoCameraMode,
      'videoStagePlan': videoStagePlan,
    };
  }

  factory StudioGenerationSettings.fromJson(Map<String, dynamic> json) {
    bool parseBool(dynamic value, bool fallback) {
      if (value is bool) {
        return value;
      }
      if (value is num) {
        return value != 0;
      }
      final text = '$value'.trim().toLowerCase();
      if (text == 'true' || text == '1' || text == 'yes' || text == 'on') {
        return true;
      }
      if (text == 'false' || text == '0' || text == 'no' || text == 'off') {
        return false;
      }
      return fallback;
    }

    int parseInt(dynamic value, int fallback) {
      if (value is int) {
        return value;
      }
      return int.tryParse('$value') ?? fallback;
    }

    double parseDouble(dynamic value, double fallback) {
      if (value is num) {
        return value.toDouble();
      }
      return double.tryParse('$value') ?? fallback;
    }

    return StudioGenerationSettings(
      requirePreflightConfirmation: parseBool(
        json['requirePreflightConfirmation'],
        true,
      ),
      strictProductMatchMode: parseBool(json['strictProductMatchMode'], false),
      maxReferenceImages: parseInt(json['maxReferenceImages'], 4),
      enableImageRanking: parseBool(json['enableImageRanking'], true),
      enableAutoRetry: parseBool(json['enableAutoRetry'], false),
      maxRetryAttempts: parseInt(json['maxRetryAttempts'], 1),
      preferReplicateFirst: parseBool(json['preferReplicateFirst'], true),
      enableComparisonPane: parseBool(json['enableComparisonPane'], true),
      estimated3dCostUsd: parseDouble(json['estimated3dCostUsd'], 0.30),
      estimatedVideoCostUsd: parseDouble(json['estimatedVideoCostUsd'], 0.40),
      videoDurationSeconds: parseInt(json['videoDurationSeconds'], 8),
      videoCameraMode: (json['videoCameraMode'] ?? 'orbital').toString(),
      videoStagePlan: (json['videoStagePlan'] ?? 'foundation_to_finish')
          .toString(),
    );
  }
}

class StudioHistorySnapshot {
  const StudioHistorySnapshot({
    required this.messages,
    required this.outputs,
    this.promptControls = const StudioPromptControls(),
    this.generationSettings = const StudioGenerationSettings(),
  });

  final List<ChatMessage> messages;
  final List<GenerationHistoryEntry> outputs;
  final StudioPromptControls promptControls;
  final StudioGenerationSettings generationSettings;
}

abstract class StudioHistoryStore {
  Future<StudioHistorySnapshot?> load();

  Future<void> save(StudioHistorySnapshot snapshot);
}

class NoopStudioHistoryStore implements StudioHistoryStore {
  const NoopStudioHistoryStore();

  @override
  Future<StudioHistorySnapshot?> load() async {
    return null;
  }

  @override
  Future<void> save(StudioHistorySnapshot snapshot) async {}
}

StudioHistoryStore createStudioHistoryStore() {
  return createPlatformStudioHistoryStore();
}
