import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:aluminum/core/config/app_config.dart';
import 'package:aluminum/features/catalog/models/catalog_product.dart';
import 'package:aluminum/features/chat/models/chat_attachment.dart';
import 'package:aluminum/features/generation/models/generation_request_options.dart';
import 'package:aluminum/features/generation/models/generation_result.dart';
import 'package:aluminum/features/generation/models/replicate_prediction.dart';
import 'package:aluminum/features/generation/models/tripo_task.dart';
import 'package:aluminum/features/generation/services/replicate_client.dart';
import 'package:aluminum/features/generation/services/tripo_client.dart';
import 'package:image/image.dart' as img;
import 'package:mime/mime.dart';

part 'architect_agent_workflow_helpers.dart';
part 'architect_agent_prompt_helpers.dart';
part 'architect_agent_replicate_helpers.dart';
part 'architect_agent_tripo_helpers.dart';
part 'architect_agent_reference_helpers.dart';
part 'architect_agent_video_input_helpers.dart';
part 'architect_agent_video_seed_helpers.dart';
part 'architect_agent_output_helpers.dart';

typedef AgentProgressCallback = void Function(String message);

abstract class DesignAgent {
  Future<GenerationResult> generate({
    required String userPrompt,
    required List<ChatAttachment> attachments,
    List<CatalogProduct> catalogProducts = const <CatalogProduct>[],
    GenerationRequestOptions options = const GenerationRequestOptions(),
    AgentProgressCallback? onProgress,
  });

  Future<GenerationResult> generateVideoFromModel({
    required String modelUrl,
    String? modelPreviewImageUrl,
    required String userPrompt,
    ChatAttachment? referenceImage,
    VideoRequestOptions options = const VideoRequestOptions(),
    AgentProgressCallback? onProgress,
  });
}

class ArchitectAgent implements DesignAgent {
  const ArchitectAgent({
    required this.config,
    required this.replicateClient,
    required this.tripoClient,
  });

  final AppConfig config;
  final ReplicateClient replicateClient;
  final TripoClient tripoClient;

  @override
  Future<GenerationResult> generate({
    required String userPrompt,
    required List<ChatAttachment> attachments,
    List<CatalogProduct> catalogProducts = const <CatalogProduct>[],
    GenerationRequestOptions options = const GenerationRequestOptions(),
    AgentProgressCallback? onProgress,
  }) async {
    if (!config.is3dReady) {
      throw ReplicateException(
        '3D generation is not configured. Missing: '
        '${config.missing3dKeys.join(', ')}',
      );
    }

    if (!config.isReplicate3dReady && !config.isTripo3dReady) {
      throw const ReplicateException(
        '3D generation fallback is not configured. Add TRIPO_API_KEY.',
      );
    }

    final backends = _backendPlan(
      preferReplicateFirst: options.preferReplicateFirst,
    );
    final retries = options.enableAutoRetry
        ? options.maxRetryAttempts.clamp(1, 3)
        : 1;

    Object? lastError;
    for (final backend in backends) {
      for (var retryIndex = 0; retryIndex < retries; retryIndex++) {
        final retryLabel = retries > 1 ? ' (${retryIndex + 1}/$retries)' : '';
        onProgress?.call('Agent: running $backend backend$retryLabel...');
        try {
          if (backend == 'replicate') {
            return _generateWithReplicate3d(
              userPrompt: userPrompt,
              attachments: attachments,
              catalogProducts: catalogProducts,
              options: options,
              onProgress: onProgress,
            );
          }
          return _generateWithTripo3d(
            userPrompt: userPrompt,
            attachments: attachments,
            catalogProducts: catalogProducts,
            options: options,
            onProgress: onProgress,
          );
        } catch (error) {
          lastError = error;
          final isLastTry =
              (backend == backends.last) && (retryIndex == retries - 1);
          if (!isLastTry) {
            onProgress?.call(
              'Agent: $backend backend attempt failed. Trying fallback/retry...',
            );
          }
        }
      }
    }

    if (lastError is Exception) {
      throw lastError;
    }
    throw ReplicateException('3D generation failed after fallback chain.');
  }

  @override
  Future<GenerationResult> generateVideoFromModel({
    required String modelUrl,
    String? modelPreviewImageUrl,
    required String userPrompt,
    ChatAttachment? referenceImage,
    VideoRequestOptions options = const VideoRequestOptions(),
    AgentProgressCallback? onProgress,
  }) {
    if (!config.isReplicateVideoReady) {
      throw const ReplicateException(
        'Video generation is not configured. Add REPLICATE_API_TOKEN and '
        'REPLICATE_VIDEO_VERSION.',
      );
    }

    return _generateVideoFromModelWorkflow(
      modelUrl: modelUrl,
      modelPreviewImageUrl: modelPreviewImageUrl,
      userPrompt: userPrompt,
      referenceImage: referenceImage,
      options: options,
      onProgress: onProgress,
    );
  }

  List<String> _backendPlan({required bool preferReplicateFirst}) {
    final backends = <String>[];
    if (preferReplicateFirst) {
      if (config.isReplicate3dReady) {
        backends.add('replicate');
      }
      if (config.isTripo3dReady) {
        backends.add('tripo');
      }
    } else {
      if (config.isTripo3dReady) {
        backends.add('tripo');
      }
      if (config.isReplicate3dReady) {
        backends.add('replicate');
      }
    }
    return backends;
  }
}

class _Replicate3dInputCandidate {
  const _Replicate3dInputCandidate({
    required this.input,
    required this.usesImage,
  });

  final Map<String, dynamic> input;
  final bool usesImage;
}
