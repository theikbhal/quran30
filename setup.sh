#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
./build.sh
[ -d .git ] || git init -b main
git add -A
git diff --cached --quiet || git commit -m "Quran30 Mac app"
if git remote get-url origin >/dev/null 2>&1; then
  git push -u origin main
else
  gh repo create quran30 --private --source=. --remote=origin --push
fi
open /Applications/Quran30.app
