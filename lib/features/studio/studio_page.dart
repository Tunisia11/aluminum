import 'package:aluminum/core/config/app_config.dart';
import 'package:aluminum/features/catalog/widgets/catalog_manager_sheet.dart';
import 'package:aluminum/features/chat/models/chat_attachment.dart';
import 'package:aluminum/features/chat/widgets/chat_composer.dart';
import 'package:aluminum/features/chat/widgets/message_bubble.dart';
import 'package:aluminum/features/generation/controllers/studio_controller.dart';
import 'package:aluminum/features/generation/models/generation_status.dart';
import 'package:aluminum/features/generation/services/architect_agent.dart';
import 'package:aluminum/features/generation/services/output_archive.dart';
import 'package:aluminum/features/generation/services/replicate_client.dart';
import 'package:aluminum/features/generation/services/tripo_client.dart';
import 'package:aluminum/features/studio/services/studio_history_store.dart';
import 'package:aluminum/features/studio/widgets/generation_settings_sheet.dart';
import 'package:aluminum/features/studio/widgets/prompt_controls_sheet.dart';
import 'package:aluminum/features/studio/widgets/studio_panel_card.dart';
import 'package:aluminum/features/studio/widgets/studio_status_badge.dart';
import 'package:aluminum/features/viewer/widgets/build_video_pane.dart';
import 'package:aluminum/features/viewer/widgets/model_viewer_pane.dart';
import 'package:aluminum/features/viewer/widgets/output_history_pane.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

part 'studio_page_chat_section.dart';
part 'studio_page_preview_section.dart';
part 'studio_page_catalog_section.dart';
part 'studio_page_prompt_controls_section.dart';
part 'studio_page_run_flow_section.dart';

class StudioPage extends StatefulWidget {
  const StudioPage({super.key, this.controller, this.config});

  final StudioController? controller;
  final AppConfig? config;

  @override
  State<StudioPage> createState() => _StudioPageState();
}

class _StudioPageState extends State<StudioPage> {
  late final StudioController _controller;
  late final bool _ownsController;
  bool _focusModelViewer = false;
  bool _showCatalogPanel = true;

  @override
  void initState() {
    super.initState();

    if (widget.controller != null) {
      _controller = widget.controller!;
      _ownsController = false;
    } else {
      final config = widget.config ?? AppConfig.fromEnvironment();
      final agent = ArchitectAgent(
        config: config,
        replicateClient: ReplicateClient(
          apiToken: config.replicateApiToken,
          baseUri: config.replicateApiBaseUri,
        ),
        tripoClient: TripoClient(
          apiKey: config.tripoApiKey,
          baseUri: config.tripoApiBaseUri,
        ),
      );
      _controller = StudioController(
        config: config,
        agent: agent,
        outputArchive: createOutputArchive(),
      );
      _ownsController = true;
    }

    _controller.addListener(_refresh);
  }

  @override
  void dispose() {
    _controller.removeListener(_refresh);
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _refresh() {
    if (!mounted) {
      return;
    }
    setState(() {});
  }

  void _setStateSafe(VoidCallback action) {
    if (!mounted) {
      return;
    }
    setState(action);
  }

  @override
  Widget build(BuildContext context) {
    final statusColors = _statusColors;
    return Scaffold(
      appBar: AppBar(
        title: Text('${_controller.config.companyName} AI Architect Studio'),
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: const Color(0xFFE8F0F5),
        surfaceTintColor: Colors.transparent,
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 2),
            child: TextButton.icon(
              onPressed: _openGenerationSettings,
              icon: Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  const Icon(Icons.tune, size: 18),
                  if (_hasCustomGenerationSettings)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Color(0xFF0D8A4B),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
              label: Text(_hasCustomGenerationSettings ? 'Run On' : 'Run'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 2),
            child: TextButton.icon(
              onPressed: _openPromptControls,
              icon: Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  const Icon(Icons.tune, size: 18),
                  if (_controller.promptControls.hasAny)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Color(0xFF0D8A4B),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
              label: Text(
                _controller.promptControls.hasAny ? 'Prompts On' : 'Prompts',
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: TextButton.icon(
              onPressed: _openCatalogManager,
              icon: const Icon(Icons.inventory_2_outlined, size: 18),
              label: const Text('Products'),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: StudioStatusBadge(
                label: _statusBadge,
                foreground: statusColors.foreground,
                background: statusColors.background,
              ),
            ),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[Color(0xFFE8F0F5), Color(0xFFF6FAFC)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 1080;
                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Expanded(flex: 5, child: _buildChatSection()),
                      const SizedBox(width: 12),
                      Expanded(flex: 7, child: _buildPreviewSection()),
                    ],
                  );
                }

                return Column(
                  children: <Widget>[
                    Expanded(flex: 6, child: _buildPreviewSection()),
                    const SizedBox(height: 12),
                    Expanded(flex: 7, child: _buildChatSection()),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
