part of 'architect_agent.dart';

extension ArchitectAgentWorkflowHelpers on ArchitectAgent {
  Future<GenerationResult> _generateWithTripo3d({
    required String userPrompt,
    required List<ChatAttachment> attachments,
    required List<CatalogProduct> catalogProducts,
    required GenerationRequestOptions options,
    AgentProgressCallback? onProgress,
  }) async {
    final sceneIntent = _isArchitectureScenePrompt(userPrompt);
    onProgress?.call('Agent: building architecture brief...');
    final enrichedPrompt = _buildDesignPrompt(
      userPrompt,
      attachments,
      catalogProducts,
      sceneIntent: sceneIntent,
      strictProductMatch: options.strictProductMatchMode,
    );
    final promptCandidates = _buildTripoPromptCandidates(
      userPrompt: userPrompt,
      enrichedPrompt: enrichedPrompt,
      catalogProducts: catalogProducts,
      sceneIntent: sceneIntent,
      strictProductMatch: options.strictProductMatchMode,
    );

    if (sceneIntent) {
      onProgress?.call(
        'Agent: scene mode active (building-scale output, not isolated product object)...',
      );
    }

    final imageAttachments = _imageAttachments(attachments);
    final imagePartition = await _partitionSceneAndStyleImages(
      imageAttachments,
      sceneIntent: sceneIntent,
      catalogProducts: catalogProducts,
    );
    final sceneImageAttachments = imagePartition.sceneImages;
    final styleImageAttachments = imagePartition.styleImages;
    if (sceneIntent && styleImageAttachments.isNotEmpty) {
      onProgress?.call(
        'Agent: reserved ${styleImageAttachments.length} product-style image(s) for texture matching; using scene photos for geometry.',
      );
    }
    final selectedImages = _selectImagesFor3d(
      sceneImageAttachments,
      prompt: userPrompt,
      catalogProducts: catalogProducts,
      strictProductMatch: options.strictProductMatchMode,
      maxImages: options.maxReferenceImages,
      enableRanking: options.enableImageRanking,
    );
    if (sceneImageAttachments.length > selectedImages.length) {
      onProgress?.call(
        'Agent: using ${selectedImages.length} scene image(s) out of ${sceneImageAttachments.length} (limit).',
      );
    }

    final userImageTokens = <String>[];
    final styleImageTokens = <String>[];
    final maxImageTokens = config.replicate3dMaxImages <= 0
        ? 1
        : (config.replicate3dMaxImages > 4 ? 4 : config.replicate3dMaxImages);
    if (selectedImages.isNotEmpty) {
      onProgress?.call('Agent: uploading scene reference images to Tripo...');
      for (var index = 0; index < selectedImages.length; index++) {
        final image = selectedImages[index];
        final imageToken = await tripoClient.uploadImage(
          bytes: image.bytes,
          filename: image.name,
        );
        userImageTokens.add(imageToken);
        onProgress?.call(
          'Agent: uploaded scene image ${index + 1}/${selectedImages.length}...',
        );
      }
    }

    if (styleImageAttachments.isNotEmpty) {
      final styleLimit = styleImageAttachments.length > 2
          ? 2
          : styleImageAttachments.length;
      onProgress?.call('Agent: uploading product-style references...');
      for (var index = 0; index < styleLimit; index++) {
        final image = styleImageAttachments[index];
        final imageToken = await tripoClient.uploadImage(
          bytes: image.bytes,
          filename: image.name,
        );
        styleImageTokens.add(imageToken);
      }
      onProgress?.call(
        'Agent: uploaded ${styleImageTokens.length} product-style reference image(s).',
      );
    }

    final catalogImageTokens = <String>[];
    if (catalogProducts.isNotEmpty) {
      final fallbackCatalogTokens = await _uploadCatalogImageTokens(
        catalogProducts,
        maxCount: sceneIntent ? 2 : maxImageTokens,
        onProgress: onProgress,
      );
      if (fallbackCatalogTokens.isNotEmpty) {
        catalogImageTokens.addAll(fallbackCatalogTokens);
        if (userImageTokens.isEmpty) {
          onProgress?.call(
            'Agent: using ${fallbackCatalogTokens.length} catalog reference image(s) for grounding fallback...',
          );
        } else {
          onProgress?.call(
            'Agent: catalog style grounding active with ${fallbackCatalogTokens.length} product image(s).',
          );
        }
      }
    }

    final primaryImageTokens = userImageTokens.isNotEmpty
        ? userImageTokens
        : catalogImageTokens;

    final generationCandidates = _buildTripoGenerationTaskCandidates(
      prompts: promptCandidates,
      imageTokens: primaryImageTokens,
      preferTextScene: sceneIntent && primaryImageTokens.isEmpty,
      sceneIntent: sceneIntent,
    );

    onProgress?.call('Agent: submitting Tripo 3D generation...');
    String? modelTaskId;
    TripoException? lastCreateError;
    for (var index = 0; index < generationCandidates.length; index++) {
      final taskInput = generationCandidates[index];
      try {
        modelTaskId = await tripoClient.createTask(taskInput);
        break;
      } on TripoException catch (error) {
        lastCreateError = error;
        final mayRetry = _looksLikeTripoParameterError(error);
        if (!mayRetry || index == generationCandidates.length - 1) {
          rethrow;
        }
        onProgress?.call(
          'Agent: Tripo rejected a parameter set. Retrying with compatible payload...',
        );
      }
    }

    if (modelTaskId == null || modelTaskId.isEmpty) {
      throw ReplicateException(
        '3D generation failed: ${lastCreateError?.message ?? 'Unable to create Tripo task.'}',
      );
    }

    var modelTask = await tripoClient.waitForCompletion(
      modelTaskId,
      timeout: config.predictionTimeout,
      pollInterval: config.pollInterval,
      onPoll: (task) {
        final progress = task.progress == null ? '' : ' (${task.progress}%)';
        onProgress?.call('Agent: 3D status ${task.status}$progress...');
      },
    );

    if (!modelTask.isSucceeded) {
      throw ReplicateException(
        '3D generation failed: ${modelTask.bestError ?? modelTask.status}',
      );
    }

    // Tripo image/multiview endpoints are image-driven; use an optional second
    // pass to inject detailed text constraints (aluminum/interior/exterior).
    final hasTextPrompt = userPrompt.trim().isNotEmpty;
    if (config.tripoEnableTexturePromptRefinement &&
        hasTextPrompt &&
        (userImageTokens.isNotEmpty ||
            catalogImageTokens.isNotEmpty ||
            styleImageTokens.isNotEmpty)) {
      final refinementImageTokens = <String>[
        ...userImageTokens,
        ...styleImageTokens,
        ...catalogImageTokens,
      ];
      if (refinementImageTokens.isEmpty) {
        // No reference image available for refinement.
      } else {
        try {
          final texturePrompt = _buildTextureRefinementPrompt(
            userPrompt,
            catalogProducts,
            sceneIntent: sceneIntent,
            strictProductMatch: options.strictProductMatchMode,
          );
          final imagePromptToken = _pickTextureImagePromptToken(
            sceneIntent: sceneIntent,
            styleImageTokens: styleImageTokens,
            catalogImageTokens: catalogImageTokens,
            sceneImageTokens: userImageTokens,
          );
          final styleImageToken = _pickTextureStyleImageToken(
            preferredTokens: styleImageTokens,
            fallbackTokens: catalogImageTokens,
            imagePromptToken: imagePromptToken,
          );
          final textureTaskInput = _buildTripoTextureRefinementTask(
            originalModelTaskId: modelTask.taskId,
            textPrompt: texturePrompt,
            imagePromptToken: imagePromptToken,
            styleImageToken: styleImageToken,
          );
          onProgress?.call('Agent: refining texture/material details...');
          final textureTaskId = await tripoClient.createTask(textureTaskInput);
          final refinedTask = await tripoClient.waitForCompletion(
            textureTaskId,
            timeout: config.predictionTimeout,
            pollInterval: config.pollInterval,
            onPoll: (task) {
              final progress = task.progress == null
                  ? ''
                  : ' (${task.progress}%)';
              onProgress?.call(
                'Agent: refinement status ${task.status}$progress...',
              );
            },
          );

          if (refinedTask.isSucceeded) {
            modelTask = refinedTask;
          } else {
            onProgress?.call(
              'Agent: refinement skipped (${refinedTask.status}). Using base model output.',
            );
          }
        } on TripoException {
          onProgress?.call(
            'Agent: refinement unavailable for this payload. Using base model output.',
          );
        }
      }
    }

    final modelUrl = _pickTripoModelUrl(modelTask);
    if (modelUrl == null) {
      throw const ReplicateException(
        '3D generation succeeded but no model URL was returned.',
      );
    }

    onProgress?.call('Agent: output ready.');

    return GenerationResult(
      modelUrl: modelUrl,
      modelPredictionId: modelTask.taskId,
      modelPreviewImageUrl: modelTask.renderedImageUrl,
      videoUrl: null,
      videoPredictionId: null,
      modelProvider: 'tripo',
      modelEngine: config.tripoModelVersion,
      inputImageCount: imageAttachments.length,
      selectedImageCount: selectedImages.length,
    );
  }

