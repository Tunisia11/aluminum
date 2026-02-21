import 'package:aluminum/features/studio/services/studio_history_store.dart';
import 'package:flutter/material.dart';

class GenerationSettingsSheet extends StatefulWidget {
  const GenerationSettingsSheet({required this.initial, super.key});

  final StudioGenerationSettings initial;

  @override
  State<GenerationSettingsSheet> createState() =>
      _GenerationSettingsSheetState();
}

class _GenerationSettingsSheetState extends State<GenerationSettingsSheet> {
  late bool _requirePreflight;
  late bool _strictProductMatch;
  late int _maxReferenceImages;
  late bool _enableImageRanking;
  late bool _enableAutoRetry;
  late int _maxRetryAttempts;
  late bool _preferReplicateFirst;
  late bool _enableComparisonPane;
  late int _videoDurationSeconds;
  late String _videoCameraMode;
  late String _videoStagePlan;
  late final TextEditingController _estimated3dCostController;
  late final TextEditingController _estimatedVideoCostController;

  static const List<String> _cameraModes = <String>[
    'orbital',
    'fixed',
    'dolly',
    'drone',
  ];
  static const List<String> _stagePlans = <String>[
    'foundation_to_finish',
    'structure_then_facade',
    'facade_first',
    'interior_focus',
    'exterior_focus',
  ];

