# Video Studio
Local 3D physics and simulation video production studio. macOS (Apple Silicon) and Windows 10 and Windows 11 (64-bit). Original generation, rendering, editing, review, scheduling, analytics, and optional YouTube uploading. Runs on the computer, not a hosted web service.

## Quick install

Copy and paste the command for your OS. It installs everything needed and adds Video Studio to your Desktop.

### Windows 10 / 11 (CMD)

```cmd
curl.exe -fL https://github.com/Steadfast11/Video-Studio/releases/latest/download/Video-Studio-Setup.exe -o "%TEMP%\Video-Studio-Setup.exe" && "%TEMP%\Video-Studio-Setup.exe"
```

### macOS (Terminal)

```bash
f=$(mktemp); curl -fL https://github.com/Steadfast11/Video-Studio/releases/latest/download/Install-Video-Studio-macOS.command -o "$f" && zsh "$f"
```

**Direct downloads:** [Windows EXE](https://github.com/Steadfast11/Video-Studio/releases/latest/download/Video-Studio-Setup.exe) · [macOS installer](https://github.com/Steadfast11/Video-Studio/releases/latest/download/Install-Video-Studio-macOS.zip)

First setup downloads the ~790 MB asset bundle, installs missing tools directly on Windows or using Homebrew on macOS, and creates the Desktop launcher. Windows 10 requires version 1809 or newer (no WinGet or Microsoft Store required); current Windows 10 updates are recommended. Approve normal OS installation prompts when asked. The installers are unsigned.

## Manual install / troubleshooting
Download the **Video-Studio-Universal.zip** starter bundle from [Releases](https://github.com/Steadfast11/Video-Studio/releases/tag/v1.0.0) and extract the full archive in a writable directory. The source checkout alone does not contain the large 3D and sound asset bundle.

- **Windows 10 / 11 (64-bit):** See README-WINDOWS.md, run `Setup-Windows.cmd` once, then `Start-Video-Studio.cmd`.
- **macOS:** Install Node.js 22+, Python 3.12, FFmpeg/FFprobe, standard Godot 4.8 and Google Chrome. Homebrew can help with the first three. Official download pages: [Node](https://nodejs.org/en/download), [Python](https://www.python.org/downloads/), [FFmpeg](https://ffmpeg.org/download.html), [Godot](https://godotengine.org/download/), [Chrome](https://www.google.com/chrome/). Run `Setup-macOS.command` once, then `Start-Video-Studio.command` (or run them in Terminal). The setup creates a local virtual environment, installs npm and Python dependencies, imports assets and runs tests. Keep the launcher terminal open. This is an unsigned source distribution, not a notarized native installer.

Both operating systems use the same backend and browser UI. A Vulkan-capable GPU, 16 GB RAM and at least 15 GB free disk are recommended for rendering.

## Physics Studio

Choose one of 18 controlled experiments. Shorts use 4-second stages in portrait 1080p60. A landscape showcase opens with your chosen experiment and includes 16 more, with six seconds per stage. Enter a seed to repeat a recipe or leave it blank for a new variation. The renderer saves recipe.json and source.events.json with the video. Legacy clips stay in the library. New orders, Daily 5 and Autopilot use the physics catalog.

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
