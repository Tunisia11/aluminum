import 'package:aluminum/features/studio/services/studio_history_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PromptControlsSheet extends StatefulWidget {
  const PromptControlsSheet({required this.initial, super.key});

  final StudioPromptControls initial;

  @override
  State<PromptControlsSheet> createState() => _PromptControlsSheetState();
}

class _PromptControlsSheetState extends State<PromptControlsSheet> {
  static const String _defaultPreviewPrompt =
      'Create a complete 2-floor villa with accurate aluminum windows and coherent facade details.';

  static const List<_PromptPreset> _threeDPresets = <_PromptPreset>[
    _PromptPreset(
      title: 'Exact Building Match',
      description: 'Preserve full building massing and opening positions.',
      controls: StudioPromptControls(
        threeDPrefix:
            'Generate one complete, full-building architectural 3D model (not an isolated asset). Preserve exact massing, facade layout, roof lines, and opening positions from the provided scene references.',
      ),
    ),
    _PromptPreset(
      title: 'Aluminum Fidelity',
      description: 'Force strict product-style aluminum detailing.',
      controls: StudioPromptControls(
        threeDSuffix:
            'Aluminum constraints: replicate frame profile, mullions, frame depth, glass ratio, and finish from referenced products. Keep realistic black/beige aluminum materials and clean join lines.',
      ),
    ),
    _PromptPreset(
      title: 'Textured GLB Quality',
      description: 'Bias toward textured, review-ready output.',
      controls: StudioPromptControls(
        threeDSuffix:
            'Output constraints: textured full-building model, coherent geometry, proper architectural scale, no close-up product-only output.',
      ),
    ),
  ];

  static const List<_PromptPreset> _videoPresets = <_PromptPreset>[
    _PromptPreset(
      title: '0 to 100 Build',
      description: 'Staged construction from empty site to final building.',
      controls: StudioPromptControls(
        videoPrefix:
            'Create a staged construction timelapse from 0% to 100% based on the generated 3D model, starting with foundation/structure and ending with complete building.',
      ),
    ),
    _PromptPreset(
      title: 'Workers and Machines',
      description: 'Add human crews, cranes, and active build behavior.',
      controls: StudioPromptControls(
        videoSuffix:
            'Show workers, crews, cranes, and equipment actively assembling facade, frames, and glazing over time. Keep visuals physically plausible.',
      ),
    ),
    _PromptPreset(
      title: 'Model-locked Cinematic',
      description: 'Keep video visually locked to generated 3D.',
      controls: StudioPromptControls(
        videoOverride:
            'Use the generated 3D model as the primary visual source. Produce an 8-10 second cinematic construction timelapse with progressive assembly and workers. Base request: {{prompt}}',
      ),
    ),
  ];

  late final TextEditingController _threeDPrefixController;
  late final TextEditingController _threeDSuffixController;
  late final TextEditingController _threeDOverrideController;
  late final TextEditingController _videoPrefixController;
  late final TextEditingController _videoSuffixController;
  late final TextEditingController _videoOverrideController;
  late final TextEditingController _previewPromptController;

  @override
  void initState() {
    super.initState();
    _threeDPrefixController = TextEditingController(
      text: widget.initial.threeDPrefix,
    )..addListener(_refresh);
    _threeDSuffixController = TextEditingController(
      text: widget.initial.threeDSuffix,
    )..addListener(_refresh);
    _threeDOverrideController = TextEditingController(
      text: widget.initial.threeDOverride,
    )..addListener(_refresh);
    _videoPrefixController = TextEditingController(
      text: widget.initial.videoPrefix,
    )..addListener(_refresh);
    _videoSuffixController = TextEditingController(
      text: widget.initial.videoSuffix,
    )..addListener(_refresh);
    _videoOverrideController = TextEditingController(
      text: widget.initial.videoOverride,
    )..addListener(_refresh);
    _previewPromptController = TextEditingController(
      text: _defaultPreviewPrompt,
    )..addListener(_refresh);
  }

