# Aluminum AI Architect Studio
## Full Technical Handoff Report (Current App)

Generated: 2026-02-20  
Project root: `/Users/macbookair/aluminum`

## 1) Product Purpose

This app is a Flutter desktop/web studio for aluminum-focused architectural generation.

Primary goals:
- Collect a client prompt plus reference files (images, PDFs, other files).
- Generate a 3D model of architecture (house/building/interior-exterior) via Tripo API.
- Optionally generate a construction-progress style video via Replicate from the latest 3D output.
- Maintain a local product catalog (windows/doors/facade components) and use it to ground generation.
- Save generated assets and conversation history locally for iterative work.

## 2) High-Level Architecture

Core layers:
- Presentation/UI: studio layout, chat, catalog manager, 3D pane, video pane, history pane.
- State/orchestration: `StudioController`.
- AI agent logic: `ArchitectAgent`.
- API clients: `TripoClient`, `ReplicateClient`.
- Local persistence:
- Output archive (downloaded generated files).
- Studio history store (messages + outputs).
- Catalog store (SQLite + catalog asset files).

Main entry points:
- `/Users/macbookair/aluminum/lib/main.dart`
- `/Users/macbookair/aluminum/lib/app.dart`
- `/Users/macbookair/aluminum/lib/features/studio/studio_page.dart`

## 3) Startup and Dependency Wiring

Startup flow:
- `main()` initializes Flutter bindings and runs `AluminumStudioApp`.
- `AluminumStudioApp` loads `StudioPage`.
- `StudioPage` builds `AppConfig.fromEnvironment()`, then constructs:
- `ReplicateClient` from config.
- `TripoClient` from config.
- `ArchitectAgent(config, replicateClient, tripoClient)`.
- `StudioController(config, agent, outputArchive: createOutputArchive())`.

Relevant files:
- `/Users/macbookair/aluminum/lib/features/studio/studio_page.dart`
- `/Users/macbookair/aluminum/lib/core/config/app_config.dart`
- `/Users/macbookair/aluminum/lib/features/generation/controllers/studio_controller.dart`

## 4) App Configuration Contract (Environment Variables)

Config object:
- `AppConfig` in `/Users/macbookair/aluminum/lib/core/config/app_config.dart`

Critical vars for 3D:
- `TRIPO_API_KEY` (required for 3D readiness).
- `TRIPO_API_BASE_URL` default `https://api.tripo3d.ai/v2/openapi/`.
- `TRIPO_3D_MODEL_VERSION` default `v2.5-20250123`.
- `TRIPO_3D_TEXTURE_QUALITY` default `detailed`.
- `TRIPO_3D_GEOMETRY_QUALITY` default `detailed`.
- `TRIPO_3D_TEXTURE_ALIGNMENT` default `original_image`.
- `TRIPO_3D_ENABLE_TEXTURE` default `true`.
- `TRIPO_3D_ENABLE_PBR` default `true`.
- `TRIPO_3D_AUTO_SIZE` default `true`.
- `TRIPO_ENABLE_TEXTURE_PROMPT_REFINEMENT` default `true`.
- `TRIPO_3D_MAX_IMAGES` default fallback logic to legacy max-images var.

Video vars:
- `REPLICATE_API_TOKEN` (required for video API auth).
- `REPLICATE_API_BASE_URL` default `https://api.replicate.com/v1/`.
- `REPLICATE_VIDEO_VERSION` (required for video model call).
- `REPLICATE_VIDEO_PROMPT_KEY` default `prompt`.
- `REPLICATE_VIDEO_MODEL_URL_KEY` default `model_url`.
- `REPLICATE_VIDEO_DURATION_KEY` default `duration`.
- `REPLICATE_VIDEO_DURATION_SECONDS` default `8` (runtime clamped to 2..12).
- `REPLICATE_VIDEO_END_IMAGE_KEY` optional.
- `REPLICATE_VIDEO_CAMERA_FIXED_KEY` optional.
- `REPLICATE_VIDEO_CAMERA_FIXED_VALUE` default `false`.
- `REPLICATE_VIDEO_NEGATIVE_PROMPT_KEY` optional.
- `REPLICATE_VIDEO_NEGATIVE_PROMPT_VALUE` optional.
- `ENABLE_VIDEO_GENERATION` default `true`.

Polling/timeouts:
- `REPLICATE_POLL_MS` default `3500`.
- `REPLICATE_TIMEOUT_MS` default `900000`.