  Future<GenerationResult> _generateWithReplicate3d({
    required String userPrompt,
    required List<ChatAttachment> attachments,
    required List<CatalogProduct> catalogProducts,
    required GenerationRequestOptions options,
    AgentProgressCallback? onProgress,
  }) async {
    final sceneIntent = _isArchitectureScenePrompt(userPrompt);
    onProgress?.call('Agent: building architecture brief...');

    final enrichedPrompt = _buildDesignPrompt(
      userPrompt,
      attachments,
      catalogProducts,
      sceneIntent: sceneIntent,
      strictProductMatch: options.strictProductMatchMode,
    );
    final promptCandidates = _buildTripoPromptCandidates(
      userPrompt: userPrompt,
      enrichedPrompt: enrichedPrompt,
      catalogProducts: catalogProducts,
      sceneIntent: sceneIntent,
      strictProductMatch: options.strictProductMatchMode,
    );

    final imageAttachments = _imageAttachments(attachments);
    final selectedImages = _selectImagesFor3d(
      imageAttachments,
      prompt: userPrompt,
      catalogProducts: catalogProducts,
      strictProductMatch: options.strictProductMatchMode,
      maxImages: options.maxReferenceImages,
      enableRanking: options.enableImageRanking,
    );
    if (selectedImages.isNotEmpty && promptCandidates.isNotEmpty) {
      onProgress?.call(
        'Agent: Replicate 3D model supports either prompt or image per run. '
        'Trying image-guided input first, then prompt fallback.',
      );
    }
    if (selectedImages.length > 1) {
      onProgress?.call(
        'Agent: image mode will try up to ${selectedImages.length} reference image candidates.',
      );
    }

    final candidates = _buildReplicate3dInputCandidates(
      promptCandidates: promptCandidates,
      selectedImages: selectedImages,
    );
    if (candidates.isEmpty) {
      throw const ReplicateException(
        '3D generation failed: no valid Replicate 3D input candidate.',
      );
    }

    onProgress?.call('Agent: submitting Replicate 3D generation...');
    ReplicatePrediction? modelJob;
    ReplicateException? lastCreateError;
    for (var index = 0; index < candidates.length; index++) {
      final candidate = candidates[index];
      try {
        modelJob = await _createReplicate3dPrediction(candidate.input);
        break;
      } on ReplicateException catch (error) {
        lastCreateError = error;
        final mayRetry = _looksLikeReplicateInputError(error);
        if (!mayRetry || index == candidates.length - 1) {
          rethrow;
        }
        final mode = candidate.usesImage ? 'image' : 'prompt';
        onProgress?.call(
          'Agent: Replicate 3D rejected $mode payload variant ${index + 1}. Retrying...',
        );
      }
    }

    if (modelJob == null) {
      throw ReplicateException(
        '3D generation failed: ${lastCreateError?.message ?? 'Unable to create Replicate prediction.'}',
      );
    }

    final modelPrediction = await replicateClient.waitForCompletion(
      modelJob.id,
      timeout: config.predictionTimeout,
      pollInterval: config.pollInterval,
      onPoll: (prediction) {
        onProgress?.call('Agent: 3D status ${prediction.status}...');
      },
    );

    if (!modelPrediction.isSucceeded) {
      throw ReplicateException(
        '3D generation failed: ${modelPrediction.error ?? modelPrediction.status}',
      );
    }

    final modelUrl = _pickReplicateModelUrl(modelPrediction);
    if (modelUrl == null || modelUrl.isEmpty) {
      throw const ReplicateException(
        '3D generation succeeded but no model URL was returned.',
      );
    }

    onProgress?.call('Agent: output ready.');
    return GenerationResult(
      modelUrl: modelUrl,
      modelPredictionId: modelPrediction.id,
      modelPreviewImageUrl: null,
      videoUrl: null,
      videoPredictionId: null,
      modelProvider: 'replicate',
      modelEngine: config.replicate3dModel,
      inputImageCount: imageAttachments.length,
      selectedImageCount: selectedImages.length,
    );
  }

