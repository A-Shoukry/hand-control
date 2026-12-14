# ✋ Hand Control

Control YouTube, Netflix, music and slides with **hand gestures** in front of your laptop's camera. No remote, no keyboard.

Works on **Mac** (Intel and Apple Silicon M1–M4, macOS 12+), **Windows 10/11** (64-bit) and **Linux** (64-bit, e.g. Ubuntu 22.04/24.04). Everything runs on your computer; no video is uploaded anywhere.

[🇪🇬 العربية بالأسفل](#-بالعربي)

## Gestures

Hold each gesture for about half a second.

| Gesture | What it does |
|---|---|
| ✋ Open palm | Play / Pause (Space key) |
| 👍 Thumbs up | Volume up (keeps going while you hold) |
| 👎 Thumbs down | Volume down (keeps going while you hold) |
| 👉 Point right | Skip forward (Right arrow, 5 s on YouTube) |
| 👈 Point left | Skip back (Left arrow) |

In the camera window: **P** = pause gestures, **Q** or **Esc** = quit.

## Install (one time, about 5 minutes)

### 🍎 Mac

1. Open **Terminal** (press `⌘ Space`, type `Terminal`, press Enter).
2. Paste this line and press Enter:

```bash
curl -fsSL https://raw.githubusercontent.com/A-Shoukry/hand-control/main/install.sh | bash
```

3. If asked for your **Mac password**, type it and press Enter (nothing shows while typing, that's normal).
4. When it says **Done!**, you'll have **Hand Control** and **Stop Hand Control** on your Desktop.

### 🪟 Windows

1. Press the **Start** button, type `PowerShell`, and open **Windows PowerShell**.
2. Paste this line (right-click pastes) and press Enter:

```powershell
powershell -ExecutionPolicy Bypass -c "irm https://raw.githubusercontent.com/A-Shoukry/hand-control/main/install.ps1 | iex"
```

3. When it says **Done!**, you'll have **Hand Control** and **Stop Hand Control** on your Desktop. No admin password needed.

### 🐧 Linux

1. Make sure Python is there: `sudo apt install python3 python3-venv` (Ubuntu/Debian).
2. Paste this line in a terminal and press Enter:

```bash
curl -fsSL https://raw.githubusercontent.com/A-Shoukry/hand-control/main/install.sh | bash
```

3. Open **Hand Control** from your apps menu.

<details>
<summary>Don't want to paste commands? Download the ZIP instead</summary>

1. Click the green **Code** button above → **Download ZIP**, and unzip it.
2. **Mac:** right-click `install.command` → **Open** → **Open**.
   **Windows:** double-click `install.bat` (if blue "Windows protected your PC" shows: **More info** → **Run anyway**).
   **Linux:** run `bash install.sh` in the folder.
</details>

## Permissions (one time)

**Mac** asks for two permissions the first time:
1. **Camera:** click **Allow** for Terminal.
2. **Accessibility** (lets the app press Space and arrow keys): **System Settings → Privacy & Security → Accessibility →** turn on **Terminal**. Then close Hand Control and start it again.

**Windows:** if the camera won't open, go to **Settings → Privacy & security → Camera** and turn on **Let desktop apps access your camera**.

**Linux:** key presses need an **X11** session. On Ubuntu's default Wayland, choose **"Ubuntu on Xorg"** from the gear icon on the login screen.

## Use it

- **Start:** double-click **Hand Control**. A camera window opens.
- **Click the video or app you want to control** (e.g. the YouTube tab) so it receives the keys.
- **Stop:** press **Q** in the camera window, or double-click **Stop Hand Control**.

Tips: sit about an arm's length from the camera, hand clearly lit, one hand at a time.

## Troubleshooting

| Problem | Fix |
|---|---|
| "Could not open the camera" | Quit Zoom / Teams / Meet / FaceTime, then check camera permissions (above). |
| Gestures show on screen but nothing happens | Click the video first. Mac: turn on Accessibility for Terminal. Linux: use an Xorg session. |
| Mac: icon won't open | Right-click it → **Open**. |
| Test without pressing keys | Mac/Linux: `~/HandControl/venv/bin/python ~/HandControl/hand_control.py --dry-run`<br>Windows: `%USERPROFILE%\HandControl\venv\Scripts\python.exe %USERPROFILE%\HandControl\hand_control.py --dry-run` |
| External webcam | Add `--camera 1` to the command above. |

Every action is logged in `HandControl/log.txt` in your home folder.

## Uninstall

Mac / Linux:
```bash
curl -fsSL https://raw.githubusercontent.com/A-Shoukry/hand-control/main/uninstall.sh | bash
```
Windows (PowerShell):
```powershell
powershell -ExecutionPolicy Bypass -c "irm https://raw.githubusercontent.com/A-Shoukry/hand-control/main/uninstall.ps1 | iex"
```

## How it works

Python + [Google MediaPipe](https://developers.google.com/mediapipe) hand tracking reads 21 points on your hand from the webcam, recognizes the gesture, and presses the matching key. The installer puts a private copy of Python 3.12 + libraries in `~/HandControl`, so it doesn't touch anything else on your computer. The only internet use is the install itself and a one-time ~8 MB hand model download. MediaPipe 0.10.21 is pinned because it's the last version that supports Intel Macs.

---

## 🇪🇬 بالعربي

تحكم في يوتيوب ونتفليكس والموسيقى والعروض **بحركات إيدك** قدام كاميرا اللابتوب، من غير ريموت ولا كيبورد.
بيشتغل على **ماك** (Intel و M1–M4) و **ويندوز 10/11** و **لينكس**. كل حاجة بتشتغل على جهازك ومفيش أي فيديو بيترفع.

### الحركات (اثبت على الحركة نص ثانية)

| الحركة | بتعمل إيه |
|---|---|
| ✋ كف مفتوح | تشغيل / إيقاف |
| 👍 صباع لفوق | علّي الصوت |
| 👎 صباع لتحت | وطّي الصوت |
| 👉 شاور يمين | قدّم 5 ثواني |
| 👈 شاور شمال | رجّع 5 ثواني |

في شباك الكاميرا: **P** = إيقاف مؤقت، **Q** = خروج.

### التسطيب على الماك

1. افتح **Terminal** (اضغط `⌘ Space` واكتب Terminal).
2. الصق السطر ده واضغط Enter:

```bash
curl -fsSL https://raw.githubusercontent.com/A-Shoukry/hand-control/main/install.sh | bash
```

3. لو طلب **باسورد الماك** اكتبه واضغط Enter (مش هيظهر وانت بتكتب، ده طبيعي).
4. فعّل الصلاحيات: **Allow** للكاميرا، وبعدين **System Settings ← Privacy & Security ← Accessibility** وفعّل **Terminal**، واقفل البرنامج وافتحه تاني.

### التسطيب على الويندوز

1. اضغط **Start** واكتب `PowerShell` وافتحه.
2. الصق السطر ده (كليك يمين = لصق) واضغط Enter:

```powershell
powershell -ExecutionPolicy Bypass -c "irm https://raw.githubusercontent.com/A-Shoukry/hand-control/main/install.ps1 | iex"
```

3. لو الكاميرا مفتحتش: **Settings ← Privacy & security ← Camera** وفعّل **Let desktop apps access your camera**.

### الاستخدام

- **تشغيل:** دبل كليك على **Hand Control** على الـ Desktop.
- **اضغط على الفيديو** اللي عايز تتحكم فيه الأول.
- **إيقاف:** اضغط **Q** في شباك الكاميرا، أو دبل كليك على **Stop Hand Control**.

لو الحركات بتظهر على الشاشة بس الفيديو مش بيستجيب: اضغط على الفيديو الأول، وعلى الماك اتأكد إن Accessibility متفعّل لـ Terminal.

---

License: MIT
