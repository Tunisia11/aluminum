# Aluminum AI Architect Studio
## Full Technical Report (Current Codebase)

Last updated from code: 2026-02-21  
Project root: `/Users/macbookair/aluminum`

## 1. Product Purpose
Aluminum AI Architect Studio is a Flutter desktop/web app for aluminum-focused architectural generation. It provides:
- Chat-driven 3D generation workflow.
- Multi-file context input (images, PDFs, and other files).
- Local aluminum product catalog for grounding.
- 3D output generation (Replicate and/or Tripo backend chain).
- Video generation from latest 3D model (Replicate video model).
- Local archival of generated files and persistent run history.

The app is aimed at creating building-scale outputs while preserving aluminum system fidelity (frames, mullions, glazing ratios, finish behavior).

## 2. Runtime Architecture
High-level layers:
1. UI Layer (`StudioPage` + section parts + widgets)
2. State/Workflow Layer (`StudioController` + helper parts)
3. AI Service Layer (`ArchitectAgent` + helper parts)
4. Provider Clients (`ReplicateClient`, `TripoClient`)
5. Persistence Layer (`StudioHistoryStore`, `OutputArchive`, `CatalogStore`)

Main bootstrap:
- `lib/main.dart` creates app.
- `lib/app.dart` configures MaterialApp and launches `StudioPage`.
- `StudioPage` constructs `AppConfig.fromEnvironment()`, then `ArchitectAgent`, then `StudioController`.

## 3. Tech Stack and Dependencies
Core stack:
- Flutter (Material 3 UI)
- Dart SDK `^3.10.7`

Packages in use (`pubspec.yaml`):
- `http` for REST calls.
- `file_picker` for attachments and catalog asset intake.
- `model_viewer_plus` for 3D inline viewing.
- `webview_flutter` for macOS preview/player fallbacks.
- `video_player` for inline video playback.
- `path_provider` for local app-support storage paths.
- `url_launcher` for open/download/local-file actions.
- `sqlite3` for local catalog DB.
- `mime` for file MIME detection.
- `image` for image ranking/analysis and synthetic video seed generation.

## 4. Configuration Model (Environment Defines)
Config source: `AppConfig.fromEnvironment()` in `lib/core/config/app_config.dart`.

Primary controls:
- Company/UI:
  - `COMPANY_NAME`
- Replicate:
  - `REPLICATE_API_TOKEN`
  - `REPLICATE_API_BASE_URL`
  - `REPLICATE_3D_VERSION` or `REPLICATE_3D_MODEL` (default model: `tencent/hunyuan-3d-3.1`)
  - `REPLICATE_VIDEO_VERSION`
  - Input key mappings:
    - `REPLICATE_3D_PROMPT_KEY`
    - `REPLICATE_3D_IMAGE_KEY`
    - `REPLICATE_3D_FILE_KEY`
    - `REPLICATE_VIDEO_PROMPT_KEY`
    - `REPLICATE_VIDEO_MODEL_URL_KEY`
    - `REPLICATE_VIDEO_DURATION_KEY`
    - `REPLICATE_VIDEO_END_IMAGE_KEY`
    - `REPLICATE_VIDEO_CAMERA_FIXED_KEY`
    - `REPLICATE_VIDEO_NEGATIVE_PROMPT_KEY`
  - Input values/tuning:
    - `REPLICATE_3D_OUTPUT_FORMAT_KEY` / `REPLICATE_3D_OUTPUT_FORMAT_VALUE`
    - `REPLICATE_3D_QUALITY_KEY` / `REPLICATE_3D_QUALITY_VALUE`
    - `REPLICATE_3D_MAX_IMAGES`
    - `REPLICATE_VIDEO_DURATION_SECONDS`
    - `REPLICATE_VIDEO_CAMERA_FIXED_VALUE`
    - `REPLICATE_VIDEO_NEGATIVE_PROMPT_VALUE`
    - `REPLICATE_POLL_MS`
    - `REPLICATE_TIMEOUT_MS`
    - `ENABLE_VIDEO_GENERATION`