  Future<GenerationResult> _generateVideoFromModelWorkflow({
    required String modelUrl,
    String? modelPreviewImageUrl,
    required String userPrompt,
    ChatAttachment? referenceImage,
    required VideoRequestOptions options,
    AgentProgressCallback? onProgress,
  }) async {
    final videoPrompt = _buildVideoPrompt(
      userPrompt,
      modelUrl,
      cameraMode: options.cameraMode,
      stagePlan: options.stagePlan,
    );
    final endFrameImage = _pickVideoEndFrameImage(
      referenceImage: referenceImage,
      modelPreviewImageUrl: modelPreviewImageUrl,
      modelUrl: modelUrl,
    );
    final startFrameImage = endFrameImage != null
        ? _buildConstructionSeedImageDataUri(
            referenceImage: referenceImage,
            endFrameImage: endFrameImage,
          )
        : null;
    final candidateVideoInputs = _buildVideoInputCandidates(
      prompt: videoPrompt,
      modelUrl: modelUrl,
      startFrameImage: startFrameImage,
      endFrameImage: endFrameImage,
      durationSecondsOverride: options.durationSeconds,
    );

    onProgress?.call('Agent: submitting build-process video generation...');
    ReplicatePrediction? videoJob;
    ReplicateException? lastCreateError;
    for (var index = 0; index < candidateVideoInputs.length; index++) {
      final input = candidateVideoInputs[index];
      try {
        videoJob = await replicateClient.createPrediction(
          version: config.replicateVideoVersion,
          input: input,
        );
        break;
      } on ReplicateException catch (error) {
        lastCreateError = error;
        final mayRetry = _looksLikeReplicateInputError(error);
        if (!mayRetry || index == candidateVideoInputs.length - 1) {
          rethrow;
        }
        onProgress?.call(
          'Agent: video payload variant ${index + 1} rejected. Retrying...',
        );
      }
    }

    if (videoJob == null) {
      throw ReplicateException(
        'Video generation failed: ${lastCreateError?.message ?? 'Unable to create prediction.'}',
      );
    }

    final videoPrediction = await replicateClient.waitForCompletion(
      videoJob.id,
      timeout: config.predictionTimeout,
      pollInterval: config.pollInterval,
      onPoll: (prediction) {
        onProgress?.call('Agent: video status ${prediction.status}...');
      },
    );

    if (!videoPrediction.isSucceeded) {
      throw ReplicateException(
        'Video generation failed: ${videoPrediction.error ?? videoPrediction.status}',
      );
    }

    final videoUrl = _pickVideoUrl(videoPrediction);
    if (videoUrl == null || videoUrl.isEmpty) {
      throw const ReplicateException(
        'Video generation succeeded but no video URL was returned.',
      );
    }

    onProgress?.call('Agent: video output ready.');
    return GenerationResult(
      modelUrl: modelUrl,
      modelPredictionId: 'existing-model',
      modelPreviewImageUrl: modelPreviewImageUrl,
      videoUrl: videoUrl,
      videoPredictionId: videoPrediction.id,
      modelProvider: 'replicate',
      modelEngine: config.replicate3dModel,
      videoProvider: 'replicate',
      videoModel: config.replicateVideoVersion,
      videoDurationSeconds: options.durationSeconds,
    );
  }
}
