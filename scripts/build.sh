#!/bin/bash

###############################################################################
# Build Script
###############################################################################

set -e  # Exit on error

# Change to project root (parent of the scripts directory) regardless of where called from
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
SOURCE_DIR="source"
TOC_FILE=$(find "$SOURCE_DIR" -maxdepth 1 -type f -name '*.toc' | head -n1)
TOC_BASENAME="$(basename "$TOC_FILE")"
ADDON_NAME="${TOC_BASENAME%.toc}"
VERSION=$(grep -m1 '^## Version:' "$TOC_FILE" | sed 's/## Version:[[:space:]]*//' | tr -d '[:space:]')
INTERFACE=$(grep -m1 '^## Interface:' "$TOC_FILE" | sed 's/## Interface:[[:space:]]*//' | tr -d '[:space:]')
PACKAGE_NAME="${ADDON_NAME}-${VERSION}"
BUILD_DIR="build"
RELEASE_DIR="releases"

###############################################################################
# Functions
###############################################################################

print_header() {
    echo -e "${BLUE}"
    echo "╔════════════════════════════════════════════════════════════════╗"
    printf "║ %-62s ║\n" "${ADDON_NAME} - Build Script"
    printf "║ %-62s ║\n" "Version ${VERSION} | Interface ${INTERFACE}"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

print_step() { echo -e "${YELLOW}[STEP]${NC} $1"; }
print_success() { echo -e "${GREEN}[✓]${NC} $1"; }
print_error() { echo -e "${RED}[✗]${NC} $1"; }
print_info() { echo -e "${BLUE}[i]${NC} $1"; }

get_toc_content_files() {
    # Read package content exactly as declared in TOC order.
    awk '
        {
            gsub(/\r/, "")
            line = $0
            sub(/^[[:space:]]+/, "", line)
            sub(/[[:space:]]+$/, "", line)
        }
        line == "" { next }
        line ~ /^##/ { next }
        line ~ /^#/  { next }
        { print line }
    ' "$TOC_FILE"
}

validate_environment() {
    print_step "Validating environment..."

    if [ -z "$TOC_FILE" ] || [ ! -f "$TOC_FILE" ]; then
        print_error "TOC file not found in $SOURCE_DIR"
        exit 1
    fi

    local toc_content_files=()
    while IFS= read -r content_file; do
        toc_content_files+=("$content_file")
    done < <(get_toc_content_files)

    if [ ${#toc_content_files[@]} -eq 0 ]; then
        print_error "No packaged files found in $TOC_FILE"
        exit 1
    fi

    for f in "$TOC_FILE"; do
        if [ ! -f "$f" ]; then
            print_error "Required file not found: $f"
            exit 1
        fi
    done

    for f in "${toc_content_files[@]}"; do
        local source_file="$SOURCE_DIR/$f"
        if [ ! -f "$source_file" ]; then
            print_error "Required file not found: $source_file"
            exit 1
        fi
    done

    print_info "Validated ${#toc_content_files[@]} packaged file(s) from $TOC_FILE"

    for tool in zip git; do
        if ! command -v "$tool" &> /dev/null; then
            print_error "$tool is not installed"
            exit 1
        fi
    done

    print_success "Environment validation passed"
}

load_metadata() {

    if [ -z "$VERSION" ] || [ -z "$INTERFACE" ]; then
        print_error "Could not read Version or Interface from $TOC_FILE"
        exit 1
    fi
    print_info "Loaded metadata: Version ${VERSION}, Interface ${INTERFACE}"   
}

clean_build() {
    print_step "Cleaning previous builds..."
    rm -rf "$BUILD_DIR" 2>/dev/null || true
    rm -rf "$RELEASE_DIR" 2>/dev/null || true
    print_success "Build directories cleaned"
}

create_package() {
    print_step "Creating package structure..."
    mkdir -p "$BUILD_DIR/$ADDON_NAME"
    cp "$TOC_FILE" "$BUILD_DIR/$ADDON_NAME/$TOC_BASENAME"

    while IFS= read -r content_file; do
        local target_path="$BUILD_DIR/$ADDON_NAME/$content_file"
        mkdir -p "$(dirname "$target_path")"
        cp "$SOURCE_DIR/$content_file" "$target_path"
    done < <(get_toc_content_files)

    print_success "Package structure created"
}

create_zip() {
    print_step "Creating ZIP file..."
    mkdir -p "$RELEASE_DIR"
    cd "$BUILD_DIR"

    # Create ZIP excluding unwanted files/folders
    zip -r "../$RELEASE_DIR/${PACKAGE_NAME}.zip" "$ADDON_NAME" \
        -x "$ADDON_NAME/.DS_Store" \
        -x "$ADDON_NAME/.git*" \
        -x "$ADDON_NAME/__pycache__*" \
        -x "$ADDON_NAME/.vscode*" \
        -x "$ADDON_NAME/.idea*" \
        -x "$ADDON_NAME/*.md" \
        -x "$ADDON_NAME/.gitignore" \
        > /dev/null

    cd ..
    local zip_size
    zip_size=$(du -h "$RELEASE_DIR/${PACKAGE_NAME}.zip" | awk '{print $1}')
    print_success "ZIP file created: ${PACKAGE_NAME}.zip (${zip_size})"
}

final_summary() {
    local zip_file="$RELEASE_DIR/${PACKAGE_NAME}.zip"
    local zip_size
    zip_size=$(du -h "$zip_file" | cut -f1)

    echo ""
    echo -e "${GREEN}"
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║                    BUILD SUCCESSFUL                            ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    echo ""
    echo -e "${BLUE}📦 Package Information:${NC}"
    echo "   Name      : ${PACKAGE_NAME}"
    echo "   ZIP File  : ${PACKAGE_NAME}.zip"
    echo "   Size      : ${zip_size}"
    echo "   Interface : ${INTERFACE}"
    echo "   Location  : ./${RELEASE_DIR}/"
    echo ""
    echo -e "${BLUE}📂 Packaged from TOC:${NC}"
    echo "   ✓ ${TOC_FILE}"
    while IFS= read -r content_file; do
        printf '   ✓ %s\n' "$SOURCE_DIR/$content_file"
    done < <(get_toc_content_files)
    echo ""
    echo -e "${BLUE}🎯 Next Steps:${NC}"
    echo "   1. Upload ${PACKAGE_NAME}.zip to CurseForge"
    echo "   2. Or run ./scripts/install-local.sh to install directly for testing"
}

###############################################################################
# Main
###############################################################################

main() {
    validate_environment
    load_metadata
    print_header
    clean_build
    create_package
    create_zip
    final_summary
    print_info "ZIP ready at: releases/${PACKAGE_NAME}.zip"
}

main
