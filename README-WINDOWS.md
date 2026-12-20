# Video Studio — Windows 10 / 11, Clean Edition

Portable local desktop-style application. All original rendering engines, UI, editor, planning, analytics, and YouTube integration are included. The copy contains NO previous videos, account IDs, OAuth credentials, chat history, owner settings or local session keys. User data is created on first launch. Autopilot and posting are OFF; upload visibility defaults to Private.

## Install (once)
1. Extract the entire ZIP into a normal writable folder, such as Documents\Video-Studio-Windows11. Do not run from inside the archive. Allow at least 15 GB free disk and preferably 16 GB RAM, a Vulkan-capable graphics driver, and 64-bit Windows 10 (1809+) or Windows 11.
2. Install Node.js 22+ (LTS recommended) from https://nodejs.org/en/download and Python 3.12 from https://www.python.org/downloads/ (enable PATH).
3. Install FFmpeg and FFprobe, with both executables on PATH: https://ffmpeg.org/download.html
4. Download Godot 4.8 standard Windows build (not .NET) from https://godotengine.org/download/windows/ and extract both executable files together. Use the _console.exe if available. Prepare Chrome or Microsoft Edge, installed normally.
5. Close and reopen Command Prompt if installers updated PATH. Double-click Setup-Windows.cmd. Supply any executable paths the wizard asks for. It creates a private local Python virtual environment, installs Python and npm dependencies, imports Godot assets, and runs offline regression tests. Setup needs internet for packages and can take several minutes.
6. Double-click Start-Video-Studio.cmd. Keep the console open. The studio opens in a separate browser app window; if port 4777 is occupied it safely uses a different local port. No server port is exposed to the network.

## Make videos
Open Studio, select an engine and Make one. Review completed videos, approve and plan them, edit or export from Library. For a slower PC, start with one Short, not a batch. Rendering speed depends on hardware.

## Connect your own YouTube channel (optional)
Create your own Google account and channel. In your own Google Cloud project enable YouTube Data API v3; configure the OAuth consent screen and an OAuth client (Desktop application); if the project is in testing, add your own account as a test user. Save the client JSON as studio/data/youtube-client.json. Open Channel → Sign in with Google and approve the requested scopes yourself. Use your actual country and account details. New unaudited API projects may restrict uploads to private; follow Google's requirements and verify visibility. Until then export and upload manually. Do not turn on automatic posting until you understand the schedule and have reviewed your videos. Account settings are local to your copy.

Claude panel is optional. Install and sign in to your own supported Claude CLI if desired; native claude.exe on PATH or CLAUDE_BIN is detected, otherwise the rest of the app works without Claude.

## Data, privacy, and maintenance
- studio/data, studio/library, studio/export contain the new owner's private data and generated media. Never share them or windows/runtime.local.json.
- The archive excludes .git, Mac caches, package installs, personal prompts, credentials, existing videos, analytics and job history.
- Model and sound credits are preserved in domino/assets/credits.json and domino/lab/sfx/bank/credits.json. Preserve attribution and comply with original asset licenses before any redistribution or commercial publishing. Third-party model names are not endorsements.
- Offline regression tests: running the setup runs all studio/tests/*.mjs against synthetic fixtures, not a real YouTube account.
- This source edition was adapted on macOS and is intended for Windows 11. Native Windows runtime and GPU rendering must be validated on the recipient PC; no claim of Windows hardware testing is made.
