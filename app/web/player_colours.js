// The colours of a person's hair, shirt, shorts, shins, shoes and upper arms
// (a sleeve or bare skin). Dart uses them to tell the followed player from
// everyone else (lib/domain/player_look.dart).

const PARTS = 6;
export const FLOATS_PER_LOOK = PARTS * 3;

// The picture is shrunk to this many pixels before its colours are read.
// Enough for a shin, and quick.
const READ_PIXELS = 256;
// Less visible joints are a guess, so their colour would be someone else's.
const MIN_VISIBILITY = 0.5;

// MediaPipe landmark numbers.
const LEFT_EAR = 7, RIGHT_EAR = 8;
const LEFT_SHOULDER = 11, RIGHT_SHOULDER = 12;
const LEFT_ELBOW = 13, RIGHT_ELBOW = 14;
const LEFT_HIP = 23, RIGHT_HIP = 24;
const LEFT_KNEE = 25, RIGHT_KNEE = 26;
const LEFT_ANKLE = 27, RIGHT_ANKLE = 28;
const LEFT_HEEL = 29, RIGHT_HEEL = 30;
const LEFT_TOE = 31, RIGHT_TOE = 32;

const canvas = document.createElement('canvas');
const context = canvas.getContext('2d', { willReadFrequently: true });

const between = (a, b, t) => ({
  x: a.x + (b.x - a.x) * t,
  y: a.y + (b.y - a.y) * t,
});

/**
 * Where to look for each body part. A part with a hidden joint has no points.
 * @returns {{x: number, y: number}[][]} points per part, in picture units
 */
function partPoints(pose, aspectRatio) {
  const seen = (...joints) =>
    joints.every((j) => pose[j].visibility >= MIN_VISIBILITY);
  const along = (a, b, steps) =>
    seen(a, b) ? steps.map((t) => between(pose[a], pose[b], t)) : [];

  const hair = [];
  if (seen(LEFT_SHOULDER, RIGHT_SHOULDER)) {
    const head = between(pose[LEFT_EAR], pose[RIGHT_EAR], 0.5);
    const neck = between(pose[LEFT_SHOULDER], pose[RIGHT_SHOULDER], 0.5);
    const unit = neck.y - head.y;
    for (const [dx, dy] of [[0, 0], [0, 0.25], [-0.15, 0.15], [0.15, 0.15]]) {
      hair.push({
        x: head.x + (dx * unit) / aspectRatio,
        y: head.y - dy * unit,
      });
    }
  }

  const shirt = [];
  if (seen(LEFT_SHOULDER, RIGHT_SHOULDER, LEFT_HIP, RIGHT_HIP)) {
    for (const across of [0.25, 0.5, 0.75]) {
      const top = between(pose[LEFT_SHOULDER], pose[RIGHT_SHOULDER], across);
      const bottom = between(pose[LEFT_HIP], pose[RIGHT_HIP], across);
      for (const down of [0.2, 0.4, 0.6, 0.8]) {
        shirt.push(between(top, bottom, down));
      }
    }
  }

  const sleeve = [0.15, 0.3, 0.45];
  const thigh = [0.2, 0.35, 0.5];
  const shin = [0.2, 0.4, 0.6, 0.8];
  const foot = [0.2, 0.5, 0.8];
  return [
    hair,
    shirt,
    [
      ...along(LEFT_HIP, LEFT_KNEE, thigh),
      ...along(RIGHT_HIP, RIGHT_KNEE, thigh),
    ],
    [
      ...along(LEFT_KNEE, LEFT_ANKLE, shin),
      ...along(RIGHT_KNEE, RIGHT_ANKLE, shin),
    ],
    [
      ...along(LEFT_HEEL, LEFT_TOE, foot),
      ...along(RIGHT_HEEL, RIGHT_TOE, foot),
    ],
    [
      ...along(LEFT_SHOULDER, LEFT_ELBOW, sleeve),
      ...along(RIGHT_SHOULDER, RIGHT_ELBOW, sleeve),
    ],
  ];
}

function median(values) {
  const sorted = [...values].sort((a, b) => a - b);
  return sorted[sorted.length >> 1];
}

/**
 * Reads the colours of every pose, as PARTS × (r, g, b) from 0 to 255, or -1
 * for a part that can't be seen.
 * @param {HTMLVideoElement} video
 * @param {{x: number, y: number, z: number, visibility: number}[][]} poses
 *   landmarks relative to the whole picture
 * @param {{left: number, top: number, width: number, height: number}} box
 *   the part of the video the poses are in, in video pixels
 * @returns {number[][]}
 */
export function readColours(video, poses, box) {
  if (poses.length === 0) return [];
  const scale = READ_PIXELS / Math.max(box.width, box.height);
  const width = Math.max(1, Math.round(box.width * scale));
  const height = Math.max(1, Math.round(box.height * scale));
  if (canvas.width !== width || canvas.height !== height) {
    canvas.width = width;
    canvas.height = height;
  }
  context.clearRect(0, 0, width, height);
  context.drawImage(
    video, box.left, box.top, box.width, box.height, 0, 0, width, height);
  const pixels = context.getImageData(0, 0, width, height).data;

  const colourAt = (point) => {
    const x = Math.round((point.x * video.videoWidth - box.left) * scale);
    const y = Math.round((point.y * video.videoHeight - box.top) * scale);
    if (x < 0 || y < 0 || x >= width || y >= height) return null;
    const i = (y * width + x) * 4;
    // Outside the video the canvas stays transparent.
    return pixels[i + 3] === 0 ? null : pixels.slice(i, i + 3);
  };

  const aspectRatio = video.videoWidth / video.videoHeight;
  return poses.map((pose) =>
    partPoints(pose, aspectRatio).flatMap((points) => {
      const colours = points.map(colourAt).filter(Boolean);
      if (colours.length === 0) return [-1, -1, -1];
      return [0, 1, 2].map((c) => median(colours.map((rgb) => rgb[c])));
    }),
  );
}