  @override
  void initState() {
    super.initState();
    _load(widget.initial);
    _estimated3dCostController = TextEditingController(
      text: widget.initial.estimated3dCostUsd.toStringAsFixed(2),
    );
    _estimatedVideoCostController = TextEditingController(
      text: widget.initial.estimatedVideoCostUsd.toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _estimated3dCostController.dispose();
    _estimatedVideoCostController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Material(
      color: const Color(0xFFF4F9FC),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Run Settings',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1C3F52),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Control quality, retry behavior, preflight checks, and video build settings.',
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
                    _SectionCard(
                      title: 'Run Safety',
                      child: Column(
                        children: <Widget>[
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Require preflight confirmation'),
                            subtitle: const Text(
                              'Show run summary, effective prompt, warnings, and cost before execution.',
                            ),
                            value: _requirePreflight,
                            onChanged: (value) {
                              setState(() => _requirePreflight = value);
                            },
                          ),
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Strict product match mode'),
                            subtitle: const Text(
                              'Bias model toward exact aluminum profile/mullion replication from product catalog.',
                            ),
                            value: _strictProductMatch,
                            onChanged: (value) {
                              setState(() => _strictProductMatch = value);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _SectionCard(
                      title: '3D Generation',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Image ranking'),
                            subtitle: const Text(
                              'Automatically rank and prioritize the best reference images.',
                            ),
                            value: _enableImageRanking,
                            onChanged: (value) {
                              setState(() => _enableImageRanking = value);
                            },
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Max reference images: $_maxReferenceImages',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF26495D),
                            ),
                          ),
                          Slider(
                            value: _maxReferenceImages.toDouble(),
                            min: 1,
                            max: 12,
                            divisions: 11,
                            label: '$_maxReferenceImages',
                            onChanged: (value) {
                              setState(() {
                                _maxReferenceImages = value.round();
                              });
                            },
                          ),
                          const SizedBox(height: 4),
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Auto retry failed runs'),
                            subtitle: const Text(
                              'Retry failed payload variants automatically (can increase cost).',
                            ),
                            value: _enableAutoRetry,
                            onChanged: (value) {
                              setState(() => _enableAutoRetry = value);
                            },
                          ),
                          if (_enableAutoRetry)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'Max retry attempts: $_maxRetryAttempts',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF26495D),
                                  ),
                                ),
                                Slider(
                                  value: _maxRetryAttempts.toDouble(),
                                  min: 1,
                                  max: 3,
                                  divisions: 2,
                                  label: '$_maxRetryAttempts',
                                  onChanged: (value) {
                                    setState(() {
                                      _maxRetryAttempts = value.round();
                                    });
                                  },
                                ),
                              ],
                            ),
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Prefer Replicate first'),
                            subtitle: const Text(
                              'Fallback chain toggles between Replicate -> Tripo or Tripo -> Replicate.',
                            ),
                            value: _preferReplicateFirst,
                            onChanged: (value) {
                              setState(() => _preferReplicateFirst = value);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _SectionCard(
                      title: 'Video Generation',
                      child: Column(
                        children: <Widget>[
                          DropdownButtonFormField<int>(
                            key: ValueKey<int>(_videoDurationSeconds),
                            initialValue: _videoDurationSeconds,
                            decoration: const InputDecoration(
                              labelText: 'Video duration (seconds)',
                              border: OutlineInputBorder(),
                            ),
                            items: List<int>.generate(11, (index) => index + 2)
                                .map(
                                  (value) => DropdownMenuItem<int>(
                                    value: value,
                                    child: Text('$value s'),
                                  ),
                                )
                                .toList(growable: false),
                            onChanged: (value) {
                              if (value == null) {
                                return;
                              }
                              setState(() => _videoDurationSeconds = value);
                            },
                          ),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<String>(
                            key: ValueKey<String>('camera:$_videoCameraMode'),
                            initialValue: _videoCameraMode,
                            decoration: const InputDecoration(
                              labelText: 'Camera mode',
                              border: OutlineInputBorder(),
                            ),
                            items: _cameraModes
                                .map(
                                  (mode) => DropdownMenuItem<String>(
                                    value: mode,
                                    child: Text(mode),
                                  ),
                                )
                                .toList(growable: false),
                            onChanged: (value) {
                              if (value == null) {
                                return;
                              }
                              setState(() => _videoCameraMode = value);
                            },
                          ),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<String>(
                            key: ValueKey<String>('stage:$_videoStagePlan'),
                            initialValue: _videoStagePlan,
                            decoration: const InputDecoration(
                              labelText: 'Stage plan',
                              border: OutlineInputBorder(),
                            ),
                            items: _stagePlans
                                .map(
                                  (plan) => DropdownMenuItem<String>(
                                    value: plan,
                                    child: Text(plan),
                                  ),
                                )
                                .toList(growable: false),
                            onChanged: (value) {
                              if (value == null) {
                                return;
                              }
                              setState(() => _videoStagePlan = value);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _SectionCard(
                      title: 'Cost + UI',
                      child: Column(
                        children: <Widget>[
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Show comparison pane'),
                            subtitle: const Text(
                              'Display quick latest-vs-previous run comparison card in history.',
                            ),
                            value: _enableComparisonPane,
                            onChanged: (value) {
                              setState(() => _enableComparisonPane = value);
                            },
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _estimated3dCostController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Estimated 3D cost (USD)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _estimatedVideoCostController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Estimated video cost (USD)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ],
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
                    onPressed: _reset,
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
                    onPressed: _save,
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

  void _load(StudioGenerationSettings value) {
    _requirePreflight = value.requirePreflightConfirmation;
    _strictProductMatch = value.strictProductMatchMode;
    _maxReferenceImages = value.maxReferenceImages;
    _enableImageRanking = value.enableImageRanking;
    _enableAutoRetry = value.enableAutoRetry;
    _maxRetryAttempts = value.maxRetryAttempts;
    _preferReplicateFirst = value.preferReplicateFirst;
    _enableComparisonPane = value.enableComparisonPane;
    _videoDurationSeconds = value.videoDurationSeconds;
    _videoCameraMode = _cameraModes.contains(value.videoCameraMode)
        ? value.videoCameraMode
        : _cameraModes.first;
    _videoStagePlan = _stagePlans.contains(value.videoStagePlan)
        ? value.videoStagePlan
        : _stagePlans.first;
  }

  void _reset() {
    setState(() {
      _load(const StudioGenerationSettings());
      _estimated3dCostController.text = '0.30';
      _estimatedVideoCostController.text = '0.40';
    });
  }

  void _save() {
    double parseCost(TextEditingController controller, double fallback) {
      final parsed = double.tryParse(controller.text.trim());
      if (parsed == null || parsed.isNaN || parsed.isInfinite) {
        return fallback;
      }
      return parsed;
    }

    Navigator.of(context).pop(
      StudioGenerationSettings(
        requirePreflightConfirmation: _requirePreflight,
        strictProductMatchMode: _strictProductMatch,
        maxReferenceImages: _maxReferenceImages,
        enableImageRanking: _enableImageRanking,
        enableAutoRetry: _enableAutoRetry,
        maxRetryAttempts: _maxRetryAttempts,
        preferReplicateFirst: _preferReplicateFirst,
        enableComparisonPane: _enableComparisonPane,
        estimated3dCostUsd: parseCost(
          _estimated3dCostController,
          widget.initial.estimated3dCostUsd,
        ),
        estimatedVideoCostUsd: parseCost(
          _estimatedVideoCostController,
          widget.initial.estimatedVideoCostUsd,
        ),
        videoDurationSeconds: _videoDurationSeconds,
        videoCameraMode: _videoCameraMode,
        videoStagePlan: _videoStagePlan,
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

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
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: Color(0xFF20465C),
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}
