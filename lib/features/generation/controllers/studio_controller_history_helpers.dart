part of 'studio_controller.dart';

extension StudioControllerHistoryHelpers on StudioController {
  Future<void> _bootstrapHistory() async {
    try {
      final snapshot = await historyStore.load();
      if (snapshot == null) {
        return;
      }

      if (snapshot.messages.isNotEmpty) {
        _messages
          ..clear()
          ..addAll(snapshot.messages);
      }

      if (snapshot.outputs.isNotEmpty) {
        _outputHistory
          ..clear()
          ..addAll(snapshot.outputs);
        _applyLatestOutputFromHistory();
      }

      _promptControls = _normalizePromptControls(snapshot.promptControls);
      _generationSettings = _normalizeGenerationSettings(
        snapshot.generationSettings,
      );

      _notify();
    } catch (_) {
      // Best-effort local history load only.
    }
  }

  void _recordOutputHistory(GenerationHistoryEntry entry) {
    _outputHistory.removeWhere((item) => item.id == entry.id);
    _outputHistory.insert(0, entry);
    if (_outputHistory.length > StudioController._maxStoredOutputs) {
      _outputHistory.removeRange(
        StudioController._maxStoredOutputs,
        _outputHistory.length,
      );
    }
    _schedulePersistHistory();
  }

  void _applyLatestOutputFromHistory() {
    if (_outputHistory.isEmpty) {
      return;
    }

    final latest = _outputHistory.first;
    _currentModelUrl = latest.modelUrl;
    _currentModelPreviewImageUrl = latest.modelPreviewImageUrl;
    _currentVideoUrl = latest.videoUrl;
    _currentLocalModelPath = latest.modelLocalPath;
    _currentLocalVideoPath = latest.videoLocalPath;
  }

  void _schedulePersistHistory() {
    _persistDebounceTimer?.cancel();
    _persistDebounceTimer = Timer(const Duration(milliseconds: 350), () {
      unawaited(_persistHistory());
    });
  }

  Future<void> _persistHistory() async {
    if (_isPersisting) {
      _persistQueued = true;
      return;
    }

    _isPersisting = true;
    do {
      _persistQueued = false;
      try {
        await historyStore.save(_snapshotForStorage());
      } catch (_) {
        // Best-effort local history persistence only.
      }
    } while (_persistQueued);
    _isPersisting = false;
  }

  StudioHistorySnapshot _snapshotForStorage() {
    final storedMessages =
        _messages.length <= StudioController._maxStoredMessages
        ? List<ChatMessage>.from(_messages)
        : _messages.sublist(
            _messages.length - StudioController._maxStoredMessages,
          );

    final storedOutputs =
        _outputHistory.length <= StudioController._maxStoredOutputs
        ? List<GenerationHistoryEntry>.from(_outputHistory)
        : _outputHistory.sublist(0, StudioController._maxStoredOutputs);

    return StudioHistorySnapshot(
      messages: storedMessages,
      outputs: storedOutputs,
      promptControls: _promptControls,
      generationSettings: _generationSettings,
    );
  }
}
