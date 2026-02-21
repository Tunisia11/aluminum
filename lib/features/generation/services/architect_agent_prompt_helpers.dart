part of 'architect_agent.dart';

extension ArchitectAgentPromptHelpers on ArchitectAgent {
  String _buildDesignPrompt(
    String prompt,
    List<ChatAttachment> attachments,
    List<CatalogProduct> catalogProducts, {
    required bool sceneIntent,
    required bool strictProductMatch,
  }) {
    final imageCount = attachments.where((file) => file.isImage).length;
    final imageNames = attachments
        .where((file) => file.isImage)
        .map((file) => file.name)
        .toList();
    final documentNames = attachments
        .where((file) => !file.isImage)
        .map((file) => file.name)
        .toList();

    final buffer = StringBuffer()
      ..writeln(prompt.trim())
      ..writeln()
      ..writeln('Project context:')
      ..writeln('- Company: ${config.companyName}')
      ..writeln('- Return a realistic and manufacturable architecture model')
      ..writeln(
        '- Material focus: aluminum systems, window/door frames, facade finishes, and construction details',
      )
      ..writeln(
        '- Priority details: aluminum doors, windows, curtain walls, mullions, frame depths, glazing ratios, and joinery details',
      )
      ..writeln(
        '- Keep aluminum profiles crisp, realistic, and dimensionally consistent',
      )
      ..writeln(
        '- Preserve both interior and exterior architecture if references include both',
      )
      ..writeln(
        '- Interior focus: room openings, interior-facing aluminum frame profiles, realistic daylight and glazing behavior',
      )
      ..writeln(
        '- Exterior focus: massing, facade composition, curtain walls, balconies, entrances, and aluminum envelope details',
      )
      ..writeln(
        '- If the request is for a building (not a small house), keep scale and facade rhythm consistent with a real building',
      )
      ..writeln('- Export target: .glb model');

    if (sceneIntent) {
      buffer.writeln(
        '- Critical: output must be a full architectural scene/building model, not an isolated single window/door.',
      );
      buffer.writeln(
        '- Place aluminum products as components within the full house/building shell.',
      );
      buffer.writeln(
        '- If references contain close-up product photos, treat them only as style/detail guidance, never as standalone output geometry.',
      );
    }

    if (strictProductMatch) {
      buffer.writeln(
        '- Strict product match mode: prioritize exact aluminum profile replication from catalog references.',
      );
      buffer.writeln(
        '- Avoid inventing alternate frame systems. Keep product-specific mullion and sash geometry where references exist.',
      );
    }

    if (imageCount > 0) {
      buffer.writeln('- Reference images attached: $imageCount');
      buffer.writeln('- Reference image names: ${imageNames.join(', ')}');
      buffer.writeln(
        '- Treat image references as strong constraints for geometry, opening layout, and facade/interior detail continuity',
      );
    }
    if (documentNames.isNotEmpty) {
      buffer.writeln(
        '- Additional documents attached: ${documentNames.join(', ')}',
      );
    }

    if (catalogProducts.isNotEmpty) {
      buffer.writeln('- Catalog product constraints:');
      for (final product in catalogProducts.take(8)) {
        final tags = product.tags.isEmpty
            ? ''
            : ' tags=${product.tags.join('|')}';
        buffer.writeln(
          '- Use product ${product.code}: ${product.name} (${product.type})$tags',
        );
        if (product.description.isNotEmpty) {
          buffer.writeln(
            '- Product ${product.code} notes: ${product.description}',
          );
        }
      }
      buffer.writeln(
        '- Treat these catalog products as hard aluminum system references when placing windows/doors/facade components.',
      );
      if (sceneIntent) {
        buffer.writeln(
          '- Apply catalog products as repeated openings/components across the building facade and interiors where appropriate.',
        );
      }
    }

    return buffer.toString().trim();
  }

  String _buildVideoPrompt(
    String prompt,
    String modelUrl, {
    required String cameraMode,
    required String stagePlan,
  }) {
    return [
      'Create a realistic construction timelapse for this exact same building identity.',
      'This is a staged build sequence, not a cinematic flyaround of an already finished house.',
      'Timeline requirements: 0-25% = bare site/foundation work, 25-60% = active structure assembly, 60-85% = facade/aluminum installation, 85-100% = final completed building.',
      'Camera mode: $cameraMode.',
      'Stage plan: $stagePlan.',
      'Show active construction in most frames: workers, tools, cranes/lifts, scaffolding, material handling, and panel/frame installation.',
      'Visual behavior must feel like modular piece-by-piece assembly (lego-like snap-in steps), not instant morphing.',
      'Keep one coherent site and one coherent camera path; avoid teleporting or switching locations.',
      'Hard lock: preserve the exact footprint, massing, facade layout, roof shape, opening positions, and overall proportions.',
      'Hard lock: preserve the same aluminum window/door systems and facade composition from references.',
      'Final 2 seconds must converge to the same building appearance as the reference (materials/colors/details).',
      'Preserve aluminum details: frame thickness, mullions, segmentation, and realistic glazing.',
      'Do not output unrelated buildings, stock construction clips, blank backgrounds, static no-action clips, or ghost wireframe overlays.',
      'Client request context: $prompt',
      'Reference 3D model asset: $modelUrl',
    ].join(' ');
  }

