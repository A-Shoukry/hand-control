# Hand Control - one-command installer for Windows 10/11 (64-bit)
# Usage (paste in PowerShell):
#   powershell -ExecutionPolicy Bypass -c "irm https://raw.githubusercontent.com/A-Shoukry/hand-control/main/install.ps1 | iex"
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"   # makes downloads much faster

$RepoZip = "https://github.com/A-Shoukry/hand-control/archive/refs/heads/main.zip"
$PyVer   = "3.12.10"
$PyExe   = "https://www.python.org/ftp/python/$PyVer/python-$PyVer-amd64.exe"
$AppDir  = Join-Path $HOME "HandControl"
$Desktop = [Environment]::GetFolderPath("Desktop")

function Say($m)  { Write-Host "`n==> $m" -ForegroundColor Green }
function Fail($m) { Write-Host "`nError: $m" -ForegroundColor Red; Read-Host "Press Enter to close"; exit 1 }

if (-not [Environment]::Is64BitOperatingSystem) { Fail "Hand Control needs 64-bit Windows." }

# 1) Find a Python that MediaPipe supports (3.9 - 3.12)
function Find-Python {
  foreach ($v in "312", "311", "310") {
    foreach ($p in "$env:LOCALAPPDATA\Programs\Python\Python$v\python.exe", "$env:ProgramFiles\Python$v\python.exe") {
      if (Test-Path $p) { return $p }
    }
  }
  if (Get-Command py -ErrorAction SilentlyContinue) {
    foreach ($v in "3.12", "3.11", "3.10") {
      try {
        $p = & py "-$v" -c "import sys; print(sys.executable)" 2>$null
        if ($LASTEXITCODE -eq 0 -and $p) { return $p.Trim() }
      } catch { }
    }
  }
  return $null
}

$Py = Find-Python
if (-not $Py) {
  Say "Installing Python $PyVer from python.org (just for you, no admin needed)"
  $tmp = Join-Path $env:TEMP "python-$PyVer-amd64.exe"
  try { Invoke-WebRequest $PyExe -OutFile $tmp -UseBasicParsing } catch { Fail "Could not download Python." }
  Start-Process $tmp -ArgumentList "/quiet InstallAllUsers=0 PrependPath=0 Include_launcher=0 Include_test=0" -Wait
  $Py = "$env:LOCALAPPDATA\Programs\Python\Python312\python.exe"
  if (-not (Test-Path $Py)) { Fail "Python was installed but not found at $Py" }
}
Say "Using Python: $Py"

# 2) Get the app files
New-Item -ItemType Directory -Force -Path $AppDir | Out-Null
$here = if ($PSScriptRoot) { $PSScriptRoot } else { "" }
if ($here -and (Test-Path (Join-Path $here "hand_control.py"))) {
  Say "Copying app files to $AppDir"
  if ($here -ne $AppDir) { Copy-Item (Join-Path $here "hand_control.py"), (Join-Path $here "requirements.txt") $AppDir -Force }
} else {
  Say "Downloading Hand Control"
  $tmpDir = Join-Path $env:TEMP ("handcontrol-" + [guid]::NewGuid())
  New-Item -ItemType Directory -Path $tmpDir | Out-Null
  try { Invoke-WebRequest $RepoZip -OutFile "$tmpDir\app.zip" -UseBasicParsing } catch { Fail "Could not download the app." }
  Expand-Archive "$tmpDir\app.zip" -DestinationPath $tmpDir -Force
  Copy-Item "$tmpDir\hand-control-main\hand_control.py", "$tmpDir\hand-control-main\requirements.txt" $AppDir -Force
  Remove-Item $tmpDir -Recurse -Force
}

# 3) Private Python environment + libraries
Say "Installing libraries (MediaPipe, OpenCV...). This takes a few minutes the first time."
& $Py -m venv "$AppDir\venv"
if ($LASTEXITCODE -ne 0) { Fail "Could not create the Python environment." }
$VPy = "$AppDir\venv\Scripts\python.exe"
& $VPy -m pip install --quiet --upgrade pip
& $VPy -m pip install --quiet -r "$AppDir\requirements.txt"
if ($LASTEXITCODE -ne 0) { Fail "Library install failed." }

# 4) Download the hand model now so the first start is fast
Say "Downloading the hand model (~8 MB, one time)"
& $VPy -c "import sys; sys.path.insert(0, r'$AppDir'); import hand_control as h; h.ensure_model()"

# 5) Desktop start / stop shortcuts
$stop = "$AppDir\stop.ps1"
@'
Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like "*HandControl*hand_control.py*" } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
'@ | Set-Content -Path $stop -Encoding UTF8

$ws = New-Object -ComObject WScript.Shell
$s = $ws.CreateShortcut((Join-Path $Desktop "Hand Control.lnk"))
$s.TargetPath = $VPy
$s.Arguments = "`"$AppDir\hand_control.py`""
$s.WorkingDirectory = $AppDir
$s.IconLocation = "$env:SystemRoot\System32\shell32.dll,138"
$s.Save()
$s = $ws.CreateShortcut((Join-Path $Desktop "Stop Hand Control.lnk"))
$s.TargetPath = "powershell.exe"
$s.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$stop`""
$s.IconLocation = "$env:SystemRoot\System32\shell32.dll,131"
$s.Save()

Say "Done! Two icons are on your Desktop: 'Hand Control' and 'Stop Hand Control'."
Write-Host @"

If Windows asks for camera access, click Allow.
If the camera won't open: Settings > Privacy & security > Camera > turn on
'Let desktop apps access your camera'.

Start: double-click 'Hand Control' on your Desktop.
Stop:  press Q in the camera window, or double-click 'Stop Hand Control'.
"@
