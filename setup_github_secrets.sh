#!/usr/bin/env bash
# setup_github_secrets.sh
# Uploads your keystore + signing credentials as GitHub Actions secrets
# so the cloud build can sign your APK automatically.
#
# Requirements: GitHub CLI (gh) must be installed and authenticated
#   Install: https://cli.github.com/
#   Auth:    gh auth login
#
# Usage: ./setup_github_secrets.sh

set -e

REPO="am-aslam/JOBHUNTINGAPP"
JKS_FILE="flutter_app/android/app/jobhunter-release.jks"

echo ""
echo "╔══════════════════════════════════════════════╗"
echo "║  JobHunter — GitHub Secrets Setup            ║"
echo "╚══════════════════════════════════════════════╝"
echo ""

# Check gh CLI
if ! command -v gh &>/dev/null; then
    echo "❌ GitHub CLI (gh) not installed."
    echo "   Install: https://cli.github.com/"
    echo ""
    echo "Alternative: Set secrets manually at:"
    echo "   https://github.com/$REPO/settings/secrets/actions"
    echo ""
    echo "Secrets to add:"
    echo "   KEYSTORE_BASE64    = base64 of jobhunter-release.jks"
    echo "   KEY_STORE_PASSWORD = jobhunter2024"
    echo "   KEY_PASSWORD       = jobhunter2024"
    echo "   KEY_ALIAS          = jobhunter"
    exit 1
fi

# Check keystore exists
if [ ! -f "$JKS_FILE" ]; then
    echo "❌ Keystore not found: $JKS_FILE"
    echo "   Run ./build_apk.sh first to generate it."
    exit 1
fi

echo "▶ Encoding keystore to base64..."
KEYSTORE_B64=$(base64 -w 0 "$JKS_FILE")
echo "   ✅ Encoded (${#KEYSTORE_B64} chars)"

echo ""
echo "▶ Setting GitHub Actions secrets for $REPO..."

gh secret set KEYSTORE_BASE64    --body "$KEYSTORE_B64"          --repo "$REPO"
gh secret set KEY_STORE_PASSWORD --body "jobhunter2024"           --repo "$REPO"
gh secret set KEY_PASSWORD       --body "jobhunter2024"           --repo "$REPO"
gh secret set KEY_ALIAS          --body "jobhunter"               --repo "$REPO"

echo ""
echo "╔══════════════════════════════════════════════════════════╗"
echo "║   ✅ ALL SECRETS UPLOADED SUCCESSFULLY                   ║"
echo "╠══════════════════════════════════════════════════════════╣"
echo "║                                                          ║"
echo "║   GitHub Actions will now auto-sign your APK!           ║"
echo "║                                                          ║"
echo "║   Trigger a build by pushing a version tag:             ║"
echo "║     git tag v1.0                                         ║"
echo "║     git push origin v1.0                                 ║"
echo "║                                                          ║"
echo "║   Or run manually at:                                    ║"
echo "║   github.com/$REPO/actions            ║"
echo "╚══════════════════════════════════════════════════════════╝"
echo ""