- Tripo:
  - `TRIPO_API_KEY`
  - `TRIPO_API_BASE_URL`
  - `TRIPO_3D_MODEL_VERSION`
  - `TRIPO_3D_TEXTURE_QUALITY`
  - `TRIPO_3D_GEOMETRY_QUALITY`
  - `TRIPO_3D_TEXTURE_ALIGNMENT`
  - `TRIPO_3D_ENABLE_TEXTURE`
  - `TRIPO_3D_ENABLE_PBR`
  - `TRIPO_3D_AUTO_SIZE`
  - `TRIPO_ENABLE_TEXTURE_PROMPT_REFINEMENT`
  - `TRIPO_3D_MAX_IMAGES` (legacy fallback to `REPLICATE_3D_MAX_IMAGES`)

Readiness gates:
- 3D ready if either:
  - Replicate 3D is configured, or
  - Tripo 3D is configured.
- Video ready if:
  - video generation enabled and Replicate video is configured.

## 5. Main Screen Structure
Primary screen: `StudioPage`.

Adaptive layout:
- Wide layout (`>=1080px`): left chat, right preview column.
- Narrow layout: preview on top, chat below.

Top app bar actions:
1. `Run` / `Run On`: opens Run Settings sheet.
2. `Prompts` / `Prompts On`: opens Prompt Settings sheet.
3. `Products`: opens catalog manager bottom sheet.
4. Status badge: Idle / Submitting / Processing / Ready / Failed.

### 5.1 Conversation Column
Contains:
- Error banner (`_errorBanner`) with dismiss.
- Prompt Settings active banner with Edit/Reset.
- Run Settings active banner with Edit/Reset.
- Conversation panel (message list using `MessageBubble`).
- Composer (`ChatComposer`) with:
  - Attachment picker.
  - Prompt textbox.
  - Generate button.
  - Attachment chips (removable).

Message roles:
- Client
- AI Architect
- System

### 5.2 Preview Column
Three stacked cards:
1. 3D Model Viewer
2. Construction Video
3. Bottom tabbed pane:
   - Product Catalog quick view
   - Previous Outputs history

3D panel actions:
- Focus mode toggle (expand to studio focus).
- Open/copy/download/local file actions in footer.

Video panel actions:
- Edit video prompt for this run.
- `From latest 3D` generate button.
- Play/pause + copy/open/download controls.

Bottom tab panel:
- Segmented switch between Products and History.
- External-open icon to full Catalog Manager sheet.

## 6. Settings UIs
### 6.1 Prompt Settings Sheet (`PromptControlsSheet`)
Controls:
- 3D: Prefix, Suffix, Override template.
- Video: Prefix, Suffix, Override template.
- Presets for both 3D and video.
- Live effective prompt preview using sample user prompt.
- Supports template placeholder: `{{prompt}}`.

Behavior:
- If override exists, it replaces full prompt.
- Else prompt = `prefix + user prompt + suffix`.
- Stored in local history snapshot.

### 6.2 Run Settings Sheet (`GenerationSettingsSheet`)
Run Safety:
- Require preflight confirmation.
- Strict product match mode.

3D:
- Image ranking on/off.
- Max reference images slider (1..12).
- Auto retry on/off.
- Max retries slider (1..3) when enabled.
- Backend preference toggle (`Prefer Replicate first`).

Video:
- Duration dropdown (2..12 seconds).
- Camera mode (`orbital`, `fixed`, `dolly`, `drone`).
- Stage plan (`foundation_to_finish`, `structure_then_facade`, `facade_first`, `interior_focus`, `exterior_focus`).

Cost/UI:
- Comparison pane toggle.
- Estimated 3D and video costs (UI estimate fields).

Stored in local history snapshot.

