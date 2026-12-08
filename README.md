# ShuttleSense AI

*See every swing. Measure every smash.*

A mobile app (Flutter, Android first) that analyses badminton motion from the phone camera: a live pose skeleton, stroke recognition (smash, clear, drop, net shot, lift, serve), wrist swing speed, and session reports.

> 🚧 Work in progress. See the [project plan](docs/ShuttleSense_Project_Plan.md) (§0 is the current scope and progress tracker).

## Repository layout

| Folder | Contents |
|---|---|
| [`app/`](app/) | Flutter app |
| [`design/`](design/) | UI mock-ups (Stitch HTML, reference only) |
| [`docs/`](docs/) | Project plan |
| `worker/` | Python video-processing worker (coming in phase S6) |
| `ml/` | Stroke classifier training (coming in phase S4) |

## Run the app

```bash
cd app
flutter pub get
flutter run
```
