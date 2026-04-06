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
# Optional environment variables for Wago:
#   WAGO_API_KEY    - Your Wago API token
#   WAGO_PROJECT_ID - Your Wago project ID (slug-like id from dashboard)
#                     If both are set, this script also uploads to Wago.
#
# Optional environment variables:
#   RELEASE_TYPE    - alpha | beta | release  (default: release)
#   WOW_VERSION     - Target WoW version string (format: 12.0.1). If omitted,
#                     it is derived from ## Interface in the addon TOC.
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
TOC_FILE="source/$ADDON_NAME.toc"
VERSION=$(grep -m1 '^## Version:' "$TOC_FILE" | sed 's/## Version:[[:space:]]*//' | tr -d '[:space:]')
TOC_INTERFACE=$(grep -m1 '^## Interface:' "$TOC_FILE" | sed 's/## Interface:[[:space:]]*//' | tr -d '[:space:]')
RELEASE_DIR="releases"
ZIP_FILE="$RELEASE_DIR/${ADDON_NAME}-${VERSION}.zip"

CF_API_KEY="${CF_API_KEY:?'CF_API_KEY env variable is required'}"
PROJECT_ID="${CF_PROJECT_ID:?'CF_PROJECT_ID env variable is required'}"
RELEASE_TYPE="${RELEASE_TYPE:-release}"
WAGO_API_KEY="${WAGO_API_KEY:-}"
WAGO_PROJECT_ID="${WAGO_PROJECT_ID:-}"

if [[ "$TOC_INTERFACE" =~ ^[0-9]{6}$ ]]; then
    TOC_WOW_VERSION="${TOC_INTERFACE:0:2}.${TOC_INTERFACE:2:2}.${TOC_INTERFACE:4:2}"
    TOC_WOW_VERSION="${TOC_WOW_VERSION#0}"
else
    TOC_WOW_VERSION=""
fi

WOW_VERSION="${WOW_VERSION:-$TOC_WOW_VERSION}"
if [ -z "$WOW_VERSION" ]; then
    print_error "Could not determine WOW_VERSION (set WOW_VERSION env var or ensure ## Interface exists in $TOC_FILE)"
    exit 1
fi
BASE_URL="https://wow.curseforge.com"
WAGO_BASE_URL="https://addons.wago.io"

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

def to_tuple(version_name):
    try:
        parts = [int(p) for p in version_name.split('.')]
        while len(parts) < 3:
            parts.append(0)
        return tuple(parts[:3])
    except Exception:
        return None

exact = next((v for v in versions if str(v.get('name')) == target), None)
if exact:
    print(exact['id'])
    raise SystemExit(0)

# Accept minor/patch-compatible names when exact text does not exist
compatible = [v for v in versions if str(v.get('name', '')).startswith(target)]
if compatible:
    compatible.sort(key=lambda v: (to_tuple(str(v.get('name', '0.0.0'))) or (0, 0, 0), v.get('id', 0)))
    print(compatible[-1]['id'])
    raise SystemExit(0)

# Fallback: latest retail version (gameVersionTypeID 517), sorted safely
retail = [v for v in versions if v.get('gameVersionTypeID') == 517]
if not retail:
    sys.exit('No retail versions found')
retail.sort(key=lambda v: (to_tuple(str(v.get('name', '0.0.0'))) or (0, 0, 0), v.get('id', 0)))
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

MAX_UPLOAD_RETRIES=3
attempt=1
HTTP_CODE=""
BODY=""

while [ "$attempt" -le "$MAX_UPLOAD_RETRIES" ]; do
    RESPONSE=$(curl -s -w "\n%{http_code}" \
        -H "X-Api-Token: $CF_API_KEY" \
        -F "metadata=$METADATA" \
        -F "file=@$ZIP_FILE" \
        "$BASE_URL/api/projects/$PROJECT_ID/upload-file")

    HTTP_CODE=$(echo "$RESPONSE" | tail -1)
    BODY=$(echo "$RESPONSE" | sed '$d')

    if [ "$HTTP_CODE" = "200" ]; then
        break
    fi

    if [[ "$HTTP_CODE" =~ ^5[0-9][0-9]$ ]] && [ "$attempt" -lt "$MAX_UPLOAD_RETRIES" ]; then
        print_info "CurseForge returned HTTP $HTTP_CODE (attempt $attempt/$MAX_UPLOAD_RETRIES). Retrying in 3s..."
        sleep 3
        attempt=$((attempt + 1))
        continue
    fi

    break
