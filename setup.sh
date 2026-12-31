#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
./build.sh
[ -d .git ] || git init -b main
git add -A
git diff --cached --quiet || git commit -m "Quran30 Mac app"
if git remote get-url origin >/dev/null 2>&1; then
  git push -u origin main
elif gh repo view quran30 >/dev/null 2>&1; then
  # Repo already exists: reconnect and keep its history.
  gh auth setup-git
  git remote add origin "$(gh repo view quran30 --json url -q .url).git"
  git fetch origin
  git reset origin/main
  git add -A
  git diff --cached --quiet || git commit -m "Add time tracking, rewards and themes"
  git push -u origin main
else
  gh repo create quran30 --private --source=. --remote=origin --push
fi
open /Applications/Quran30.app
