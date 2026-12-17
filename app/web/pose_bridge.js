// ShuttleSense web pose bridge (plan §0.3, phase S2).
//
// Runs MediaPipe Tasks Vision Pose Landmarker on a <video> element fed by
// the webcam or a local video file. Dart talks to it through
// `window.shuttlePose` (lib/services/pose/web_pose_source.dart).
//
// Contract: functions never reject. Async ones resolve to null on success or
// to an error code string ('denied', 'notfound', 'busy', 'model', 'file',
// or 'error'), which Dart turns into a user-facing message. Details of
// unexpected errors are logged to the console only.
//
// Video never leaves the browser: frames go straight from the <video>
// element into the WebAssembly model.
//
// TODO(S8): self-host the bundle, wasm and model in web/ so the app works
// offline and doesn't load code from a CDN at runtime.

import { FLOATS_PER_LOOK, readColours } from './player_colours.js';

const VISION_VERSION = '1.3.0';
const VISION_BASE =
  `https://cdn.jsdelivr.net/npm/@mediapipe/tasks-vision@${VISION_VERSION}`;
const MODEL_URL =
  'https://storage.googleapis.com/mediapipe-models/pose_landmarker/' +
  'pose_landmarker_lite/float16/1/pose_landmarker_lite.task';

// Detect a few people so Dart can pick the player; partners, opponents and
// players on other courts are often in frame too.
const MAX_POSES = 3;
// The area around the player is drawn this big (pixels) for the model.
const AREA_PIXELS = 384;
const LANDMARKS = 33;
// Per pose: 33 × (x, y, z, visibility) image landmarks, then
// 33 × (x, y, z) world landmarks in metres, then the colours of 6 body parts
// (-1 when not read).
const FLOATS_PER_POSE = LANDMARKS * 4 + LANDMARKS * 3 + FLOATS_PER_LOOK;

// Two landmarkers (S3 web FPS fix, lib/domain/player_follower.dart):
// `search` looks for MAX_POSES people so Dart can pick the player, and
// `track` follows one. MediaPipe re-runs its slow person detector on every
// frame where it finds fewer people than numPoses, so tracking one player
// with `track` roughly halves the time per frame. Two instances, because
// setOptions({numPoses}) rebuilds the graph and stalls for ~0.5 s.
let landmarkerPromise = null;

function loadLandmarker() {
  if (!landmarkerPromise) {
    landmarkerPromise = (async () => {
      const vision = await import(`${VISION_BASE}/vision_bundle.mjs`);
      const fileset = await vision.FilesetResolver.forVisionTasks(
        `${VISION_BASE}/wasm`,
      );
      const response = await fetch(MODEL_URL);
      if (!response.ok) throw new Error(`Model download: ${response.status}`);
      // Downloaded once, shared by both landmarkers.
      const model = new Uint8Array(await response.arrayBuffer());
      const create = (delegate, numPoses) =>
        vision.PoseLandmarker.createFromOptions(fileset, {
          baseOptions: { modelAssetBuffer: model, delegate },
          runningMode: 'VIDEO',
          numPoses,
        });
      // Built in parallel; if one fails, close the other so a failed GPU
      // attempt doesn't leak its context before the CPU retry.
      const createBoth = async (delegate) => {
        const [search, track] = await Promise.allSettled([
          create(delegate, MAX_POSES),
          create(delegate, 1),
        ]);
        if (search.status === 'fulfilled' && track.status === 'fulfilled') {
          return { search: search.value, track: track.value };
        }
        for (const made of [search, track]) {
          if (made.status === 'fulfilled') made.value.close();
        }
        throw search.status === 'rejected' ? search.reason : track.reason;
      };
      try {
        return await createBoth('GPU');
      } catch (gpuError) {
        console.warn('Pose GPU delegate failed, using CPU', gpuError);
        return await createBoth('CPU');
      }
    })();
    // Let a later call retry after a network failure.
    landmarkerPromise.catch(() => {
      landmarkerPromise = null;
    });
  }
  return landmarkerPromise;
}

// Per-video state: the active stream, object URL and frame loop.
const state = new WeakMap();

