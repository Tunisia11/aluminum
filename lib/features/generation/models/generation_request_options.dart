class GenerationRequestOptions {
  const GenerationRequestOptions({
    this.strictProductMatchMode = false,
    this.maxReferenceImages = 4,
    this.enableImageRanking = true,
    this.enableAutoRetry = false,
    this.maxRetryAttempts = 1,
    this.preferReplicateFirst = true,
  });

  final bool strictProductMatchMode;
  final int maxReferenceImages;
  final bool enableImageRanking;
  final bool enableAutoRetry;
  final int maxRetryAttempts;
  final bool preferReplicateFirst;
}

class VideoRequestOptions {
  const VideoRequestOptions({
    this.durationSeconds,
    this.cameraMode = 'orbital',
    this.stagePlan = 'foundation_to_finish',
  });

  final int? durationSeconds;
  final String cameraMode;
  final String stagePlan;
}