done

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

# ── Step 6: Upload to Wago (optional) ────────────────────────────────────────
if [ -n "$WAGO_API_KEY" ] && [ -n "$WAGO_PROJECT_ID" ]; then
    print_step "Fetching game versions from Wago..."

    WAGO_GAME_JSON=$(curl -sf "$WAGO_BASE_URL/api/data/game")

    WAGO_PATCH=$(echo "$WAGO_GAME_JSON" | python3 -c "
import sys, json
data = json.load(sys.stdin)
target = '${WOW_VERSION}'

patches = (((data or {}).get('patches') or {}).get('retail') or [])
patches = [p for p in patches if isinstance(p, str)]

def to_tuple(version_name):
    try:
        parts = [int(p) for p in version_name.split('.')]
        while len(parts) < 3:
            parts.append(0)
        return tuple(parts[:3])
    except Exception:
        return None

target_t = to_tuple(target)
if target in patches:
    print(target)
    raise SystemExit(0)

valid = [(p, to_tuple(p)) for p in patches]
valid = [(p, t) for p, t in valid if t is not None]
if not valid:
    sys.exit('No valid retail patches found from Wago API')

if target_t is not None:
    lte = [p for p, t in valid if t <= target_t]
    if lte:
        lte.sort(key=to_tuple)
        print(lte[-1])
        raise SystemExit(0)

valid.sort(key=lambda item: item[1])
print(valid[-1][0])
")

    print_success "Using Wago retail patch: $WAGO_PATCH"

    WAGO_STABILITY="$RELEASE_TYPE"
    if [ "$WAGO_STABILITY" = "release" ]; then
        WAGO_STABILITY="stable"
    fi

    print_step "Preparing Wago upload metadata..."
    WAGO_METADATA=$(python3 -c "
import json, sys
changelog = sys.stdin.read()
print(json.dumps({
    'label': '${ADDON_NAME} ${VERSION}',
    'supported_retail_patches': ['${WAGO_PATCH}'],
    'stability': '${WAGO_STABILITY}',
    'changelog': changelog
}))
" <<< "$CHANGELOG")

    print_step "Uploading ${ZIP_FILE} to Wago (stability: ${WAGO_STABILITY})..."

    MAX_WAGO_RETRIES=3
    wago_attempt=1
    WAGO_HTTP_CODE=""
    WAGO_BODY=""

    while [ "$wago_attempt" -le "$MAX_WAGO_RETRIES" ]; do
        WAGO_RESPONSE=$(curl -s -w "\n%{http_code}" \
            -H "authorization: Bearer $WAGO_API_KEY" \
            -H "accept: application/json" \
            -F "metadata=$WAGO_METADATA" \
            -F "file=@$ZIP_FILE" \
            "$WAGO_BASE_URL/api/projects/$WAGO_PROJECT_ID/version")

        WAGO_HTTP_CODE=$(echo "$WAGO_RESPONSE" | tail -1)
        WAGO_BODY=$(echo "$WAGO_RESPONSE" | sed '$d')

        if [ "$WAGO_HTTP_CODE" = "200" ] || [ "$WAGO_HTTP_CODE" = "201" ]; then
            break
        fi

        if [[ "$WAGO_HTTP_CODE" =~ ^5[0-9][0-9]$ ]] && [ "$wago_attempt" -lt "$MAX_WAGO_RETRIES" ]; then
            print_info "Wago returned HTTP $WAGO_HTTP_CODE (attempt $wago_attempt/$MAX_WAGO_RETRIES). Retrying in 3s..."
            sleep 3
            wago_attempt=$((wago_attempt + 1))
            continue
        fi

        break
    done

    if [ "$WAGO_HTTP_CODE" = "200" ] || [ "$WAGO_HTTP_CODE" = "201" ]; then
        echo ""
        print_success "Wago upload successful!"
        print_success "🔗 https://addons.wago.io/addons/$WAGO_PROJECT_ID"
        echo ""
    else
        print_error "Wago upload failed (HTTP $WAGO_HTTP_CODE): $WAGO_BODY"
        exit 1
    fi
else
    print_info "Skipping Wago upload (set WAGO_API_KEY and WAGO_PROJECT_ID to enable it)."
fi
