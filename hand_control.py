"""
Hand Control - for Mac (Intel and Apple Silicon), Windows and Linux
Control videos, music and slides with hand gestures in front of your webcam.

  Open palm        -> Space        (play / pause, one press per gesture)
  Thumbs up        -> volume up    (repeats while held)
  Thumbs down      -> volume down  (repeats while held)
  Point right      -> Right arrow  (skip forward, slow repeat while held)
  Point left       -> Left arrow   (skip back, slow repeat while held)

In the camera window: P = pause, Q or Esc = quit.
Run:  python3 hand_control.py            (add --dry-run to test without pressing keys)

Everything runs on your computer. The only internet use is a one-time ~8 MB
download of Google's MediaPipe hand model on first run.
"""
import argparse
import ctypes
import ctypes.util
import math
import platform
import shutil
import subprocess
import time
import urllib.request
from pathlib import Path

import cv2
import numpy as np
import mediapipe as mp
from mediapipe.tasks.python import BaseOptions, vision

APP_DIR = Path(__file__).resolve().parent
MODEL_URL = ("https://storage.googleapis.com/mediapipe-models/hand_landmarker/"
             "hand_landmarker/float16/latest/hand_landmarker.task")
MODEL_PATH = APP_DIR / "hand_landmarker.task"
LOG_PATH = APP_DIR / "log.txt"
SYSTEM = platform.system()   # "Darwin" (Mac), "Windows" or "Linux"

# Tuning
HOLD_S = 0.5             # hold a gesture this long before it fires
VOLUME_REPEAT_S = 0.25   # repeat speed for volume while held
ARROW_REPEAT_S = 0.8     # repeat speed for arrows while held
RELEASE_S = 0.3          # gesture must be gone this long to reset
CONE_DEG = 40            # how far from straight up/down/left/right still counts
CURLED_BELOW = 130       # finger joint angle (deg) below this = curled
STRAIGHT_ABOVE = 150     # finger joint angle (deg) above this = straight
PALM_STRAIGHT_ABOVE = 140  # looser "straight" just for the open palm
VOLUME_STEP = 6          # percent per step

WRIST = 0
FINGERS = {"index": (5, 6, 7, 8), "middle": (9, 10, 11, 12),
           "ring": (13, 14, 15, 16), "pinky": (17, 18, 19, 20)}
BONES = [(0, 1), (1, 2), (2, 3), (3, 4), (0, 5), (5, 6), (6, 7), (7, 8),
         (5, 9), (9, 10), (10, 11), (11, 12), (9, 13), (13, 14), (14, 15),
         (15, 16), (13, 17), (17, 18), (18, 19), (19, 20), (0, 17)]


def log(msg):
    line = time.strftime("%Y-%m-%d %H:%M:%S ") + msg
    print(line)
    try:
        with open(LOG_PATH, "a") as f:
            f.write(line + "\n")
    except OSError:
        pass


def angle(a, b, c):
    v1, v2 = a - b, c - b
    cos = np.dot(v1, v2) / (np.linalg.norm(v1) * np.linalg.norm(v2) + 1e-9)
    return math.degrees(math.acos(float(np.clip(cos, -1, 1))))


def direction(vec):
    """'RIGHT'/'UP'/'LEFT'/'DOWN' for an image vector, None if diagonal."""
    ang = math.degrees(math.atan2(-vec[1], vec[0])) % 360
    for name, centre in (("RIGHT", 0), ("UP", 90), ("LEFT", 180), ("DOWN", 270), ("RIGHT", 360)):
        if abs(ang - centre) <= CONE_DEG:
            return name
    return None


def finger_bend(world, f):
    mcp, pip, dip, tip = FINGERS[f]
    return min(angle(world[mcp], world[pip], world[dip]),
               angle(world[pip], world[dip], world[tip]))


def finger_open(world, f, bend):
    """Finger counts as open if it's fairly straight OR its tip is clearly
    farther from the wrist than its middle joint."""
    mcp, pip, dip, tip = FINGERS[f]
    far = np.linalg.norm(world[tip] - world[WRIST]) > 1.25 * np.linalg.norm(world[pip] - world[WRIST])
    return bend > PALM_STRAIGHT_ABOVE or (bend > CURLED_BELOW and far)


