class GenerationResult {
  const GenerationResult({
    required this.modelUrl,
    required this.modelPredictionId,
    this.modelPreviewImageUrl,
    this.videoUrl,
    this.videoPredictionId,
    this.modelProvider,
    this.modelEngine,
    this.inputImageCount,
    this.selectedImageCount,
    this.videoProvider,
    this.videoModel,
    this.videoDurationSeconds,
  });

  final String modelUrl;
  final String modelPredictionId;
  final String? modelPreviewImageUrl;
  final String? videoUrl;
  final String? videoPredictionId;
  final String? modelProvider;
  final String? modelEngine;
  final int? inputImageCount;
  final int? selectedImageCount;
  final String? videoProvider;
  final String? videoModel;
  final int? videoDurationSeconds;
}
