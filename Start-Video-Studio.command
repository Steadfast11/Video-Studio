#!/bin/zsh
cd "${0:A:h}"
export PATH="/opt/homebrew/opt/node@22/bin:/usr/local/opt/node@22/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
if ! node -e 'process.exit(+process.versions.node.split(".")[0]>=22?0:1)' 2>/dev/null; then
  if ! command -v brew >/dev/null; then echo "Install Homebrew from https://brew.sh or use Install-Video-Studio-macOS.command from Releases."; exit 1; fi
  brew install node@22 || exit 1
fi
node macos/bootstrap.mjs