def classify(px, world):
    bends = {f: finger_bend(world, f) for f in FINGERS}

    # Open palm: at least 3 of the 4 fingers open (loose check, the hand is
    # often tilted so joint angles alone under-read straight fingers)
    if sum(finger_open(world, f, bends[f]) for f in FINGERS) >= 3:
        return "OPEN_PALM"

    others_curled = all(bends[f] < CURLED_BELOW for f in ("middle", "ring", "pinky"))
    if not others_curled:
        return None

    # Thumbs up / down: index curled too, thumb sticking out
    thumb_out = (np.linalg.norm(world[4] - world[17]) >
                 1.2 * np.linalg.norm(world[3] - world[17]))
    if bends["index"] < CURLED_BELOW and thumb_out:
        d = direction(px[4] - px[2])
        if d == "UP":
            return "THUMB_UP"
        if d == "DOWN":
            return "THUMB_DOWN"
        return None

    # Pointing: index straight
    if bends["index"] > STRAIGHT_ABOVE:
        d = direction(px[8] - px[5])
        if d == "RIGHT":
            return "POINT_RIGHT"
        if d == "LEFT":
            return "POINT_LEFT"
    return None


GESTURES = {  # gesture -> (action, repeat seconds or None)
    "OPEN_PALM": ("PLAY/PAUSE (SPACE)", None),
    "THUMB_UP": ("VOLUME UP", VOLUME_REPEAT_S),
    "THUMB_DOWN": ("VOLUME DOWN", VOLUME_REPEAT_S),
    "POINT_RIGHT": ("RIGHT ARROW", ARROW_REPEAT_S),
    "POINT_LEFT": ("LEFT ARROW", ARROW_REPEAT_S),
}


class Trigger:
    """Per-frame gestures -> actions (hold first, then optional repeat)."""
    def __init__(self):
        self.gesture, self.since, self.last_seen, self.next_fire = None, 0, 0, None

    def update(self, g, now):
        if g is None:
            if self.gesture and now - self.last_seen > RELEASE_S:
                self.gesture = None
            return None
        self.last_seen = now
        if g != self.gesture:
            self.gesture, self.since, self.next_fire = g, now, now + HOLD_S
            return None
        if self.next_fire is not None and now >= self.next_fire:
            action, repeat = GESTURES[g]
            self.next_fire = now + repeat if repeat else None
            return action
        return None

    def progress(self, now):
        if not self.gesture or self.next_fire is None:
            return 0.0
        return min(1.0, (now - self.since) / HOLD_S)


def accessibility_ok():
    """True if macOS lets this app press keys (Accessibility permission)."""
    if SYSTEM != "Darwin":
        return True
    try:
        lib = ctypes.cdll.LoadLibrary(ctypes.util.find_library("ApplicationServices"))
        lib.AXIsProcessTrusted.restype = ctypes.c_bool
        return bool(lib.AXIsProcessTrusted())
    except Exception:
        return True  # can't tell, assume yes


