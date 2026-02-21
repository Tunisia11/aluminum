import 'dart:async';
import 'dart:convert';

import 'package:aluminum/core/config/app_config.dart';
import 'package:aluminum/features/catalog/models/catalog_product.dart';
import 'package:aluminum/features/catalog/models/catalog_product_asset.dart';
import 'package:aluminum/features/catalog/services/catalog_store.dart';
import 'package:aluminum/features/chat/models/chat_attachment.dart';
import 'package:aluminum/features/chat/models/chat_message.dart';
import 'package:aluminum/features/chat/models/chat_role.dart';
import 'package:aluminum/features/generation/models/generation_history_entry.dart';
import 'package:aluminum/features/generation/models/generation_request_options.dart';
import 'package:aluminum/features/generation/models/generation_result.dart';
import 'package:aluminum/features/generation/models/generation_status.dart';
import 'package:aluminum/features/generation/services/architect_agent.dart';
import 'package:aluminum/features/generation/services/output_archive.dart';
import 'package:aluminum/features/studio/services/studio_history_store.dart';
import 'package:flutter/foundation.dart';

part 'studio_controller_helpers.dart';
part 'studio_controller_catalog_helpers.dart';
part 'studio_controller_history_helpers.dart';
part 'studio_controller_prompt_helpers.dart';
part 'studio_controller_settings_helpers.dart';

class StudioController extends ChangeNotifier {
  StudioController({
    required this.config,
    required this.agent,
    OutputArchive? outputArchive,
    StudioHistoryStore? historyStore,
    CatalogStore? catalogStore,
  }) : outputArchive = outputArchive ?? const NoopOutputArchive(),
       historyStore = historyStore ?? createStudioHistoryStore(),
       catalogStore = catalogStore ?? createCatalogStore() {
    _seedSystemMessages();
    unawaited(_bootstrapHistory());
    unawaited(_refreshCatalogCache());
  }

  static const int _maxStoredMessages = 300;
  static const int _maxStoredOutputs = 100;

  final AppConfig config;
  final DesignAgent agent;
  final OutputArchive outputArchive;
  final StudioHistoryStore historyStore;
  final CatalogStore catalogStore;

  final List<ChatMessage> _messages = <ChatMessage>[];
  final List<GenerationHistoryEntry> _outputHistory =
      <GenerationHistoryEntry>[];
  final List<CatalogProduct> _catalogProducts = <CatalogProduct>[];

  GenerationStatus _status = GenerationStatus.idle;
  String? _currentModelUrl;
  String? _currentModelPreviewImageUrl;
  String? _currentVideoUrl;
  String? _currentLocalModelPath;
  String? _currentLocalVideoPath;
  String? _lastError;
  String? _lastSuccessfulPrompt;
  String? _lastSuccessfulEffectivePrompt;
  DateTime? _lastSuccessfulAt;
  List<ChatAttachment> _lastSuccessfulAttachments = const <ChatAttachment>[];
  String? _lastOutputDirectoryPath;
  StudioPromptControls _promptControls = const StudioPromptControls();
  StudioGenerationSettings _generationSettings =
      const StudioGenerationSettings();
  Timer? _persistDebounceTimer;
  bool _isPersisting = false;
  bool _persistQueued = false;

  List<ChatMessage> get messages => List<ChatMessage>.unmodifiable(_messages);
  List<GenerationHistoryEntry> get outputHistory =>
      List<GenerationHistoryEntry>.unmodifiable(_outputHistory);
  List<CatalogProduct> get catalogProducts =>
      List<CatalogProduct>.unmodifiable(_catalogProducts);
  GenerationStatus get status => _status;
  String? get currentModelUrl => _currentModelUrl;
  String? get currentModelPreviewImageUrl => _currentModelPreviewImageUrl;
  String? get currentVideoUrl => _currentVideoUrl;
  String? get currentLocalModelPath => _currentLocalModelPath;
  String? get currentLocalVideoPath => _currentLocalVideoPath;
  String? get lastError => _lastError;
  String? get lastOutputDirectoryPath => _lastOutputDirectoryPath;
  StudioPromptControls get promptControls => _promptControls;
  StudioGenerationSettings get generationSettings => _generationSettings;

  bool get isBusy {
    return _status == GenerationStatus.submitting ||
        _status == GenerationStatus.processing;
  }

