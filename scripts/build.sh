#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
source scripts/package.sh
load_package
command -v zip >/dev/null || fail "zip is required"

# Always build a new archive, retaining unrelated files and earlier releases.
mkdir -p releases
stage=$(mktemp -d "$PWD/releases/.build.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT
copy_package "$stage/$ADDON_NAME"
archive="releases/$ADDON_NAME-$VERSION.zip"
[[ ! -d "$archive" && ! -L "$archive" ]] || fail "Unexpected archive destination: $archive"
# Keep the same checksum across checks and uploads from the same checkout.
# Strip OS-specific ZIP extras and preserve the timestamps of the input files.
for file in "$stage/$ADDON_NAME"/*; do
    touch -r "$SOURCE_DIR/${file##*/}" "$file"
done
touch -r "$TOC_FILE" "$stage/$ADDON_NAME"
(cd "$stage" && TZ=UTC zip -X -q package.zip "$ADDON_NAME/" "$ADDON_NAME"/*)
mv -f "$stage/package.zip" "$archive"
echo "Built $archive (Interface $INTERFACE)"
