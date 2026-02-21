import 'package:aluminum/core/config/app_config.dart';
import 'package:aluminum/features/catalog/models/catalog_product.dart';
import 'package:aluminum/features/catalog/services/catalog_store.dart';
import 'package:aluminum/features/chat/models/chat_attachment.dart';
import 'package:aluminum/features/generation/controllers/studio_controller.dart';
import 'package:aluminum/features/generation/models/generation_request_options.dart';
import 'package:aluminum/features/generation/models/generation_result.dart';
import 'package:aluminum/features/generation/models/generation_status.dart';
import 'package:aluminum/features/generation/services/architect_agent.dart';
import 'package:aluminum/features/studio/services/studio_history_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StudioController', () {
    test('submits prompt and stores generated outputs', () async {
      final controller = StudioController(
        config: _readyConfig,
        agent: _FakeAgent(
          result: const GenerationResult(
            modelUrl: 'https://example.com/house.glb',
            modelPredictionId: 'pred-model-1',
            videoUrl: 'https://example.com/build.mp4',
            videoPredictionId: 'pred-video-1',
          ),
        ),
        catalogStore: const NoopCatalogStore(),
      );

      await controller.submitPrompt(
        prompt: 'Create a modern villa with aluminum frames',
        attachments: const <ChatAttachment>[],
      );

      expect(controller.status, GenerationStatus.succeeded);
      expect(controller.currentModelUrl, 'https://example.com/house.glb');
      expect(controller.currentVideoUrl, 'https://example.com/build.mp4');
      expect(
        controller.messages.any(
          (item) => item.content.contains('modern villa with aluminum frames'),
        ),
        isTrue,
      );
    });

    test('fails with setup error when 3D API config is missing', () async {
      final controller = StudioController(
        config: _missingConfig,
        agent: _FakeAgent(
          result: const GenerationResult(
            modelUrl: 'https://example.com/house.glb',
            modelPredictionId: 'pred-model-1',
          ),
        ),
        catalogStore: const NoopCatalogStore(),
      );

      await controller.submitPrompt(
        prompt: 'Need a compact two-floor house',
        attachments: const <ChatAttachment>[],
      );

      expect(controller.status, GenerationStatus.failed);
      expect(
        controller.messages.any(
          (item) => item.content.contains('Missing API setup'),
        ),
        isTrue,
      );
    });

    test('applies 3D prompt settings before calling agent', () async {
      final agent = _RecordingFakeAgent(
        result: const GenerationResult(
          modelUrl: 'https://example.com/house.glb',
          modelPredictionId: 'pred-model-1',
        ),
      );
      final controller = StudioController(
        config: _readyConfig,
        agent: agent,
        catalogStore: const NoopCatalogStore(),
      );

      controller.setPromptControls(
        const StudioPromptControls(
          threeDPrefix: 'Focus on real aluminum details.',
          threeDSuffix: 'Return clean textured full-building GLB.',
        ),
      );

      await controller.submitPrompt(
        prompt: 'Create a modern villa with aluminum frames',
        attachments: const <ChatAttachment>[],
      );

      expect(
        agent.lastGeneratePrompt,
        'Focus on real aluminum details.\n\n'
        'Create a modern villa with aluminum frames\n\n'
        'Return clean textured full-building GLB.',
      );
    });

    test(
      'applies video prompt override template before video generation',
      () async {
        final agent = _RecordingFakeAgent(
          result: const GenerationResult(
            modelUrl: 'https://example.com/house.glb',
            modelPredictionId: 'pred-model-1',
            videoUrl: 'https://example.com/build.mp4',
            videoPredictionId: 'pred-video-1',
          ),
        );
        final controller = StudioController(
          config: _readyConfig,
          agent: agent,
          catalogStore: const NoopCatalogStore(),
        );

        await controller.submitPrompt(
          prompt: 'Create a modern villa with aluminum frames',
          attachments: const <ChatAttachment>[],
        );

        controller.setPromptControls(
          const StudioPromptControls(
            videoOverride:
                'Timelapse build from 0 to 100 with workers and cranes. Base request: {{prompt}}',
          ),
        );

        await controller.generateVideoFromCurrentModel(
          promptHint: 'Generate video for this model',
        );

        expect(
          agent.lastVideoPrompt,
          'Timelapse build from 0 to 100 with workers and cranes. '
          'Base request: Generate video for this model',
        );
      },
    );
  });
}