## 7. Preflight Run Flow
If preflight is enabled:
- Submitting 3D opens `3D Run Preflight` dialog.
- Video run opens `Video Run Preflight` dialog.

Preflight summary includes:
- Run type.
- Effective prompt actually sent to model.
- Provider plan (Replicate->Tripo or Tripo->Replicate).
- Estimated cost.
- Reference image counts and selection budget.
- Strict product mode state.
- Warnings and blocking errors.

Blocking examples:
- Empty prompt.
- Missing provider config.
- Missing 3D model for video run.

## 8. Controller Workflow (Core App Logic)
Controller: `StudioController`.

State managed:
- Messages.
- Output history entries.
- Catalog cache.
- Generation status.
- Current model/video URLs.
- Current local model/video paths.
- Last error.
- Last successful run metadata (for reuse guard).
- Prompt settings and run settings.

### 8.1 Initialization
On creation:
1. Seeds system messages.
2. Loads local history (`_bootstrapHistory`).
3. Loads catalog cache.

### 8.2 Submit 3D Prompt (`submitPrompt`)
Flow:
1. Ignore empty/busy.
2. Parse and handle catalog slash commands if prompt starts with `/catalog`.
3. Build effective 3D prompt from Prompt Settings.
4. Reuse guard: if same prompt and no new attachments within 90s, reuse last output (avoids paid duplicate run).
5. Add user message.
6. Validate 3D readiness.
7. Add progress assistant message.
8. Resolve catalog grounding from prompt; if none, pick fallback product by relevance scoring.
9. Call `agent.generate(...)` with options.
10. Receive `GenerationResult`.
11. Save outputs locally via `OutputArchive`.
12. Record `GenerationHistoryEntry`.
13. Update status, message, and optionally "Outputs saved locally" system message.
14. On error: capture lastError, mark failed, update assistant message.

### 8.3 Generate Video From Current Model (`generateVideoFromCurrentModel`)
Flow:
1. Validate not busy.
2. Validate video readiness.
3. Validate current model exists.
4. Build effective video prompt from Prompt Settings.
5. Select grounding image:
   - latest successful prompt image attachment (largest), else
   - latest message image, else
   - latest model preview URL fallback.
6. Call `agent.generateVideoFromModel(...)`.
7. Archive local files.
8. Record output history entry (prompt prefixed with `Video only:`).
9. Update status and messages.

### 8.4 Catalog Command Parser
Supported chat commands:
- `/catalog help`
- `/catalog add <CODE> <TYPE> <NAME>`
- `/catalog list`
- `/catalog show <CODE>`

`/catalog add` requires attachments and supports optional JSON metadata in trailing part.

## 9. AI Agent Pipeline
Service: `ArchitectAgent` (implements `DesignAgent`).

### 9.1 Backend Plan and Retry
Backend chain determined by run settings:
- Replicate first then Tripo fallback, or
- Tripo first then Replicate fallback.

Retries:
- 1 attempt by default.
- 1..3 attempts if auto-retry enabled.
- Retry/fallback triggered on per-provider errors.

### 9.2 Prompt Engineering
The agent enriches user prompt with:
- Company + architecture/manufacturability context.
- Aluminum-specific detail priorities.
- Scene/building constraints.
- Strict product constraints (if enabled).
- Attachment context (image counts/names, document names).
- Catalog product constraints and tags.

Compacts/normalizes prompts for provider payload limits.

### 9.3 Image Handling and Selection
Images extracted from attachments, then optionally:
- Partitioned into scene vs style images when scene-intent and catalog are present.
- Ranked/scored by:
  - image resolution/pixel count,
  - aspect ratio reasonability,
  - filename cues,
  - prompt cues,
  - catalog code mention,
  - strict match weighting.
- Capped by max reference images setting.

### 9.4 Tripo 3D Path
Sequence:
1. Build scene-intent prompt candidates.
2. Upload selected user scene images to Tripo.
3. Upload style/catalg images as optional grounding.
4. Build candidate task payloads:
   - `text_to_model`
   - `image_to_model`
   - `multiview_to_model` (when enough images)
