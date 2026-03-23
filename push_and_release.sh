#!/usr/bin/env bash
# push_and_release.sh — Push code to GitHub + optional APK release
#
# Usage:
#   ./push_and_release.sh              -> Push code only
#   ./push_and_release.sh release      -> Push + build APK + create GitHub Release
#   ./push_and_release.sh tag v1.0     -> Push + tag + trigger cloud build

set -e

REPO_URL="https://github.com/am-aslam/JOBHUNTINGAPP.git"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo ""
echo "=== JobHunter GitHub Deployment ==="
echo ""

cd "$ROOT_DIR"

if [ ! -d ".git" ]; then
    git init && git branch -M main
    echo "Git initialized"
fi

if ! git remote get-url origin &>/dev/null; then
    git remote add origin "$REPO_URL"
fi

git add .
if git diff --cached --quiet; then
    echo "No new changes to commit."
else
    git commit -m "JobHunter Update - $(date '+%Y-%m-%d %H:%M')"
    echo "Changes committed"
fi

git push -u origin main
echo "Code pushed to $REPO_URL"

# Tag mode: triggers GitHub Actions cloud build
if [ "$1" == "tag" ]; then
    VERSION="${2:-v1.0}"
    git tag -a "$VERSION" -m "JobHunter $VERSION release"
    git push origin "$VERSION"
    echo ""
    echo "Tag $VERSION pushed - GitHub Actions will build APK automatically!"
    echo "Monitor: https://github.com/am-aslam/JOBHUNTINGAPP/actions"
    exit 0
fi

# Release mode: build locally + create GitHub Release
if [ "$1" == "release" ]; then
    echo ""
    bash "$ROOT_DIR/build_apk.sh"
    APK_FILE="$ROOT_DIR/JobHunter-release.apk"
    if [ ! -f "$APK_FILE" ]; then echo "APK not found. Build failed."; exit 1; fi

    VERSION="v1.0"
    if command -v gh &>/dev/null; then
        gh release create "$VERSION" "$APK_FILE" \
            --repo "am-aslam/JOBHUNTINGAPP" \
            --title "JobHunter $VERSION" \
            --notes "Initial release. See README.md for setup instructions."
        echo "GitHub Release $VERSION created with APK!"
    else
        echo "GitHub CLI not found. Upload APK manually at:"
        echo "https://github.com/am-aslam/JOBHUNTINGAPP/releases/new"
        echo "APK location: $APK_FILE"
    fi
fi

echo ""
echo "Done! Repo: $REPO_URL"