  @override
  void dispose() {
    _threeDPrefixController
      ..removeListener(_refresh)
      ..dispose();
    _threeDSuffixController
      ..removeListener(_refresh)
      ..dispose();
    _threeDOverrideController
      ..removeListener(_refresh)
      ..dispose();
    _videoPrefixController
      ..removeListener(_refresh)
      ..dispose();
    _videoSuffixController
      ..removeListener(_refresh)
      ..dispose();
    _videoOverrideController
      ..removeListener(_refresh)
      ..dispose();
    _previewPromptController
      ..removeListener(_refresh)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controls = _currentControls;
    final canSave = !_sameControls(controls, widget.initial);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final previewPrompt = _previewPromptController.text.trim().isEmpty
        ? _defaultPreviewPrompt
        : _previewPromptController.text.trim();

    return Material(
      color: const Color(0xFFF4F9FC),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const <Widget>[
                  Text(
                    'Prompt Settings',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1C3F52),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Tune prompts sent to 3D/video models. Use {{prompt}} in override to inject user text.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF4F6E80)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Column(
                  children: <Widget>[
                    _PresetSection(
                      title: '3D Presets',
                      presets: _threeDPresets,
                      onApply: _applyThreeDPreset,
                    ),
                    const SizedBox(height: 10),
                    _PresetSection(
                      title: 'Video Presets',
                      presets: _videoPresets,
                      onApply: _applyVideoPreset,
                    ),
                    const SizedBox(height: 12),
                    _PromptSectionCard(
                      title: '3D Model Prompt',
                      icon: Icons.view_in_ar,
                      prefixController: _threeDPrefixController,
                      suffixController: _threeDSuffixController,
                      overrideController: _threeDOverrideController,
                    ),
                    const SizedBox(height: 12),
                    _PromptSectionCard(
                      title: 'Construction Video Prompt',
                      icon: Icons.movie_creation_outlined,
                      prefixController: _videoPrefixController,
                      suffixController: _videoSuffixController,
                      overrideController: _videoOverrideController,
                    ),
                    const SizedBox(height: 12),
                    _PreviewPromptCard(
                      previewController: _previewPromptController,
                      effective3dPrompt: _applyPromptProfile(
                        basePrompt: previewPrompt,
                        prefix: controls.threeDPrefix,
                        suffix: controls.threeDSuffix,
                        overrideTemplate: controls.threeDOverride,
                      ),
                      effectiveVideoPrompt: _applyPromptProfile(
                        basePrompt: previewPrompt,
                        prefix: controls.videoPrefix,
                        suffix: controls.videoSuffix,
                        overrideTemplate: controls.videoOverride,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(16, 10, 16, 12 + bottomInset),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFD5E4EC))),
              ),
              child: Row(
                children: <Widget>[
                  TextButton.icon(
                    onPressed: _resetAll,
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Reset'),
                  ),
                  const Spacer(),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: canSave ? _save : null,
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Save'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  StudioPromptControls get _currentControls {
    return StudioPromptControls(
      threeDPrefix: _threeDPrefixController.text.trim(),
      threeDSuffix: _threeDSuffixController.text.trim(),
      threeDOverride: _threeDOverrideController.text.trim(),
      videoPrefix: _videoPrefixController.text.trim(),
      videoSuffix: _videoSuffixController.text.trim(),
      videoOverride: _videoOverrideController.text.trim(),
    );
  }

  bool _sameControls(StudioPromptControls left, StudioPromptControls right) {
    return left.threeDPrefix.trim() == right.threeDPrefix.trim() &&
        left.threeDSuffix.trim() == right.threeDSuffix.trim() &&
        left.threeDOverride.trim() == right.threeDOverride.trim() &&
        left.videoPrefix.trim() == right.videoPrefix.trim() &&
        left.videoSuffix.trim() == right.videoSuffix.trim() &&
        left.videoOverride.trim() == right.videoOverride.trim();
  }

  String _applyPromptProfile({
    required String basePrompt,
    required String prefix,
    required String suffix,
    required String overrideTemplate,
  }) {
    final safeBase = basePrompt.trim();
    final safePrefix = prefix.trim();
    final safeSuffix = suffix.trim();
    final safeOverride = overrideTemplate.trim();

    if (safeOverride.isNotEmpty) {
      if (safeOverride.contains('{{prompt}}')) {
        return safeOverride.replaceAll('{{prompt}}', safeBase);
      }
      return safeOverride;
    }

    if (safePrefix.isEmpty && safeSuffix.isEmpty) {
      return safeBase;
    }

    return <String>[
      if (safePrefix.isNotEmpty) safePrefix,
      safeBase,
      if (safeSuffix.isNotEmpty) safeSuffix,
    ].join('\n\n');
  }

  void _save() {
    Navigator.of(context).pop(_currentControls);
  }

  void _resetAll() {
    _threeDPrefixController.text = '';
    _threeDSuffixController.text = '';
    _threeDOverrideController.text = '';
    _videoPrefixController.text = '';
    _videoSuffixController.text = '';
    _videoOverrideController.text = '';
  }

  void _applyThreeDPreset(_PromptPreset preset) {
    _threeDPrefixController.text = preset.controls.threeDPrefix;
    _threeDSuffixController.text = preset.controls.threeDSuffix;
    _threeDOverrideController.text = preset.controls.threeDOverride;
  }

  void _applyVideoPreset(_PromptPreset preset) {
    _videoPrefixController.text = preset.controls.videoPrefix;
    _videoSuffixController.text = preset.controls.videoSuffix;
    _videoOverrideController.text = preset.controls.videoOverride;
  }

  void _refresh() {
    if (!mounted) {
      return;
    }
    setState(() {});
  }
}

class _PresetSection extends StatelessWidget {
  const _PresetSection({
    required this.title,
    required this.presets,
    required this.onApply,
  });

  final String title;
  final List<_PromptPreset> presets;
  final void Function(_PromptPreset preset) onApply;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD5E4EC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: Color(0xFF20465C),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: presets
                .map((preset) {
                  return Tooltip(
                    message: preset.description,
                    child: ActionChip(
                      onPressed: () => onApply(preset),
                      avatar: const Icon(Icons.auto_awesome, size: 16),
                      label: Text(preset.title),
                    ),
                  );
                })
                .toList(growable: false),
          ),
        ],
      ),
    );
  }
}