Legacy Replicate 3D vars:
- `REPLICATE_3D_VERSION`, `REPLICATE_3D_PROMPT_KEY`, etc. exist in config for backward compatibility.
- Current 3D pipeline uses Tripo endpoints, not Replicate 3D prediction creation.
- `REPLICATE_3D_MAX_IMAGES` is still used as legacy fallback source for max image count.

## 5) UI Composition and UX Behavior

Main screen:
- Left pane: chat timeline + composer.
- Right pane:
- 3D model viewer.
- Construction video pane.
- Lower panel toggles between Product Catalog quick list and Previous Outputs history.

Top-bar actions:
- `Products` button opens catalog manager modal sheet.
- Status badge reflects generation state: Idle, Submitting, Processing, Ready, Failed.

Status model:
- Enum in `/Users/macbookair/aluminum/lib/features/generation/models/generation_status.dart`.
- `StudioController` drives status transitions and error banner display.

Key UI files:
- `/Users/macbookair/aluminum/lib/features/studio/studio_page.dart`
- `/Users/macbookair/aluminum/lib/features/chat/widgets/chat_composer.dart`
- `/Users/macbookair/aluminum/lib/features/chat/widgets/message_bubble.dart`
- `/Users/macbookair/aluminum/lib/features/viewer/widgets/model_viewer_pane.dart`
- `/Users/macbookair/aluminum/lib/features/viewer/widgets/build_video_pane.dart`
- `/Users/macbookair/aluminum/lib/features/viewer/widgets/output_history_pane.dart`
- `/Users/macbookair/aluminum/lib/features/catalog/widgets/catalog_manager_sheet.dart`

## 6) End-to-End 3D Generation Flow

Trigger:
- User enters prompt in chat composer and optionally attaches files.

Controller sequence (`StudioController.submitPrompt`):
- Rejects if busy or empty prompt.
- Handles `/catalog ...` commands first.
- Cost guard: if same prompt, no attachments, last successful run within 90s, reuses previous output.
- Appends user message and starts assistant progress message.
- Validates 3D readiness (`TRIPO_API_KEY`).
- Resolves catalog grounding from prompt:
- Exact/fuzzy matching via catalog store.
- If no match, optional fallback scoring picks best product.
- Calls `agent.generate(...)`.
- Saves model/video via output archive.
- Stores output entry in local history list.
- Writes "outputs saved locally" message when applicable.

Agent sequence (`ArchitectAgent.generate`):
- Determines scene intent from prompt keywords (`house`, `villa`, `building`, `interior`, etc.).
- Builds enriched architecture/aluminum-focused prompt.
- Builds compact prompt variants for Tripo payloads.
- Partitions attached images into:
- Scene images for geometry.
- Style images for product texture/detail guidance.
- Partition logic uses:
- Filename matching against product codes.
- Byte fingerprint matching against catalog image assets.
- Uploads selected scene/style images to Tripo `/upload` to get `image_token`.
- Uploads fallback catalog images when needed.
- Builds Tripo task candidates:
- `text_to_model`.
- `image_to_model`.
- `multiview_to_model` (2+ image tokens).
- Retries with compatibility candidates when Tripo returns parameter errors.
- Polls Tripo task until terminal state.
- Optional second-pass texture refinement (`texture_model`) with text and style/image prompt.
- Selects best model URL (prefers `.glb`, then `.gltf`, then other model formats).
- Returns `GenerationResult`.

Core logic files:
- `/Users/macbookair/aluminum/lib/features/generation/controllers/studio_controller.dart`
- `/Users/macbookair/aluminum/lib/features/generation/services/architect_agent.dart`
- `/Users/macbookair/aluminum/lib/features/generation/services/tripo_client.dart`

## 7) Video Generation Flow (From Latest 3D)

Trigger:
- User clicks `From latest 3D` in construction video pane.

Controller sequence (`generateVideoFromCurrentModel`):
- Requires not busy.
- Requires video config readiness.
- Requires current model URL.
- Uses last user prompt (or provided hint) as context.
- Intentionally does not force latest chat image as reference to avoid accidental close-up image anchoring.
- Calls `agent.generateVideoFromModel(...)`.
- Saves video (and any model ref) via output archive.
- Adds history entry tagged as video-only run.