  bool get canGenerateVideoFromCurrentModel {
    return !isBusy &&
        config.isVideoReady &&
        _currentModelUrl != null &&
        _currentModelUrl!.trim().isNotEmpty;
  }

  Future<void> refreshCatalogProducts() async {
    await _refreshCatalogCache();
  }

  Future<void> addCatalogProduct({
    required CatalogProductInput input,
    required List<ChatAttachment> attachments,
    bool announceInChat = true,
  }) async {
    await catalogStore.upsertProduct(input);

    final seeds = attachments
        .map(
          (item) => CatalogAssetSeed(
            fileName: item.name,
            bytes: item.bytes,
            kind: item.isImage ? 'image' : 'file',
            mimeType: item.mimeType,
          ),
        )
        .toList(growable: false);
    await catalogStore.addAssets(input.code, seeds);
    await _refreshCatalogCache();

    if (announceInChat) {
      _append(
        role: ChatRole.system,
        content:
            'Catalog saved: ${input.code.toUpperCase()} (${input.type}) ${input.name} '
            'with ${attachments.length} attached assets.',
      );
    } else {
      notifyListeners();
    }
  }

  Future<void> deleteCatalogProduct(
    String code, {
    bool announceInChat = true,
  }) async {
    final normalized = code.trim().toUpperCase();
    if (normalized.isEmpty) {
      return;
    }
    await catalogStore.deleteProduct(normalized);
    await _refreshCatalogCache();

    if (announceInChat) {
      _append(role: ChatRole.system, content: 'Catalog removed: $normalized');
    } else {
      notifyListeners();
    }
  }

