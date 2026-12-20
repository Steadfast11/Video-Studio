#!/bin/zsh
set -e
echo "Video Studio — one-click setup for macOS"
export PATH="/opt/homebrew/opt/node@22/bin:/usr/local/opt/node@22/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
ROOT="$HOME/Applications/Video-Studio"
mkdir -p "$HOME/Applications"
if [[ ! -f "$ROOT/version.json" ]]; then
  if [[ -e "$ROOT" ]]; then echo "Incomplete install at $ROOT. Move it aside first."; exit 1; fi
  TMP="$(mktemp -d "$HOME/Applications/vs-install.XXXXXX")"
  trap 'rm -rf -- "$TMP"' EXIT
  echo "Downloading the verified base bundle (approximately 790 MB)..."
  curl --fail --location --retry 2 'https://github.com/Steadfast11/Video-Studio/releases/download/v1.0.0/Video-Studio-Universal.zip' -o "$TMP/studio.zip"
  echo 'e78ce0a9ad233f64f0440070a447424ea876befb3b71417602faa46c7a76b3c3  '"$TMP/studio.zip" | shasum -a 256 -c -
  unzip -q "$TMP/studio.zip" -d "$TMP"
  mv "$TMP/Video-Studio" "$ROOT"
fi
if ! command -v brew >/dev/null && { ! command -v node >/dev/null || ! command -v ffmpeg >/dev/null || ! command -v python3.12 >/dev/null || [[ ! -x /Applications/Godot.app/Contents/MacOS/Godot || ! -d /Applications/Google\ Chrome.app ]]; }; then
  echo "Homebrew installs Video Studio's missing dependencies. Download and run the official Homebrew installer? [y/N]"
  read answer
  if [[ "$answer" != [yY] ]]; then echo "Install Homebrew at https://brew.sh or install the prerequisites manually, then rerun."; exit 1; fi
  BREW_TMP="$(mktemp)"
  curl --fail --location 'https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh' -o "$BREW_TMP"
  /bin/bash "$BREW_TMP"
  rm -f "$BREW_TMP"
fi
if ! node -e 'process.exit(+process.versions.node.split(".")[0]>=22?0:1)' 2>/dev/null; then brew install node@22; fi
cd "$ROOT"
if ! node -e "import('./updates/update.mjs').then(m=>process.exit(m.newer('1.0.3',require('./version.json').version)?1:0))"; then
  echo "Getting verified setup update (no GitHub API required)..."
  curl -fL --retry 2 'https://github.com/Steadfast11/Video-Studio/releases/download/v1.0.3/Video-Studio-update-manifest.json' -o updates/.setup-manifest.json
  curl -fL --retry 2 'https://github.com/Steadfast11/Video-Studio/releases/download/v1.0.3/Video-Studio-update.json' -o updates/.setup-package.json
  node -e "import('./updates/update.mjs').then(m=>{const f=require('node:fs');const a=JSON.parse(f.readFileSync('updates/.setup-manifest.json'));if(a.version!=='1.0.3')throw Error('Unexpected setup release');m.applyVerified(process.cwd(),f.readFileSync('updates/.setup-package.json'),a)})"
  rm -f updates/.setup-manifest.json updates/.setup-package.json
fi
node --input-type=module -e "import('./updates/update.mjs').then(async m=>{await m.stageRelease();m.applyStaged();})" || true
if [[ ! -f macos/bootstrap.mjs ]]; then echo "Required setup files are missing. Rerun setup."; exit 1; fi
chmod +x Start-Video-Studio.command
APP="$HOME/Desktop/Video Studio (Release).app"
if [[ ! -e "$APP" ]]; then
  mkdir -p "$APP/Contents/MacOS"
  cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>CFBundleExecutable</key><string>launch</string><key>CFBundleIdentifier</key><string>com.video-studio.release</string><key>CFBundleName</key><string>Video Studio</string><key>CFBundlePackageType</key><string>APPL</string><key>CFBundleShortVersionString</key><string>1.0</string></dict></plist>
PLIST
  cat > "$APP/Contents/MacOS/launch" <<'LAUNCH'
#!/bin/zsh
exec /usr/bin/open -a Terminal "$HOME/Applications/Video-Studio/Start-Video-Studio.command"
LAUNCH
  chmod +x "$APP/Contents/MacOS/launch"
fi
./Start-Video-Studio.command