5. Try compatible payload variants on 400 parameter failures.
6. Poll until completion.
7. Optional texture refinement task (`texture_model`) with text/image/style guidance.
8. Pick best model URL preferring GLB/GLTF.

### 9.5 Replicate 3D Path
Sequence:
1. Build prompt candidates + selected image candidates.
2. Build input variants:
   - image-driven variants (first),
   - prompt-driven variants (fallback).
3. Create prediction either:
   - by version (`/predictions`), or
   - by model route (`/models/{owner}/{name}/predictions`).
4. Retry alternative variants on input/schema parameter errors (400/422).
5. Poll until completion.
6. Extract output URL preferring GLB then GLTF then other model formats.

### 9.6 Video Generation Path (Replicate)
Source:
- Existing 3D model URL + optional preview/reference image.

Prompt:
- Built with strong staged construction constraints:
  - timeline phases (foundation -> structure -> facade -> final),
  - workers/machines/scaffolding,
  - anti-drift building identity lock,
  - aluminum detail lock,
  - no unrelated stock scenes.

Input candidates:
- Multiple payload variants combining:
  - model/start image,
  - optional end image key,
  - optional duration/camera-fixed/negative prompt keys.
- Tries multiple candidate payloads for compatibility.

Seed image logic:
- Builds a synthetic "construction start frame" from the end/reference image when possible:
  - edge extraction,
  - scaffold/slab overlay,
  - workers/crane primitives,
  - assembly block overlays.
- Falls back to generic foundation scene image if derivation fails.

## 10. API Clients
### 10.1 ReplicateClient
Endpoints:
- `POST /v1/predictions`
- `POST /v1/models/{owner}/{name}/predictions`
- `GET /v1/predictions/{id}`

Features:
- Poll loop with timeout.
- JSON parsing and URL extraction from nested output payloads.
- CORS-aware error message for Flutter Web direct API calls.

### 10.2 TripoClient
Endpoints:
- `POST /v2/openapi/upload` (multipart image upload)
- `POST /v2/openapi/task`
- `GET /v2/openapi/task/{taskId}`

Features:
- Poll loop with timeout.
- Tripo error wrapping.
- CORS-aware error guidance for web.

## 11. Persistence and Local Data
### 11.1 Output Archive
Implementation: `IoOutputArchive`.

Saved under app support directory:
- `/generated_outputs/`
- file naming convention:
  - `<timestamp>_model.<ext>`
  - `<timestamp>_video.<ext>`

`index.json` maps source URL -> local file path to avoid re-downloading same URL repeatedly.

### 11.2 Conversation + History
File:
- `<app_support>/studio_history.json`

Contains:
- messages
- outputs
- promptControls
- generationSettings
- schema version marker

### 11.3 Product Catalog DB
SQLite file:
- `<app_support>/catalog.db`

Tables:
- `products`
  - `code` PK, name, type, description, tags_json, defaults, timestamps
- `product_assets`
  - id PK, product_code FK, kind, path, source_url, created_at
  - unique `(product_code, kind, path)`

Asset files:
- `<app_support>/catalog_assets/<PRODUCT_CODE>/...`

Catalog matching:
- code/name/tag fuzzy match against prompt text.

## 12. 3D and Video Viewer Behavior
### 12.1 3D Viewer (`ModelViewerPane`)
Input priority:
- uses remote URL for macOS inline reliability,
- else local file URI on non-web platforms.

Preview support:
- Inline only for `.glb` / `.gltf`.
- Unsupported formats show fallback panel with open/download actions.
- Web cannot inline preview local-only paths; shows explicit fallback message.

macOS-specific:
- Uses WebView HTML wrapper with `<model-viewer>` script CDN.
- JavaScript channel reports `loaded`/`error`.
- 20-second timeout with graceful fallback.
- Optional preview image shown when inline load fails.

