#!/usr/bin/env bash
set -euo pipefail

###############################################################################
# Publish Script
# Builds the ZIP (via build.sh) and uploads it to CurseForge.
#
# Required values:
#   CF_API_KEY      - Environment variable or .env
#   CF_PROJECT_ID   - Environment variable or .env
#   WAGO_API_KEY    - Environment variable or .env
#   WAGO_PROJECT_ID - Environment variable or .env
#   VERSION         - Read from source/*.toc
#   INTERFACE       - Read from source/*.toc
#   WOW_VERSION     - Environment variable or derived from ## Interface
###############################################################################

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

if [ -f ".env" ]; then
    set -o allexport
    source .env
    set +o allexport
fi

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_step() { echo -e "${YELLOW}[STEP]${NC} $1"; }
print_success() { echo -e "${GREEN}[✓]${NC} $1"; }
print_error() { echo -e "${RED}[✗]${NC} $1"; }
print_info() { echo -e "${BLUE}[i]${NC} $1"; }

SOURCE_DIR="source"
RELEASE_DIR="releases"
CF_API_BASE="${CF_API_BASE:-https://wow.curseforge.com}"
WAGO_API_BASE="${WAGO_API_BASE:-https://addons.wago.io}"
RELEASE_TYPE="${RELEASE_TYPE:-release}"
CHANGELOG_FILE="CHANGELOG.md"

TOC_FILE=""
ADDON_NAME=""
VERSION=""
INTERFACE=""
WOW_VERSION="${WOW_VERSION:-}"
ZIP_FILE=""
GAME_VERSION_ID=""
WAGO_PATCH=""
CHANGELOG_TEXT=""
CF_API_KEY="${CF_API_KEY:-}"
CF_PROJECT_ID="${CF_PROJECT_ID:-}"
WAGO_API_KEY="${WAGO_API_KEY:-}"
WAGO_PROJECT_ID="${WAGO_PROJECT_ID:-}"

require_value() {
    local value="$1"
    local name="$2"

    if [ -z "$value" ]; then
        print_error "Missing required value: $name"
        exit 1
    fi
}

detect_toc_file() {
    local toc_count
    toc_count=$(find "$SOURCE_DIR" -maxdepth 1 -type f -name '*.toc' | wc -l | awk '{print $1}')

    if [ "$toc_count" = "0" ]; then
        print_error "Missing required value: TOC_FILE in $SOURCE_DIR"
        exit 1
    fi

    if [ "$toc_count" != "1" ]; then
        print_error "Expected exactly one TOC file in $SOURCE_DIR"
        exit 1
    fi

    TOC_FILE=$(find "$SOURCE_DIR" -maxdepth 1 -type f -name '*.toc' | head -n1)
    ADDON_NAME="$(basename "$TOC_FILE" .toc)"
}

read_toc_field() {
    local field_name="$1"
    grep -m1 "^## ${field_name}:" "$TOC_FILE" | sed "s/## ${field_name}:[[:space:]]*//" | tr -d '[:space:]'
}

load_metadata() {
    VERSION="$(read_toc_field "Version")"
    INTERFACE="$(read_toc_field "Interface")"

    require_value "$ADDON_NAME" "ADDON_NAME"
    require_value "$VERSION" "Version in $TOC_FILE"
    require_value "$INTERFACE" "Interface in $TOC_FILE"

    if [ -z "$WOW_VERSION" ]; then
        if [[ "$INTERFACE" =~ ^[0-9]{6}$ ]]; then
            WOW_VERSION="$((10#${INTERFACE:0:2})).$((10#${INTERFACE:2:2})).$((10#${INTERFACE:4:2}))"
        fi
    fi

    require_value "$WOW_VERSION" "WOW_VERSION env var or 6-digit Interface in $TOC_FILE"
    ZIP_FILE="$RELEASE_DIR/${ADDON_NAME}-${VERSION}.zip"
}

