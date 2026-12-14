# ✋ Hand Control for Mac

Control YouTube, Netflix, music and slides with **hand gestures** in front of your Mac's camera. No remote, no keyboard.

Works on **Intel and Apple Silicon (M1/M2/M3/M4) Macs**, macOS 12 Monterey or newer. Everything runs on your Mac; nothing is uploaded.

[🇪🇬 العربية بالأسفل](#-بالعربي)

## Gestures

Hold each gesture for about half a second.

| Gesture | What it does |
|---|---|
| ✋ Open palm | Play / Pause (Space key) |
| 👍 Thumbs up | Volume up (keeps going while you hold) |
| 👎 Thumbs down | Volume down (keeps going while you hold) |
| 👉 Point right | Skip forward (Right arrow, ~5 s on YouTube) |
| 👈 Point left | Skip back (Left arrow) |

In the camera window: **P** = pause gestures, **Q** or **Esc** = quit.

## Install (one time, about 5 minutes)

1. Open **Terminal** (press `⌘ Space`, type `Terminal`, press Enter).
2. Copy this line, paste it into Terminal, and press Enter:

```bash
curl -fsSL https://raw.githubusercontent.com/A-Shoukry/hand-control-mac/main/install.sh | bash
```

3. If you're asked for your **Mac password**, type it and press Enter (nothing shows while you type, that's normal). This only happens if Python needs to be installed.
4. When it says **Done!**, you'll have two icons on your Desktop: **Hand Control** and **Stop Hand Control**.

<details>
<summary>Prefer not to use Terminal commands? (download ZIP instead)</summary>

1. Click the green **Code** button above → **Download ZIP**, and unzip it.
2. Right-click `install.command` → **Open** → **Open** (macOS asks because it was downloaded from the internet).
3. Follow the same steps as above from step 3.
</details>

## Allow camera and keyboard control (one time)

macOS asks for two permissions the first time you start the app:

1. **Camera:** click **Allow** when the pop-up asks about Terminal.
2. **Accessibility** (lets the app press Space and arrow keys):
   **System Settings → Privacy & Security → Accessibility →** turn on **Terminal**.
   Then close Hand Control and start it again.

If gestures show on screen but nothing happens in YouTube, Accessibility is the missing step.

## Use it

- **Start:** double-click **Hand Control** on your Desktop. A camera window opens.
- **Click the video or app you want to control** (e.g. the YouTube tab) so it receives the keys.
- **Stop:** press **Q** in the camera window, or double-click **Stop Hand Control**.

Tips: sit about an arm's length from the camera, with your hand clearly lit. Only one hand at a time.

## Troubleshooting

| Problem | Fix |
|---|---|
| "Could not open the camera" | Quit Zoom / FaceTime / Meet, and check **System Settings → Privacy & Security → Camera → Terminal** is on. |
| Gestures detected but nothing happens | Turn on **Terminal** in **Accessibility** (see above), then restart Hand Control. Make sure you clicked the video first. |
| "Hand Control" icon won't open | Right-click it → **Open**. |
| Want to test safely | In Terminal: `~/HandControl/venv/bin/python ~/HandControl/hand_control.py --dry-run` (shows gestures, presses nothing). |
| Using an external webcam | Add `--camera 1` to the command above. |

A log of every action is saved in `~/HandControl/log.txt`.

## Uninstall

```bash
curl -fsSL https://raw.githubusercontent.com/A-Shoukry/hand-control-mac/main/uninstall.sh | bash
```

## How it works

Python + [Google MediaPipe](https://developers.google.com/mediapipe) hand tracking reads 21 points on your hand from the webcam, recognizes the gesture, and presses the matching key. The only internet use is a one-time ~8 MB download of the hand model. Uses Python 3.12 and MediaPipe 0.10.21, the last version that supports Intel Macs.

---

## 🇪🇬 بالعربي

تحكم في يوتيوب ونتفليكس والموسيقى والعروض **بحركات إيدك** قدام كاميرا الماك، من غير ريموت ولا كيبورد.
بيشتغل على أجهزة ماك **Intel و Apple Silicon (M1/M2/M3/M4)**، نظام macOS 12 أو أحدث. كل حاجة بتشتغل على جهازك ومفيش أي صور بتترفع.

### الحركات (اثبت على الحركة نص ثانية)

| الحركة | بتعمل إيه |
|---|---|
| ✋ كف مفتوح | تشغيل / إيقاف |
| 👍 صباع لفوق | علّي الصوت |
| 👎 صباع لتحت | وطّي الصوت |
| 👉 شاور يمين | قدّم (~5 ثواني في يوتيوب) |
| 👈 شاور شمال | رجّع |

في شباك الكاميرا: **P** = إيقاف مؤقت للحركات، **Q** = خروج.

### التسطيب (مرة واحدة)

1. افتح **Terminal** (اضغط `⌘ Space` واكتب Terminal واضغط Enter).
2. انسخ السطر ده والصقه في Terminal واضغط Enter:

```bash
curl -fsSL https://raw.githubusercontent.com/A-Shoukry/hand-control-mac/main/install.sh | bash
```

3. لو طلب **باسورد الماك** اكتبه واضغط Enter (مش هيظهر وانت بتكتب، ده طبيعي).
4. لما يقول **Done!** هتلاقي أيقونتين على الـ Desktop: **Hand Control** و **Stop Hand Control**.

### الصلاحيات (مرة واحدة)

1. **الكاميرا:** اضغط **Allow** لما يسألك.
2. **Accessibility:** افتح **System Settings ← Privacy & Security ← Accessibility** وفعّل **Terminal**، وبعدين اقفل البرنامج وافتحه تاني.

لو الحركات بتظهر على الشاشة بس يوتيوب مش بيستجيب، يبقى ناقصك خطوة الـ Accessibility.

### الاستخدام

- **تشغيل:** دبل كليك على **Hand Control**.
- **اضغط على الفيديو** اللي عايز تتحكم فيه الأول.
- **إيقاف:** اضغط **Q** في شباك الكاميرا، أو دبل كليك على **Stop Hand Control**.

---

License: MIT