### 12.2 Video Pane (`BuildVideoPane`)
Source priority:
- local video file first (desktop),
- then remote URL.

Player:
- `video_player` controller with looping autoplay.
- overlay controls for play/pause/copy/open/download.

macOS fallback:
- if native player init fails, uses WebView HTML `<video>` fallback.

## 13. Product Catalog UI (GUI)
Catalog manager sheet includes:
- Product list with search.
- Add Product dialog:
  - code, type, name, description, tags,
  - multi-file asset upload,
  - attachment chips.
- Product cards:
  - metadata, asset counts, tags,
  - asset chips (open with external app),
  - copy code, delete product.

Quick panel on main screen:
- up to 6 products preview.
- copy code.
- manage/open catalog CTA.

## 14. Status and UX Messaging
Status enum:
- `idle`
- `submitting`
- `processing`
- `succeeded`
- `failed`

Mapped to badge colors and status description text.
System/assistant messages are used as workflow telemetry (start, progress, grounding active, save path, failure reason).

## 15. Slash Command UX
Chat command layer supports catalog operations without opening GUI:
- `/catalog help`
- `/catalog list`
- `/catalog show CODE`
- `/catalog add CODE TYPE NAME` (+ attachments)

Useful for power users and scripted operation from chat.

## 16. Platform Notes and Known Constraints
1. Flutter Web + direct provider APIs may hit CORS (Replicate/Tripo).
2. macOS inline 3D preview can fail for some model URLs/file formats; fallback path is implemented.
3. File picker on macOS requires proper entitlements (already present in runner entitlements).
4. 3D provider output quality is model/provider-limited even with strict prompts.
5. Video generation semantic fidelity to exact 3D geometry depends on chosen video model capability.

## 17. Security and Production Considerations
Current architecture is MVP/client-heavy:
- API keys provided client-side via dart defines.
- Provider calls from client runtime.

Recommended production hardening:
1. Move provider calls behind backend proxy.
2. Store API secrets server-side only.
3. Add request authentication and per-user quotas.
4. Add structured observability/logging around prediction lifecycle.

## 18. File Map (High-Value Code References)
App shell:
- `/Users/macbookair/aluminum/lib/main.dart`
- `/Users/macbookair/aluminum/lib/app.dart`

Core config:
- `/Users/macbookair/aluminum/lib/core/config/app_config.dart`

Studio page:
- `/Users/macbookair/aluminum/lib/features/studio/studio_page.dart`
- `/Users/macbookair/aluminum/lib/features/studio/studio_page_chat_section.dart`
- `/Users/macbookair/aluminum/lib/features/studio/studio_page_preview_section.dart`
- `/Users/macbookair/aluminum/lib/features/studio/studio_page_catalog_section.dart`
- `/Users/macbookair/aluminum/lib/features/studio/studio_page_prompt_controls_section.dart`
- `/Users/macbookair/aluminum/lib/features/studio/studio_page_run_flow_section.dart`

Controller:
- `/Users/macbookair/aluminum/lib/features/generation/controllers/studio_controller.dart`
- `/Users/macbookair/aluminum/lib/features/generation/controllers/studio_controller_helpers.dart`
- `/Users/macbookair/aluminum/lib/features/generation/controllers/studio_controller_catalog_helpers.dart`
- `/Users/macbookair/aluminum/lib/features/generation/controllers/studio_controller_history_helpers.dart`
- `/Users/macbookair/aluminum/lib/features/generation/controllers/studio_controller_prompt_helpers.dart`
- `/Users/macbookair/aluminum/lib/features/generation/controllers/studio_controller_settings_helpers.dart`