function videoState(video) {
  let s = state.get(video);
  if (!s) {
    s = { stream: null, loopToken: 0, isFile: false, several: true, area: null };
    state.set(video, s);
  }
  return s;
}

function cameraErrorCode(e) {
  switch (e && e.name) {
    case 'NotAllowedError':
    case 'SecurityError':
      return 'denied';
    case 'NotFoundError':
    case 'OverconstrainedError':
      return 'notfound';
    case 'NotReadableError':
    case 'AbortError':
      return 'busy';
    default:
      console.warn('Camera failed to start', e);
      return 'error';
  }
}

function stopVideo(video) {
  const s = videoState(video);
  s.loopToken++;
  if (s.stream) {
    s.stream.getTracks().forEach((t) => t.stop());
    s.stream = null;
  }
  video.pause();
  video.srcObject = null;
  video.removeAttribute('src');
  video.load();
}

async function ensureModel() {
  try {
    await loadLandmarker();
    return null;
  } catch (e) {
    console.error('Pose model failed to load', e);
    return 'model';
  }
}

window.shuttlePose = {
  createVideo() {
    const video = document.createElement('video');
    video.muted = true;
    video.playsInline = true;
    video.setAttribute('playsinline', '');
    Object.assign(video.style, {
      width: '100%',
      height: '100%',
      // Dart sizes the box to the video's aspect ratio, so 'fill' doesn't
      // distort and the skeleton lines up with the picture.
      objectFit: 'fill',
      backgroundColor: 'black',
      pointerEvents: 'none',
    });
    return video;
  },

  async startCamera(video, mirror) {
    stopVideo(video);
    const modelError = await ensureModel();
    if (modelError) return modelError;
    if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) {
      return 'notfound';
    }
    try {
      const stream = await navigator.mediaDevices.getUserMedia({
        audio: false,
        video: {
          facingMode: mirror ? 'user' : 'environment',
          width: { ideal: 640 },
          height: { ideal: 480 },
          // Ideal, not required: a slower webcam still opens.
          frameRate: { ideal: 60 },
        },
      });
      const s = videoState(video);
      s.stream = stream;
      s.isFile = false;
      video.loop = false;
      video.style.transform = mirror ? 'scaleX(-1)' : 'none';
      video.srcObject = stream;
      await video.play();
      return null;
    } catch (e) {
      stopVideo(video);
      return cameraErrorCode(e);
    }
  },

  // Must be called straight from a tap (the browser only opens the file
  // dialog during a user gesture). Resolves to {url, name} or null.
  pickVideoFile() {
    return new Promise((resolve) => {
      const input = document.createElement('input');
      input.type = 'file';
      input.accept = 'video/*';
      input.style.display = 'none';
      // Attached so it isn't garbage-collected while the dialog is open.
      document.body.appendChild(input);
      const finish = (result) => {
        input.remove();
        resolve(result);
      };
      input.addEventListener('change', () => {
        const file = input.files && input.files[0];
        finish(file ? { url: URL.createObjectURL(file), name: file.name } : null);
      });
      input.addEventListener('cancel', () => finish(null));
      input.click();
    });
  },

  async startFile(video, url) {
    stopVideo(video);
    const modelError = await ensureModel();
    if (modelError) return modelError;
    try {
      videoState(video).isFile = true;
      video.style.transform = 'none';
      video.loop = true;
      video.src = url;
      await video.play();
      return null;
    } catch (e) {
      console.error('Video file failed to play', e);
      stopVideo(video);
      return 'file';
    }
  },

  // Calls onResult(Float32Array data, clockMs, mediaTimeSec) for every new
  // video frame until stop(). data = [poseCount, ...FLOATS_PER_POSE per
  // pose]. mediaTimeSec is the file's own position, or -1 for a camera.
  startLoop(video, onResult) {
    const s = videoState(video);
    const token = ++s.loopToken;
    const useFrameCallback = 'requestVideoFrameCallback' in video;
    const schedule = () =>
      useFrameCallback
        ? video.requestVideoFrameCallback(step)
        : requestAnimationFrame(step);
    let lastTime = -1;
    const step = async (_now, metadata) => {
      if (s.loopToken !== token) return;
      const landmarkers = await loadLandmarker().catch(() => null);
      if (s.loopToken !== token) return;
      const landmarker =
        landmarkers && (s.several ? landmarkers.search : landmarkers.track);
      if (landmarker && video.readyState >= 2 && video.currentTime !== lastTime) {
        lastTime = video.currentTime;
        // MediaPipe VIDEO mode needs timestamps that only increase, so it
        // gets the clock; Dart gets the media time for files.
        const now = performance.now();
        const mediaTime = s.isFile
          ? (metadata && metadata.mediaTime) ?? video.currentTime
          : -1;
        try {
          const data = detect(landmarker, video, s.area, s.several, now);
          onResult(data, now, mediaTime);
        } catch (e) {
          console.error('Pose detection failed', e);
        }
      }
      schedule();
    };
    schedule();
  },

  // What the model sees from the next frame on: a square around (x, y) with
  // sides of `size`, all in picture heights, or everything when size is 0.
  // `several` looks for MAX_POSES people instead of one, and reads their
  // colours (slower).
  lookAt(video, several, x, y, size) {
    const s = videoState(video);
    s.several = several;
    s.area = size > 0 ? { x, y, size } : null;
  },

  // Pauses or continues a video file; a camera keeps running.
  setPaused(video, paused) {
    if (!videoState(video).isFile) return;
    if (paused) {
      video.pause();
    } else {
      video.play().catch((e) => console.warn('Video did not continue', e));
    }
  },

  stop(video) {
    stopVideo(video);
  },

  // Frees a picked file's memory once it's no longer used.
  revoke(url) {
    if (url) URL.revokeObjectURL(url);
  },

  // Width ÷ height of the current video, or 0 before it has loaded.
  aspectRatio(video) {
    return video.videoWidth && video.videoHeight
      ? video.videoWidth / video.videoHeight
      : 0;
  },
};

