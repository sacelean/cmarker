#!/bin/bash

###############################################################################
# CMarker - CurseForge Deployment Script
# Version: 1.3.0
# Compatible with: WoW 12.0.1+
###############################################################################

set -e  # Exit on error

# Change to project root (parent of the scripts directory) regardless of where the script is called from
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
ADDON_NAME="Cmarker"
VERSION=$(grep -m1 '^## Version:' "source/$ADDON_NAME.toc" | sed 's/## Version:[[:space:]]*//' | tr -d '[:space:]')
PACKAGE_NAME="${ADDON_NAME}-${VERSION}"
BUILD_DIR="build"
RELEASE_DIR="releases"

###############################################################################
# Functions
###############################################################################

print_header() {
    echo -e "${BLUE}"
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║           CMarker - CurseForge Deployment Script               ║"
    echo "║                       Version ${VERSION}                       ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

print_step() {
    echo -e "${YELLOW}[STEP]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[✓]${NC} $1"
}

print_error() {
    echo -e "${RED}[✗]${NC} $1"
}

print_info() {
    echo -e "${BLUE}[i]${NC} $1"
}

# Validate environment
validate_environment() {
    print_step "Validating environment..."
    
    if [ ! -f "source/Cmarker.lua" ] || [ ! -f "source/Cmarker.toc" ]; then
        print_error "Required files not found. Are you in the cmarker directory?"
        exit 1
    fi
    
    # Check for required tools
    for tool in zip git; do
        if ! command -v $tool &> /dev/null; then
            print_error "$tool is not installed"
            exit 1
        fi
    done
    
    print_success "Environment validation passed"
}

# Clean build directories
clean_build() {
    print_step "Cleaning previous builds..."
    
    rm -rf "$BUILD_DIR" 2>/dev/null || true
    rm -rf "$RELEASE_DIR" 2>/dev/null || true
    
    print_success "Build directories cleaned"
}

# Create package structure
create_package() {
    print_step "Creating package structure..."
    
    mkdir -p "$BUILD_DIR/$ADDON_NAME"
    
    # Copy addon files
    cp source/Cmarker.lua "$BUILD_DIR/$ADDON_NAME/"
    cp source/Cmarker.toc "$BUILD_DIR/$ADDON_NAME/"
    cp source/CharacterMarkerOptions.lua "$BUILD_DIR/$ADDON_NAME/"
    
    print_success "Package structure created"
}

# Create ZIP file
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
    
    local zip_size=$(du -h "$RELEASE_DIR/${PACKAGE_NAME}.zip" | cut -f1)
    print_success "ZIP file created: ${PACKAGE_NAME}.zip (${zip_size})"
}

# Create summary report
create_summary() {
    print_step "Creating deployment summary..."
    
    local zip_file="$RELEASE_DIR/${PACKAGE_NAME}.zip"
    local zip_size=$(du -h "$zip_file" | cut -f1)
    
    cat > "$RELEASE_DIR/DEPLOYMENT_SUMMARY.txt" << EOF
╔════════════════════════════════════════════════════════════════╗
║            CMarker v${VERSION} - Deployment Summary            ║
║                   $(date '+%Y-%m-%d %H:%M:%S')                 ║
╚════════════════════════════════════════════════════════════════╝

✅ DEPLOYMENT COMPLETE

📦 Package Information:
   Name: ${PACKAGE_NAME}
   ZIP File: ${PACKAGE_NAME}.zip
   Size: ${zip_size}
   Location: ./${RELEASE_DIR}/

📂 Contents:
   ✓ Cmarker.lua
   ✓ Cmarker.toc
   ✓ CharacterMarkerOptions.lua

📋 Version Information:
   Current: 1.3.0
   Previous: 1.2.0
   Interface: 120001 (WoW 12.0.1+)

🎯 Next Steps:

1. Review the files in the releases/ directory:
   - ${PACKAGE_NAME}.zip (upload to CurseForge)
   - CURSEFORGE_INFO.txt (copy-paste info)
   - UPLOAD_INSTRUCTIONS.md (detailed guide)
   - DEPLOYMENT_SUMMARY.txt (this file)

2. Log in to CurseForge:
   https://www.curseforge.com/wow/addons/cmarker

3. Go to: Manage Project → File Management

4. Create New Release:
   - Upload: ${PACKAGE_NAME}.zip
   - Version: 1.3.0
   - Channel: Release
   - Description: See CURSEFORGE_INFO.txt

5. Publish and wait for moderation (10-30 min)

📞 Support Resources:
   - CurseForge Help: https://support.curseforge.com
   - WoW Addon Guide: https://www.curseforge.com/wow/addons

🚀 You're ready to deploy!

EOF
    
    print_success "Deployment summary created"
}

# Final summary
final_summary() {
    echo ""
    echo -e "${GREEN}"
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║                  BUILD COMPLETED SUCCESSFULLY                  ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    echo ""
    echo -e "${BLUE}📂 Build Location:${NC}"
    echo "   $PWD/$RELEASE_DIR/"
    echo ""
    echo -e "${BLUE}📦 Files Ready:${NC}"
    echo "   • ${PACKAGE_NAME}.zip                (UPLOAD THIS TO CURSEFORGE)"
    echo "   • DEPLOYMENT_SUMMARY.txt            (This summary)"
    echo ""
    echo -e "${BLUE}🚀 Next Step:${NC}"
    echo "   1. Run publish.sh to upload to CurseForge and create release"
    echo ""
    echo -e "${YELLOW}💡 Pro Tips:${NC}"
    echo "   • Test the ZIP file before uploading"
    echo "   • The ZIP should extract to: source/"
    echo "   • Make sure all 3 Lua files are included"
    echo "   • Check the structure: source/Cmarker.lua, etc."
    echo ""
}

###############################################################################
# Main Execution
###############################################################################

main() {
    print_header
    
    validate_environment
    clean_build
    create_package
    create_zip
    create_summary
    final_summary
}

# Run main function
main

exit 0
