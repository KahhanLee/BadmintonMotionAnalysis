# ShuttleSense AI

*See every swing. Know what to fix.*

A badminton motion analysis app, built solo as a final year project. It tracks the
player's body from a camera or video, estimates swing speed, and (in progress) gives
coaching tips that cite research papers.

> 🚧 Work in progress. The [project plan](docs/ShuttleSense_Project_Plan.md) has the current scope and progress.

## What works today

- **Live pose tracking:** draws a skeleton over a webcam or video file in the browser, on-device with MediaPipe. With several people in a video, press "Choose player" and tap one: the app learns their colours (hair, shirt, arms, shorts, shins, shoes) and their partner's, marks them with a ring, and finds them again after a camera cut. An Android version with ML Kit is written but not yet tested on a phone.
- **Estimated swing speed:** 3D wrist speed scaled by the player's height, smoothed with a One-Euro filter, with each swing detected at its speed peak.
- **Stroke recognition:** names smash, clear, drop, net shot, lift, drive and serve from the body joints with a small neural network that runs inside the app, or says it isn't sure. See [ml/](ml/).
- **AI coach service (Python):** turns a session's measurements into search queries, finds passages in 21 open-access papers with hybrid search, and returns tips with checked citations. The app doesn't call it yet. See [coach/](coach/).

Reports and history screens exist with sample data. Video upload and saved sessions are next.

## Results so far

| What | Result |
|---|---|
| Web pose tracking on a 30 FPS test clip, laptop with integrated graphics | about 20 → 30 FPS, by tracking one person once the player is found |
| Stroke recognition, 3,604 clips of 6 professional players the model never saw | macro-F1 0.77 at 15 FPS (Random Forest baseline on the same training data: 0.66) |
| AI coach retrieval, 22 questions | Recall@5 0.60, MRR@10 0.71 (hybrid search) |

## Known limits

- Swing speed is an estimate of the wrist, not the racket or shuttle. It reads low at low frame rates: in a simulation, a 43 km/h peak reads about 25 km/h at 12 FPS and 39 km/h at 30 FPS.
- Swing speed hasn't been checked on real match footage yet.
- Stroke recognition learned from professional singles on broadcast video. Its accuracy on amateurs, doubles and phone video isn't measured yet, and it misses many soft serves and net shots.
- When a doubles partner covers the followed player, the app shows "Finding your player…" for a moment, and can briefly pick up a partner who is dressed alike. The risk is highest in the first seconds, before it has learned both looks.

## Built with

- **App:** Flutter, Dart, Riverpod, go_router, MediaPipe (web), ML Kit (Android)
- **Stroke model:** Python, PyTorch, scikit-learn; runs in plain Dart
- **AI coach:** Python, FastAPI, Pydantic, sentence-transformers, Gemini API, PostgreSQL + pgvector (schema written, not deployed)
- **Backend:** Supabase (database set up, not connected to the app yet)
- **Checks:** GitHub Actions, `flutter analyze`, ruff, `mypy --strict`, pytest

## Repository

| Folder | Contents |
|---|---|
| [`app/`](app/) | Flutter app |
| [`ml/`](ml/) | Stroke model: data, training and export (Python) |
| [`coach/`](coach/) | AI coach service (Python) |
| [`supabase/`](supabase/) | Database migrations |
| [`design/`](design/) | UI mock-ups (reference only) |
| [`docs/`](docs/) | Project plan, design documents and [data sources](docs/data_sources.md) |

## Run the app

```bash
cd app
flutter pub get
flutter run -d chrome
```

To run the AI coach, see [coach/README.md](coach/README.md).