Agent sequence (`generateVideoFromModel`):
- Builds construction-progress prompt with strict progression:
- Foundation/empty site -> structure -> envelope -> aluminum systems -> final building.
- Selects end frame image:
- Reference image attachment, else model preview image URL, else model URL if media-like.
- Creates synthetic start-frame image (foundation seed) as PNG data URI.
- Builds multiple Replicate input candidates and retries on schema/input errors.
- Applies optional video keys from config (duration, camera fixed, negative prompt).
- Polls prediction until terminal.
- Extracts preferred video URL (`.mp4`, `.mov`, `.webm`).

Core files:
- `/Users/macbookair/aluminum/lib/features/generation/services/architect_agent.dart`
- `/Users/macbookair/aluminum/lib/features/generation/services/replicate_client.dart`

## 8) Product Catalog System (Local Grounding DB)

Storage backend:
- SQLite (`sqlite3` package) + file asset directory.

Tables:
- `products`
- `product_assets`

Assets:
- Uploaded through catalog manager GUI or `/catalog add` command with attachments.
- Stored as files under per-product folder.
- DB stores normalized metadata and file paths.

Matching in prompt (`resolveProductsInPrompt`):
- Matches by code, normalized code, name, normalized name, and tags.
- Case-insensitive.
- Non-alphanumeric stripped normalization for robust matching.

Controller fallback grounding:
- If no explicit match, scores catalog candidates by prompt intent (window/door/facade), code similarity, and image availability.

Files:
- `/Users/macbookair/aluminum/lib/features/catalog/services/catalog_store_io.dart`
- `/Users/macbookair/aluminum/lib/features/catalog/models/catalog_product.dart`
- `/Users/macbookair/aluminum/lib/features/catalog/models/catalog_product_asset.dart`
- `/Users/macbookair/aluminum/lib/features/catalog/widgets/catalog_manager_sheet.dart`

## 9) Local Persistence and Paths

Output archive:
- Directory: `<app_support>/generated_outputs`
- Index: `<app_support>/generated_outputs/index.json`
- Index maps remote URL -> local saved path to avoid duplicate re-download.

Studio history:
- File: `<app_support>/studio_history.json`
- Contains:
- Message metadata.
- Output history entries.

Catalog:
- DB file: `<app_support>/catalog.db`
- Assets: `<app_support>/catalog_assets/<CODE>/...`

macOS typical base:
- `~/Library/Containers/<bundle-id>/Data/Library/Application Support/<app>/`

Important history detail:
- On reload, attachment bytes are not persisted.
- `studio_history.json` restores only attachment metadata (id/name/size/mime/ext), not file content bytes.

Files:
- `/Users/macbookair/aluminum/lib/features/generation/services/output_archive_io.dart`
- `/Users/macbookair/aluminum/lib/features/studio/services/studio_history_store_io.dart`
- `/Users/macbookair/aluminum/lib/features/catalog/services/catalog_store_io.dart`

## 10) 3D Viewer and Video Player Runtime Behavior

3D pane (`ModelViewerPane`):
- If no model, shows placeholder.
- On web, local-only model paths cannot inline preview and show fallback info.
- Inline preview supports `.glb` and `.gltf`.
- macOS path:
- Uses custom `WebView` HTML with `<model-viewer>` from CDN for reliability.
- Tries remote URL first; falls back to local file as data URI.
- 20-second timeout and explicit load/error channel.
- Non-inline formats (`.usdz`, `.obj`, etc.) show unsupported-format pane with open/download actions.

Video pane (`BuildVideoPane`):
- Tries local video path first (desktop), then remote URL.
- Uses `video_player` where possible.
- On macOS load failure, falls back to HTML `<video>` inside `WebView`.
- Provides controls: play/pause, copy path/url, open local, download.

Files:
- `/Users/macbookair/aluminum/lib/features/viewer/widgets/model_viewer_pane.dart`
- `/Users/macbookair/aluminum/lib/features/viewer/widgets/build_video_pane.dart`
- `/Users/macbookair/aluminum/lib/core/utils/local_data_uri_io.dart`

## 11) Chat Commands and GUI Features

Chat command support:
- `/catalog help`
- `/catalog list`
- `/catalog show <CODE>`
- `/catalog add <CODE> <TYPE> <NAME>`

`/catalog add` format supports:
- Plain tail as name.
- JSON tail payload:
- `{"name":"...","description":"..."}`

