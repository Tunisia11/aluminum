part of 'studio_page.dart';

extension _StudioPageChatSection on _StudioPageState {
  Widget _buildChatSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (_controller.lastError != null) ...<Widget>[
          _errorBanner(_controller.lastError!),
          const SizedBox(height: 10),
        ],
        if (_controller.promptControls.hasAny) ...<Widget>[
          _activePromptProfileBanner(),
          const SizedBox(height: 10),
        ],
        if (_hasCustomGenerationSettings) ...<Widget>[
          _activeGenerationSettingsBanner(),
          const SizedBox(height: 10),
        ],
        Expanded(
          child: StudioPanelCard(
            title: 'Conversation',
            subtitle: 'Architecture requests, references, and agent responses',
            leading: const Icon(
              Icons.chat_bubble_outline,
              size: 18,
              color: Color(0xFF1C4A61),
            ),
            child: _buildMessageList(),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFCADBE4)),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x14234A5D),
                blurRadius: 12,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: ChatComposer(
            isBusy: _controller.isBusy,
            onSubmit: (prompt, attachments) async {
              await _submitWithRunFlow(
                prompt: prompt,
                attachments: attachments,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMessageList() {
    final messages = _controller.messages;
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        return MessageBubble(message: messages[index]);
      },
    );
  }

  Widget _errorBanner(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFCEAEA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF1BFBF)),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.error_outline, color: Color(0xFF8B2D2D)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Color(0xFF8B2D2D)),
            ),
          ),
          TextButton(
            onPressed: _controller.clearError,
            child: const Text('Dismiss'),
          ),
        ],
      ),
    );
  }

  Widget _activePromptProfileBanner() {
    final controls = _controller.promptControls;
    final activeGroups = <String>[
      if (controls.has3dControls) '3D',
      if (controls.hasVideoControls) 'Video',
    ];
    final label = activeGroups.isEmpty
        ? 'Prompt profile active'
        : 'Prompt profile active: ${activeGroups.join(' + ')}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFE7F4EC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBEE3CB)),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.tune, color: Color(0xFF0E6A3C), size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF0F4E2F),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(onPressed: _openPromptControls, child: const Text('Edit')),
          TextButton(
            onPressed: () {
              _controller.resetPromptControls(announceInChat: true);
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  Widget _activeGenerationSettingsBanner() {
    final settings = _controller.generationSettings;
    final parts = <String>[
      'images ${settings.maxReferenceImages}',
      if (settings.strictProductMatchMode) 'strict match',
      if (settings.enableAutoRetry) 'retry ${settings.maxRetryAttempts}x',
      '${settings.videoDurationSeconds}s video',
      settings.preferReplicateFirst ? 'Replicate first' : 'Tripo first',
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFE9F2FB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFC8DDF3)),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.tune, color: Color(0xFF1D5D87), size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Run settings active: ${parts.join(' • ')}',
              style: const TextStyle(
                color: Color(0xFF1C4F71),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: _openGenerationSettings,
            child: const Text('Edit'),
          ),
          TextButton(
            onPressed: () {
              _controller.resetGenerationSettings(announceInChat: true);
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }
}
