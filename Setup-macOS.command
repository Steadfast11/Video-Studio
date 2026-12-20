#!/bin/zsh
cd "${0:A:h}"
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
node macos/setup.mjs
read -k 1 '?Press any key to close...'