GUI catalog manager supports:
- Add product (type, code, name, description, tags, multi-file attachments).
- Search/filter.
- Delete.
- Copy code.
- Open attached asset files.

## 12) Networking, Error Handling, and Retry Strategy

Tripo client:
- Upload endpoint: `POST /upload`.
- Task create: `POST /task`.
- Poll: `GET /task/{id}`.
- Converts network/CORS errors to user-friendly messages.

Replicate client:
- Create prediction: `POST /predictions`.
- Poll: `GET /predictions/{id}`.
- Converts common web CORS failure into proxy guidance.

Retry behavior:
- 3D generation retries payload variants when Tripo returns parameter-invalid style errors.
- Video generation retries payload variants on Replicate invalid/schema-like input errors.

Timeout behavior:
- Both clients use polling loops with deadline from config timeout.
- Non-terminal timeout throws explicit error with prediction/task ID.

## 13) Platform and Security Notes

Current architecture:
- API calls are client-side from the Flutter app.
- Suitable for internal MVP, not production-hardened.

Web CORS:
- Direct browser calls to external APIs can fail.
- A local proxy utility exists:
- `/Users/macbookair/aluminum/tool/replicate_proxy.dart`

macOS entitlements:
- File picker requires user-selected file entitlements.
- Current entitlements include read-only/read-write user-selected access and network access.
- Files:
- `/Users/macbookair/aluminum/macos/Runner/DebugProfile.entitlements`
- `/Users/macbookair/aluminum/macos/Runner/Release.entitlements`

## 14) Cost Controls and Operational Safeguards

Implemented cost protection:
- Duplicate prompt reuse window in controller:
- Same prompt.
- No new attachments.
- Previous successful run within 90 seconds.
- Result reused, no new paid generation call.

Practical implication:
- Repeated quick clicks on identical text without attachments avoid repeated spend.

## 15) Known Functional Limits (Current MVP)

Quality limits from upstream 3D/video models:
- Prompting and grounding improve outputs but do not guarantee exact CAD-level replication.
- Product catalog grounding is semantic/style guidance, not deterministic parametric assembly.

Reference limitations:
- Non-image attachments are currently context by filename mention in prompt text, not parsed semantically.
- Attached bytes are not restored from history after restart.

Viewer limitations:
- Inline preview restricted to specific formats and platform capabilities.
- macOS relies on webview fallback path for robustness.

Video limitations:
- Video is generated from prompt + image/model references and may drift from strict physical construction logic despite constraints.

## 16) Test Coverage Snapshot

Existing tests:
- `studio_controller_test.dart`
- Verifies successful prompt submission state and missing-config failure behavior.
- `widget_test.dart`
- Verifies app renders and prompt submission path in widget tree.

Test files:
- `/Users/macbookair/aluminum/test/studio_controller_test.dart`
- `/Users/macbookair/aluminum/test/widget_test.dart`

## 17) Quick Run Recipes

CLI run with defines file:
- `flutter run --dart-define-from-file=replicate.dart-defines.local.json`

VS Code launch profile:
- Uses prompt-based secure inputs for Tripo and Replicate keys.
- File:
- `/Users/macbookair/aluminum/.vscode/launch.json`

## 18) LLM Transfer Block (Copy/Paste)

Use this block when handing this app to another LLM:

```text
Project: Aluminum AI Architect Studio (Flutter)
Root: /Users/macbookair/aluminum
Core flow: Chat prompt + attachments -> StudioController -> ArchitectAgent -> Tripo 3D -> local archive/history -> optional Replicate video from latest 3D.
State machine: idle/submitting/processing/succeeded/failed.
3D backend: Tripo API (upload + task create + poll). Multi-strategy payloads: text_to_model, image_to_model, multiview_to_model. Optional texture refinement pass.
Video backend: Replicate predictions API with payload variants and optional duration/camera/negative prompt keys.
Catalog grounding: local SQLite products + local asset files; prompt matching by code/name/tags with normalized fuzzy matching and fallback scoring.
Persistence: app support directory stores catalog.db, catalog_assets/, generated_outputs/, studio_history.json.
Viewer: model_viewer_plus for inline GLB/GLTF where possible; macOS uses WebView model-viewer fallback; video uses video_player with macOS HTML video fallback.
Notable limits: grounding is guidance not deterministic CAD assembly; non-image docs are filename-level context only; history does not persist attachment bytes.
Security: API keys are client-side in MVP; recommended production path is backend proxy.
```

