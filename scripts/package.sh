# Shared by build, install and publish. Resolve paths relative to this script.
readonly ADDON_NAME=Cmarker
package_root=$(cd -P -- "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
readonly SOURCE_DIR="$package_root/source"
readonly TOC_FILE="$SOURCE_DIR/$ADDON_NAME.toc"

fail() { printf '%s\n' "$*" >&2; exit 1; }

read_toc_field() {
    awk -v key="$1:" '$1 == "##" && $2 == key {gsub(/\r/, "", $3); print $3; exit}' "$TOC_FILE"
}

load_package() {
    [[ -d "$SOURCE_DIR" && ! -L "$SOURCE_DIR" ]] || fail "Invalid source directory: $SOURCE_DIR"
    local tocs=("$SOURCE_DIR"/*.toc) file
    [[ ${#tocs[@]} == 1 && ${tocs[0]} == "$TOC_FILE" && -f "$TOC_FILE" && ! -L "$TOC_FILE" ]] ||
        fail "Expected only $ADDON_NAME.toc in source/"
    VERSION="$(read_toc_field Version)"
    INTERFACE="$(read_toc_field Interface)"
    [[ "$VERSION" =~ ^[0-9][a-zA-Z0-9.-]*$ && "$INTERFACE" =~ ^[0-9]{6}$ ]] ||
        fail "Invalid Version or Interface in $TOC_FILE"

    FILES=()
    while IFS= read -r file || [[ -n "$file" ]]; do
        file=${file%$'\r'}
        [[ "$file" =~ ^[[:space:]]*($|#) ]] && continue
        # The addon uses flat paths. Never copy outside the staging folder.
        [[ "$file" =~ ^[[:alnum:]_-]+[.](lua|xml)$ && -f "$SOURCE_DIR/$file" && ! -L "$SOURCE_DIR/$file" ]] ||
            fail "Invalid or missing TOC entry: $file"
        FILES+=("$file")
    done < "$TOC_FILE"
    (( ${#FILES[@]} > 0 )) || fail "No files listed in $TOC_FILE"
}

copy_package() {
    local file
    mkdir "$1"
    cp "$TOC_FILE" "$1/"
    for file in "${FILES[@]}"; do cp "$SOURCE_DIR/$file" "$1/"; done
}