Agent + provider logic:
- `/Users/macbookair/aluminum/lib/features/generation/services/architect_agent.dart`
- `/Users/macbookair/aluminum/lib/features/generation/services/architect_agent_workflow_helpers.dart`
- `/Users/macbookair/aluminum/lib/features/generation/services/architect_agent_prompt_helpers.dart`
- `/Users/macbookair/aluminum/lib/features/generation/services/architect_agent_replicate_helpers.dart`
- `/Users/macbookair/aluminum/lib/features/generation/services/architect_agent_tripo_helpers.dart`
- `/Users/macbookair/aluminum/lib/features/generation/services/architect_agent_reference_helpers.dart`
- `/Users/macbookair/aluminum/lib/features/generation/services/architect_agent_video_input_helpers.dart`
- `/Users/macbookair/aluminum/lib/features/generation/services/architect_agent_video_seed_helpers.dart`
- `/Users/macbookair/aluminum/lib/features/generation/services/architect_agent_output_helpers.dart`
- `/Users/macbookair/aluminum/lib/features/generation/services/replicate_client.dart`
- `/Users/macbookair/aluminum/lib/features/generation/services/tripo_client.dart`

Catalog DB + UI:
- `/Users/macbookair/aluminum/lib/features/catalog/services/catalog_store.dart`
- `/Users/macbookair/aluminum/lib/features/catalog/services/catalog_store_io.dart`
- `/Users/macbookair/aluminum/lib/features/catalog/widgets/catalog_manager_sheet.dart`
- `/Users/macbookair/aluminum/lib/features/catalog/widgets/catalog_manager_sheet_add_dialog.dart`
- `/Users/macbookair/aluminum/lib/features/catalog/widgets/catalog_manager_sheet_product_card.dart`

History/output persistence:
- `/Users/macbookair/aluminum/lib/features/studio/services/studio_history_store.dart`
- `/Users/macbookair/aluminum/lib/features/studio/services/studio_history_store_io.dart`
- `/Users/macbookair/aluminum/lib/features/generation/services/output_archive.dart`
- `/Users/macbookair/aluminum/lib/features/generation/services/output_archive_io.dart`

Viewer/media:
- `/Users/macbookair/aluminum/lib/features/viewer/widgets/model_viewer_pane.dart`
- `/Users/macbookair/aluminum/lib/features/viewer/widgets/model_viewer_pane_mac.dart`
- `/Users/macbookair/aluminum/lib/features/viewer/widgets/model_viewer_pane_support.dart`
- `/Users/macbookair/aluminum/lib/features/viewer/widgets/model_viewer_pane_common.dart`
- `/Users/macbookair/aluminum/lib/features/viewer/widgets/build_video_pane.dart`
- `/Users/macbookair/aluminum/lib/features/viewer/widgets/build_video_pane_controls.dart`
- `/Users/macbookair/aluminum/lib/features/viewer/widgets/build_video_pane_placeholder.dart`
- `/Users/macbookair/aluminum/lib/features/viewer/widgets/build_video_pane_mac_fallback.dart`
- `/Users/macbookair/aluminum/lib/features/viewer/widgets/output_history_pane.dart`

## 19. End-to-End Sequence (Concise)
1. User writes prompt + attachments.
2. Prompt/run settings applied.
3. Optional preflight review.
4. Controller resolves catalog grounding.
5. Agent executes backend plan with retries/fallbacks.
6. 3D result returned + archived locally.
7. History updated and UI previews refreshed.
8. User can run video-from-latest-3D with video preflight.
9. Video result archived, history updated, player refreshed.

## 20. Current Capability Summary
What works now:
- Full chat-to-3D flow.
- Product catalog grounding (GUI + slash commands).
- Prompt and run tuning from UI.
- Preflight gating.
- Local file persistence for models/videos/history/catalog.
- 3D and video preview with platform fallbacks.
- Run history with metadata and latest-vs-previous comparison.

What still depends heavily on model quality:
- Exact geometry fidelity for complex full-building reproduction.
- Guaranteed product-level exactness across all openings.
- Video semantic adherence to staged construction intent.