class _PreviewPromptCard extends StatelessWidget {
  const _PreviewPromptCard({
    required this.previewController,
    required this.effective3dPrompt,
    required this.effectiveVideoPrompt,
  });

  final TextEditingController previewController;
  final String effective3dPrompt;
  final String effectiveVideoPrompt;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD5E4EC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Live Effective Prompt Preview',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: Color(0xFF20465C),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: previewController,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Sample user prompt',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          _EffectivePromptBox(
            title: '3D model effective prompt',
            text: effective3dPrompt,
          ),
          const SizedBox(height: 8),
          _EffectivePromptBox(
            title: 'Video effective prompt',
            text: effectiveVideoPrompt,
          ),
        ],
      ),
    );
  }
}

class _EffectivePromptBox extends StatelessWidget {
  const _EffectivePromptBox({required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FCFE),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFD4E4ED)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF325468),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Copy effective prompt',
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: text));
                },
                icon: const Icon(Icons.copy, size: 16),
              ),
            ],
          ),
          SelectableText(
            text,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF2A4A5F),
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _PromptSectionCard extends StatelessWidget {
  const _PromptSectionCard({
    required this.title,
    required this.icon,
    required this.prefixController,
    required this.suffixController,
    required this.overrideController,
  });

  final String title;
  final IconData icon;
  final TextEditingController prefixController;
  final TextEditingController suffixController;
  final TextEditingController overrideController;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD5E4EC)),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x13234A5D),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 16, color: const Color(0xFF1C4A61)),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF20465C),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _PromptField(
            label: 'Prefix',
            hint:
                'Prepended before user prompt (e.g., focus on aluminum detail...)',
            controller: prefixController,
            minLines: 2,
          ),
          const SizedBox(height: 10),
          _PromptField(
            label: 'Suffix',
            hint:
                'Appended after user prompt (e.g., strict quality constraints...)',
            controller: suffixController,
            minLines: 2,
          ),
          const SizedBox(height: 10),
          _PromptField(
            label: 'Override',
            hint:
                'Complete prompt template. Use {{prompt}} to include user prompt.',
            controller: overrideController,
            minLines: 3,
          ),
        ],
      ),
    );
  }
}

class _PromptField extends StatelessWidget {
  const _PromptField({
    required this.label,
    required this.hint,
    required this.controller,
    required this.minLines,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final int minLines;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Color(0xFF325468),
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          minLines: minLines,
          maxLines: minLines + 2,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: const Color(0xFFF9FCFE),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFD4E4ED)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFD4E4ED)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFF2A6784), width: 1),
            ),
            contentPadding: const EdgeInsets.all(10),
            isDense: true,
          ),
        ),
      ],
    );
  }
}

class _PromptPreset {
  const _PromptPreset({
    required this.title,
    required this.description,
    required this.controls,
  });

  final String title;
  final String description;
  final StudioPromptControls controls;
}
