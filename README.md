# Video Studio
Local 3D physics and simulation video production studio. macOS (Apple Silicon) and Windows 11 x64. Original generation, rendering, editing, review, scheduling, analytics, and optional YouTube uploading. Runs on the computer, not a hosted web service.

## Quick install — one command

Copy and paste **one** command for your operating system. The installer checks for Node.js, Python, FFmpeg/FFprobe, Godot and Chrome (or Edge on Windows), installs missing dependencies through WinGet or Homebrew, downloads and verifies Video Studio, and places a launcher on your Desktop. Approve normal OS installation prompts when asked.

### Windows 11 — PowerShell

Open PowerShell and paste:

```powershell
$ErrorActionPreference='Stop'; $p=Join-Path $env:TEMP 'Video-Studio-Setup.exe'; Invoke-WebRequest -UseBasicParsing 'https://github.com/Steadfast11/Video-Studio/releases/latest/download/Video-Studio-Setup.exe' -OutFile $p; & $p
```

Or [download the Windows Setup.exe](https://github.com/Steadfast11/Video-Studio/releases/latest/download/Video-Studio-Setup.exe) and double-click it. The installer is unsigned. A desktop shortcut points to the installed VideoStudio.exe.

### macOS — Terminal

Open Terminal and paste:

```bash
p="$HOME/Downloads/Install-Video-Studio-macOS.command"; mkdir -p "$HOME/Downloads" && curl -fL --retry 2 'https://github.com/Steadfast11/Video-Studio/releases/latest/download/Install-Video-Studio-macOS.command' -o "$p" && chmod +x "$p" && "$p"
```

Or [download the Mac installer ZIP](https://github.com/Steadfast11/Video-Studio/releases/latest/download/Install-Video-Studio-macOS.zip), extract it and open the command. The installer creates **Video Studio (Release).app** on the Desktop. If Homebrew is missing, it asks before installing it.

The first setup downloads the ~790 MB asset bundle and installs any missing dependencies. Keep the setup window open; import and setup can take several minutes. Subsequent code updates download automatically and apply at the next launch.

## Manual install / troubleshooting
Download the **Video-Studio-Universal.zip** starter bundle from [Releases](https://github.com/Steadfast11/Video-Studio/releases/tag/v1.0.0) and extract the full archive in a writable directory. The source checkout alone does not contain the large 3D and sound asset bundle.

- **Windows 11:** See README-WINDOWS.md, run `Setup-Windows.cmd` once, then `Start-Video-Studio.cmd`.
- **macOS:** Install Node.js 22+, Python 3.12, FFmpeg/FFprobe, standard Godot 4.8 and Google Chrome. Homebrew can help with the first three. Official download pages: [Node](https://nodejs.org/en/download), [Python](https://www.python.org/downloads/), [FFmpeg](https://ffmpeg.org/download.html), [Godot](https://godotengine.org/download/), [Chrome](https://www.google.com/chrome/). Run `Setup-macOS.command` once, then `Start-Video-Studio.command` (or run them in Terminal). The setup creates a local virtual environment, installs npm and Python dependencies, imports assets and runs tests. Keep the launcher terminal open. This is an unsigned source distribution, not a notarized native installer.

Both operating systems use the same backend and browser UI. A Vulkan-capable GPU, 16 GB RAM and at least 15 GB free disk are recommended for rendering.

## Updates
The launcher checks the **stable GitHub releases** automatically on startup and every 30 minutes while running. Newer releases are downloaded from this repository, verified against SHA-256 checksums, and installed on the next launch only, never while a render or upload is active. A backup is retained for rollback. Credentials, videos, history, user preferences, local runtime configuration and static 3D/audio assets are never replaced by code updates. No user data is sent to GitHub. To opt out, set STUDIO_NO_UPDATE=1 before starting. If offline, the installed version starts normally.

## Development and releases
Use this clean repository as the shared source. Do not commit personal production data. Run all `studio/tests/*.mjs` and `updates/update-regression.mjs`. Commit changes; create a semantic version tag (for example `git tag v1.0.1 && git push origin main --tags`). The GitHub Actions workflow tests and publishes a versioned update package with manifest. Existing Mac and Windows users receive it automatically. The base asset bundle is independent of code updates; new or changed renderer assets require publishing a corresponding full starter bundle.

## YouTube
New installations start with empty data and no connected accounts. The recipient sets up their own Google Cloud YouTube Data API v3 Desktop OAuth client, saves it privately to `studio/data/youtube-client.json`, signs in from Channel and chooses upload settings. Automatic generation and posting are disabled by default, and uploads are private by default. Review videos before enabling scheduling or automatic posting. Do not share client secrets, tokens or login files.

## License and attribution
The original Video Studio source code is distributed under the [MIT License](LICENSE). This does not relicense third-party 3D models, recordings, libraries, fonts, or other bundled assets; their original licenses and attribution requirements continue to apply. See [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) and the original asset-credit files.

## Privacy
 Do not commit `studio/data/`, `studio/library/`, `studio/export/`, `studio/agent/`, platform runtime-local files, venvs, caches or generated output. The original owner's personal data is absent.

The source and update mechanism were tested against offline fixtures and a clean local backend on macOS. Windows GPU rendering and the recipient's dependency installation have not been independently tested on Windows hardware.
