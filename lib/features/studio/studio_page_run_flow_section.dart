part of 'studio_page.dart';

extension _StudioPageRunFlowSection on _StudioPageState {
  bool get _hasCustomGenerationSettings {
    const defaults = StudioGenerationSettings();
    final current = _controller.generationSettings;
    return current.requirePreflightConfirmation !=
            defaults.requirePreflightConfirmation ||
        current.strictProductMatchMode != defaults.strictProductMatchMode ||
        current.maxReferenceImages != defaults.maxReferenceImages ||
        current.enableImageRanking != defaults.enableImageRanking ||
        current.enableAutoRetry != defaults.enableAutoRetry ||
        current.maxRetryAttempts != defaults.maxRetryAttempts ||
        current.preferReplicateFirst != defaults.preferReplicateFirst ||
        current.enableComparisonPane != defaults.enableComparisonPane ||
        current.estimated3dCostUsd != defaults.estimated3dCostUsd ||
        current.estimatedVideoCostUsd != defaults.estimatedVideoCostUsd ||
        current.videoDurationSeconds != defaults.videoDurationSeconds ||
        current.videoCameraMode != defaults.videoCameraMode ||
        current.videoStagePlan != defaults.videoStagePlan;
  }

  Future<void> _openGenerationSettings() async {
    final StudioGenerationSettings? updated =
        await showModalBottomSheet<StudioGenerationSettings>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          showDragHandle: true,
          builder: (context) {
            return SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.9,
              child: GenerationSettingsSheet(
                initial: _controller.generationSettings,
              ),
            );
          },
        );

    if (!mounted || updated == null) {
      return;
    }

    _controller.setGenerationSettings(updated, announceInChat: true);
  }

  Future<void> _submitWithRunFlow({
    required String prompt,
    required List<ChatAttachment> attachments,
  }) async {
    var finalPrompt = prompt.trim();
    if (finalPrompt.isEmpty) {
      return;
    }

    if (_controller.requiresPreflightConfirmation) {
      final approvedPrompt = await _open3dRunPreflightDialog(
        initialPrompt: finalPrompt,
        attachments: attachments,
      );
      if (approvedPrompt == null || approvedPrompt.trim().isEmpty) {
        return;
      }
      finalPrompt = approvedPrompt.trim();
    }

    await _controller.submitPrompt(
      prompt: finalPrompt,
      attachments: attachments,
    );
  }

  Future<void> _generateVideoWithRunFlow({
    bool forcePromptEditor = false,
  }) async {
    if (!_controller.canGenerateVideoFromCurrentModel) {
      return;
    }

    String? promptHint;
    if (forcePromptEditor || _controller.requiresPreflightConfirmation) {
      final approvedPrompt = await _openVideoRunPreflightDialog(
        initialPrompt: _seedVideoPrompt(),
      );
      if (approvedPrompt == null || approvedPrompt.trim().isEmpty) {
        return;
      }
      promptHint = approvedPrompt.trim();
    }

    await _controller.generateVideoFromCurrentModel(promptHint: promptHint);
  }

  Future<String?> _open3dRunPreflightDialog({
    required String initialPrompt,
    required List<ChatAttachment> attachments,
  }) async {
    final inputController = TextEditingController(text: initialPrompt.trim());
    try {
      return await showDialog<String>(
        context: context,
        builder: (context) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              final summary = _controller.build3dPreflight(
                prompt: inputController.text,
                attachments: attachments,
              );

              return AlertDialog(
                title: const Text('3D Run Preflight'),
                content: SizedBox(
                  width: 760,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Text(
                          'Edit this run prompt if needed. This preview includes Prompt Settings and current Run Settings.',
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: inputController,
                          minLines: 4,
                          maxLines: 10,
                          onChanged: (_) => setDialogState(() {}),
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            labelText: 'Run prompt',
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildPreflightSummary(summary),
                      ],
                    ),
                  ),
                ),
                actions: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  FilledButton.icon(
                    onPressed: summary.canRun
                        ? () => Navigator.of(context).pop(inputController.text)
                        : null,
                    icon: const Icon(Icons.play_arrow, size: 16),
                    label: const Text('Run 3D'),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      inputController.dispose();
    }
  }

  Future<String?> _openVideoRunPreflightDialog({
    required String initialPrompt,
  }) async {
    final inputController = TextEditingController(text: initialPrompt.trim());
    try {
      return await showDialog<String>(
        context: context,
        builder: (context) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              final summary = _controller.buildVideoPreflight(
                promptHint: inputController.text,
              );

              return AlertDialog(
                title: const Text('Video Run Preflight'),
                content: SizedBox(
                  width: 760,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Text(
                          'Confirm the video prompt and run settings before generating.',
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: inputController,
                          minLines: 3,
                          maxLines: 8,
                          onChanged: (_) => setDialogState(() {}),
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            labelText: 'Video prompt',
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildPreflightSummary(summary),
                      ],
                    ),
                  ),
                ),
                actions: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  FilledButton.icon(
                    onPressed: summary.canRun
                        ? () => Navigator.of(context).pop(inputController.text)
                        : null,
                    icon: const Icon(Icons.play_arrow, size: 16),
                    label: const Text('Run Video'),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      inputController.dispose();
    }
  }

  Widget _buildPreflightSummary(StudioRunPreflightSummary summary) {
    final danger = summary.errors.isNotEmpty;
    final panelColor = danger
        ? const Color(0xFFFCECEC)
        : const Color(0xFFF3F8FC);
    final panelBorder = danger
        ? const Color(0xFFF0BCBC)
        : const Color(0xFFD5E4EC);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: panelColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: panelBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            summary.runType == 'video'
                ? 'Video preflight summary'
                : '3D preflight summary',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: Color(0xFF1E3F52),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Provider plan: ${summary.providerPlan}',
            style: const TextStyle(fontSize: 12, color: Color(0xFF34596F)),
          ),
          const SizedBox(height: 3),
          Text(
            'Estimated cost: ~\$${summary.estimatedCostUsd.toStringAsFixed(2)}',
            style: const TextStyle(fontSize: 12, color: Color(0xFF34596F)),
          ),
          const SizedBox(height: 3),
          Text(
            'References: ${summary.imageAttachmentCount} image(s), budget ${summary.selectedImageBudget}',
            style: const TextStyle(fontSize: 12, color: Color(0xFF34596F)),
          ),
          const SizedBox(height: 3),
          Text(
            'Strict product mode: ${summary.strictProductMode ? 'enabled' : 'disabled'}',
            style: const TextStyle(fontSize: 12, color: Color(0xFF34596F)),
          ),
          if (summary.warnings.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            const Text(
              'Warnings',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Color(0xFF7A5C12),
              ),
            ),
            const SizedBox(height: 4),
            ...summary.warnings.map(
              (warning) => Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text('• $warning'),
              ),
            ),
          ],
          if (summary.errors.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            const Text(
              'Blocking errors',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Color(0xFF8B2D2D),
              ),
            ),
            const SizedBox(height: 4),
            ...summary.errors.map(
              (error) => Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text('• $error'),
              ),
            ),
          ],
          const SizedBox(height: 10),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            dense: true,
            title: const Text(
              'Effective prompt sent to model',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            childrenPadding: const EdgeInsets.only(bottom: 6),
            children: <Widget>[
              SelectableText(
                summary.effectivePrompt,
                style: const TextStyle(fontSize: 12, color: Color(0xFF27485B)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