  List<String> _buildTripoPromptCandidates({
    required String userPrompt,
    required String enrichedPrompt,
    required List<CatalogProduct> catalogProducts,
    required bool sceneIntent,
    required bool strictProductMatch,
  }) {
    final compact = _buildCompactTripoPrompt(
      userPrompt,
      catalogProducts,
      sceneIntent: sceneIntent,
      strictProductMatch: strictProductMatch,
    );
    final rich = _normalizePromptForTask(enrichedPrompt, maxLength: 420);

    final prompts = <String>[];
    if (compact.isNotEmpty) {
      prompts.add(compact);
    }
    if (rich.isNotEmpty && rich != compact) {
      prompts.add(rich);
    }
    return prompts;
  }

  String _buildCompactTripoPrompt(
    String userPrompt,
    List<CatalogProduct> catalogProducts, {
    required bool sceneIntent,
    required bool strictProductMatch,
  }) {
    final baseUser = _normalizePromptForTask(userPrompt, maxLength: 260);
    final codes = catalogProducts
        .map((item) => item.code.trim().toUpperCase())
        .where((item) => item.isNotEmpty)
        .take(6)
        .join(', ');

    final parts = <String>[
      if (baseUser.isNotEmpty) baseUser,
      if (sceneIntent)
        'Output must be a complete house/building scene, not a single isolated window or door.',
      if (sceneIntent)
        'If reference images include close-up windows/doors, use them for aluminum detail only and keep the output as a full building.',
      if (codes.isNotEmpty)
        'Use catalog products as repeated aluminum systems: $codes.',
      if (strictProductMatch)
        'Strictly preserve catalog product frame/mullion/sash proportions and finish details.',
      'Maintain realistic scale, architecture, and aluminum frame details.',
      'Return one coherent 3D model.',
    ];
    return _normalizePromptForTask(parts.join(' '), maxLength: 420);
  }

  String _normalizePromptForTask(String raw, {required int maxLength}) {
    var text = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isEmpty) {
      return '';
    }
    if (text.length <= maxLength) {
      return text;
    }
    text = text.substring(0, maxLength);
    final cut = text.lastIndexOf(' ');
    if (cut > 80) {
      text = text.substring(0, cut);
    }
    return text.trim();
  }

  String _buildTextureRefinementPrompt(
    String userPrompt,
    List<CatalogProduct> catalogProducts, {
    required bool sceneIntent,
    required bool strictProductMatch,
  }) {
    final catalogSummary = catalogProducts
        .take(5)
        .map((product) {
          final extras = <String>[
            if (product.name.trim().isNotEmpty) product.name.trim(),
            if (product.description.trim().isNotEmpty)
              product.description.trim(),
          ].join(' - ');
          if (extras.isEmpty) {
            return product.code.trim().toUpperCase();
          }
          return '${product.code.trim().toUpperCase()}: $extras';
        })
        .where((line) => line.trim().isNotEmpty)
        .join(' | ');

    final parts = <String>[
      if (sceneIntent)
        'Keep geometry unchanged: full building only, no isolated product.',
      'Refine aluminum window and door systems to match catalog product references exactly.',
      if (strictProductMatch)
        'Enforce strict product-identity preservation for frame profile, mullions, and finish.',
      'Preserve realistic material response: clean aluminum profiles, accurate glass transparency, sharp mullion and frame edges.',
      'Do not alter building massing, roof shape, facade layout, or opening positions.',
      if (catalogSummary.isNotEmpty) 'Product references: $catalogSummary.',
      if (userPrompt.trim().isNotEmpty) 'Client intent: ${userPrompt.trim()}',
    ];
    return _normalizePromptForTask(parts.join(' '), maxLength: 420);
  }

  bool _isArchitectureScenePrompt(String prompt) {
    final text = prompt.toLowerCase();
    const sceneWords = <String>[
      'house',
      'home',
      'villa',
      'building',
      'apartment',
      'tower',
      'facade',
      'interior',
      'exterior',
      'room',
      'office',
      'hotel',
      'mall',
      'school',
      'hospital',
      'complex',
      'residential',
    ];
    return sceneWords.any(text.contains);
  }
}