const areaCanvas = document.createElement('canvas');
areaCanvas.width = areaCanvas.height = AREA_PIXELS;
const areaContext = areaCanvas.getContext('2d');

// Finds poses in `area` of the video (all of it when null). Landmarks always
// come back relative to the whole picture.
function detect(landmarker, video, area, withColours, now) {
  const width = video.videoWidth;
  const height = video.videoHeight;
  const finish = (poses, world, box) =>
    encode(poses, world || [], withColours ? readColours(video, poses, box) : []);
  if (!area) {
    const result = landmarker.detectForVideo(video, now);
    return finish(result.landmarks || [], result.worldLandmarks,
      { left: 0, top: 0, width, height });
  }
  const side = area.size * height;
  const left = area.x * height - side / 2;
  const top = area.y * height - side / 2;
  // Clear first: the area may stick out of the picture.
  areaContext.fillRect(0, 0, AREA_PIXELS, AREA_PIXELS);
  areaContext.drawImage(
    video, left, top, side, side, 0, 0, AREA_PIXELS, AREA_PIXELS);
  const result = landmarker.detectForVideo(areaCanvas, now);
  const poses = (result.landmarks || []).map((pose) =>
    pose.map((lm) => ({
      x: (left + lm.x * side) / width,
      y: (top + lm.y * side) / height,
      // z uses the same scale as x.
      z: (lm.z * side) / width,
      visibility: lm.visibility,
    })),
  );
  return finish(poses, result.worldLandmarks,
    { left, top, width: side, height: side });
}

function encode(poses, world, looks) {
  const out = new Float32Array(1 + poses.length * FLOATS_PER_POSE);
  out[0] = poses.length;
  let i = 1;
  poses.forEach((pose, p) => {
    for (let k = 0; k < LANDMARKS; k++) {
      const lm = pose[k] || { x: 0, y: 0, z: 0, visibility: 0 };
      out[i++] = lm.x;
      out[i++] = lm.y;
      out[i++] = lm.z;
      out[i++] = lm.visibility ?? 0;
    }
    const w = world[p] || [];
    for (let k = 0; k < LANDMARKS; k++) {
      const lm = w[k] || { x: 0, y: 0, z: 0 };
      out[i++] = lm.x;
      out[i++] = lm.y;
      out[i++] = lm.z;
    }
    const look = looks[p];
    for (let k = 0; k < FLOATS_PER_LOOK; k++) out[i++] = look ? look[k] : -1;
  });
  return out;
}