const _readyConfig = AppConfig(
  companyName: 'Aluminum Co.',
  tripoApiKey: 'tsk_test_key',
  replicateApiToken: 'token',
  replicateApiBaseUrl: 'https://api.replicate.com/v1/',
  replicate3dVersion: '3d-version',
  replicateVideoVersion: 'video-version',
  replicate3dPromptKey: 'prompt',
  replicate3dImageKey: 'image',
  replicate3dFileKey: '',
  replicate3dOutputFormatKey: 'output_format',
  replicate3dOutputFormatValue: 'glb',
  replicate3dQualityKey: '',
  replicate3dQualityValue: '',
  replicateVideoPromptKey: 'prompt',
  replicateVideoModelUrlKey: 'model_url',
  enableVideoGeneration: true,
  pollIntervalMs: 100,
  predictionTimeoutMs: 1000,
);

const _missingConfig = AppConfig(
  companyName: 'Aluminum Co.',
  replicateApiToken: '',
  replicateApiBaseUrl: 'https://api.replicate.com/v1/',
  replicate3dVersion: '',
  replicateVideoVersion: '',
  replicate3dPromptKey: 'prompt',
  replicate3dImageKey: 'image',
  replicate3dFileKey: '',
  replicate3dOutputFormatKey: 'output_format',
  replicate3dOutputFormatValue: 'glb',
  replicate3dQualityKey: '',
  replicate3dQualityValue: '',
  replicateVideoPromptKey: 'prompt',
  replicateVideoModelUrlKey: 'model_url',
  enableVideoGeneration: true,
  pollIntervalMs: 100,
  predictionTimeoutMs: 1000,
);

class _FakeAgent implements DesignAgent {
  const _FakeAgent({required this.result});

  final GenerationResult result;

  @override
  Future<GenerationResult> generate({
    required String userPrompt,
    required List<ChatAttachment> attachments,
    List<CatalogProduct> catalogProducts = const <CatalogProduct>[],
    GenerationRequestOptions options = const GenerationRequestOptions(),
    AgentProgressCallback? onProgress,
  }) async {
    onProgress?.call('Agent: mock processing...');
    return result;
  }

  @override
  Future<GenerationResult> generateVideoFromModel({
    required String modelUrl,
    String? modelPreviewImageUrl,
    required String userPrompt,
    ChatAttachment? referenceImage,
    VideoRequestOptions options = const VideoRequestOptions(),
    AgentProgressCallback? onProgress,
  }) async {
    onProgress?.call('Agent: mock video processing...');
    return GenerationResult(
      modelUrl: modelUrl,
      modelPredictionId: 'existing-model',
      videoUrl: result.videoUrl,
      videoPredictionId: 'mock-video-id',
    );
  }
}

class _RecordingFakeAgent implements DesignAgent {
  _RecordingFakeAgent({required this.result});

  final GenerationResult result;
  String? lastGeneratePrompt;
  String? lastVideoPrompt;

  @override
  Future<GenerationResult> generate({
    required String userPrompt,
    required List<ChatAttachment> attachments,
    List<CatalogProduct> catalogProducts = const <CatalogProduct>[],
    GenerationRequestOptions options = const GenerationRequestOptions(),
    AgentProgressCallback? onProgress,
  }) async {
    lastGeneratePrompt = userPrompt;
    onProgress?.call('Agent: mock processing...');
    return result;
  }

  @override
  Future<GenerationResult> generateVideoFromModel({
    required String modelUrl,
    String? modelPreviewImageUrl,
    required String userPrompt,
    ChatAttachment? referenceImage,
    VideoRequestOptions options = const VideoRequestOptions(),
    AgentProgressCallback? onProgress,
  }) async {
    lastVideoPrompt = userPrompt;
    onProgress?.call('Agent: mock video processing...');
    return GenerationResult(
      modelUrl: modelUrl,
      modelPredictionId: 'existing-model',
      videoUrl: result.videoUrl ?? 'https://example.com/fallback.mp4',
      videoPredictionId: 'mock-video-id',
    );
  }
}