def make_presser(dry_run):
    if dry_run:
        return lambda action: None
    from pynput.keyboard import Controller, Key
    kb = Controller()
    keys = {"RIGHT ARROW": Key.right, "LEFT ARROW": Key.left, "PLAY/PAUSE (SPACE)": Key.space,
            "VOLUME UP": Key.media_volume_up, "VOLUME DOWN": Key.media_volume_down}
    has_pactl = SYSTEM == "Linux" and shutil.which("pactl")

    def tap(key):
        kb.press(key)
        kb.release(key)

    def press(action):
        if action in ("VOLUME UP", "VOLUME DOWN"):
            sign = "+" if action == "VOLUME UP" else "-"
            if SYSTEM == "Darwin":
                subprocess.Popen(["osascript", "-e",
                                  f"set volume output volume ((output volume of (get volume settings)) {sign} {VOLUME_STEP})"])
            elif has_pactl:
                subprocess.Popen(["pactl", "set-sink-volume", "@DEFAULT_SINK@", f"{sign}{VOLUME_STEP}%"])
            else:  # Windows: each media key press = 2%
                for _ in range(max(1, VOLUME_STEP // 2)):
                    tap(keys[action])
        else:
            tap(keys[action])
    return press


def open_camera(index):
    if SYSTEM == "Windows":
        cap = cv2.VideoCapture(index, cv2.CAP_DSHOW)  # starts much faster than the default
        if cap.isOpened():
            return cap
    return cv2.VideoCapture(index)


CAMERA_HELP = {
    "Darwin": "allow camera access for Terminal in System Settings > Privacy & Security > Camera.",
    "Windows": "turn on Settings > Privacy & security > Camera > 'Let desktop apps access your camera'.",
    "Linux": "check the webcam is connected and your user is in the 'video' group.",
}


def ensure_model():
    if MODEL_PATH.exists() and MODEL_PATH.stat().st_size > 1_000_000:
        return
    log("Downloading hand model (one time, ~8 MB)...")
    tmp = MODEL_PATH.with_suffix(".part")
    urllib.request.urlretrieve(MODEL_URL, tmp)
    tmp.replace(MODEL_PATH)


def main():
    p = argparse.ArgumentParser(description="Hand gestures -> play/pause, volume, arrows")
    p.add_argument("--camera", type=int, default=0, help="camera number (default 0)")
    p.add_argument("--dry-run", action="store_true", help="show gestures, press no keys")
    args = p.parse_args()

    if not args.dry_run and not accessibility_ok():
        log("WARNING: Accessibility permission is missing, so key presses will be ignored. "
            "Open System Settings > Privacy & Security > Accessibility and turn on Terminal, "
            "then start Hand Control again.")
        subprocess.Popen(["open", "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"])

    ensure_model()
    landmarker = vision.HandLandmarker.create_from_options(vision.HandLandmarkerOptions(
        base_options=BaseOptions(model_asset_path=str(MODEL_PATH)),
        running_mode=vision.RunningMode.VIDEO, num_hands=1))

    cap = open_camera(args.camera)
    if not cap.isOpened():
        raise SystemExit("Could not open the camera. Close Zoom/Teams/Meet and "
                         + CAMERA_HELP.get(SYSTEM, ""))

    press = make_presser(args.dry_run)
    trigger, paused = Trigger(), False
    last_action, last_action_t, last_ts = "", 0.0, -1
    win = "Hand Control  (P = pause, Q = quit)"
    cv2.namedWindow(win, cv2.WINDOW_NORMAL)
    log("Running. Click the app you want to control (YouTube, Netflix, slides...) so it gets the keys.")

    while True:
        ok, frame = cap.read()
        if not ok:
            break
        frame = cv2.flip(frame, 1)
        h, w = frame.shape[:2]
        now = time.monotonic()
        ts = max(last_ts + 1, int(now * 1000))
        last_ts = ts

        gesture = None
        if not paused:
            rgb = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
            res = landmarker.detect_for_video(mp.Image(image_format=mp.ImageFormat.SRGB, data=rgb), ts)
            if res.hand_landmarks:
                px = np.array([[l.x * w, l.y * h] for l in res.hand_landmarks[0]])
                world = np.array([[l.x, l.y, l.z] for l in res.hand_world_landmarks[0]])
                gesture = classify(px, world)
                for a, b in BONES:
                    cv2.line(frame, tuple(px[a].astype(int)), tuple(px[b].astype(int)), (0, 200, 0), 2, cv2.LINE_AA)
                for pt in px:
                    cv2.circle(frame, tuple(pt.astype(int)), 4, (0, 140, 255), -1, cv2.LINE_AA)
            action = trigger.update(gesture, now)
            if action:
                press(action)
                last_action, last_action_t = action, now
                log("Sent: " + action)

        if paused:
            status = "PAUSED (press P)"
        elif gesture:
            status = f"{gesture}  {int(trigger.progress(now) * 100)}%"
        else:
            status = "Show a gesture"
        cv2.putText(frame, status, (15, 35), cv2.FONT_HERSHEY_SIMPLEX, 0.9, (255, 255, 255), 2, cv2.LINE_AA)
        if now - last_action_t < 1.0:
            cv2.putText(frame, "Sent: " + last_action, (15, 75), cv2.FONT_HERSHEY_SIMPLEX, 0.9, (0, 255, 0), 2, cv2.LINE_AA)
        if args.dry_run:
            cv2.putText(frame, "DRY RUN (no keys sent)", (15, h - 20), cv2.FONT_HERSHEY_SIMPLEX, 0.7, (0, 200, 255), 2, cv2.LINE_AA)

        cv2.imshow(win, frame)
        k = cv2.waitKey(1) & 0xFF
        if k in (ord("q"), ord("Q"), 27):
            break
        if k in (ord("p"), ord("P")):
            paused = not paused

    cap.release()
    cv2.destroyAllWindows()


if __name__ == "__main__":
    main()
