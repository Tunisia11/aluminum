import 'package:aluminum/core/config/app_config.dart';
import 'package:aluminum/features/catalog/models/catalog_product.dart';
import 'package:aluminum/features/catalog/services/catalog_store.dart';
import 'package:aluminum/features/chat/models/chat_attachment.dart';
import 'package:aluminum/features/generation/controllers/studio_controller.dart';
import 'package:aluminum/features/generation/models/generation_request_options.dart';
import 'package:aluminum/features/generation/models/generation_result.dart';
import 'package:aluminum/features/generation/services/architect_agent.dart';
import 'package:aluminum/features/studio/studio_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders studio and submits text prompt', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final controller = StudioController(
      config: _missingConfig,
      agent: const _NoopAgent(),
      catalogStore: const NoopCatalogStore(),
    );

    await tester.pumpWidget(
      MaterialApp(home: StudioPage(controller: controller)),
    );

    expect(find.textContaining('AI Architect Studio'), findsOneWidget);
    expect(find.text('Generate'), findsOneWidget);

    await tester.enterText(
      find.byType(TextField),
      'Design a modern glass house with aluminum facade',
    );
    await tester.tap(find.text('Generate'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('modern glass house with aluminum facade'),
      findsOneWidget,
    );
  });
}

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
  enableVideoGeneration: false,
  pollIntervalMs: 100,
  predictionTimeoutMs: 1000,
);

class _NoopAgent implements DesignAgent {
  const _NoopAgent();

  @override
  Future<GenerationResult> generate({
    required String userPrompt,
    required List<ChatAttachment> attachments,
    List<CatalogProduct> catalogProducts = const <CatalogProduct>[],
    GenerationRequestOptions options = const GenerationRequestOptions(),
    AgentProgressCallback? onProgress,
  }) async {
    return const GenerationResult(
      modelUrl: 'https://example.com/model.glb',
      modelPredictionId: 'noop',
    );
  }

  @override
  Future<GenerationResult> generateVideoFromModel({
    required String modelUrl,
    required String userPrompt,
    ChatAttachment? referenceImage,
    String? modelPreviewImageUrl,
    VideoRequestOptions options = const VideoRequestOptions(),
    AgentProgressCallback? onProgress,
  }) async {
    return GenerationResult(
      modelUrl: modelUrl,
      modelPredictionId: 'noop-existing',
      videoUrl: 'https://example.com/video.mp4',
      videoPredictionId: 'noop-video',
    );
  }
}
