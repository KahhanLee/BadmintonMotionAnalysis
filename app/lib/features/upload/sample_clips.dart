/// A video picked for upload. S1 offers sample clips; S6 uses a real file
/// picker and reads length/FPS from the file.
class PickedClip {
  const PickedClip({
    required this.fileName,
    required this.length,
    required this.fps,
    this.sessionId,
  });

  final String fileName;
  final Duration length;
  final int fps;

  /// The fixture session this sample "turns into" after processing.
  final String? sessionId;
}

/// Samples that cover each upload rule: a normal clip, a 240 FPS clip, a
/// low-FPS phone clip (estimate hint) and a full game (too long for the MVP).
const sampleClips = <PickedClip>[
  PickedClip(
    fileName: 'evening_sparring_120fps.mp4',
    length: Duration(minutes: 2, seconds: 42),
    fps: 120,
    sessionId: 'evening-club-sparring',
  ),
  PickedClip(
    fileName: 'smash_drill_240fps.mp4',
    length: Duration(minutes: 2, seconds: 58),
    fps: 240,
    sessionId: 'coach-smash-drill',
  ),
  PickedClip(
    fileName: 'phone_clip_30fps.mp4',
    length: Duration(seconds: 48),
    fps: 30,
    sessionId: 'singles-footwork-clears',
  ),
  PickedClip(
    fileName: 'club_game1_21pts_120fps.mp4',
    length: Duration(minutes: 18, seconds: 42),
    fps: 120,
  ),
];

/// S1 processing "job": which session the processing screen leads to.
String jobIdFor(PickedClip clip) => 'job-${clip.sessionId ?? 'unknown'}';

String? sessionIdForJob(String jobId) =>
    jobId.startsWith('job-') ? jobId.substring(4) : null;
