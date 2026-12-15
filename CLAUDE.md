# ShuttleSense AI

Badminton motion analysis app: live pose skeleton, stroke recognition, swing speed, session reports.
Solo project, also the developer's final year project (FYP): academic and non-commercial. The current scope is **§0 Solo Resume MVP** in [docs/ShuttleSense_Project_Plan.md](docs/ShuttleSense_Project_Plan.md), plus the v1.5 extension phases E1–E5 (§0.10). Don't build anything from the "Later" column of §0.2 unless asked.

## Layout
- `app/` — Flutter app. Target: Android. Dev/test platform: Chrome (web). Feature folders under `app/lib/features/`, shared code in `app/lib/core/` and `app/lib/widgets/`.
- `worker/` — Python upload-processing worker (MediaPipe + OpenCV), added in phase S6.
- `ml/` — stroke classifier data scripts and training, added in phase S4.
- `coach/` — Python FastAPI AI-coach service (RAG over pgvector, `CoachModel` interface for Gemini / Claude), added in phase E3.
- Python folders share one toolchain (plan §0.9): uv, ruff, `mypy --strict`, pytest, pydantic. LLM and embedding keys live only in `coach/`, never in `app/`.
- `fixtures/golden/` — landmark sequences + expected outputs, checked by both the Dart tests and pytest (added in E1).
- `design/stitch_shuttlesense_ai/` — 16 Stitch HTML mock-ups. **Reference only, never edit.** Flutter changes to them are listed in plan §2.3.
- `docs/` — project plan, `data_sources.md`, and FYP artefacts in `docs/fyp/` (SRS, traceability matrix, sprint log).

## Commands (run inside `app/`)
- `flutter pub get`
- `flutter analyze` — must be clean before finishing a task
- `flutter test` — must pass before finishing a task
- `flutter run -d chrome` — dev/test target (no Android phone; emulator too heavy for this PC). Use DevTools device mode at 390 × 844
- `flutter build web` / `flutter build apk` — release builds

## Stack
Flutter · Riverpod (`flutter_riverpod`) · go_router (`StatefulShellRoute`) · google_fonts · material_symbols_icons.
Also in use: `fl_chart`, `camera`, `google_mlkit_pose_detection` (Android only, behind `services/pose/live_pose_source.dart`). Later: `supabase_flutter`. Pose goes through the `LivePoseSource` interface (web: MediaPipe Tasks Vision JS through `dart:js_interop`, S2; Android/iOS: ML Kit). ML Kit and `tflite_flutter` do not run on web, so never import them outside their platform implementation.

## Rules
- **Ask before adding a package** that isn't listed above (Flutter or Python).
- Flutter 3.50: import Material from `package:material_ui/material_ui.dart`. `package:flutter/material.dart` is deprecated since 3.47.
- Use `package:shuttlesense/...` imports, never relative `../` imports.
- Colours and text styles come from `app/lib/core/theme/` (tokens copied from the Stitch Tailwind config). No hard-coded hex colours in widgets.
- Numbers that change live (speeds, timers, FPS) use the mono text styles (Source Code Pro) with tabular figures.
- Navigation is role-aware (plan §2.1). Beginner: Live · Upload · Report · Learn · History. Club: Live · Upload · Report · Improve · History. Coach: Roster · Live · Upload · History.
- Pose landmark indices come from named constants or `PoseLandmarkType`, never typed-in numbers.
- Speed, calibration, score and upload validation maths live in plain Dart classes with unit tests.
- Keep files under ~400 lines, one screen per file, and pull shared widgets into `lib/widgets/`.
- Mock data uses the fixture set in plan §2.3.
- Don't commit unless asked.