  Future<void> submitPrompt({
    required String prompt,
    required List<ChatAttachment> attachments,
  }) async {
    final cleaned = prompt.trim();
    if (cleaned.isEmpty || isBusy) {
      return;
    }

    final commandHandled = await _handleCatalogCommand(
      prompt: cleaned,
      attachments: attachments,
    );
    if (commandHandled) {
      return;
    }

    final effective3dPrompt = _buildEffective3dPrompt(cleaned);

    if (_canReuseLastOutput(cleaned, attachments)) {
      _append(
        role: ChatRole.system,
        content:
            'Same prompt detected. Reusing previous output to avoid a new paid run.',
      );
      _setStatus(GenerationStatus.succeeded);
      return;
    }

    _lastError = null;
    _append(role: ChatRole.user, content: cleaned, attachments: attachments);

    if (!config.is3dReady) {
      _setStatus(GenerationStatus.failed);
      _append(
        role: ChatRole.system,
        content:
            'Missing API setup: ${config.missing3dKeys.join(', ')}. '
            'Set them in --dart-define or --dart-define-from-file before running.',
      );
      return;
    }

    _setStatus(GenerationStatus.submitting);
    final progressId = _append(
      role: ChatRole.assistant,
      content: 'Agent: starting architecture workflow...',
    );
    if (effective3dPrompt != cleaned) {
      _append(
        role: ChatRole.system,
        content: '3D prompt profile applied from Prompt Settings.',
        notify: false,
      );
    }

    try {
      List<CatalogProduct> groundedProducts = const <CatalogProduct>[];
      try {
        groundedProducts = await catalogStore.resolveProductsInPrompt(cleaned);
      } catch (_) {
        groundedProducts = const <CatalogProduct>[];
      }
      if (groundedProducts.isEmpty) {
        final availableCatalog = _catalogProducts.isNotEmpty
            ? _catalogProducts
            : await catalogStore.listProducts(limit: 200);
        final fallbackProduct = _pickBestCatalogFallback(
          cleaned,
          availableCatalog,
        );
        if (fallbackProduct != null) {
          groundedProducts = <CatalogProduct>[fallbackProduct];
          _append(
            role: ChatRole.system,
            content:
                'No exact product code matched in prompt. Auto-grounding with catalog product: ${fallbackProduct.code}.',
            notify: false,
          );
        }
      }
      if (groundedProducts.isNotEmpty) {
        final groundedCodes = groundedProducts
            .map((item) => item.code)
            .toList(growable: false);
        _append(
          role: ChatRole.system,
          content: 'Catalog grounding active for: ${groundedCodes.join(', ')}',
          notify: false,
        );
      }

      final GenerationResult result = await agent.generate(
        userPrompt: effective3dPrompt,
        attachments: attachments,
        catalogProducts: groundedProducts,
        options: GenerationRequestOptions(
          strictProductMatchMode: _generationSettings.strictProductMatchMode,
          maxReferenceImages: _generationSettings.maxReferenceImages,
          enableImageRanking: _generationSettings.enableImageRanking,
          enableAutoRetry: _generationSettings.enableAutoRetry,
          maxRetryAttempts: _generationSettings.maxRetryAttempts,
          preferReplicateFirst: _generationSettings.preferReplicateFirst,
        ),
        onProgress: (message) {
          _setStatus(GenerationStatus.processing, notify: false);
          _updateMessageContent(progressId, message);
        },
      );

      _currentModelUrl = result.modelUrl;
      _currentModelPreviewImageUrl = result.modelPreviewImageUrl;
      _currentVideoUrl = result.videoUrl;
      _lastSuccessfulPrompt = cleaned;
      _lastSuccessfulEffectivePrompt = effective3dPrompt;
      _lastSuccessfulAt = DateTime.now();
      _lastSuccessfulAttachments = List<ChatAttachment>.from(attachments);

      _updateMessageContent(progressId, 'Agent: saving outputs locally...');
      final archived = await outputArchive.save(result);
      _lastOutputDirectoryPath = archived.directoryPath;
      _currentLocalModelPath = archived.modelPath;
      _currentLocalVideoPath = archived.videoPath;

      final outputEntry = GenerationHistoryEntry(
        id: result.modelPredictionId.trim().isNotEmpty
            ? result.modelPredictionId
            : _nextId(),
        prompt: cleaned,
        createdAt: DateTime.now(),
        modelUrl: result.modelUrl,
        modelPreviewImageUrl: result.modelPreviewImageUrl,
        modelLocalPath: archived.modelPath,
        videoUrl: result.videoUrl,
        videoLocalPath: archived.videoPath,
        modelProvider: result.modelProvider,
        modelEngine: result.modelEngine,
        inputImageCount: result.inputImageCount,
        selectedImageCount: result.selectedImageCount,
        videoProvider: result.videoProvider,
        videoModel: result.videoModel,
        videoDurationSeconds: result.videoDurationSeconds,
      );
      _recordOutputHistory(outputEntry);

      _setStatus(GenerationStatus.succeeded, notify: false);

      final completionMessage = result.videoUrl == null
          ? 'Agent: 3D model generated. Video was skipped or unavailable.'
          : 'Agent: 3D model and construction video are ready.';
      _updateMessageContent(progressId, completionMessage);

      if (archived.hasSavedFiles && archived.directoryPath != null) {
        _append(
          role: ChatRole.system,
          content: 'Outputs saved locally: ${archived.directoryPath}',
          notify: false,
        );
      }

      notifyListeners();
    } catch (error) {
      _lastError = error.toString();
      _setStatus(GenerationStatus.failed, notify: false);
      _updateMessageContent(progressId, 'Agent failed: $_lastError');
      notifyListeners();
    }
  }

