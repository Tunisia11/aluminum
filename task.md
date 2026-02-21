# Task: Build AI Architect MVP

## Objective
Build a Flutter MVP that lets a user describe an interior/architecture concept in chat, generates a 3D model via Replicate, and previews the result in-app with minimum implementation friction.

## Success Criteria
- User can enter prompts in a conversational screen.
- App can submit a generation request to Replicate and track job state.
- App can display the generated `.glb` result in an interactive 3D viewer.
- Flow prioritizes speed and reliability over UI polish.

## Technical Constraints
- Stack: Flutter `3.38.7`, Dart `3.10.7`.
- Prefer actively maintained packages compatible with Dart 3.10.
- Keep architecture simple and refactor-safe (service + state + UI separation).
- Avoid shipping long-lived Replicate keys in production builds.

## Package Verification (2026-02-19)
- `model_viewer_plus` `1.10.0`: Available and solver-compatible. Requires Flutter `>=3.38.0`; supports `android`, `ios`, `web`. Chosen for MVP.
- `o3d` `3.1.3`: Available and solver-compatible. Viable fallback wrapper around model-viewer stack.
- `flutter_cube` `0.1.1`: Not suitable (old, Dart `<3.0.0`, last release 2021).
- Replicate Dart clients on pub.dev are available but lightly maintained/feature-limited; use direct REST integration with `http` for better API control.

## MVP Implementation Plan

### 1) Foundation and Dependencies
- Add core packages:
  - `model_viewer_plus`
  - `http`
  - `flutter_dotenv` (or `--dart-define` only) for local API key wiring
- Create project folders:
  - `lib/features/chat/`
  - `lib/features/generation/`
  - `lib/features/viewer/`
  - `lib/core/network/`

### 2) Conversational Interface
- Replace starter counter UI with a single-screen chat layout:
  - message list
  - prompt input
  - send/generate button
- Add basic message model:
  - `role` (`user`, `assistant`, `system`)
  - `content`
  - `timestamp`
  - optional `generationId`

### 3) Replicate Integration (REST)
- Implement `ReplicateClient`:
  - create prediction endpoint call
  - poll prediction status (`starting`, `processing`, `succeeded`, `failed`)
  - parse output URLs and normalize to a generated model URL
- Add lightweight request/response DTOs for predictable parsing and error handling.
- Add clear timeout + retry policy for polling loop.

### 4) Generation Orchestration
- Introduce `GenerationController` (single source of truth for UI state):
  - states: `idle`, `submitting`, `processing`, `succeeded`, `failed`
  - keep current generation metadata + output URL
- On submit:
  - append user message
  - trigger generation
  - append assistant progress/failure/success message

### 5) 3D Viewer Integration
- Add `ModelViewerPane` using `model_viewer_plus`.
- On success, bind generated `.glb` URL to the viewer.
- Expose basic interaction options only (rotate, zoom, auto-rotate optional).
- Add placeholder/loading/error UI with simple copy.

### 6) Hardening for MVP Demo
- Validate empty prompt, network errors, invalid output URL.
- Add smoke tests:
  - chat submit action
  - generation state transitions
  - success path renders viewer widget
- Document run instructions and required env vars in `README.md`.

## Deliverable Scope (MVP Only)
- In scope:
  - Single chat-to-generation-to-view loop
  - One supported Replicate 3D model endpoint
  - One-model-at-a-time workflow
- Out of scope:
  - Auth/user accounts
  - History sync/backend persistence
  - polished design system
  - multi-model comparison tools

## Risks and Mitigations
- Replicate key exposure risk:
  - MVP: allow local/dev-only key usage.
  - Next step: add thin backend proxy before public release.
- Model output variance:
  - lock to one known-good Replicate model version for MVP.
- Large model load time:
  - keep status messaging explicit during polling and model fetch.
