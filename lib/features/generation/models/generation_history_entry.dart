class GenerationHistoryEntry {
  const GenerationHistoryEntry({
    required this.id,
    required this.prompt,
    required this.createdAt,
    required this.modelUrl,
    this.modelPreviewImageUrl,
    this.modelLocalPath,
    this.videoUrl,
    this.videoLocalPath,
    this.modelProvider,
    this.modelEngine,
    this.inputImageCount,
    this.selectedImageCount,
    this.videoProvider,
    this.videoModel,
    this.videoDurationSeconds,
  });

  final String id;
  final String prompt;
  final DateTime createdAt;
  final String modelUrl;
  final String? modelPreviewImageUrl;
  final String? modelLocalPath;
  final String? videoUrl;
  final String? videoLocalPath;
  final String? modelProvider;
  final String? modelEngine;
  final int? inputImageCount;
  final int? selectedImageCount;
  final String? videoProvider;
  final String? videoModel;
  final int? videoDurationSeconds;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'prompt': prompt,
      'createdAt': createdAt.toIso8601String(),
      'modelUrl': modelUrl,
      'modelPreviewImageUrl': modelPreviewImageUrl,
      'modelLocalPath': modelLocalPath,
      'videoUrl': videoUrl,
      'videoLocalPath': videoLocalPath,
      'modelProvider': modelProvider,
      'modelEngine': modelEngine,
      'inputImageCount': inputImageCount,
      'selectedImageCount': selectedImageCount,
      'videoProvider': videoProvider,
      'videoModel': videoModel,
      'videoDurationSeconds': videoDurationSeconds,
    };
  }

  factory GenerationHistoryEntry.fromJson(Map<String, dynamic> json) {
    final createdAtRaw = (json['createdAt'] ?? '').toString();
    final createdAt = DateTime.tryParse(createdAtRaw) ?? DateTime.now();
    int? parseOptionalInt(dynamic value) {
      if (value == null) {
        return null;
      }
      if (value is int) {
        return value;
      }
      return int.tryParse('$value');
    }

    return GenerationHistoryEntry(
      id: (json['id'] ?? '').toString(),
      prompt: (json['prompt'] ?? '').toString(),
      createdAt: createdAt,
      modelUrl: (json['modelUrl'] ?? '').toString(),
      modelPreviewImageUrl: (json['modelPreviewImageUrl'] as String?)?.trim(),
      modelLocalPath: (json['modelLocalPath'] as String?)?.trim(),
      videoUrl: (json['videoUrl'] as String?)?.trim(),
      videoLocalPath: (json['videoLocalPath'] as String?)?.trim(),
      modelProvider: (json['modelProvider'] as String?)?.trim(),
      modelEngine: (json['modelEngine'] as String?)?.trim(),
      inputImageCount: parseOptionalInt(json['inputImageCount']),
      selectedImageCount: parseOptionalInt(json['selectedImageCount']),
      videoProvider: (json['videoProvider'] as String?)?.trim(),
      videoModel: (json['videoModel'] as String?)?.trim(),
      videoDurationSeconds: parseOptionalInt(json['videoDurationSeconds']),
    );
  }
}