  Future<void> generateVideoFromCurrentModel({String? promptHint}) async {
    if (isBusy) {
      return;
    }

    if (!config.isReplicateVideoReady) {
      _append(
        role: ChatRole.system,
        content:
            'Video generation is not configured. Set REPLICATE_API_TOKEN and '
            'REPLICATE_VIDEO_VERSION to use this feature.',
      );
      return;
    }

    final modelUrl = _currentModelUrl?.trim();
    if (modelUrl == null || modelUrl.isEmpty) {
      _append(
        role: ChatRole.system,
        content: 'No 3D model is available yet. Generate a model first.',
      );
      return;
    }

    final basePrompt = (promptHint ?? '').trim().isNotEmpty
        ? promptHint!.trim()
        : (_latestUserPrompt() ??
              'Create a realistic staged construction timelapse from this 3D model with visible workers, scaffolding, cranes, and piece-by-piece modular assembly from foundation to final building.');
    final effectivePrompt = _buildEffectiveVideoPrompt(basePrompt);
    if (effectivePrompt != basePrompt) {
      _append(
        role: ChatRole.system,
        content: 'Video prompt profile applied from Prompt Settings.',
      );
    }
    final ChatAttachment? referenceImage = _pickVideoReferenceImage();
    if (referenceImage != null) {
      _append(
        role: ChatRole.system,
        content:
            'Video grounding image selected: ${referenceImage.name} (${referenceImage.prettySize}).',
      );
    } else if (_currentModelPreviewImageUrl != null &&
        _currentModelPreviewImageUrl!.trim().isNotEmpty) {
      _append(
        role: ChatRole.system,
        content: 'Video grounding image selected from latest 3D preview.',
      );
    } else {
      _append(
        role: ChatRole.system,
        content:
            'No image reference found for video grounding. Result may drift. Attach a scene image and regenerate 3D first for better matching.',
      );
    }

    _lastError = null;
    _append(
      role: ChatRole.user,
      content: 'Generate video from latest 3D model: $effectivePrompt',
    );

    _setStatus(GenerationStatus.submitting);
    final progressId = _append(
      role: ChatRole.assistant,
      content: 'Agent: starting video workflow from existing 3D model...',
    );

    try {
      final result = await agent.generateVideoFromModel(
        modelUrl: modelUrl,
        modelPreviewImageUrl: _currentModelPreviewImageUrl,
        userPrompt: effectivePrompt,
        referenceImage: referenceImage,
        options: VideoRequestOptions(
          durationSeconds: _generationSettings.videoDurationSeconds,
          cameraMode: _generationSettings.videoCameraMode,
          stagePlan: _generationSettings.videoStagePlan,
        ),
        onProgress: (message) {
          _setStatus(GenerationStatus.processing, notify: false);
          _updateMessageContent(progressId, message);
        },
      );

      _currentVideoUrl = result.videoUrl;
      _updateMessageContent(
        progressId,
        'Agent: saving video output locally...',
      );

      final archived = await outputArchive.save(result);
      _lastOutputDirectoryPath = archived.directoryPath;
      if (archived.modelPath != null && archived.modelPath!.isNotEmpty) {
        _currentLocalModelPath = archived.modelPath;
      }
      if (archived.videoPath != null && archived.videoPath!.isNotEmpty) {
        _currentLocalVideoPath = archived.videoPath;
      }

      final outputEntry = GenerationHistoryEntry(
        id: result.videoPredictionId?.trim().isNotEmpty == true
            ? result.videoPredictionId!
            : _nextId(),
        prompt: 'Video only: $effectivePrompt',
        createdAt: DateTime.now(),
        modelUrl: modelUrl,
        modelPreviewImageUrl: _currentModelPreviewImageUrl,
        modelLocalPath: _currentLocalModelPath,
        videoUrl: result.videoUrl,
        videoLocalPath: archived.videoPath ?? _currentLocalVideoPath,
        modelProvider: result.modelProvider,
        modelEngine: result.modelEngine,
        inputImageCount: result.inputImageCount,
        selectedImageCount: result.selectedImageCount,
        videoProvider: result.videoProvider,
        videoModel: result.videoModel,
        videoDurationSeconds:
            result.videoDurationSeconds ??
            _generationSettings.videoDurationSeconds,
      );
      _recordOutputHistory(outputEntry);

      _setStatus(GenerationStatus.succeeded, notify: false);
      _updateMessageContent(
        progressId,
        'Agent: video generated from latest 3D model.',
      );

      if (archived.videoPath != null && archived.videoPath!.isNotEmpty) {
        _append(
          role: ChatRole.system,
          content: 'Video saved locally: ${archived.videoPath}',
          notify: false,
        );
      }

      notifyListeners();
    } catch (error) {
      _lastError = error.toString();
      _setStatus(GenerationStatus.failed, notify: false);
      _updateMessageContent(progressId, 'Agent failed: $_lastError');
      notifyListeners();
    }
  }

  void clearError() {
    if (_lastError == null) {
      return;
    }

    _lastError = null;
    if (_status == GenerationStatus.failed) {
      _status = GenerationStatus.idle;
    }
    notifyListeners();
    _schedulePersistHistory();
  }

  void _notify() {
    notifyListeners();
  }

  @override
  void dispose() {
    _persistDebounceTimer?.cancel();
    unawaited(_persistHistory());
    super.dispose();
  }
}
