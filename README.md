# Aluminum AI Architect Studio (MVP)

Flutter MVP for aluminum-focused architecture ideation with:
- Chat-first workflow
- Multi-file references (images, PDFs, and other project docs)
- Replicate 3D generation (default: `tencent/hunyuan-3d-3.1`)
- Replicate API for optional construction video generation
- Local output archive + conversation history

## What This App Does

1. User writes a prompt and optionally attaches reference files.
2. Agent builds an aluminum-focused architecture brief.
3. 3D generation runs on Replicate (model endpoint by default: `tencent/hunyuan-3d-3.1`).
4. If image references are attached, the agent tries image-led 3D generation first, then prompt fallback payloads for compatibility.
5. Generated `.glb` is shown in the viewer and archived locally.
6. Optional video can be generated manually from latest 3D output (Replicate).
7. Product catalog can be built locally and referenced in prompts for grounded aluminum components.

## Stack

- Flutter `3.38.7`
- Dart `3.10.7`
- `http`
- `file_picker`
- `model_viewer_plus`
- `webview_flutter`
- `video_player`
- `path_provider`
- `url_launcher`

## Run

```bash
flutter pub get

# Example local defines file (gitignored):
# replicate.dart-defines.local.json
# {
#   "COMPANY_NAME": "Aluminum Co.",
#   "REPLICATE_API_TOKEN": "r8_xxx",
#   "REPLICATE_3D_MODEL": "tencent/hunyuan-3d-3.1",
#   "REPLICATE_3D_PROMPT_KEY": "prompt",
#   "REPLICATE_3D_IMAGE_KEY": "image",
#   "REPLICATE_VIDEO_VERSION": "78c1986fecf4df185593bbf148a0ed5b4b18b7e0e0f34cc3e32c68cdfa9536ba",
#   "REPLICATE_VIDEO_MODEL_URL_KEY": "image",
#   "REPLICATE_VIDEO_END_IMAGE_KEY": "last_frame_image",
#   "REPLICATE_VIDEO_CAMERA_FIXED_KEY": "camera_fixed",
#   "REPLICATE_VIDEO_CAMERA_FIXED_VALUE": "true",
#   "REPLICATE_TIMEOUT_MS": "900000",
#   "ENABLE_VIDEO_GENERATION": "true"
# }

flutter run --dart-define-from-file=replicate.dart-defines.local.json
```

VS Code launch profile is in `.vscode/launch.json` and prompts for keys.

## Required Configuration

Required for 3D:
- `REPLICATE_API_TOKEN`
- `REPLICATE_3D_MODEL` (recommended, default `tencent/hunyuan-3d-3.1`) or `REPLICATE_3D_VERSION`

Required for video:
- `REPLICATE_API_TOKEN`
- `REPLICATE_VIDEO_VERSION`

Optional tuning:
- `REPLICATE_3D_PROMPT_KEY` (default `prompt`)
- `REPLICATE_3D_IMAGE_KEY` (default `image`)
- `REPLICATE_3D_OUTPUT_FORMAT_KEY` / `REPLICATE_3D_OUTPUT_FORMAT_VALUE` (optional per-model)
- `REPLICATE_3D_QUALITY_KEY` / `REPLICATE_3D_QUALITY_VALUE` (optional per-model)
- `TRIPO_API_KEY` (optional fallback backend)
- `REPLICATE_POLL_MS` (default `3500`)
- `REPLICATE_TIMEOUT_MS` (default `900000`)

## Attachment Handling

- Image attachments are converted to data-URI and sent through Replicate 3D image input.
- If multiple images are attached, the agent tries top candidates in sequence for compatibility.
- Non-image files are used as context in prompt text (filename-level context in this MVP).
- Video generation still accepts image reference input for consistency.

## Product Catalog (Local DB)

The app now includes a local SQLite product catalog for aluminum products.

Chat commands:
- `/catalog add <CODE> <TYPE> <NAME>`
  - Attach product images/files in the same message.
  - Example: `/catalog add WIN-2020 window Sliding Window 2020`
- `/catalog list`
- `/catalog show <CODE>`

Grounding behavior:
- If a prompt mentions a product code/name (for example `WIN-2020`), the agent adds that product context into the generation prompt and tries to use catalog image references during refinement.

Catalog storage:
- DB file: app support directory + `/catalog.db`
- Asset files: app support directory + `/catalog_assets/<CODE>/...`

## Output Storage

- Generated files are saved locally to:
  - app support directory + `/generated_outputs`
- On macOS this is typically:
  - `~/Library/Containers/<bundle-id>/Data/Library/Application Support/<app-name>/generated_outputs`
- History metadata is persisted in `studio_history.json` in app support directory.

## Notes

- Desktop/macOS is recommended for best local file and viewer behavior.
- This is an MVP; API keys are client-side and not production-hard.
- For production, move API calls behind your backend.

## Tests

```bash
flutter test
```