validate_environment() {
    require_value "$CF_API_KEY" "CF_API_KEY"
    require_value "$CF_PROJECT_ID" "CF_PROJECT_ID"
    require_value "$WAGO_API_KEY" "WAGO_API_KEY"
    require_value "$WAGO_PROJECT_ID" "WAGO_PROJECT_ID"

    if [ ! -f "$CHANGELOG_FILE" ]; then
        print_error "Missing required value: $CHANGELOG_FILE"
        exit 1
    fi

    if [[ "$RELEASE_TYPE" != "alpha" && "$RELEASE_TYPE" != "beta" && "$RELEASE_TYPE" != "release" ]]; then
        print_error "Missing required value: valid RELEASE_TYPE (alpha, beta, release)"
        exit 1
    fi

    for tool in curl python3 bash; do
        if ! command -v "$tool" >/dev/null 2>&1; then
            print_error "Missing required value: tool '$tool' is not installed"
            exit 1
        fi
    done

    CHANGELOG_TEXT="$(cat "$CHANGELOG_FILE")"
    require_value "$CHANGELOG_TEXT" "content in $CHANGELOG_FILE"
}

print_header() {
    echo ""
    echo -e "${BLUE}╔════════════════════════════════════════════════════════════════╗${NC}"
    printf "${BLUE}║ %-62s ║${NC}\n" "${ADDON_NAME} - Publish Script"
    printf "${BLUE}║ %-62s ║${NC}\n" "Version ${VERSION} | WoW ${WOW_VERSION}"
    echo -e "${BLUE}╚════════════════════════════════════════════════════════════════╝${NC}"
    echo ""
}

build_zip() {
    print_step "Building ZIP via build.sh..."
    bash "$SCRIPT_DIR/build.sh"

    if [ ! -f "$ZIP_FILE" ]; then
        print_error "Missing required value: ZIP file $ZIP_FILE"
        exit 1
    fi

    print_success "ZIP ready: $ZIP_FILE"
}

fetch_game_version_id() {
    print_step "Fetching game version ID for WoW ${WOW_VERSION}..."

    local curl_output
    local curl_exit
    local http_code
    local versions_json

    set +e
    curl_output="$(curl -sS \
        --connect-timeout "${CURL_CONNECT_TIMEOUT:-8}" \
        --max-time "${CURL_MAX_TIME:-45}" \
        --retry "${CURL_RETRY_COUNT:-2}" \
        --retry-delay "${CURL_RETRY_DELAY:-2}" \
        --retry-all-errors \
        -w "\n%{http_code}" \
        -H "X-Api-Token: $CF_API_KEY" \
        "$CF_API_BASE/api/game/versions")"
    curl_exit=$?
    set -e

    if [ $curl_exit -ne 0 ]; then
        print_error "Could not reach CurseForge versions API (curl exit $curl_exit)."
        print_info "Try again or set CF_API_BASE if you use a custom endpoint."
        print_info "You can also increase timeout with CURL_MAX_TIME (current: ${CURL_MAX_TIME:-45}s)."
        exit 1
    fi

    http_code="$(echo "$curl_output" | tail -1)"
    versions_json="$(echo "$curl_output" | sed '$d')"

    if [[ ! "$http_code" =~ ^[0-9]{3}$ ]]; then
        print_error "Unexpected response from CurseForge versions API (missing HTTP status)."
        exit 1
    fi

    if [ "$http_code" -lt 200 ] || [ "$http_code" -ge 300 ]; then
        print_error "CurseForge versions API returned HTTP $http_code"
        if [ -n "$versions_json" ]; then
            print_info "Response: $(echo "$versions_json" | tr '\n' ' ' | sed 's/[[:space:]]\+/ /g' | cut -c1-260)"
        fi
        exit 1
    fi

    GAME_VERSION_ID="$(echo "$versions_json" | python3 -c '
import json
import sys

raw = json.load(sys.stdin)
versions = raw if isinstance(raw, list) else []
target = sys.argv[1]

for version in versions:
    if str(version.get("name")) == target:
        print(version.get("id", ""))
        raise SystemExit(0)

print("", end="")
' "$WOW_VERSION")"

    if [ -z "$GAME_VERSION_ID" ]; then
        print_error "Missing required value: CurseForge game version ID for WOW_VERSION=$WOW_VERSION"
        print_info "Tip: verify WOW_VERSION (example: 12.0.1)."
        exit 1
    fi

    print_success "Using game version ID: $GAME_VERSION_ID"
}

