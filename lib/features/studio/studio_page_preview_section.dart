part of 'studio_page.dart';

extension _StudioPagePreviewSection on _StudioPageState {
  Widget _buildPreviewSection() {
    final statusText = _statusDescription;
    final modelViewerAction = IconButton(
      onPressed: () {
        _setStateSafe(() {
          _focusModelViewer = !_focusModelViewer;
        });
      },
      tooltip: _focusModelViewer ? 'Exit studio focus' : 'Focus 3D studio',
      icon: Icon(
        _focusModelViewer ? Icons.close_fullscreen : Icons.open_in_full,
        size: 18,
      ),
    );

    if (_focusModelViewer) {
      return StudioPanelCard(
        title: '3D Model Viewer',
        subtitle: 'Studio focus mode',
        leading: const Icon(
          Icons.view_in_ar,
          size: 18,
          color: Color(0xFF1C4A61),
        ),
        trailing: modelViewerAction,
        child: ModelViewerPane(
          modelUrl: _controller.currentModelUrl,
          localModelPath: _controller.currentLocalModelPath,
          previewImageUrl: _controller.currentModelPreviewImageUrl,
          statusText: statusText,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(
          flex: 6,
          child: StudioPanelCard(
            title: '3D Model Viewer',
            subtitle: 'Interactive GLB preview',
            leading: const Icon(
              Icons.view_in_ar,
              size: 18,
              color: Color(0xFF1C4A61),
            ),
            trailing: modelViewerAction,
            child: ModelViewerPane(
              modelUrl: _controller.currentModelUrl,
              localModelPath: _controller.currentLocalModelPath,
              previewImageUrl: _controller.currentModelPreviewImageUrl,
              statusText: statusText,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          flex: 3,
          child: StudioPanelCard(
            title: 'Construction Video',
            subtitle: '0% to 100% build process',
            leading: const Icon(
              Icons.movie_creation_outlined,
              size: 18,
              color: Color(0xFF1C4A61),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                IconButton(
                  tooltip: 'Edit video prompt for this run',
                  onPressed: _controller.canGenerateVideoFromCurrentModel
                      ? () async {
                          await _generateVideoWithRunFlow(
                            forcePromptEditor: true,
                          );
                        }
                      : null,
                  icon: const Icon(Icons.edit_note, size: 18),
                ),
                const SizedBox(width: 2),
                FilledButton.tonalIcon(
                  onPressed: _controller.canGenerateVideoFromCurrentModel
                      ? () async {
                          await _generateVideoWithRunFlow();
                        }
                      : null,
                  icon: const Icon(Icons.movie_creation_outlined, size: 16),
                  label: const Text('From latest 3D'),
                ),
              ],
            ),
            child: BuildVideoPane(
              videoUrl: _controller.currentVideoUrl,
              localVideoPath: _controller.currentLocalVideoPath,
              statusText: statusText,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          flex: 3,
          child: StudioPanelCard(
            title: _showCatalogPanel ? 'Product Catalog' : 'Previous Outputs',
            subtitle: _showCatalogPanel
                ? 'Exact aluminum product references used for grounding'
                : 'Conversation + generated file history',
            leading: Icon(
              _showCatalogPanel ? Icons.inventory_2_outlined : Icons.history,
              size: 18,
              color: const Color(0xFF1C4A61),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SegmentedButton<bool>(
                  style: ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  segments: const <ButtonSegment<bool>>[
                    ButtonSegment<bool>(value: true, label: Text('Products')),
                    ButtonSegment<bool>(value: false, label: Text('History')),
                  ],
                  selected: <bool>{_showCatalogPanel},
                  onSelectionChanged: (selection) {
                    _setStateSafe(() {
                      _showCatalogPanel = selection.first;
                    });
                  },
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Open full product catalog',
                  onPressed: _openCatalogManager,
                  icon: const Icon(Icons.open_in_new, size: 18),
                ),
              ],
            ),
            child: _showCatalogPanel
                ? _buildCatalogQuickPane()
                : OutputHistoryPane(
                    entries: _controller.outputHistory,
                    showComparison:
                        _controller.generationSettings.enableComparisonPane,
                  ),
          ),
        ),
      ],
    );
  }

  String get _statusBadge {
    return switch (_controller.status) {
      GenerationStatus.idle => 'Idle',
      GenerationStatus.submitting => 'Submitting',
      GenerationStatus.processing => 'Processing',
      GenerationStatus.succeeded => 'Ready',
      GenerationStatus.failed => 'Failed',
    };
  }

  ({Color foreground, Color background}) get _statusColors {
    return switch (_controller.status) {
      GenerationStatus.idle => (
        foreground: const Color(0xFF27485B),
        background: const Color(0xFFDDEBF2),
      ),
      GenerationStatus.submitting => (
        foreground: const Color(0xFF6F4A0D),
        background: const Color(0xFFFBE9CC),
      ),
      GenerationStatus.processing => (
        foreground: const Color(0xFF6F4A0D),
        background: const Color(0xFFFBE9CC),
      ),
      GenerationStatus.succeeded => (
        foreground: const Color(0xFF0D5D34),
        background: const Color(0xFFDDF4E7),
      ),
      GenerationStatus.failed => (
        foreground: const Color(0xFF8B2D2D),
        background: const Color(0xFFF8DDDD),
      ),
    };
  }

  String get _statusDescription {
    return switch (_controller.status) {
      GenerationStatus.idle => 'Waiting for your prompt and reference files.',
      GenerationStatus.submitting => 'Submitting request to generation API...',
      GenerationStatus.processing =>
        'Generation in progress. This can take a few minutes.',
      GenerationStatus.succeeded =>
        'Latest outputs loaded. You can iterate with a new prompt.',
      GenerationStatus.failed =>
        'Generation failed. Fix input/config and run again.',
    };
  }

  String _seedVideoPrompt() {
    for (var index = 0; index < _controller.outputHistory.length; index++) {
      final text = _controller.outputHistory[index].prompt.trim();
      if (text.isEmpty) {
        continue;
      }
      if (text.startsWith('Video only:')) {
        final cleaned = text.replaceFirst('Video only:', '').trim();
        if (cleaned.isNotEmpty) {
          return cleaned;
        }
      }
    }
    return 'Create a realistic staged construction timelapse from this 3D model with visible workers, scaffolding, cranes, and piece-by-piece modular assembly from foundation to final building.';
  }
}
