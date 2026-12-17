# ShuttleSense AI — Badminton Motion Analysis App
### Project Plan, Architecture, Progress Tracker & Implementation Guide

> **Working name:** ShuttleSense AI (codename: `BadmintonMotionAnalysis`)
> **Tagline:** *See every swing. Measure every smash.*
> **Document owner:** Solo developer (mobile + ML + backend), building with AI-assisted "vibe coding"
> **Status:** Planning, v1.5. **The current plan is the Solo Resume MVP in [§0](#0-current-plan-solo-resume-mvp)**, now also the developer's **final year project (FYP)**. Sections 1–18 describe the full product vision and stay as the long-term reference.

### Changelog
| Version | Change |
|---|---|
| v1.5 | **The project is now also an FYP** (academic, never launched or sold), so quality and evaluation matter more than speed. Added **Python components** (§0.9: `ml/`, `worker/`, new `coach/` service, one Python toolchain with CI), **extension phases E1–E5** (§0.10: biomechanics, pro-stroke comparison with DTW, RAG AI coach, a study of the broadcast vs behind-baseline view gap, fatigue + footwork), and an **SDLC / Agile methodology with FYP deliverables** (§0.11). Data rules cover knowledge sources too (§0.7). S8 now also covers the FYP evaluation |
| v1.4 | **No self-recorded data.** The stroke model trains on public broadcast-angle datasets (§0.4). Users film from a **tripod behind the baseline**. Swing speed is an estimate from 3D landmarks (§0.5). **Shuttle speed moves to a stretch goal** for ≥ 120 FPS uploads, measured from flight time (§0.5a). `drive` added back. Where §1–18 assume a side view or shuttle speed, §0 wins for the MVP |
| v1.3 | Added **§0 Solo Resume MVP** (solo developer, Android-first, ~10 weeks, reduced scope). Role-aware navigation decided (§2.1). Score entry location defined (§3.7). Mock-up fixes listed (§2.3). Fixed stale notes: §11.4 mock-up note, ETA wording in §15, changelog order |
| v1.2 | Full match redefined as **one game to 21 points** (no best-of-3); full-match upload limit lowered from 60 min to **30 min**; scoring & rally tracking added |
| v1.1 | Aligned with the UI designs: 5-tab navigation, design system, 3 user roles (Beginner / Club / Coach), doubles tracking, coach review & annotation, club leaderboard, AI Improve plan, share/export, processing progress screen, full-match uploads alongside short clips (≤ 3 min), expanded database schema |
| v1.0 | Initial plan |

---

## Table of Contents
0. [Current Plan: Solo Resume MVP](#0-current-plan-solo-resume-mvp)
1. [Product Overview](#1-product-overview)
2. [Core Features & Scope](#2-core-features--scope)
3. [How It Works (Technical Approach)](#3-how-it-works-technical-approach)
4. [System Architecture](#4-system-architecture)
5. [Tech Stack](#5-tech-stack)
6. [Development Environment Setup](#6-development-environment-setup)
7. [Databases & Storage Options](#7-databases--storage-options)
8. [Data Model / Schema](#8-data-model--schema)
9. [AI / ML Pipeline](#9-ai--ml-pipeline)
10. [Project Folder Structure](#10-project-folder-structure)
11. [Code Samples](#11-code-samples)
12. [Development Phases & Timeline](#12-development-phases--timeline)
13. [Progress Tracker](#13-progress-tracker)
14. [Testing Strategy](#14-testing-strategy)
15. [Performance Targets (KPIs)](#15-performance-targets-kpis)
16. [Risks & Mitigations](#16-risks--mitigations)
17. [Privacy, Security & Compliance](#17-privacy-security--compliance)
18. [Future Roadmap](#18-future-roadmap)

---

## 0. Current Plan: Solo Resume MVP

> **Context:** one developer, building with AI coding assistants, on a **Windows** PC. Goal: a working, demo-able app with real measured results, finished fast enough to put on an internship resume. The full plan in §1–18 assumes a 4-person team and 22 weeks; done solo it would take ~44 weeks. This section cuts it down to **~10 weeks** (assumes ~20–25 h/week).
>
> **v1.5:** the project is also the developer's **FYP**. It is academic and non-commercial: it is never launched publicly or sold. The MVP (S0–S8) stays the spine. Extension phases E1–E5 (§0.10) add depth for the FYP report, and the Python components (§0.9) show Python/ML engineering next to Flutter. Estimated total: about 16–18 weeks.

### 0.1 What a recruiter (and the FYP examiner) needs to see
1. A **demo video** (60–90 s): live skeleton overlay → stroke label → swing speed → session report.
2. A **GitHub README** with GIFs, an architecture diagram, and **real numbers**: live FPS on your phone, stroke classifier macro-F1 on players the model never saw, and an honest note on how swing speed is estimated and where it falls short.
3. An **installable APK** (GitHub Release).
4. Clean repo: monorepo layout (§10), CI that runs tests, a few well-tested core modules.
5. **(v1.5) Python that holds up on its own:** a typed, tested Python codebase (`ml/`, `worker/`, `coach/`) with its own CI (§0.9).
6. **(v1.5) FYP report material:** requirements, design, a test and evaluation chapter with real numbers, and the SDLC record of how it was built (§0.11).

Everything below is chosen to get those things.

### 0.2 Scope: MVP vs later

| Area | Solo MVP (build now) | Later (§2 feature IDs) |
|---|---|---|
| Platform | **Android** is the target, **Chrome (web)** is the dev/test platform and a hostable demo (Windows can't build iOS) | iOS via a Mac or Codemagic cloud build |
| Accounts | Email/password + Google, reset password (F1) | Facebook, Sign in with Apple (needed once iOS ships) |
| Roles | Beginner + Club (F2). Coach can be selected but shows a "coming soon" screen | Coach tools (F16, F17) |
| Camera position | Phone on a **tripod behind the baseline**, centred, as high as it goes, whole body in frame. Track only the **largest (nearest) person** in frame | Side view, multi-angle |
| Live mode | Skeleton, FPS badge, Framing Optimal, stroke label + confidence, **estimated swing speed**, Save sheet (F3–F5, F7) | Audio impact assist |
| Shuttle speed | **Stretch goal after S8, uploads ≥ 120 FPS only** (§0.5a). Pixel speed from behind is useless because the shuttle flies away from the camera, so use hit point + landing point + flight time + a drag model. Live mode never shows it. Until it works, show nothing rather than a made-up number | Live shuttle estimate (F6) |
| Upload | **Clip ≤ 3 min** only, singles/drill, processed by a Python worker (F8, F9 simplified) | Full match ≤ 30 min, resumable upload, rally auto-skip, push notifications |
| Calibration | **Player-height scale** first, 4-corner court homography second | — |
| Report & history | Summary cards, timeline, filter chips, speed chart, stroke distribution, 6-week trend (F10, F11) | Highlight reel, share link (F15) |
| Beginner home | Weekly path + today's focus + form score, from fixtures plus real session data (F13) | — |
| Improve tab | Static drill library + simple rule-based tips from the latest session (stretch). **v1.5:** RAG AI coach with cited tips (E3, §0.10) | Full AI Improve plan (F14) |
| Analysis depth (v1.5) | Joint angles + kinetic chain (E1), pro-stroke comparison with DTW (E2), fatigue trend + footwork heatmap (E5) | Doubles analysis, rally tracking |
| Settings | Handedness, units, height, camera guide, delete account (F12) | Auto-delete raw videos |
| Doubles, club | — | F18, F19 |
| Offline DB (Drift) | — (Supabase only, online) | Offline-first sync |

### 0.3 Simplified stack (MVP)

| Need | MVP choice | Why |
|---|---|---|
| Pose | Behind one `PoseDetector` interface: **web** = MediaPipe Tasks Vision JS Pose Landmarker (via `dart:js_interop`, runs on the webcam in Chrome). **Android** = **`google_mlkit_pose_detection`** (ML Kit, same 33 BlazePose landmarks) | ML Kit has no web support. Both give the same 33 landmarks, so speed, stroke and report code is shared |
| Camera | `camera` package (image stream) | Works with ML Kit's `InputImage` |
| Stroke training data | **Public datasets only** (ShuttleSet, TemPose, VideoBadminton; §0.4). Nothing is recorded by the developer | No filming needed; broadcast angle is close to the behind-baseline view |
| Stroke model | Keras → small GRU/1D-CNN. Decide in S4: run it in pure Dart (tiny model, works on web + Android), or TF.js on web + `tflite_flutter` on Android | `tflite_flutter` has no web support |
| Backend | **Supabase**: Auth + Postgres + Storage | One service instead of FastAPI + Celery + Redis + R2 |
| Upload processing | **Python worker** (MediaPipe + OpenCV) that polls the `jobs` table. Runs on your PC during development, deploy to Modal/Railway later | No queue infrastructure. Still shows a Python/ML backend on the resume |
| State / routing / charts | Riverpod, go_router, fl_chart | As in §5 |
| Video trim / highlight reel | — (deferred) | `ffmpeg_kit_flutter` was retired in 2025; pick a maintained fork when needed |
| Python components (v1.5) | `ml/`, `worker/`, `coach/` with uv, ruff, mypy, pytest, pydantic (§0.9) | Python/ML engineering on the resume, separate from Flutter |
| AI coach LLM (v1.5) | Behind a `CoachModel` interface in `coach/`: **Gemini API free tier** for development, Claude as a second provider to compare (E3) | Free while building; the comparison becomes an evaluation result |
| AI coach retrieval (v1.5) | **Supabase Postgres + pgvector**. Embeddings from a local open-source model (sentence-transformers) or the Gemini embedding API | No extra database service; local embeddings are free and repeatable |

> **Worker speed note:** a 3-min 120 FPS clip has 21,600 frames. Run pose at 30–60 FPS on CPU and go back to full FPS only within ±0.25 s of each detected impact.

> **Test target: Chrome (Flutter web).** No Android phone, and the Android emulator is too heavy for the dev PC. Develop and test with `flutter run -d chrome`, using a phone-sized window (DevTools device mode, 390 × 844). The live mode uses the PC webcam through MediaPipe JS. Make the pose pipeline **source-agnostic**: it takes frames from the webcam *or* from a video file, so pose, speed and stroke code can be tested on video files: public dataset clips and amateur matches on YouTube filmed from behind the court. The webcam faces you from the front, so it tests the skeleton only, not stroke recognition. Keep the Android build compiling (CI), and **borrow or buy a used Android phone before S8** to measure live FPS on a phone and record the demo.
>
> **Bonus for the resume:** a web build can be hosted (GitHub Pages / Firebase Hosting), so a recruiter can try ShuttleSense with their own webcam from a link in your CV.

### 0.4 Stroke data from public datasets (no recording)
The developer records no video. Broadcast cameras sit behind and above the court, so the **near-court player** is seen from behind, close to what a tripod behind the baseline sees (lower and nearer).

**Sources** (check each licence before downloading; most are non-commercial, which is fine for a portfolio):

| Dataset | What it gives | Use |
|---|---|---|
| **ShuttleSet** (KDD 2023) | 44 pro singles matches, ~36k strokes, hit frame + stroke type + hitter per stroke. Labels only, no skeletons | Main training set: extract skeletons from the match videos |
| **TemPose** | Ready-made 2D skeletons (17 COCO joints) per stroke, Olympic matches | Extra training data with no extraction step |
| **VideoBadminton** | Stroke clips, 12 classes, CC BY-NC-SA | Extra data or a second test set |
| **BST** (CVPRW 2026, MIT code) | Skeleton-based stroke model trained on ShuttleSet | Reference for the pipeline and a baseline to compare against |

**Pipeline (`ml/`):**
1. For each ShuttleSet stroke **hit by the near-court player**, crop around that player and run MediaPipe Pose on a ±0.5 s window around the hit frame. Far-court strokes are left out for now.
2. **Keep landmarks only.** Delete the video after extraction, never commit or share it, and cite every source in the README.
3. Features use the **17 joints shared by MediaPipe and COCO**, so TemPose data and app data go through one format. Normalise by hip centre and torso length.
4. **Idle** windows come free: sample windows far from any hit frame.
5. **Augment for the camera gap:** lower the virtual camera (pitch), small yaw, scale and position jitter, time-stretch, and mirror for left-handers (§11.7).

**Classes:** 7 strokes + idle: `smash, clear, drop, net_shot, lift, drive, serve, idle`. Map ShuttleSet's 18 types onto them in S4, for example smash + wrist smash → `smash`, lob + defensive lob → `lift`, short + long service → `serve`. Check the mapping against the dataset's own label list.

**Evaluation:**
- **Split by match and player.** No test player appears in training. Report macro-F1 and a confusion matrix. A baseline (Random Forest on hand-made features) first, then 1D-CNN + GRU (§11.8). An honest 75% on unseen players is better for interviews than a 98% that leaks data.
- **Optional real-angle test set:** hand-label 100–200 strokes from amateur matches on YouTube filmed by a phone behind the court (a key-press tool, no filming). Report this number next to the dataset number. The gap between them is a useful README result.

### 0.5 Swing speed, done honestly
From behind, most of a smash moves towards the camera, so a 2D speed would badly underestimate it.
- **Web:** use MediaPipe Pose Landmarker **world landmarks** (3D, metres, hip-centred). **Android:** ML Kit gives a relative `z` per landmark; use (x, y, z) scaled by player height.
- Rescale with the player height from Settings: measured body height in landmark units vs the real height.
- Speed = 3D wrist displacement per frame × scale, smoothed (e.g. One-Euro filter), peak taken at impact. Impact = wrist-speed peak (§3.4).
- Show it as **"Est. swing speed"** (wrist, not racket head). There is no ground-truth video, so the README explains the method and its limits, and gives sanity checks: values within published amateur ranges, and spread across repeated swings of the same stroke.

### 0.5a Shuttle speed (stretch, after S8)
A camera diagonally behind the court would show a little more sideways movement, but the shuttle is still tiny, blurred and partly moving towards or away from the camera. The camera also moves further from the broadcast angle the stroke model learned from. So **keep the camera straight behind the baseline** and measure flight instead of pixel speed:
1. **Court homography** from the 4 court corners: any point on the floor maps to real court metres.
2. **Hit point:** the hitter's feet give the court position (homography); assume a hit height from the wrist landmark and player height.
3. **End point:** where the shuttle lands (floor → homography) or the opponent's hit (their pose).
4. **Flight time** = frames between the two ÷ FPS. This needs **≥ 120 FPS** uploads.
5. Average speed = distance ÷ time. A shuttle slows down hard, so fit a **drag model** (known terminal velocity, about 6.8 m/s) to turn it into an **estimated initial speed**.
6. Shuttle detection for the landing frame: a pretrained TrackNet (V3). Check its licence. Broadcast-trained models fit the straight-behind view best.

Label the result "Est. shuttle speed" and state the assumptions in the README.

### 0.6 Phases

| Phase | Weeks | Build | Done when |
|---|---|---|---|
| **S0 Setup** | 1 | Monorepo (`app/`, `worker/`, `ml/`, `design/`, `docs/`), `flutter create`, theme from §2.2, go_router shell (§2.1), `CLAUDE.md`, GitHub Actions running `flutter analyze` + `flutter test` | App runs in Chrome with the role-aware tabs in the ShuttleSense theme |
| **S1 Static UI** | 1–2 | MVP screens with fixture data (§2.3): sign-in, reset, beginner home, live, upload, processing, report, history, improve, settings | Clicking through all screens matches the Stitch mock-ups |
| **S2 Live pose** | 2–3 | `PoseDetector` interface + web implementation (MediaPipe JS on the webcam), skeleton painter, FPS badge, Framing Optimal, **video-file input mode**, track the largest person only. Android ML Kit implementation written but tested only once a phone is available | Skeleton follows you via the webcam in Chrome, and follows the near player in a behind-the-court video |
| **S3 Swing speed** | 3–4 | Height calibration, 3D wrist speed (§0.5), impact detection, km/h ↔ mph. UI clean-up for v1.4 (§0.7) | Est. swing speed appears per swing on public clips and stays in a plausible range |
| **S4 Strokes** | 4–6 | Extract skeletons from public datasets (§0.4), map labels, augment, train baseline + GRU in Colab, export the model, live label with smoothing | Live stroke label works; macro-F1 on held-out players recorded |
| **S5 Auth + data** | 6–7 | Create the Supabase project, Supabase auth (email, Google), tables `users, sessions, strokes, session_summaries, jobs` (subset of §8), save live sessions | A live session saves and shows up after restarting the app |
| **S6 Upload** | 7–8 | Pick clip ≤ 3 min → Storage → Python worker → strokes saved → processing screen polls `jobs` | A recorded clip turns into a report |
| **S7 Report & history** | 8–9 | Real data in report, timeline (tap → seek), charts, 6-week trend, beginner form score | Report and History show real sessions |
| *E1–E5* | *10–15* | *v1.5 extension phases, after S7 and before S8 (§0.10)* | |
| **S8 Ship + FYP evaluation** | 16–18 | Get a real Android phone, measure live FPS (target ≥ 20), bug fixes, demo video, README with numbers, APK release. **v1.5:** usability test (SUS questionnaire, 5–8 people, no filming), final evaluation numbers, traceability matrix complete (§0.11). Stretch: shuttle speed on ≥ 120 FPS uploads (§0.5a), rule-based Improve tips | Everything in §0.1 exists |

### 0.7 Vibe-coding guardrails
- **One phase at a time**, one feature per AI session. Commit as soon as something works in Chrome (or on a phone).
- **Keep the maths in plain Dart/Python with unit tests:** speed calculator, height scale, homography, impact detection, score validator, upload validator, feature normalisation. These are what the AI gets subtly wrong, and they're the easy parts to test.
- **Run it every day**: in Chrome with the webcam, and against the same set of recorded test videos, so you can tell whether a change helped. Some camera and ML bugs only show up on a real phone, so check on one as soon as you have it.
- **Landmark indices come from constants** (e.g. `PoseLandmarkType.rightWrist`), never typed-in numbers.
- Keep `CLAUDE.md` short: stack, folder layout, commands, "don't add packages without asking".
- Don't build features from the "Later" column until §0.1 is done.

**Rules from the S1 code review:**
- `profiles.skill_level` is a user-editable UI preference (it picks the tab bar). **Never use it in an RLS policy or access check.** Coach access to athletes (v1.1) needs a separate, server-controlled coach-athlete link table.
- The S1 fake sign-in accepts any password and is compiled into release builds. Don't distribute a build before S5 replaces it with Supabase.
- S5: profiles have no INSERT grant (rows come from the sign-up trigger), so the app must use `update(...).select()`, never `upsert`. Make sign-up errors non-enumerating, like Reset Password.

**Data rules (v1.4):**
- Check each dataset's licence before downloading, and record it in `ml/README.md`.
- Never commit or redistribute videos. Only extracted landmarks are kept, in `ml/data/` (gitignored).
- Cite every dataset in the README.

**Data rules (v1.5, knowledge sources and the FYP):**
- Datasets and coaching knowledge come from **existing published sources** (datasets, papers, Wikipedia, coaching material). Non-commercial academic use is allowed by most of them, but read each licence; some need a request form first.
- Keep one list, `docs/data_sources.md`: name, link, licence, what it's used for, date accessed. The FYP report and README cite from it.
- **The repo is public.** It holds only download/processing scripts and that list, never raw dataset files or copied coaching text. Raw knowledge text lives in `coach/data/` (gitignored) or in the private Supabase database.
- No real user data goes to a free-tier LLM. The Gemini free tier may use prompts to improve Google's products, so send only demo and fixture sessions.
- The LLM and embedding API keys live only in `coach/`'s local env file or the host's secret store, **never in the Flutter app or `app/env.json`**.

**UI changes from v1.4 (do in S3):** the S1 screens still assume shuttle speed and a side view.
- Camera Guide card: behind-the-baseline tripod only; drop the Side View tile and the "120/240 FPS for shuttle speed" tip.
- Live: remove the "Shuttle speed" tile; label the swing speed "Est.".
- Upload: change the FPS note to "Shuttle speed needs 120+ FPS" (shown only once §0.5a ships).
- Report, timeline, history: hide shuttle-speed values until §0.5a ships. Keep the nullable shuttle-speed fields in `Session` / `StrokeEvent`. The session headline uses the top swing speed when there's no shuttle speed (`session_format.dart` already falls back).

**Open items from the S0 code review (handle in the named phase):**
- **S5:** the router is rebuilt when the role changes. Once the role comes from auth, watch only the role (`select`), never the whole user object, or token refreshes will reset the tabs.
- **S8:** bundle the fonts as assets (`assets/google_fonts/`) and turn off runtime fetching, so the app works offline and doesn't contact Google on first launch.
- **S8:** before publishing a release build, remove the debug role switcher's dependence on `kDebugMode` only if a demo needs all three roles.

**Open items from the S2 review (handle in the named phase):**
- **S8 gate:** no CDN imports in a release build. Self-host `@mediapipe/tasks-vision` (bundle + wasm) and `pose_landmarker_lite.task` under `web/`, then add a Content-Security-Policy. Today `web/pose_bridge.js` loads both from jsDelivr / Google Storage at runtime.
- **S3:** web pose FPS is low on an integrated GPU (Intel UHD, release build: about 11–12 FPS on video files; debug build 5–9). Detection takes about 65 ms per frame with `numPoses: 3`, and about 35 ms with 1, because MediaPipe re-runs the person detector every frame while fewer people than `numPoses` are found. Before S3 swing speed relies on it: try `numPoses: 1` once a person is locked (re-detect with 3 on loss), or move detection to a Web Worker. Android FPS is measured separately in S8. **Done in S3:** two landmarkers, switched per frame (`setOptions({numPoses})` stalled ~0.5 s per change in the app). Note the S2 figure was partly the test clip: a still-image WebM drops duplicate frames, so the browser delivered few frames. Measure FPS on a clip with real motion.
- **E4 (from S3):** swing speed is averaged over one frame gap, so peaks read low at low FPS. In a simulation a 43 km/h wrist peak reads about 25 km/h at 12 FPS and 39 km/h at 30 FPS. Quantify this in the view-gap study and say so in the README.
- **S6:** check the size and type of the picked video file before processing (the live video-file mode plays any browser-supported file and never uploads it).

### 0.8 Progress tracker (solo)
- [x] S0 Setup (2026-12-08)
- [x] S1 Static UI (2026-12-08): 10 MVP screens + coach placeholder on fixtures, fake auth with the 5 Supabase test accounts, 109 tests
- [x] S2 Live pose (2026-12-10): web MediaPipe Tasks Vision 1.3.0 source (webcam + video file, largest-person tracker, media-time clock), back-view framing check, retry and error messages, ML Kit source on the new `PoseInput` interface, 165 tests. Open: ML Kit untested on a device, web FPS (see S2 review items), CDN self-hosting in S8
- [ ] S3 Swing speed: code done 2026-12-15, exit check open. Done: `BodyScale` (bone lengths ÷ 0.779, Drillis & Contini), One-Euro filter (tuned on a simulated smash), 3D wrist speed with gap/switch/glitch resets, `ImpactDetector` (15 km/h threshold, hysteresis, 400 ms refractory), live tiles with EST. badge and a height prompt, ML Kit z normalised, v1.4 UI clean-up behind `FeatureFlags.showShuttleSpeed`, fixture swings rescaled to wrist range, 223 tests. Web FPS fix: two landmarkers (search 3 / track 1, `DetectionBudget`, replaced by `PlayerFollower` in S4), measured on Intel UHD: detection 24.2 → 11.1 ms per frame, a 30 FPS clip went from 20.4 to 29.6 FPS (the clip's cap). **Open:** run a public behind-the-baseline clip and check that one swing gives one reading in a plausible range (the exit criterion); no such clip is on this PC yet
- [ ] S4 Strokes: code done 2026-12-15. BST's published ShuttleSet skeletons instead of extracting our own, a 1D-CNN instead of a GRU (small enough to run in plain Dart on web and Android), Random Forest baseline, test players never seen in training: macro-F1 0.77 under app conditions (hit from the wrist, 15 FPS) against 0.66 for the baseline (both trained on the same changed clips). Runs on the Live screen with a "not sure" answer under 55%. Also: the user taps a player to follow (`PlayerFollower`), the model only sees a close-up around them, and a lost player is shown as lost instead of jumping to someone else. Added 2026-12-17: the follower learns what the player and their partner look like (`PlayerIdentity`: colours of six body parts), so after a camera cut it finds the same person and never an opponent; a "Choose player" button pauses the video for the tap. **Open:** accuracy on MediaPipe joints, doubles and amateur video isn't measured
- [ ] S5 Auth + data
- [ ] S6 Upload
- [ ] S7 Report & history
- [ ] E1 Biomechanics (joint angles, kinetic chain; Dart live + Python offline, shared golden tests)
- [ ] E2 Pro-stroke comparison (DTW against dataset references)
- [ ] E3 RAG AI coach (`coach/` service, pgvector hybrid search, citations, Gemini vs Claude eval): pipeline started early on 2026-12-15 (ingest, hybrid search, cited answers, API, retrieval eval with 22 questions, live Gemini run on the demo session). **Open:** human check of the eval labels, pgvector on Supabase, faithfulness eval, Claude comparison, app screen
- [ ] E4 View-gap study (broadcast vs behind-baseline, real-angle test set)
- [ ] E5 Fatigue trend + footwork heatmap
- [ ] S8 Ship + FYP evaluation (demo video / README numbers / APK / SUS test / traceability matrix)
- [ ] Stretch: shuttle speed on ≥ 120 FPS uploads (homography + flight time + drag model, §0.5a)
- [ ] Stretch: rule-based Improve tips
- [ ] FYP report chapters (§0.11)

### 0.9 Python components (v1.5)
The Flutter app does everything live and on-device. Python does the offline, heavy and data work. Three folders, **one toolchain**:

| Folder | What it does | Phase | Python skills shown |
|---|---|---|---|
| `ml/` | Download and extract dataset skeletons (MediaPipe Python), label mapping, augmentation, baseline (scikit-learn Random Forest) + GRU/1D-CNN training, export, evaluation (macro-F1, confusion matrix), the view-gap study | S4, E2, E4 | NumPy, pandas, scikit-learn, Keras/PyTorch, experiment tracking |
| `worker/` | Upload processing: polls `jobs`, runs pose on the clip, finds impacts, classifies strokes, computes speed, biomechanics, DTW comparison, fatigue and footwork, writes results to Supabase | S6, E1, E2, E5 | OpenCV, MediaPipe, signal processing, DTW, homography, Supabase client |
| `coach/` (new) | **FastAPI** service for the AI coach: knowledge ingestion and chunking, embeddings, hybrid retrieval (pgvector + Postgres full-text, merged with RRF), prompt building, the `CoachModel` interface (Gemini / Claude), cited answers, the RAG evaluation harness | E3 | FastAPI, pydantic, async, RAG, LLM APIs, evaluation |

**Toolchain (all three):** Python 3.12, `uv` for environments, `ruff` (lint + format), `mypy --strict` on library code, `pytest` with coverage ≥ 80% on the maths and retrieval code, pydantic models at every boundary, and a GitHub Actions job `python-ci.yml` alongside the Flutter CI. Set it up at the start of S4, the first Python phase. **Ask before adding each new package** (same rule as Flutter).

**Shared maths, two languages.** Live features (Dart) and upload features (Python) compute the same things: speed, joint angles, impact detection. To keep them in step, store **golden test fixtures** (landmark sequences as JSON plus expected outputs) in `fixtures/golden/`. The Dart tests and the pytest suite both check against them. That's worth a paragraph in the FYP report.

**How the app reaches `coach/`:** HTTPS with the user's Supabase JWT, verified by the service. It runs on the dev PC during development; for the demo, deploy it on a free tier (e.g. Render or Hugging Face Spaces) or run it locally. Keys stay in the service (§0.7).

### 0.10 Extension phases (v1.5)
Run after S7, in this order. Each one ends with a number in the README or the FYP report.

| Phase | Weeks | Build | Done when |
|---|---|---|---|
| **E1 Biomechanics** | 10–11 | Joint angles at impact (elbow, shoulder, knee, trunk rotation) from 3D landmarks; **kinetic chain** order and timing (hip → shoulder → elbow → wrist peak angular speed). Dart for live, Python in `worker/` for uploads, shared golden tests | The report shows angles + chain timing per stroke; both languages pass the same golden tests |
| **E2 Pro-stroke comparison** | 11–12 | Reference strokes per class from dataset skeletons (landmarks only). **DTW** aligns the user's stroke to the nearest reference, giving a similarity score and the frames where they differ most. Overlay both skeletons in the report | Similarity scores rank good and poor strokes plausibly on held-out data |
| **E3 RAG AI coach** | 12–14 | `coach/` service (§0.9). Knowledge base from published sources, tagged by stroke / phase / fault. Hybrid search in pgvector. The coach prompt combines session metrics + E1/E2 results + retrieved chunks + the player's history (SQL, not vectors), and every tip **cites its source**. Eval set of ~50 questions: Recall@5, faithfulness (LLM judge, spot-checked by hand), latency, cost. Run it on **Gemini and Claude** | Report and Improve show cited tips; eval numbers for both models are in the report |
| **E4 View-gap study** | 14–15 | Hand-label 100–200 strokes from YouTube behind-court amateur clips (a key-press tool, no filming, videos not kept). Compare macro-F1 on the dataset test split vs this real-angle set; test whether the camera augmentation (§0.4) narrows the gap | A table: dataset F1 vs real-angle F1, with and without augmentation |
| **E5 Fatigue + footwork** | 15 | Swing speed and form-score trend across a session (fatigue); ankle positions → court homography → coverage heatmap | Both charts in the report for an upload |

### 0.11 Methodology (SDLC) and FYP deliverables (v1.5)
**Model: Agile, iterative and incremental.** Each phase (S0–S8, E1–E5) is one sprint with a goal and a "done when" test. That suits a solo project whose requirements change as results come in (for example v1.4 dropping self-recorded data). It also shows up in the git history: one branch and PR per phase, merged after review and green CI.

| SDLC stage | Artefact (in `docs/fyp/`) | When |
|---|---|---|
| Planning | This plan, risk list (§16), Gantt chart from §0.6 + §0.10 | Done; update per phase |
| Requirements | `SRS.md`: functional + non-functional requirements (e.g. live FPS ≥ 20, video never uploaded in live mode), use-case diagram, user roles | Before S3 |
| Design | Architecture diagram, ERD of the Supabase tables, sequence diagrams (live pose, upload job, RAG coach), UI (Stitch mock-ups) | Before the phase that builds each part |
| Implementation | Phase branches and PRs, code review per phase (as in S2) | Each sprint |
| Testing | Unit + widget tests (Dart), pytest, golden tests, ML evaluation (F1), RAG evaluation, manual browser/phone QA, **usability test (SUS)** | Each sprint; SUS in S8 |
| Deployment | APK release, hosted web build, `coach/` deployment | S8 |
| Evaluation | Results vs requirements, limitations, future work | S8 |

**Traceability matrix** (`docs/fyp/traceability.md`): requirement ID → design element → code → test → result. Add rows as each phase lands; the S2 QA requirement check is the first example.

**Sprint record:** after each phase, add 3–5 lines to `docs/fyp/sprint_log.md`: goal, what changed, problems, the decision made (e.g. the S2 MediaPipe FPS finding). This becomes the implementation chapter.

---

## 1. Product Overview

**ShuttleSense AI** is a cross-platform mobile app (Android & iOS) that uses the phone camera and on-device AI to analyse a badminton player's motion. It draws a **skeleton overlay** (lines and joints) on the player's body, recognises **which stroke** they're playing (smash, clear, drop, net shot, drive, lift, serve), and estimates **swing speed** and **shuttle speed**.

### Target users (the 3 skill levels chosen at sign-up)
| Role in app | Who | Need | Home experience |
|---|---|---|---|
| **Beginner** | Recreational / new players | Learn proper technique step by step | Beginner Guided Home: weekly path, "Today's Focus", strokes to unlock |
| **Club** | Competitive / club players | Smash speed, consistency, compare with club mates | Report + History + Club Hub leaderboard |
| **Coach** | Coaches / academies | Review athletes' footage, annotate, assign drills | Coach Roster & Review |

### Analysis modes
1. **Live mode**: record in-app; skeleton, stroke label, swing speed and estimated shuttle speed update in real time (on-device).
2. **Upload mode**, two kinds:
   - **Clip** (**≤ 3 minutes**): drills or short rallies; analysed on-device or in the cloud.
   - **Full match** = **one game to 21 points** (**≤ 30 minutes**, 120/240 FPS recommended): analysed on a **cloud GPU**; idle breaks between rallies are skipped automatically.

### Match format: one game to 21
ShuttleSense uses a **single-game match**, not the official best-of-3 format:
- **One game to 21 points**, rally-point scoring (every rally scores a point).
- At **20–20**, a player must lead by **2 points** to win (e.g. 22–20).
- At **29–29**, the next point wins (**30–29** is the maximum score).
- No 2nd or 3rd game, no change of ends between games, and no 2-minute break between games. An optional 60-second interval when the leader reaches 11 is treated as an idle break and skipped.
- A typical game lasts **15–25 minutes**, so the full-match upload limit is **30 minutes**.

---

## 2. Core Features & Scope

### Feature list (from the UI designs)
| # | Feature | Description | Screen(s) | Release |
|---|---|---|---|---|
| F1 | Accounts | Email/password, Google, Facebook (+ Sign in with Apple, required on iOS when other social logins exist), forgot password | Sign In & Player Setup, Reset Password | MVP |
| F2 | Player setup | Name, handedness, height, skill level (Beginner / Club / Coach) | Sign In & Player Setup | MVP |
| F3 | Live camera analysis | Skeleton overlay, live FPS badge, handedness toggle, "Framing Optimal" and "Calibrated" indicators | Live Camera Analysis | MVP |
| F4 | Stroke recognition | Stroke label + confidence (e.g. "SMASH 94% conf"), stroke counter | Live, Report | MVP |
| F5 | Swing speed | Wrist peak speed at impact (km/h or mph) | Live, Report | MVP |
| F6 | Shuttle speed | Labelled **EST.** in live 30 FPS; accurate in 120/240 FPS uploads | Live, Report | MVP |
| F7 | Save session | Stop & Save sheet: session name, Singles / Doubles | Live Camera Analysis | MVP |
| F8 | Upload & calibrate | Clip ≤ 3 min or full match (1 game to 21) ≤ 30 min; match type Singles / Doubles / Drill; tap 4 court corners | Video Upload & Calibration | MVP |
| F9 | Processing progress | Pipeline stages with %, ETA, auto-skip breaks, "Notify me when ready", partial report preview | Match Processing Progress | MVP |
| F10 | Session report | Video with impact markers, stroke/max smash/avg swing cards, timeline, filter chips, speed charts, stroke distribution | Session Report & Timeline | MVP |
| F11 | History & progress | Peak smash trend (6 weeks), filters All / Live / 120+ FPS, recent sessions | History & Progress | MVP |
| F12 | Settings & camera guide | Handedness, units, player heights (fallback scale), audio impact assist, side/back view guide, privacy & storage, delete account | Settings & Camera Guide | MVP |
| F13 | Beginner guided home | Weekly path, today's focus drill, form score, weekly goal, strokes to unlock | Beginner Guided Home | MVP |
| F14 | AI Improve plan | Weak points from the latest session, 2-week schedule, skill drills + strength exercises, "Track with Live Cam" | Strength & Skill Training | v1.1 |
| F15 | Share & export | Send to coach via expiring link, highlight reel (e.g. top 5 smashes) | Share & Export Session | v1.1 |
| F16 | Coach roster | Athletes list, "Needs review" queue, squad averages, groups, assign drills | Coach Roster & Review | v1.1 |
| F17 | Coach annotation | Timestamped notes on the video timeline with tags (Elbow Extension, Footwork, Racket Prep) | Coach Video Annotation | v1.1 |
| F18 | Doubles analysis | 2-player ID lock, per-player stats, rotation & coverage | Doubles Analysis, Add Player Profile | v1.2 |
| F19 | Club hub | Club rank, benchmarks vs club average, monthly smash leaderboard (120+ FPS verified only) | Club Hub & Benchmarks | v1.2 |

### Out of scope (planned later)
- Technique scoring against pro reference models
- Smartwatch / IMU sensor fusion
- Shot placement map on the court

### 2.1 Screen map & navigation

**Navigation is role-aware (decided in v1.3).** Players and coaches get different tab bars. Beginners and club players share the same 5 tabs, but the 4th tab changes with the skill level.

| Role | Tabs | Start tab |
|---|---|---|
| **Beginner** | `Live` · `Upload` · `Report` · **`Learn`** (icon `school` → Beginner Guided Home) · `History` | Learn |
| **Club** | `Live` · `Upload` · `Report` · **`Improve`** (icon `fitness_center` → Strength & Skill Training) · `History` | Report |
| **Coach** (v1.1) | **`Roster`** (Coach Roster & Review) · `Live` · `Upload` · `History` | Roster |

- **Report tab** opens the latest session. If there's none yet, it shows an empty state with "Record live" / "Upload a clip" buttons.
- **Settings & Camera Guide:** profile avatar / gear icon in the top app bar of Report, Learn/Improve and History. Live keeps its `tune` button.
- **Club Hub & Benchmarks** (v1.2): button in the History header.
- **Doubles Analysis** (v1.2): opened from a doubles session's report. **Add Player Profile** from Settings ("Player heights → + Add").
- A beginner can switch to Club in Settings; the 4th tab changes from Learn to Improve.

```
Sign In & Player Setup ──► Reset Password
        │ (skill level picks the tab bar + start tab)
        ├── Beginner ──► [Learn] Beginner Guided Home ──► "Practice Now" ──► Live
        ├── Club ──────► [Report] latest session
        └── Coach ─────► [Roster] Coach Roster & Review ──► Coach Video Annotation

[Live] Live Camera Analysis ──► Save sheet ──► Session Report & Timeline
[Upload] Video Upload & Calibration ──► Match Processing Progress ──► Session Report
[Report] Session Report & Timeline ──► Share & Export Session · Doubles Analysis (doubles only)
[Improve] Strength & Skill Training ──► "Track with Live Cam" ──► Live
[History] History & Progress ──► Session Report · Club Hub & Benchmarks
Settings & Camera Guide (top-bar avatar) ──► Add Player Profile
```

| # | Screen (Stitch folder) | Flutter route | Feature |
|---|---|---|---|
| 1 | `sign_in_player_setup` | `/auth` | F1, F2 |
| 2 | `reset_password` | `/auth/reset` | F1 |
| 3 | `beginner_guided_home` | `/learn` | F13 |
| 4 | `live_camera_analysis` | `/live` | F3–F7 |
| 5 | `video_upload_calibration` | `/upload` | F8 |
| 6 | `match_processing_progress` | `/upload/processing/:jobId` | F9 |
| 7 | `session_report_timeline` | `/report/:sessionId` | F10 |
| 8 | `share_export_session` | `/report/:sessionId/share` | F15 |
| 9 | `history_progress` | `/history` | F11 |
| 10 | `strength_skill_training` | `/improve` | F14 |
| 11 | `settings_camera_guide` | `/settings` | F12 |
| 12 | `add_player_profile` | `/players/new` | F18 |
| 13 | `doubles_analysis` | `/report/:sessionId/doubles` | F18 |
| 14 | `coach_roster_review` | `/coach` | F16 |
| 15 | `coach_video_annotation` | `/coach/review/:sessionId` | F17 |
| 16 | `club_hub_benchmarks` | `/club` | F19 |

> Routing: `go_router` with `StatefulShellRoute.indexedStack`. Build the branch list from the signed-in user's role (player shell vs coach shell), and redirect `/` to the role's start tab.

### 2.2 Design system (from the UI)

The Stitch screens are HTML + Tailwind mock-ups. In Flutter they become a Material 3 `ThemeData` with light and dark themes.

| Token | Light | Dark | Use |
|---|---|---|---|
| Primary | `#005139` | `#86D7B3` | Main buttons, active tab, court green |
| Primary container | `#0F6B4E` | `#0F6B4E` | Cards, headers |
| Secondary | `#AC3500` | `#FFB59D` | Highlights |
| Accent | `#E85D2A` | `#E85D2A` | Speed numbers, record button, smash |
| Success | `#106B4E` | — | "Calibrated", "Framing Optimal", verified |
| Warning | `#D97706` | — | **EST.** badge on live shuttle speed |
| Error | `#BA1A1A` | `#FFB4AB` | Errors, Delete account |
| Background / surface | `#F7FAF6` | `#101412` | Screen background |
| On-surface (text) | `#181D1A` | `#E0E3DF` | Body text |
| Outline | `#6F7A73` | — | Borders, dividers |

| Font | Use | Flutter |
|---|---|---|
| **Mona Sans** (600/700) | Headings, titles | Bundle as an asset font |
| **Commissioner** (400–700) | Body text, buttons | `google_fonts` package or asset |
| **Source Code Pro** (500–700) | Speeds, timers, FPS, angles (numbers that change) | Monospaced, so live numbers don't jump around |
| **Material Symbols Outlined** | Icons (`videocam`, `upload_file`, `analytics`, `fitness_center`, `history`, …) | `material_symbols_icons` package |

```dart
// lib/core/theme/app_theme.dart
final lightScheme = ColorScheme.fromSeed(seedColor: const Color(0xFF005139)).copyWith(
  primary: const Color(0xFF005139),
  primaryContainer: const Color(0xFF0F6B4E),
  secondary: const Color(0xFFAC3500),
  error: const Color(0xFFBA1A1A),
  surface: const Color(0xFFF7FAF6),
  onSurface: const Color(0xFF181D1A),
);

class AppColors {
  static const accent  = Color(0xFFE85D2A);
  static const success = Color(0xFF106B4E);
  static const warning = Color(0xFFD97706);
}

final speedTextStyle = GoogleFonts.sourceCodePro(fontSize: 40, fontWeight: FontWeight.w700);
```

### 2.3 Mock-up fixes & fixture data

The Stitch HTML files are reference only and won't be edited. Build the Flutter screens with these changes instead:

| Screen | Change in Flutter |
|---|---|
| All main screens | Bottom bar follows §2.1 (Learn tab for beginners, Coach shell). Ignore the HTML `href`s; they point at old file names |
| Sign In & Player Setup | MVP: email + Google only. Add **Sign in with Apple** when iOS ships |
| Live Camera Analysis | EST. badge uses **Warning `#D97706`** (mock uses grey). Save sheet gets **Singles / Doubles / Drill** to match Upload. In the solo MVP the shuttle card shows "Upload 120+ FPS for shuttle speed" (§0.2) |
| Live Save sheet + Video Upload | Optional **Final score** row (`You 21 – 17 Opp`) when match type isn't Drill, validated by the rules in §1 |
| Video Upload & Calibration | Analyze button ETA is calculated from the video length (the "Est. 90s" in the mock is a sample) |
| Beginner Guided Home | Add the Settings avatar in the top bar |

**One fixture set for all mock screens** (the mock-ups mix up durations):
- **"Evening Club Sparring · Court 3"**: 2:42 **clip**, 120 FPS, singles, 48 strokes, max smash 268 km/h, avg swing 136 km/h. Used by Report, History, Share, Coach Roster, Coach Annotation, Improve.
- **"Club Game vs Zaki · Court 3"**: 18:42 **full match** (1 game to 21, final 21–17), 120 FPS, 8 min active rallies. Used by Upload and Processing.

---

## 3. How It Works (Technical Approach)

```
Camera frame ─► Pose Estimation (MediaPipe) ─► 33 body landmarks (x, y, z, visibility)
                                                    │
                     ┌──────────────────────────────┼──────────────────────────────┐
                     ▼                              ▼                              ▼
          Skeleton overlay (draw)     Sliding window of ~30–45 frames    Wrist velocity tracking
                                                    │                              │
                                                    ▼                              ▼
                                      Stroke classifier (LSTM/TCN)      Impact detection (peak)
                                                    │                              │
                                                    └──────────────┬───────────────┘
                                                                   ▼
                                      Shuttle detector (TrackNet / YOLO-nano) ─► shuttle speed
                                                                   ▼
                                                      Real-time UI + session log
```

### 3.1 Pose estimation: MediaPipe Pose Landmarker
- Google **MediaPipe Pose Landmarker** (part of Google AI Edge) returns **33 landmarks** per person: shoulders, elbows, wrists, hips, knees, ankles, and so on.
- Runs **fully on-device** (GPU delegate) in `LIVE_STREAM` mode for the camera and `VIDEO` mode for uploads.
- Model variants: `lite` (fastest, live mode), `full` (balanced), `heavy` (most accurate, upload mode).
- Alternatives to benchmark: **MoveNet Thunder/Lightning** (TFLite), **YOLO-Pose** (Ultralytics), **RTMPose** (MMPose).

### 3.2 Stroke / skill recognition
- Input: a sequence of normalised landmarks over a time window (for example 1.0 s ≈ 30 frames at 30 FPS).
- Features: joint coordinates relative to hip centre, joint angles (elbow, shoulder, knee), wrist velocity and acceleration, wrist height relative to the head.
- Model: a small **LSTM / GRU / 1D-CNN (TCN)** or light Transformer, trained in Python and exported to **TensorFlow Lite (LiteRT)** for on-device use.
- Classes: `smash, clear, drop, net_shot, drive, lift, serve, idle`.

### 3.3 Speed measurement
| Metric | Method | Accuracy note |
|---|---|---|
| **Swing (wrist) speed** | Wrist landmark displacement per frame × pixel-to-metre scale | Good with calibration |
| **Shuttle speed** | Detect shuttle in frames after impact, track displacement, convert to m/s | Needs high FPS (120/240) for smashes |

**Pixel-to-metre calibration (needed for real-world km/h):**
- **Option A (recommended):** user taps 4 court-line corners → compute a **homography** using known court dimensions (full court 13.40 m × 6.10 m doubles / 5.18 m singles).
- **Option B:** use the player's height (entered in profile) as a reference scale.

> ⚠️ **Honest limitation:** pro smashes exceed 300 km/h. At 30 FPS the shuttle moves several metres between frames and is motion-blurred. The app should label shuttle speed as an **estimate** in live mode and recommend **slow-motion (120/240 FPS)** recordings for upload mode to get accurate numbers.

> **Leaderboard rule (Club Hub):** only sessions uploaded at **120 FPS or higher** count towards the smash leaderboard, and they're shown as "120 FPS verified" / "240 FPS verified". Live 30 FPS estimates never appear on the leaderboard.

### 3.4 Impact detection
- Detect the frame where the racket-hand wrist reaches **peak velocity** together with a high wrist position (for overhead strokes).
- Optionally confirm with **audio** ("Audio impact assist" toggle in Settings): the shuttle hit produces a sharp spike in the microphone signal.

### 3.5 Live framing & calibration indicators
- **Framing Optimal:** all key landmarks (head to ankles) visible with visibility > 0.5 and the body filling 40–80% of frame height.
- **Calibrated:** a court homography or a player-height scale exists for this session.
- **Live FPS badge:** measured from the timestamps of processed frames.

### 3.6 Doubles: multi-player tracking
- MediaPipe Pose Landmarker with `numPoses = 2` (cloud: run on person crops from a detector).
- **ByteTrack** keeps a stable ID for each player across frames ("ID Lock: 2/2 Active").
- Players are matched to profiles (P1 You, P2 partner) by position and height from **Add Player Profile**.
- Rotation & coverage: player positions are projected onto the court with the homography, then the app counts rear-court vs net-court time, clean front-back/side-by-side rotations and transition times.

### 3.7 Full-match processing
- Upload uses **resumable uploads** (tus protocol or S3 multipart) so a 30-minute high-FPS file survives a weak connection.
- **Rally segmentation:** skip idle segments where there's little player motion and no shuttle detected (e.g. "14 min active rallies detected in 1 game").
- **Rally & score tracking (one game to 21):** each detected rally is numbered. The final score (e.g. 21–17) is entered in the optional **Final score** row on the Upload screen or the Live Save sheet (§2.3), hidden for Drill sessions. It can be edited later from the report. Working out who won each rally automatically (from where the shuttle lands) is a later feature. The game is checked as valid: the winner has 21 with a 2-point lead, or 22–30 under the extension rules.
- Pipeline stages shown in the app: upload → MediaPipe Heavy pose extraction → TrackNet shuttle tracking → report & AI Improve plan. Progress is pushed with **Firebase Cloud Messaging** ("Notify me when ready").

### 3.8 AI Improve plan & coach tools
- **Weakness detection:** compare metrics against targets and against the player's own early-rally baseline (e.g. impact elbow angle 162° vs target 173°; split-step recovery 0.48 s).
- **Plan generator:** rule-based mapping from weakness → drills from a curated **drill library** (skill + strength), arranged into a 2-week schedule. An LLM can write the friendly explanation text later.
- **Track with Live Cam:** opens Live mode with the drill's target (e.g. 3 × 12 overhead pronation swings) and counts reps.
- **Beginner form score:** percentage of reps within target ranges for the focus stroke (e.g. contact height above head).
- **Coach annotation:** notes saved with a timestamp, stroke reference and tags; shown on the athlete's timeline.

---

## 4. System Architecture

### 4.1 High-level
```
┌──────────────────────────── MOBILE APP (Flutter) ────────────────────────────┐
│  UI Layer (Screens, Charts, Overlay Painter)                                 │
│  State Mgmt (Riverpod / Bloc)                                                │
│  ─────────────────────────────────────────────────────────────────────────── │
│  Platform Channels / FFI                                                     │
│  ┌──────────────────────┐   ┌───────────────────────────┐                    │
│  │ Android (Kotlin)     │   │ iOS (Swift)               │                    │
│  │ CameraX + MediaPipe  │   │ AVFoundation + MediaPipe  │                    │
│  │ TFLite classifier    │   │ TFLite classifier         │                    │
│  └──────────────────────┘   └───────────────────────────┘                    │
│  Local DB (Drift/SQLite or Isar)  ·  Local video storage                     │
└──────────────────────────────┬───────────────────────────────────────────────┘
                               │ HTTPS / REST + signed upload URLs
┌──────────────────────────────▼───────────────────────────────────────────────┐
│                           BACKEND (Cloud)                                    │
│  API: FastAPI (Python)  ·  Auth: Firebase Auth / Supabase Auth              │
│  Queue: Redis + Celery (or Cloud Tasks)                                      │
│  GPU Worker: MediaPipe heavy + shuttle tracker + stroke model (PyTorch)      │
│  DB: PostgreSQL   ·   Object Storage: S3 / Firebase Storage / Cloudflare R2  │
└──────────────────────────────────────────────────────────────────────────────┘
```

### 4.2 Why process on-device AND in the cloud?
| Path | When | Pros | Cons |
|---|---|---|---|
| On-device | Live mode, short uploads, offline | Instant, private, no server cost | Limited by phone CPU/GPU |
| Cloud | Full matches (1 game to 21, up to 30 min), high-FPS video, doubles, heavy models | Higher accuracy, shuttle tracking, multi-player | Upload time, GPU cost |

---

## 5. Tech Stack

| Layer | Primary choice | Alternatives |
|---|---|---|
| Mobile framework | **Flutter (Dart)** | React Native + VisionCamera frame processors; native Kotlin + Swift |
| Android camera | **CameraX** | Camera2 |
| iOS camera | **AVFoundation** | — |
| Pose estimation | **MediaPipe Pose Landmarker** | MoveNet, YOLO-Pose, RTMPose |
| On-device inference | **TensorFlow Lite / LiteRT** | Core ML (iOS), ONNX Runtime Mobile |
| Shuttle detection | **TrackNet-style heatmap model** | YOLOv8/YOLO11-nano custom-trained |
| Multi-player tracking | **ByteTrack** | DeepSORT, BoT-SORT |
| State management | **Riverpod** | Bloc, Provider |
| Routing | **go_router** (ShellRoute for bottom tabs) | auto_route |
| Fonts & icons | **google_fonts**, **material_symbols_icons** | Asset fonts |
| Video playback & editing | **video_player**, **ffmpeg_kit** (trim, highlight reel) | media_kit |
| Resumable upload | **tus** / S3 multipart | Firebase Storage resumable upload |
| Push notifications | **Firebase Cloud Messaging** | OneSignal |
| Social login | Google, Facebook, Apple | — |
| Charts | **fl_chart** | Syncfusion charts |
| Backend API | **FastAPI (Python)** | Node.js (NestJS), Firebase Cloud Functions |
| Task queue | **Celery + Redis** | Google Cloud Tasks, AWS SQS |
| ML training | **Python, TensorFlow/Keras or PyTorch** | JAX |
| Video tools | **FFmpeg / ffprobe, OpenCV** | PyAV |
| Auth | **Firebase Auth** | Supabase Auth, Auth0 |
| CI/CD | **GitHub Actions + Fastlane** | Codemagic, Bitrise |
| Crash/analytics | **Firebase Crashlytics + Analytics** | Sentry, PostHog |
| Hosting | **Google Cloud Run (CPU) + GPU VM** | AWS ECS/EC2, Railway, Render |

> **Why Flutter?** One codebase for UI on both platforms, a strong camera plugin ecosystem, and you can drop into native Kotlin/Swift for performance-critical MediaPipe work through platform channels.

---

## 6. Development Environment Setup

### 6.1 Hardware
| Item | Minimum | Recommended |
|---|---|---|
| Dev machine | 16 GB RAM, 4-core CPU | 32 GB RAM, Apple Silicon Mac (for both Android & iOS builds) |
| GPU for training | Google Colab / Kaggle free GPU | NVIDIA RTX 3060+ (12 GB VRAM) or a cloud GPU |
| Test phones | 1 mid-range Android | 1 low-end Android, 1 flagship Android, 1 iPhone (supports 240 FPS) |
| Tripod + phone mount | Required | Side-view and back-view positions |

### 6.2 Software
| Tool | Purpose |
|---|---|
| **Flutter SDK** (latest stable) + Dart | Mobile app |
| **Android Studio** (+ Android SDK, NDK) | Android build, Kotlin native code |
| **Xcode** (macOS only) + CocoaPods | iOS build, Swift native code |
| **VS Code** | Flutter / Python editing |
| **Python 3.11+** with `venv` or `conda` | ML training and backend |
| **Jupyter / Google Colab** | Experiments |
| **Docker + Docker Compose** | Backend, Postgres, Redis locally |
| **FFmpeg** | Video trimming, duration checks, frame extraction |
| **CVAT or Label Studio** | Labelling strokes and shuttle positions |
| **Git + GitHub** | Version control (Git LFS for models) |
| **Postman / Bruno** | API testing |
| **Figma** | UI/UX design |

### 6.3 Setup commands
```bash
# Flutter
flutter doctor
flutter create --org com.shuttlesense shuttlesense_app

# Python ML environment
python -m venv .venv && source .venv/bin/activate
pip install mediapipe opencv-python numpy pandas scikit-learn tensorflow matplotlib jupyter

# Backend
pip install fastapi uvicorn[standard] celery redis sqlalchemy psycopg[binary] python-multipart boto3

# Local services
docker compose up -d   # postgres + redis + minio (S3-compatible)
```

### 6.4 Environments
| Env | Purpose | Data |
|---|---|---|
| `local` | Developer machine | Docker Postgres/Redis/MinIO |
| `dev` | Shared integration | Cloud, test data |
| `staging` | Pre-release QA, TestFlight / Play Internal Testing | Anonymised data |
| `prod` | Live users | Real data, backups enabled |

---

## 7. Databases & Storage Options

### 7.1 Options compared

| Database | Type | Best used for | Pros | Cons |
|---|---|---|---|---|
| **PostgreSQL** (self-hosted, Supabase, Neon, AWS RDS) | Relational SQL | Users, sessions, strokes, analytics queries | Strong consistency, JSONB, powerful queries, free tier on Supabase | Needs schema design and migrations |
| **Firebase Firestore** | NoSQL document | Fast MVP, real-time sync, offline cache | Easy Flutter SDK, real-time listeners, offline support | Costly at scale per read, weak for aggregate analytics |
| **MongoDB Atlas** | NoSQL document | Flexible stroke/landmark documents | Flexible schema, good time-series collections | Joins are awkward |
| **Supabase** | Postgres + Auth + Storage | All-in-one backend | Postgres power + Firebase-like DX, row-level security | Smaller ecosystem than Firebase |
| **TimescaleDB** (Postgres extension) | Time-series | Frame-by-frame landmark / speed data | Fast time-range queries, compression | Extra ops overhead |
| **Redis** | In-memory key-value | Job queue, caching, rate limiting, job progress | Very fast | Not for permanent storage |
| **SQLite (via Drift)** | Embedded SQL (on-device) | Offline sessions, local history | Mature, relational, works offline | Local only, needs sync logic |
| **Isar / ObjectBox / Realm** | Embedded NoSQL (on-device) | Fast local object storage in Flutter | Very fast, simple API | Vendor-specific |
| **Object storage** (AWS S3, Firebase Storage, Cloudflare R2, Google Cloud Storage) | Blob storage | Video files, thumbnails, model files | Cheap, scalable, signed URLs | Not a database, metadata goes to the DB |

### 7.2 Recommended combination
| Purpose | Choice |
|---|---|
| Main cloud DB | **PostgreSQL via Supabase** (or Firestore if the team wants the fastest MVP) |
| On-device DB | **SQLite via Drift** (offline-first, syncs when online) |
| Video storage | **Cloudflare R2** (no egress fees) or **Firebase Storage** |
| Queue + cache | **Redis** |
| Heavy per-frame data | Store as compressed **JSON/Parquet files in object storage**, keep only summaries in Postgres |

> **Tip:** don't store every landmark for every frame in Postgres rows. A 3-minute video at 30 FPS = 5,400 frames × 33 landmarks ≈ 178k points; a 30-minute game at 120 FPS is over 7 million points per player. Save it as one compressed file per session and keep only aggregated stats in the DB.

---

## 8. Data Model / Schema

```sql
-- USERS
CREATE TABLE users (
  id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email          TEXT UNIQUE NOT NULL,
  display_name   TEXT,
  handedness     TEXT CHECK (handedness IN ('left','right')) DEFAULT 'right',
  height_cm      NUMERIC(5,1),
  skill_level    TEXT CHECK (skill_level IN ('beginner','club','coach')) DEFAULT 'beginner',
  speed_unit     TEXT CHECK (speed_unit IN ('kmh','mph')) DEFAULT 'kmh',
  audio_assist   BOOLEAN DEFAULT TRUE,
  auto_delete_days INTEGER DEFAULT 30,  -- auto-delete raw cloud videos
  fcm_token      TEXT,                  -- push notifications
  created_at     TIMESTAMPTZ DEFAULT now()
);

-- PLAYER PROFILES (doubles partners / squad athletes without their own account)
CREATE TABLE players (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id     UUID REFERENCES users(id) ON DELETE CASCADE,
  linked_user_id UUID REFERENCES users(id),        -- if the player also has an account
  name         TEXT NOT NULL,
  handedness   TEXT CHECK (handedness IN ('left','right')) DEFAULT 'right',
  height_cm    NUMERIC(5,1),
  role         TEXT CHECK (role IN ('self','doubles_partner','squad_athlete')) DEFAULT 'doubles_partner'
);

-- SESSIONS (one live recording or one uploaded video)
CREATE TABLE sessions (
  id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id          UUID REFERENCES users(id) ON DELETE CASCADE,
  name             TEXT,                               -- "Evening Club Sparring"
  source           TEXT CHECK (source IN ('live','upload')) NOT NULL,
  upload_kind      TEXT CHECK (upload_kind IN ('clip','full_match')),   -- NULL for live
  match_type       TEXT CHECK (match_type IN ('singles','doubles','drill')) DEFAULT 'singles',
  status           TEXT CHECK (status IN ('recording','uploading','processing','done','failed')) DEFAULT 'uploading',
  duration_sec     NUMERIC(7,2),
  active_rally_sec NUMERIC(7,2),                       -- after auto-skipping breaks
  rally_count      INTEGER,                            -- rallies detected in the game
  score_player     SMALLINT CHECK (score_player BETWEEN 0 AND 30),   -- one game to 21 (max 30)
  score_opponent   SMALLINT CHECK (score_opponent BETWEEN 0 AND 30),
  game_result      TEXT CHECK (game_result IN ('win','loss','unfinished')),
  fps              NUMERIC(6,2),
  resolution       TEXT,
  court_label      TEXT,                               -- "Court 3"
  video_url        TEXT,
  landmarks_url    TEXT,              -- compressed per-frame data file
  calibration      JSONB,             -- homography matrix / scale factor / court type
  created_at       TIMESTAMPTZ DEFAULT now(),
  CONSTRAINT duration_limit CHECK (
       (upload_kind = 'clip'       AND duration_sec <= 180)     -- 3 min
    OR (upload_kind = 'full_match' AND duration_sec <= 1800)    -- 30 min (1 game to 21)
    OR  upload_kind IS NULL)
);

-- PLAYERS IN A SESSION (1 for singles, 2 for doubles tracking)
CREATE TABLE session_players (
  session_id   UUID REFERENCES sessions(id) ON DELETE CASCADE,
  player_id    UUID REFERENCES players(id) ON DELETE CASCADE,
  track_id     INTEGER,                                -- ByteTrack ID
  label        TEXT,                                   -- "P1", "P2"
  rear_court_pct NUMERIC(5,2),
  net_court_pct  NUMERIC(5,2),
  PRIMARY KEY (session_id, player_id)
);

-- STROKES (each detected shot)
CREATE TABLE strokes (
  id                 UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  session_id         UUID REFERENCES sessions(id) ON DELETE CASCADE,
  player_id          UUID REFERENCES players(id),     -- who hit it (doubles)
  stroke_type        TEXT NOT NULL,      -- smash, clear, drop, net_shot, drive, lift, serve
  stroke_variant     TEXT,               -- "Jump Smash", "Fast Drop", "High Clear"
  confidence         NUMERIC(4,3),
  t_start_ms         INTEGER,
  t_impact_ms        INTEGER,
  t_end_ms           INTEGER,
  swing_speed_kmh    NUMERIC(6,1),
  shuttle_speed_kmh  NUMERIC(6,1),
  speed_is_estimate  BOOLEAN DEFAULT TRUE,
  metrics            JSONB              -- elbow angle at impact, jump height, etc.
);

-- SESSION SUMMARY (precomputed for fast dashboards)
CREATE TABLE session_summaries (
  session_id          UUID PRIMARY KEY REFERENCES sessions(id) ON DELETE CASCADE,
  total_strokes       INTEGER,
  stroke_counts       JSONB,            -- {"smash": 12, "clear": 20, ...}
  max_smash_kmh       NUMERIC(6,1),
  avg_smash_kmh       NUMERIC(6,1),
  avg_swing_kmh       NUMERIC(6,1)
);

-- PROCESSING JOBS (drives the Match Processing Progress screen)
CREATE TABLE jobs (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  session_id   UUID REFERENCES sessions(id) ON DELETE CASCADE,
  stage        TEXT CHECK (stage IN ('upload','pose','shuttle','report','done')) DEFAULT 'upload',
  stage_progress JSONB DEFAULT '{}',   -- {"upload":100,"pose":100,"shuttle":64,"report":0}
  progress     NUMERIC(5,2) DEFAULT 0,
  eta_sec      INTEGER,
  notify_when_ready BOOLEAN DEFAULT FALSE,
  error        TEXT,
  started_at   TIMESTAMPTZ,
  finished_at  TIMESTAMPTZ
);

-- COACHING
CREATE TABLE coach_athletes (
  coach_id     UUID REFERENCES users(id) ON DELETE CASCADE,
  athlete_id   UUID REFERENCES users(id) ON DELETE CASCADE,
  squad        TEXT,                 -- "Junior Squad", "Club Elite"
  status       TEXT CHECK (status IN ('invited','active','removed')) DEFAULT 'invited',
  PRIMARY KEY (coach_id, athlete_id)
);

CREATE TABLE submissions (           -- "Needs Review" queue
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  session_id   UUID REFERENCES sessions(id) ON DELETE CASCADE,
  coach_id     UUID REFERENCES users(id),
  status       TEXT CHECK (status IN ('pending','reviewed')) DEFAULT 'pending',
  sent_at      TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE annotations (           -- Coach Video Annotation timeline notes
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  session_id   UUID REFERENCES sessions(id) ON DELETE CASCADE,
  coach_id     UUID REFERENCES users(id),
  stroke_id    UUID REFERENCES strokes(id),
  t_ms         INTEGER NOT NULL,
  tags         TEXT[],               -- {'elbow_extension','footwork','racket_prep'}
  note         TEXT NOT NULL,
  created_at   TIMESTAMPTZ DEFAULT now()
);

-- TRAINING / IMPROVE
CREATE TABLE drills (                -- curated library
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name         TEXT NOT NULL,        -- "Shadow Overhead Pronation"
  category     TEXT CHECK (category IN ('skill','strength')),
  focus        TEXT,                 -- smash, footwork, net_play, core_power, leg_strength, wrist_arm
  prescription TEXT,                 -- "3 × 12 swings", "3 × 10 reps · 3 kg"
  duration_min INTEGER,
  description  TEXT,
  video_url    TEXT,
  live_trackable BOOLEAN DEFAULT FALSE,
  target_metric JSONB                -- {"metric":"elbow_angle","target":173}
);

CREATE TABLE training_plans (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id      UUID REFERENCES users(id) ON DELETE CASCADE,
  source_session_id UUID REFERENCES sessions(id),
  assigned_by  UUID REFERENCES users(id),   -- coach, or NULL if AI-generated
  summary      TEXT,
  weaknesses   JSONB,                -- {"impact_elbow":{"value":162,"target":173}, ...}
  target       TEXT,                 -- "+12 km/h"
  starts_on    DATE,
  weeks        INTEGER DEFAULT 2
);

CREATE TABLE plan_items (
  plan_id      UUID REFERENCES training_plans(id) ON DELETE CASCADE,
  drill_id     UUID REFERENCES drills(id),
  weekday      SMALLINT,             -- 1 = Mon
  completed_at TIMESTAMPTZ,
  PRIMARY KEY (plan_id, drill_id, weekday)
);

CREATE TABLE beginner_progress (     -- Beginner Guided Home
  user_id      UUID REFERENCES users(id) ON DELETE CASCADE,
  stroke_type  TEXT,
  status       TEXT CHECK (status IN ('locked','next','in_progress','learned')),
  form_score   NUMERIC(5,2),
  PRIMARY KEY (user_id, stroke_type)
);

-- CLUBS & LEADERBOARD
CREATE TABLE clubs (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name         TEXT NOT NULL,        -- "Kuala Lumpur Smashers"
  division     TEXT
);

CREATE TABLE club_members (
  club_id      UUID REFERENCES clubs(id) ON DELETE CASCADE,
  user_id      UUID REFERENCES users(id) ON DELETE CASCADE,
  role         TEXT CHECK (role IN ('member','coach','admin')) DEFAULT 'member',
  PRIMARY KEY (club_id, user_id)
);

-- Leaderboard: only verified high-FPS uploads count
CREATE VIEW club_smash_leaderboard AS
SELECT cm.club_id, s.user_id, MAX(st.shuttle_speed_kmh) AS peak_smash_kmh, MAX(s.fps) AS fps,
       date_trunc('month', s.created_at) AS month
FROM strokes st
JOIN sessions s      ON s.id = st.session_id
JOIN club_members cm ON cm.user_id = s.user_id
WHERE st.stroke_type = 'smash' AND s.source = 'upload' AND s.fps >= 120
GROUP BY cm.club_id, s.user_id, date_trunc('month', s.created_at);

-- SHARING
CREATE TABLE share_links (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  session_id   UUID REFERENCES sessions(id) ON DELETE CASCADE,
  token        TEXT UNIQUE NOT NULL,
  recipient_id UUID REFERENCES users(id),
  can_annotate BOOLEAN DEFAULT TRUE,
  expires_at   TIMESTAMPTZ NOT NULL
);

CREATE TABLE highlight_reels (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  session_id   UUID REFERENCES sessions(id) ON DELETE CASCADE,
  stroke_ids   UUID[],               -- e.g. top 5 smashes
  video_url    TEXT,
  duration_sec NUMERIC(6,2)
);

CREATE INDEX idx_sessions_user ON sessions(user_id, created_at DESC);
CREATE INDEX idx_strokes_session ON strokes(session_id);
CREATE INDEX idx_annotations_session ON annotations(session_id, t_ms);
CREATE INDEX idx_submissions_coach ON submissions(coach_id, status);
```

---

## 9. AI / ML Pipeline

### 9.1 Data collection
| Source | Use |
|---|---|
| Own recordings (club players, varied skill levels, side and back camera angles) | Main training data |
| Public research datasets: **ShuttleSet** (stroke-level labels from pro matches), **TrackNet** shuttle-tracking datasets | Pre-training / benchmarking (check each licence before commercial use) |
| Synthetic augmentation (mirroring for left-handers, speed jitter, noise) | Robustness |

**Target:** ≥ 300 labelled clips per stroke class for the MVP; 1,000+ for production.

### 9.2 Labelling
- Tool: **CVAT** or **Label Studio**.
- Per clip: `stroke_type`, `t_start`, `t_impact`, `t_end`, handedness, camera angle.
- For shuttle: bounding box or centre point per frame (only around impact ± 15 frames).

### 9.3 Training workflow
```
Raw videos ─► MediaPipe (heavy) landmark extraction ─► .npy sequences
          ─► Normalise (hip-centred, scale by torso length, mirror lefties)
          ─► Train LSTM/TCN classifier (Keras) ─► Evaluate (F1 per class, confusion matrix)
          ─► Export to .tflite (float16 / int8 quantised) ─► Bundle in app assets
```

### 9.4 Model versioning
- Track experiments with **MLflow** or **Weights & Biases**.
- Store model files in object storage plus Git LFS; the app can download updated models via **Firebase Remote Config** without an app-store release.

---

## 10. Project Folder Structure

```
shuttlesense/
├── app/                              # Flutter app
│   ├── lib/
│   │   ├── main.dart
│   │   ├── core/                     # theme (colours, fonts from §2.2), router, constants, utils
│   │   ├── data/
│   │   │   ├── local/                # Drift DB, DAOs
│   │   │   ├── remote/               # API client
│   │   │   └── repositories/
│   │   ├── domain/                   # models: Session, Stroke, PoseFrame, Player, Drill, Annotation
│   │   ├── features/                 # one folder per screen group in §2.1
│   │   │   ├── auth/                 # sign_in_player_setup, reset_password
│   │   │   ├── home_beginner/        # beginner_guided_home
│   │   │   ├── live_analysis/        # live_camera_analysis, overlay painter, save sheet
│   │   │   ├── upload/               # video_upload_calibration, match_processing_progress
│   │   │   ├── report/               # session_report_timeline, share_export_session
│   │   │   ├── doubles/              # doubles_analysis, add_player_profile
│   │   │   ├── improve/              # strength_skill_training
│   │   │   ├── history/              # history_progress
│   │   │   ├── coach/                # coach_roster_review, coach_video_annotation
│   │   │   ├── club/                 # club_hub_benchmarks
│   │   │   └── settings/             # settings_camera_guide
│   │   ├── widgets/                  # bottom nav bar, speed card, stroke tile, EST. badge
│   │   └── services/
│   │       ├── pose_channel.dart     # platform channel to native MediaPipe
│   │       ├── stroke_classifier.dart
│   │       └── speed_calculator.dart
│   ├── android/app/src/main/kotlin/.../PoseAnalyzer.kt
│   ├── ios/Runner/PoseAnalyzer.swift
│   └── assets/models/
│       ├── pose_landmarker_lite.task
│       └── stroke_classifier.tflite
├── backend/
│   ├── app/
│   │   ├── main.py                   # FastAPI
│   │   ├── routers/ (sessions.py, uploads.py, auth.py)
│   │   ├── models/                   # SQLAlchemy
│   │   ├── workers/analyze_video.py  # Celery task
│   │   └── services/ (pose.py, shuttle.py, strokes.py, speed.py)
│   ├── alembic/                      # DB migrations
│   ├── Dockerfile
│   └── docker-compose.yml
├── ml/
│   ├── notebooks/
│   ├── data/ (raw/, processed/, labels/)
│   ├── src/ (extract_landmarks.py, features.py, train_stroke.py, export_tflite.py)
│   └── models/
├── design/
│   └── stitch_shuttlesense_ai/       # the 16 Stitch HTML mock-ups (reference only)
└── docs/
    └── ShuttleSense_Project_Plan.md
```

---

## 11. Code Samples

### 11.1 Android: MediaPipe Pose Landmarker in live-stream mode (Kotlin)
```kotlin
// android/app/src/main/kotlin/com/shuttlesense/PoseAnalyzer.kt
class PoseAnalyzer(
    context: Context,
    private val onResult: (PoseLandmarkerResult, Long) -> Unit
) : ImageAnalysis.Analyzer {

    private val landmarker: PoseLandmarker

    init {
        val baseOptions = BaseOptions.builder()
            .setModelAssetPath("pose_landmarker_lite.task")
            .setDelegate(Delegate.GPU)
            .build()

        val options = PoseLandmarker.PoseLandmarkerOptions.builder()
            .setBaseOptions(baseOptions)
            .setRunningMode(RunningMode.LIVE_STREAM)
            .setNumPoses(1)
            .setMinPoseDetectionConfidence(0.5f)
            .setMinTrackingConfidence(0.5f)
            .setResultListener { result, input -> onResult(result, System.currentTimeMillis()) }
            .setErrorListener { e -> Log.e("PoseAnalyzer", e.message ?: "error") }
            .build()

        landmarker = PoseLandmarker.createFromOptions(context, options)
    }

    override fun analyze(imageProxy: ImageProxy) {
        val bitmap = imageProxy.toBitmap()
        val mpImage = BitmapImageBuilder(bitmap).build()
        landmarker.detectAsync(mpImage, SystemClock.uptimeMillis())
        imageProxy.close()
    }
}
```

### 11.2 Flutter: receiving landmarks through an EventChannel
```dart
// lib/services/pose_channel.dart
class PoseChannel {
  static const _events = EventChannel('shuttlesense/pose_stream');

  Stream<PoseFrame> get poseStream => _events
      .receiveBroadcastStream()
      .map((raw) => PoseFrame.fromMap(Map<String, dynamic>.from(raw)));
}

class PoseFrame {
  final int timestampMs;
  final List<Offset> points;     // normalised 0..1
  final List<double> visibility;

  PoseFrame(this.timestampMs, this.points, this.visibility);

  factory PoseFrame.fromMap(Map<String, dynamic> m) {
    final lm = (m['landmarks'] as List).cast<List>();
    return PoseFrame(
      m['ts'] as int,
      lm.map((p) => Offset((p[0] as num).toDouble(), (p[1] as num).toDouble())).toList(),
      lm.map((p) => (p[3] as num).toDouble()).toList(),
    );
  }
}
```

### 11.3 Flutter: skeleton overlay painter
```dart
// lib/features/live_analysis/skeleton_painter.dart
const _bones = [
  [11, 12], [11, 13], [13, 15], [12, 14], [14, 16],   // arms
  [11, 23], [12, 24], [23, 24],                       // torso
  [23, 25], [25, 27], [24, 26], [26, 28],             // legs
];

class SkeletonPainter extends CustomPainter {
  final PoseFrame? frame;
  SkeletonPainter(this.frame);

  @override
  void paint(Canvas canvas, Size size) {
    if (frame == null) return;
    final line = Paint()..color = Colors.cyanAccent..strokeWidth = 4;
    final dot  = Paint()..color = Colors.yellowAccent;

    Offset px(int i) => Offset(frame!.points[i].dx * size.width,
                               frame!.points[i].dy * size.height);

    for (final b in _bones) {
      if (frame!.visibility[b[0]] > 0.5 && frame!.visibility[b[1]] > 0.5) {
        canvas.drawLine(px(b[0]), px(b[1]), line);
      }
    }
    for (var i = 11; i < 29; i++) {
      if (frame!.visibility[i] > 0.5) canvas.drawCircle(px(i), 5, dot);
    }
  }

  @override
  bool shouldRepaint(covariant SkeletonPainter old) => old.frame != frame;
}
```

### 11.4 Flutter: enforcing the upload limits (clip 3 min / full match 30 min)
```dart
// lib/features/upload/upload_validator.dart
import 'package:video_player/video_player.dart';

enum UploadKind { clip, fullMatch }

const uploadLimits = {
  UploadKind.clip: Duration(minutes: 3),
  UploadKind.fullMatch: Duration(minutes: 30),   // one game to 21
};

/// Clips that are 3 min or shorter are auto-classified as "clip"; longer ones as "full match".
UploadKind kindFor(Duration d) =>
    d <= uploadLimits[UploadKind.clip]! ? UploadKind.clip : UploadKind.fullMatch;

Future<String?> validateVideo(File file) async {
  final controller = VideoPlayerController.file(file);
  await controller.initialize();
  final duration = controller.value.duration;
  await controller.dispose();

  if (duration > uploadLimits[UploadKind.fullMatch]!) {
    return 'Video is ${duration.inMinutes} min. Maximum is 30 min for a full match (one game to 21). '
           'Please trim the video first.';
  }
  return null; // valid
}
```
> UX: the Upload screen shows the length and kind, e.g. "1 Game · 18:42 (Auto-skip breaks)" (the Stitch mock-up already does this). Show a hint when the FPS is below 120: "Shuttle speed will be an estimate". An in-app **trim tool** for over-limit videos comes later (`ffmpeg_kit_flutter` was retired in 2025, so use a maintained fork). Until then, ask the user to trim in their gallery app.

### 11.5 Swing speed calculation (Dart)
```dart
// lib/services/speed_calculator.dart
class SpeedCalculator {
  final double metresPerPixel;   // from court calibration or player height
  final int wristIndex;          // 16 = right wrist, 15 = left wrist

  SpeedCalculator({required this.metresPerPixel, required bool rightHanded})
      : wristIndex = rightHanded ? 16 : 15;

  /// Returns wrist speed in km/h between two frames (pixel coordinates).
  double wristSpeedKmh(Offset prevPx, Offset currPx, int dtMs) {
    if (dtMs <= 0) return 0;
    final distM = (currPx - prevPx).distance * metresPerPixel;
    final mps = distM / (dtMs / 1000.0);
    return mps * 3.6;
  }
}
```

### 11.6 Python: landmark extraction for training data
```python
# ml/src/extract_landmarks.py
import cv2, numpy as np, mediapipe as mp
from mediapipe.tasks import python as mp_python
from mediapipe.tasks.python import vision

def extract(video_path: str, model_path: str = "pose_landmarker_heavy.task") -> np.ndarray:
    options = vision.PoseLandmarkerOptions(
        base_options=mp_python.BaseOptions(model_asset_path=model_path),
        running_mode=vision.RunningMode.VIDEO,
        num_poses=1,
    )
    cap = cv2.VideoCapture(video_path)
    fps = cap.get(cv2.CAP_PROP_FPS) or 30
    frames, idx = [], 0

    with vision.PoseLandmarker.create_from_options(options) as landmarker:
        while True:
            ok, frame = cap.read()
            if not ok:
                break
            rgb = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
            image = mp.Image(image_format=mp.ImageFormat.SRGB, data=rgb)
            ts_ms = int(idx * 1000 / fps)
            res = landmarker.detect_for_video(image, ts_ms)
            if res.pose_landmarks:
                lm = res.pose_landmarks[0]
                frames.append([[p.x, p.y, p.z, p.visibility] for p in lm])
            else:
                frames.append(np.zeros((33, 4)).tolist())
            idx += 1
    cap.release()
    return np.array(frames, dtype=np.float32)   # shape: (T, 33, 4)
```

### 11.7 Python: feature normalisation
```python
# ml/src/features.py
import numpy as np

L_SHOULDER, R_SHOULDER, L_HIP, R_HIP = 11, 12, 23, 24

def normalise(seq: np.ndarray, left_handed: bool = False) -> np.ndarray:
    """seq: (T, 33, 4) -> (T, 33*3) hip-centred, torso-scaled."""
    xyz = seq[..., :3].copy()
    hip_c = (xyz[:, L_HIP] + xyz[:, R_HIP]) / 2
    sh_c = (xyz[:, L_SHOULDER] + xyz[:, R_SHOULDER]) / 2
    torso = np.linalg.norm(sh_c - hip_c, axis=-1, keepdims=True) + 1e-6
    xyz = (xyz - hip_c[:, None, :]) / torso[:, None, :]
    if left_handed:
        xyz[..., 0] *= -1   # mirror so every player looks right-handed
    return xyz.reshape(len(seq), -1)
```

### 11.8 Python: stroke classifier training (Keras) + TFLite export
```python
# ml/src/train_stroke.py
import tensorflow as tf

CLASSES = ["smash", "clear", "drop", "net_shot", "drive", "lift", "serve", "idle"]
WINDOW, FEATURES = 30, 99   # 30 frames, 33 landmarks x 3

def build_model():
    return tf.keras.Sequential([
        tf.keras.layers.Input((WINDOW, FEATURES)),
        tf.keras.layers.Conv1D(64, 3, padding="same", activation="relu"),
        tf.keras.layers.BatchNormalization(),
        tf.keras.layers.LSTM(64, return_sequences=True),
        tf.keras.layers.LSTM(32),
        tf.keras.layers.Dropout(0.3),
        tf.keras.layers.Dense(64, activation="relu"),
        tf.keras.layers.Dense(len(CLASSES), activation="softmax"),
    ])

model = build_model()
model.compile(optimizer="adam", loss="sparse_categorical_crossentropy", metrics=["accuracy"])
# model.fit(X_train, y_train, validation_data=(X_val, y_val), epochs=60, batch_size=32,
#           callbacks=[tf.keras.callbacks.EarlyStopping(patience=8, restore_best_weights=True)])

converter = tf.lite.TFLiteConverter.from_keras_model(model)
converter.optimizations = [tf.lite.Optimize.DEFAULT]
converter.target_spec.supported_types = [tf.float16]
converter.target_spec.supported_ops = [tf.lite.OpsSet.TFLITE_BUILTINS, tf.lite.OpsSet.SELECT_TF_OPS]
open("stroke_classifier.tflite", "wb").write(converter.convert())
```

### 11.9 Backend: upload endpoint with server-side duration check (FastAPI)
```python
# backend/app/routers/uploads.py
import json, subprocess, uuid, tempfile
from fastapi import APIRouter, UploadFile, HTTPException, Depends
from app.workers.analyze_video import analyze_video_task

router = APIRouter(prefix="/uploads")
MAX_SECONDS = {"clip": 180, "full_match": 1800}       # 3 min / 30 min (1 game to 21)
MAX_BYTES = {"clip": 500 * 1024**2, "full_match": 4 * 1024**3}   # 500 MB / 4 GB

def probe_duration(path: str) -> float:
    out = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "json", path],
        capture_output=True, text=True, check=True,
    )
    return float(json.loads(out.stdout)["format"]["duration"])

@router.post("/video")
async def upload_video(file: UploadFile, kind: str = "clip", match_type: str = "singles",
                       name: str | None = None, user=Depends(get_current_user)):
    if kind not in MAX_SECONDS:
        raise HTTPException(400, "kind must be 'clip' or 'full_match'.")
    if file.content_type not in {"video/mp4", "video/quicktime"}:
        raise HTTPException(415, "Only MP4 or MOV videos are supported.")

    with tempfile.NamedTemporaryFile(suffix=".mp4", delete=False) as tmp:
        size = 0
        while chunk := await file.read(1024 * 1024):
            size += len(chunk)
            if size > MAX_BYTES[kind]:
                raise HTTPException(413, "File too large.")
            tmp.write(chunk)

    duration = probe_duration(tmp.name)
    if duration > MAX_SECONDS[kind]:
        raise HTTPException(422, f"Video is {duration:.0f}s; maximum for {kind} is {MAX_SECONDS[kind]}s.")

    session_id = str(uuid.uuid4())
    video_url = storage.upload(tmp.name, f"videos/{user.id}/{session_id}.mp4")
    db.create_session(id=session_id, user_id=user.id, source="upload", upload_kind=kind,
                      match_type=match_type, name=name,
                      duration_sec=duration, video_url=video_url, status="processing")
    analyze_video_task.delay(session_id)
    return {"session_id": session_id, "status": "processing"}
```
> For production (and **required** for 30-minute full matches), have the app upload **directly to object storage with resumable multipart / tus upload**, then call the API with the object key. This avoids routing multi-GB files through your API server and lets the upload continue after a dropped connection.

### 11.10 Backend: Celery worker skeleton
```python
# backend/app/workers/analyze_video.py
from celery import Celery
from app.services import pose, strokes, shuttle, speed, rally, doubles, improve, push

celery = Celery("shuttlesense", broker="redis://redis:6379/0")

@celery.task(bind=True)
def analyze_video_task(self, session_id: str):
    s = db.get_session(session_id)
    local = storage.download(s.video_url)

    # Stage 1: skip idle breaks (full matches)
    rallies = rally.segment(local, fps=s.fps) if s.upload_kind == "full_match" else None

    # Stage 2: pose (1 player for singles, 2 tracked with ByteTrack for doubles)
    num_players = 2 if s.match_type == "doubles" else 1
    tracks = pose.extract(local, model="heavy", num_players=num_players, segments=rallies,
                          on_progress=lambda p: db.update_stage(session_id, "pose", p))

    detected = strokes.segment_and_classify(tracks, fps=s.fps)

    # Stage 3: shuttle tracking around each impact
    shuttle_track = shuttle.track(local, around=[d.t_impact_ms for d in detected],
                                  on_progress=lambda p: db.update_stage(session_id, "shuttle", p))
    for d in detected:
        d.swing_speed_kmh = speed.swing(tracks, d, s.calibration)
        d.shuttle_speed_kmh = speed.shuttle(shuttle_track, d, s.calibration, s.fps)
        d.speed_is_estimate = s.fps < 120

    # Stage 4: report + AI Improve plan
    db.save_strokes(session_id, detected)
    db.save_summary(session_id, detected)
    if s.match_type == "doubles":
        db.save_doubles_coverage(session_id, doubles.coverage(tracks, s.calibration))
    improve.build_plan(user_id=s.user_id, session_id=session_id, strokes=detected)
    db.update_stage(session_id, "report", 100)
    db.update_session(session_id, status="done")
    push.notify_if_requested(session_id, "Your match report is ready")
```

---

## 12. Development Phases & Timeline

> **Solo developer: use the ~10-week plan in [§0.6](#06-phases) instead.** This table is the full-team reference.

Estimated for a team of **1 mobile dev, 1 ML engineer, 1 backend dev, 1 designer (part-time)**. A solo developer should roughly double these durations.

The UI designs are done (16 Stitch screens), so Phase 0 is shorter. The timeline now covers MVP + v1.1 + v1.2 (about 22 weeks).

| Phase | Weeks | Deliverables |
|---|---|---|
| **0. Discovery & design** ✅ UI done | 1 | Requirements sign-off; Stitch screens converted to a Flutter theme + widget kit (§2.2) |
| **1. Project setup** | 2 | Repos, CI/CD, Flutter skeleton with go_router + 5-tab shell, Docker backend, DB schema (§8), auth (email, Google, Facebook, Apple) |
| **2. Static UI build** | 3–4 | All 16 screens in Flutter with mock data: auth, beginner home, live, upload, processing, report, history, improve, settings |
| **3. Pose prototype** | 4–5 | Live camera + MediaPipe skeleton, FPS badge, framing indicator, Android & iOS |
| **4. Data collection & labelling** | 4–9 (parallel) | 2,000+ labelled stroke clips (incl. variants: jump smash, fast drop), shuttle annotations, doubles footage |
| **5. Stroke classifier v1** | 6–8 | ≥ 85% macro-F1, TFLite on-device, confidence shown in Live |
| **6. Speed module** | 8–10 | Court-corner calibration, height fallback, audio impact assist, swing speed, shuttle speed (EST. badge) |
| **7. Upload pipeline** | 9–12 | Clip (≤ 3 min) + full match (1 game to 21, ≤ 30 min), resumable upload, rally auto-skip, staged progress screen, push notification |
| **8. Reports, history, beginner home** | 11–13 | Timeline with impact markers, speed charts, distribution, 6-week trends, beginner path + form score |
| **— MVP beta** | 14–15 | Closed beta, accuracy validation vs radar gun |
| **9. Improve & share (v1.1)** | 15–17 | Drill library, AI Improve plan, Track with Live Cam, share link to coach, highlight reel |
| **10. Coach tools (v1.1)** | 16–18 | Roster, review queue, video annotation, assign drills |
| **11. Doubles & club (v1.2)** | 18–20 | Add player, ByteTrack 2-player ID, rotation & coverage, club hub, verified leaderboard |
| **12. Optimisation & QA** | 20–21 | Quantisation, thermal tuning, low-end devices, full regression |
| **13. Launch** | 22 | Store listings, privacy policy, monitoring dashboards |

```
Week:       1  2  3  4  5  6  7  8  9 10 11 12 13 14 15 16 17 18 19 20 21 22
Design/UI   ██
Setup          ██
Static UI         ██ ██
Pose                 ██ ██
Data                 ██ ██ ██ ██ ██ ██
Strokes                    ██ ██ ██
Speed                            ██ ██ ██
Upload                              ██ ██ ██ ██
Reports                                   ██ ██ ██
MVP beta                                           ██ ██
Improve                                               ██ ██ ██
Coach                                                    ██ ██ ██
Doubles/Club                                                   ██ ██ ██
Optimise/QA                                                          ██ ██
Launch                                                                     ██
```

---

## 13. Progress Tracker

Legend: `[ ]` not started · `[~]` in progress · `[x]` done

> The solo MVP tracker is in [§0.8](#08-progress-tracker-solo). The phases below are the full-product checklist.

### Phase 0: Discovery & design
- [ ] Define stroke classes and acceptance criteria
- [ ] Interview 5+ players/coaches about must-have metrics
- [x] Camera placement guide (side view at net 1.5 m, back view 3 m behind): designed in Settings & Camera Guide
- [x] UI designs: 16 screens in Stitch
- [x] App name and branding: **ShuttleSense AI**, "See every swing. Measure every smash."
- [ ] Convert Stitch colours/fonts into Flutter `ThemeData` (light + dark)

### Phase 1: Setup
- [ ] GitHub repo (monorepo: `app/`, `backend/`, `ml/`, `design/`)
- [ ] Flutter project with flavours (dev/staging/prod)
- [ ] go_router with 5-tab ShellRoute (Live, Upload, Report, Improve, History)
- [ ] GitHub Actions: lint, test, build APK/IPA
- [ ] Docker Compose: Postgres, Redis, MinIO
- [ ] Alembic migrations for schema in §8
- [ ] Auth: email/password, reset password, Google, Facebook, Apple

### Phase 2: Static UI build (mock data)
- [ ] Shared widgets: bottom nav, speed card, stroke tile, EST. badge, segmented toggles
- [ ] Sign In & Player Setup, Reset Password
- [ ] Beginner Guided Home
- [ ] Live Camera Analysis + Save sheet
- [ ] Video Upload & Calibration, Match Processing Progress
- [ ] Session Report & Timeline, Share & Export
- [ ] History & Progress, Strength & Skill Training, Settings & Camera Guide
- [ ] Coach Roster, Coach Annotation, Doubles Analysis, Add Player, Club Hub

### Phase 3: Pose prototype
- [ ] CameraX preview + ImageAnalysis (Android)
- [ ] AVFoundation capture (iOS)
- [ ] MediaPipe Pose Landmarker (lite) running on GPU
- [ ] EventChannel streaming landmarks to Flutter
- [ ] Skeleton overlay painter
- [ ] Live FPS badge + "Framing Optimal" indicator
- [ ] Benchmark FPS on low/mid/high-end phones

### Phase 4: Data
- [ ] Record sessions with 10+ players (both handedness, multiple angles, singles + doubles)
- [ ] Label in CVAT / Label Studio
- [ ] Landmark extraction script (`extract_landmarks.py`)
- [ ] Train/val/test split by **player** (avoid data leakage)

### Phase 5: Stroke classifier
- [ ] Baseline (Random Forest on hand-crafted features)
- [ ] LSTM/TCN model
- [ ] Confusion matrix review (drop vs clear is usually the hardest pair)
- [ ] Export TFLite + on-device inference
- [ ] Smoothing / debouncing of live predictions

### Phase 6: Speed
- [ ] Court-corner calibration UI + homography (singles 13.40 × 5.18 m / doubles 13.40 × 6.10 m)
- [ ] Height-based fallback calibration (player heights in Settings)
- [ ] Impact detection (wrist velocity peak + audio impact assist)
- [ ] km/h ↔ mph unit setting
- [ ] Shuttle detector (TrackNet / YOLO-nano) for upload mode
- [ ] Validate against a radar gun or high-speed reference footage

### Phase 7: Upload
- [ ] Video picker; validation: clip ≤ 3 min, full match ≤ 30 min (1 game to 21)
- [ ] Match type: Singles / Doubles / Drill; session name
- [ ] In-app trimming
- [ ] Resumable upload (tus / multipart) direct to storage
- [ ] Rally auto-skip of idle breaks
- [ ] Rally counter + final score entry for the single game to 21 (score validation: win by 2, max 30–29)
- [ ] Celery worker with per-stage progress (upload, pose, shuttle, report) + ETA
- [ ] "Notify me when ready" push + Preview Partial Report
- [ ] Server-side duration and size validation

### Phase 8: Reports, history, beginner home
- [ ] Session summary cards (strokes, max smash, avg swing)
- [ ] Video player with impact markers; tap stroke → seek to impact
- [ ] Timeline with filter chips; Speed Charts tab
- [ ] Stroke distribution chart
- [ ] History: 6-week peak smash trend, filters All / Live / 120+ FPS
- [ ] Beginner path: weekly focus, form score, weekly goal, strokes to unlock

### Phase 9: Improve & share (v1.1)
- [ ] Drill library (skill + strength) with demo videos
- [ ] Weakness detection (impact elbow angle, split-step recovery, …)
- [ ] 2-week plan generator + "Rebuild Plan from Latest Session"
- [ ] "Track with Live Cam" rep counting
- [ ] Expiring share link to coach
- [ ] Highlight reel (top 5 smashes) with FFmpegKit

### Phase 10: Coach tools (v1.1)
- [ ] Coach-athlete invites, squads (Junior Squad, Club Elite)
- [ ] Needs Review queue + squad averages
- [ ] Timeline annotations with tags; Send to athlete
- [ ] Assign drills to selected athletes

### Phase 11: Doubles & club (v1.2)
- [ ] Add Player Profile (partner / squad athlete)
- [ ] 2-player pose + ByteTrack ID lock
- [ ] Per-player stats, rotation & coverage
- [ ] Clubs, membership, benchmarks vs club average
- [ ] Monthly smash leaderboard (120+ FPS verified only)

### Phase 12–13: Optimise, QA, launch
- [ ] INT8/FP16 quantisation; target < 40 ms total per frame
- [ ] Thermal throttling test (20-min continuous recording)
- [ ] Crashlytics + analytics events
- [ ] Privacy policy, data deletion flow
- [ ] Play Store and App Store submission

---

## 14. Testing Strategy

| Type | Tools | What to test |
|---|---|---|
| Unit tests | `flutter_test`, `pytest` | Speed maths, normalisation, validators |
| Widget tests | `flutter_test` | Overlay rendering, report screens |
| Integration tests | `integration_test`, Patrol | Record → analyse → report flow |
| Backend API tests | `pytest` + `httpx` | Upload limits, auth, job lifecycle |
| ML evaluation | scikit-learn metrics | Per-class precision/recall/F1 on unseen players |
| Speed accuracy | Radar gun / 240 FPS ground truth | Mean absolute error in km/h |
| Device matrix | Firebase Test Lab, real devices | Low-end Android, iPhone, different camera FPS |
| Performance | Android Profiler, Xcode Instruments | FPS, memory, battery, heat |

---

## 15. Performance Targets (KPIs)

| Metric | Target (MVP) |
|---|---|
| Live overlay frame rate | ≥ 24 FPS mid-range, ≥ 30 FPS flagship |
| End-to-end live latency | < 100 ms |
| Stroke classification macro-F1 | ≥ 85% (unseen players) |
| Swing speed error | ≤ 10% vs reference |
| Shuttle speed error (240 FPS upload) | ≤ 15% vs radar |
| 3-min clip processing time (cloud) | < 1 minute |
| 30-min full match (1 game) processing time (cloud GPU, after upload) | < 3 minutes (the UI ETA is calculated from video length and active-rally time, not fixed) |
| Doubles ID-switch rate | < 1 per 5 min of rallies |
| Crash-free sessions | ≥ 99.5% |
| App size | < 80 MB |

---

## 16. Risks & Mitigations

| Risk | Impact | Mitigation |
|---|---|---|
| Shuttle too fast/small at 30 FPS | Inaccurate shuttle speed | Label as estimate in live mode; encourage 120/240 FPS slow-mo uploads |
| Poor camera angle / lighting | Bad pose detection | Onboarding camera guide, live "framing quality" indicator |
| Multiple people in frame (doubles, spectators) | Wrong player tracked | Let the user tap the player to track; track the largest/closest person |
| Racket not detected by pose model | Swing speed from wrist only | Document as wrist speed; later add racket-head detection |
| Phone overheating in long sessions | FPS drop, crashes | Lite model, frame skipping, thermal API monitoring |
| Insufficient labelled data | Low accuracy | Partner with clubs/academies, active learning, augmentation |
| Dataset licensing | Legal issues | Use only data with commercial-use licences, or own recordings |
| Cloud GPU cost | High bills (full matches are the most expensive jobs) | Auto-skip idle breaks, process on-device when possible, auto-scale to zero, monthly full-match quota per free user |
| Large uploads fail on mobile data | Users give up | Resumable upload, Wi-Fi-only option, compress to 1080p before upload |
| Leaderboard cheating | Unfair rankings | Only server-processed 120+ FPS uploads count; flag outliers above realistic limits |
| Coach sees athlete data without consent | Privacy breach | Athlete must accept the coach invite; share links expire |

---

## 17. Privacy, Security & Compliance

- **On-device first:** live analysis never leaves the phone unless the user saves or uploads.
- **Consent:** explicit permission prompts for camera, microphone and gallery; explain why.
- **Encryption:** HTTPS/TLS in transit; encrypted storage at rest (S3/R2 server-side encryption).
- **Access control:** signed, expiring URLs for videos; row-level security (Supabase) so users only see their own data.
- **Data rights:** in-app "Delete my account and data"; configurable auto-delete of raw videos after N days.
- **Minors:** if junior players are recorded, require parent/guardian consent.
- **Regulations:** follow the laws where you launch, for example Malaysia's **PDPA**, the EU's **GDPR**, plus Apple App Store and Google Play data-safety disclosures.

---

## 18. Future Roadmap

Coach tools, share/highlight reels, doubles tracking and the AI Improve plan are now part of v1.1–v1.2 (see §2). Later:

| Version | Features |
|---|---|
| v1.3 | Footwork heatmap on court, shot placement map |
| v1.4 | Technique scoring vs pro reference motion (dynamic time warping) |
| v2.0 | Smartwatch / racket IMU sensor fusion for precise swing speed |
| v2.1 | LLM-written coaching feedback on top of the rule-based Improve plan |
| v2.2 | Inter-club tournaments and challenges in Club Hub |

---

*End of document. Update the Progress Tracker (§13) weekly during stand-ups.*