fetch_wago_patch() {
    print_step "Fetching Wago patch for WoW ${WOW_VERSION}..."

    local game_json
    game_json="$(curl -sf "$WAGO_API_BASE/api/data/game")"

    WAGO_PATCH="$(echo "$game_json" | python3 -c '
import json
import sys

data = json.load(sys.stdin)
target = sys.argv[1]
patches = (((data or {}).get("patches") or {}).get("retail") or [])

for patch in patches:
    if str(patch) == target:
        print(patch)
        raise SystemExit(0)

print("", end="")
' "$WOW_VERSION")"

    if [ -z "$WAGO_PATCH" ]; then
        print_error "Missing required value: Wago retail patch for WOW_VERSION=$WOW_VERSION"
        exit 1
    fi

    print_success "Using Wago patch: $WAGO_PATCH"
}

upload_to_curseforge() {
    print_step "Uploading ${ZIP_FILE} to CurseForge..."

    local metadata
    metadata="$(python3 -c '
import json
import sys

print(json.dumps({
    "changelog": sys.argv[1],
    "changelogType": "markdown",
    "displayName": sys.argv[2],
    "gameVersions": [int(sys.argv[3])],
    "releaseType": sys.argv[4],
}))
' "$CHANGELOG_TEXT" "${ADDON_NAME} ${VERSION}" "$GAME_VERSION_ID" "$RELEASE_TYPE")"

    local response
    local http_code
    local body
    local file_id

    response="$(curl -s -w "\n%{http_code}" \
        -H "X-Api-Token: $CF_API_KEY" \
        -F "metadata=$metadata" \
        -F "file=@$ZIP_FILE" \
        "$CF_API_BASE/api/projects/$CF_PROJECT_ID/upload-file")"

    http_code="$(echo "$response" | tail -1)"
    body="$(echo "$response" | sed '$d')"

    if [ "$http_code" != "200" ] && [ "$http_code" != "201" ]; then
        print_error "CurseForge upload failed (HTTP $http_code): $body"
        exit 1
    fi

    file_id="$(echo "$body" | python3 -c '
import json
import sys

raw = json.load(sys.stdin)
if isinstance(raw, dict):
    print(raw.get("id", ""))
else:
    print("")
')"

    if [ -z "$file_id" ]; then
        print_error "Missing required value: file ID in CurseForge response"
        exit 1
    fi

    print_success "CurseForge upload successful! File ID: $file_id"
}

upload_to_wago() {
    print_step "Uploading ${ZIP_FILE} to Wago..."

    local wago_stability="$RELEASE_TYPE"
    if [ "$wago_stability" = "release" ]; then
        wago_stability="stable"
    fi

    local metadata
    metadata="$(python3 -c '
import json
import sys

print(json.dumps({
    "label": sys.argv[1],
    "supported_retail_patches": [sys.argv[2]],
    "stability": sys.argv[3],
    "changelog": sys.argv[4],
}))
' "${ADDON_NAME} ${VERSION}" "$WAGO_PATCH" "$wago_stability" "$CHANGELOG_TEXT")"

    local response
    local http_code
    local body

    response="$(curl -s -w "\n%{http_code}" \
        -H "authorization: Bearer $WAGO_API_KEY" \
        -H "accept: application/json" \
        -F "metadata=$metadata" \
        -F "file=@$ZIP_FILE" \
        "$WAGO_API_BASE/api/projects/$WAGO_PROJECT_ID/version")"

    http_code="$(echo "$response" | tail -1)"
    body="$(echo "$response" | sed '$d')"

    if [ "$http_code" != "200" ] && [ "$http_code" != "201" ]; then
        print_error "Wago upload failed (HTTP $http_code): $body"
        exit 1
    fi

    print_success "Wago upload successful!"
}

main() {
    detect_toc_file
    load_metadata
    validate_environment
    print_header
    build_zip
    fetch_game_version_id
    fetch_wago_patch
    upload_to_curseforge
    upload_to_wago
}

main
