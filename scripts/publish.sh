#!/usr/bin/env bash
set -euo pipefail

###############################################################################
# CMarker - CurseForge Publish Script
# Builds the ZIP (via build.sh) and uploads it to CurseForge.
#
# Required environment variables:
#   CF_API_KEY      - Your CurseForge API token
#   CF_PROJECT_ID   - Your CurseForge project ID (numeric)
#
# Optional environment variables:
#   RELEASE_TYPE    - alpha | beta | release  (default: release)
#   WOW_VERSION     - Target WoW version string (format: 12.0.0)
#
# Usage:
#   CF_API_KEY=xxx CF_PROJECT_ID=yyy ./scripts/publish.sh
#   CF_API_KEY=xxx CF_PROJECT_ID=yyy RELEASE_TYPE=beta ./scripts/publish.sh
###############################################################################

# Change to project root regardless of where the script is called from
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

# Load .env file if present
if [ -f ".env" ]; then
    set -o allexport
    source .env
    set +o allexport
fi

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_step()    { echo -e "${YELLOW}[STEP]${NC} $1"; }
print_success() { echo -e "${GREEN}[✓]${NC} $1"; }
print_error()   { echo -e "${RED}[✗]${NC} $1"; }
print_info()    { echo -e "${BLUE}[i]${NC} $1"; }

# ── Configuration ─────────────────────────────────────────────────────────────
ADDON_NAME="Cmarker"
VERSION=$(grep -m1 '^## Version:' "source/$ADDON_NAME.toc" | sed 's/## Version:[[:space:]]*//' | tr -d '[:space:]')
RELEASE_DIR="releases"
ZIP_FILE="$RELEASE_DIR/${ADDON_NAME}-${VERSION}.zip"

CF_API_KEY="${CF_API_KEY:?'CF_API_KEY env variable is required'}"
PROJECT_ID="${CF_PROJECT_ID:?'CF_PROJECT_ID env variable is required'}"
RELEASE_TYPE="${RELEASE_TYPE:-release}"
WOW_VERSION="${WOW_VERSION:?'WOW_VERSION env variable is required'}"
BASE_URL="https://wow.curseforge.com"

# ── Step 1: Build ZIP ─────────────────────────────────────────────────────────
echo ""
echo -e "${BLUE}╔════════════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║         CMarker - CurseForge Publish Script                    ║${NC}"
echo -e "${BLUE}║                    Version ${VERSION}                          ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════════════════════════╝${NC}"
echo ""

print_step "Building ZIP via build.sh..."
bash "$SCRIPT_DIR/build.sh"

if [ ! -f "$ZIP_FILE" ]; then
    print_error "ZIP not found after build: $ZIP_FILE"
    exit 1
fi
print_success "ZIP ready: $ZIP_FILE"

# ── Step 2: Fetch game version ID ─────────────────────────────────────────────
print_step "Fetching WoW game versions from CurseForge..."

VERSIONS_JSON=$(curl -sf -H "X-Api-Token: $CF_API_KEY" \
    "$BASE_URL/api/game/versions")

GAME_VERSION_ID=$(echo "$VERSIONS_JSON" | python3 -c "
import sys, json
versions = json.load(sys.stdin)
target = '${WOW_VERSION}'
match = next((v for v in versions if v['name'] == target), None)
if match:
    print(match['id'])
else:
    # Fallback: latest retail version (gameVersionTypeID 517)
    retail = [v for v in versions if v.get('gameVersionTypeID') == 517]
    if not retail:
        sys.exit('No retail versions found')
    print(retail[-1]['id'])
")

print_success "Using game version ID: $GAME_VERSION_ID (WoW $WOW_VERSION)"

# ── Step 3: Read changelog ────────────────────────────────────────────────────
if [ -f "CHANGELOG.md" ]; then
    CHANGELOG=$(head -60 CHANGELOG.md)
    print_info "Changelog read from CHANGELOG.md"
else
    CHANGELOG="Release $VERSION"
    print_info "No CHANGELOG.md found, using default message"
fi

# ── Step 4: Build metadata JSON ───────────────────────────────────────────────
print_step "Preparing upload metadata..."

METADATA=$(python3 -c "
import json, sys
changelog = sys.stdin.read()
print(json.dumps({
    'changelog': changelog,
    'changelogType': 'markdown',
    'displayName': '${ADDON_NAME} ${VERSION}',
    'gameVersions': [${GAME_VERSION_ID}],
    'releaseType': '${RELEASE_TYPE}'
}))
" <<< "$CHANGELOG")

# ── Step 5: Upload ────────────────────────────────────────────────────────────
print_step "Uploading ${ZIP_FILE} to CurseForge (release type: ${RELEASE_TYPE})..."

RESPONSE=$(curl -s -w "\n%{http_code}" \
    -H "X-Api-Token: $CF_API_KEY" \
    -F "metadata=$METADATA" \
    -F "file=@$ZIP_FILE" \
    "$BASE_URL/api/projects/$PROJECT_ID/upload-file")

HTTP_CODE=$(echo "$RESPONSE" | tail -1)
BODY=$(echo "$RESPONSE" | head -1)

if [ "$HTTP_CODE" = "200" ]; then
    FILE_ID=$(echo "$BODY" | python3 -c "import sys,json; print(json.load(sys.stdin)['id'])")
    echo ""
    print_success "Upload successful! File ID: $FILE_ID"
    print_success "🔗 https://www.curseforge.com/wow/addons/$PROJECT_ID/files/$FILE_ID"
    echo ""
else
    print_error "Upload failed (HTTP $HTTP_CODE): $BODY"
    exit 1
fi
