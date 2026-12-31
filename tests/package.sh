#!/usr/bin/env bash
# Exercise both install modes in a disposable AddOns folder, never in the game.
set -euo pipefail
unset CDPATH
cd "$(dirname "${BASH_SOURCE[0]}")/.."
root=$PWD
for script in install-local.sh scripts/*.sh tests/*.sh; do bash -n "$script"; done
bash scripts/publish.sh --check
stage=$(mktemp -d "${TMPDIR:-/tmp}/cmarker-test.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT
export WOW_RETAIL="$stage/test game/Interface/AddOns"
mkdir -p "$WOW_RETAIL"
cd "$stage"
target="$WOW_RETAIL/Cmarker"
bash "$root/install-local.sh" copy
[[ -d $target && ! -L $target ]]
diff -qr "$root/source" "$target"
bash "$root/install-local.sh" symlink
[[ -L $target && $target -ef "$root/source" ]]
bash "$root/install-local.sh" copy
[[ ! -L $target ]]
diff -qr "$root/source" "$target"
echo "PASS installation and packaging"
