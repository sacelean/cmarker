#!/usr/bin/env bash
# Run from any directory. With no flags this publishes to CurseForge.
set -euo pipefail

cd "$(dirname "$0")/.."
source scripts/package.sh

usage() {
    cat <<'HELP'
Usage: bash scripts/publish.sh [--check | --preflight]
  --check       Build and check the ZIP and release notes offline. Ignore .env.
  --preflight   Also check configuration and remote patch lists. No uploads.
  No mode flag  Check CurseForge, then upload the release.
HELP
}

mode=publish
target=curseforge
while (( $# )); do
    case "$1" in
        --check|--preflight)
            [[ "$mode" == publish ]] || fail "Choose one check mode."
            mode="$1" ;;
        -h|--help) usage; exit 0 ;;
        *) usage >&2; exit 1 ;;
    esac
    shift
done
readonly mode target

if [[ "$mode" != --check && -f .env ]]; then
    # The local .env is a trusted shell file. Do not export it to the build.
    source ./.env
fi
CF_API_BASE="${CF_API_BASE:-https://wow.curseforge.com}"
RELEASE_TYPE="${RELEASE_TYPE:-beta}"
case "$RELEASE_TYPE" in
    alpha|beta|release) ;;
    *) fail "Invalid RELEASE_TYPE (expected release, beta or alpha)." ;;
esac
for tool in bash python3 zip; do
    command -v "$tool" >/dev/null || fail "Missing tool: $tool"
done

load_package
patch="$((10#${INTERFACE:0:2})).$((10#${INTERFACE:2:2})).$((10#${INTERFACE:4:2}))"
if [[ -n "${WOW_VERSION:-}" && "${WOW_VERSION:-}" != "$patch" ]]; then
    printf 'Ignoring WOW_VERSION=%s. Interface %s selects WoW %s.\n' "${WOW_VERSION:-}" "$INTERFACE" "$patch" >&2
fi
archive="releases/$ADDON_NAME-$VERSION.zip"
label="CharPosition $VERSION"
printf '%s | WoW %s | %s | %s\n' "$label" "$patch" "$RELEASE_TYPE" "$target"

notes="$(python3 - "$VERSION" <<'PY'
import re, sys
from pathlib import Path
path = Path("CHANGELOG.md")
if not path.is_file():
    sys.exit("Missing CHANGELOG.md")
text = path.read_text(encoding="utf-8-sig").strip()
heading = "### " + sys.argv[1] + " ·"
sections = [s.strip() for s in re.split(r"(?m)(?=^#{1,3} )", text) if s.strip()]
sections = [s for s in sections if s.startswith(heading)]
if len(sections) != 1:
    sys.exit("Start CHANGELOG.md with " + heading)
if not sections[0].partition("\n")[2].strip():
    sys.exit("Empty release notes for " + heading)
print(sections[0])
PY
)"
bash scripts/build.sh
python3 - "$archive" "$ADDON_NAME" "$TOC_FILE" "${FILES[@]}" <<'PY'
import hashlib, sys, zipfile
from pathlib import Path
archive, folder, toc, *files = sys.argv[1:]
toc = Path(toc)
expected = {folder + "/" + name: toc.parent / name for name in [toc.name, *files]}
with zipfile.ZipFile(archive) as z:
    names = z.namelist()
    allowed = set(expected) | {folder + "/"}
    if len(names) != len(set(names)) or set(names) != allowed:
        sys.exit("Unexpected archive layout, duplicated, extra or missing files")
    for name, source in expected.items():
        if z.read(name) != source.read_bytes():
            sys.exit("ZIP and source differ for " + name)
print("Checked %d files. SHA-256 %s" % (len(expected), hashlib.sha256(Path(archive).read_bytes()).hexdigest()))
PY
printf '\n%s\n\n' "$notes"
if [[ "$mode" == --check ]]; then
    echo "Offline check passed. No credentials loaded or requests sent."
    exit 0
fi

command -v curl >/dev/null || fail "Missing tool: curl"
if [[ "$target" != wago ]]; then
    CF_PROJECT_ID="${CF_PROJECT_ID:-1479038}"
    [[ "$CF_PROJECT_ID" =~ ^[0-9]+$ ]] || fail "Invalid CF_PROJECT_ID"
    : "${CF_API_KEY:?Missing CF_API_KEY}"
fi

tmp=$(mktemp -d "${TMPDIR:-/tmp}/cmarker-publish.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT

# Keep tokens off the command line. Only GETs are safe to retry automatically.
request() {
    local service="$1" url="$2" header="$3" payload="${4:-}" code
    local options=()
    if [[ -z "$payload" ]]; then
        options=(--retry "${CURL_RETRY_COUNT:-2}" --retry-delay "${CURL_RETRY_DELAY:-2}" --max-time "${CURL_MAX_TIME:-45}")
    else
        options=(--form-string "metadata=$payload" -F "file=@$archive" --max-time "${CURL_UPLOAD_TIMEOUT:-180}")
        printf 'Uploading %s to %s...\n' "$archive" "$service"
    fi
    if ! code=$(printf '%s\n' "$header" | curl -q -sS -H @- -H "Accept: application/json" \
        --connect-timeout "${CURL_CONNECT_TIMEOUT:-8}" "${options[@]}" -o "$tmp/body" -w '%{http_code}' "$url"); then
        fail "$service connection failed. Check the service before retrying an upload."
    fi
    case "$code" in
        200|201) ;;
        401|403) fail "$service rejected the credentials or project access (HTTP $code)." ;;
        404) fail "$service could not find the endpoint or project (HTTP 404)." ;;
        *) fail "$service returned HTTP $code. Check the project and release details." ;;
    esac
}

# Resolve the game version before uploading.
metadata() {
    python3 - "$tmp/body" "$1" "$patch" "$label" "$RELEASE_TYPE" "$notes" <<'PY'
import json, sys
path, service, patch, label, channel, notes = sys.argv[1:]
try:
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
except (ValueError, OSError):
    sys.exit("Invalid game catalog from " + service)
if service == "CurseForge":
    versions = data if isinstance(data, list) else []
    ids = {int(v["id"]) for v in versions if isinstance(v, dict) and v.get("name") == patch
           and str(v.get("id", "")).isdigit() and int(v["id"]) > 0}
    if len(ids) != 1:
        sys.exit("Expected one CurseForge game version ID for WoW " + patch)
    result = dict(displayName=label, changelog=notes, changelogType="markdown",
                  gameVersions=list(ids), releaseType=channel)
print(json.dumps(result))
PY
}

if [[ "$target" != wago ]]; then
    request CurseForge "$CF_API_BASE/api/game/versions" "X-Api-Token: $CF_API_KEY"
    cf_payload=$(metadata CurseForge)
    echo "CurseForge lists WoW $patch."
fi
if [[ "$mode" == --preflight ]]; then
    echo "Preflight passed. No uploads. Write access is checked only when uploading."
    exit 0
fi

if [[ "$target" != wago ]]; then
    request CurseForge "$CF_API_BASE/api/projects/$CF_PROJECT_ID/upload-file" \
        "X-Api-Token: $CF_API_KEY" "$cf_payload"
    file_id=$(python3 - "$tmp/body" <<'PY'
import json, sys
try:
    with open(sys.argv[1], encoding="utf-8") as f:
        result = json.load(f)
except (ValueError, OSError):
    result = {}
value = str(result.get("id", "")) if isinstance(result, dict) else ""
if not value.isdigit() or int(value) <= 0:
    sys.exit("No valid CurseForge file ID. Check the project before retrying.")
print(value)
PY
)
    echo "CurseForge upload successful. File ID $file_id."
fi
