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
VERSION="1.3.0"
PACKAGE_NAME="${ADDON_NAME}-${VERSION}"
BUILD_DIR="build"
RELEASE_DIR="releases"
MARKDOWN_FILES=("BEST_PRACTICES_WOW_12.md" "CHANGELOG.md" "README_INSTALLATION.md" "COLOR_PICKER_UPDATE.md")

###############################################################################
# Functions
###############################################################################

print_header() {
    echo -e "${BLUE}"
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║           CMarker - CurseForge Deployment Script              ║"
    echo "║                       Version ${VERSION}                             ║"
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

# Generate CurseForge metadata
generate_metadata() {
    print_step "Generating CurseForge metadata..."
    
    cat > "$RELEASE_DIR/CURSEFORGE_INFO.txt" << 'EOF'
╔════════════════════════════════════════════════════════════════╗
║        CMarker - CurseForge Upload Information                ║
║                    Version 1.3.0                               ║
╚════════════════════════════════════════════════════════════════╝

📋 RELEASE NOTES (for CurseForge):

Version 1.3.0
=============

✨ NEW FEATURES:
  - Custom color picker for marker
  - Toggle between class color and custom color
  - Horizontal position control (X axis)
  - Vertical position control (Y axis)
  - Size adjustment
  - Marker visibility options

🔧 IMPROVEMENTS:
  - Better zoom-based offset calculation
  - Improved settings panel UI
  - Auto-offset based on camera zoom
  - Combat-only mode
  - Reset to defaults functionality

✅ COMPATIBILITY:
  - World of Warcraft 12.0.1+
  - All classes supported
  - All regions supported

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

📤 UPLOAD STEPS:

1. Go to https://www.curseforge.com/wow/addons/cmarker
2. Click "Manage Project" → "Create a Release"
3. Fill in the fields:
   
   Release Type: Release
   
   Game Version: World of Warcraft 12.0.1
   
   Version Number: 1.3.0
   
   Release Title: Version 1.3.0 - Custom Color Picker
   
   Release Description:
   ────────────────────
   [Copy the "RELEASE NOTES" section above into the description]
   
4. Upload the file: Cmarker-1.3.0.zip
5. Click "Publish"

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

🔑 CHANGELOG:

v1.3.0 (2026-03-13)
───────────────────
- Custom color picker integrated
- Checkbox to toggle custom vs class color
- Color button showing selected color
- Reset button includes color reset
- Full SavedVariables support

v1.2.0
──────
- Horizontal position control (X axis)
- Improved position sliders

v1.1.0
──────
- Initial release
- Vertical offset control
- Auto-offset based on zoom

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

📝 ADDON DESCRIPTION (for project page):

A lightweight addon that displays an arrow marker below your 
character, helping you keep track of your position in raids 
and dungeons.

FEATURES:
─────────
✓ Shows an arrow marker below your character
✓ Automatic adjustment based on camera zoom
✓ Customizable size, position, and color
✓ Class color support with custom color override
✓ Combat-only mode option
✓ Sleek, minimal UI integration
✓ No performance impact

USAGE:
──────
/cmarker on|off    - Toggle marker visibility
/cmarker reset     - Reset to defaults

Interface → AddOns → CMarker - Full settings panel

COMPATIBLE WITH:
─────────────────
World of Warcraft 12.0.1 and newer
All classes and specs
All dungeons and raids

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

🎯 QA CHECKLIST (before upload):

Before uploading to CurseForge, test:

□ Addon loads without errors (/reload)
□ Marker appears below character
□ Size slider works (10-200)
□ Horizontal offset slider works (-200 to +200)
□ Vertical offset slider works (-200 to +200)
□ Color picker opens and updates marker
□ Auto-offset adjusts with camera zoom
□ Combat-only mode works
□ Settings persist after /reload
□ Reset to defaults works
□ No console errors (check with BugSack)

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
EOF
    
    print_success "CurseForge metadata generated"
}

# Generate upload instructions
generate_instructions() {
    print_step "Generating detailed instructions..."
    
    cat > "$RELEASE_DIR/UPLOAD_INSTRUCTIONS.md" << 'EOF'
# CMarker - CurseForge Upload Guide

## Prerequisites
- CurseForge account with addon project access
- The packaged ZIP file: `Cmarker-1.3.0.zip`

## Step-by-Step Upload

### 1. Navigate to Project Page
```
https://www.curseforge.com/wow/addons/cmarker
```

### 2. Go to File Management
- Click on **"Manage Project"** (top right)
- Select **"File Management"** from sidebar
- Or click **"Create a Release"** button directly

### 3. Create New Release
- Click **"Create File"** or **"+ Create New Release"**
- You'll see a form with several fields

### 4. Fill in Release Details

**Release Channel:**
- Select: `Release` (not Alpha or Beta)

**Game Version:**
- Check: `World of Warcraft 12.0.1`
- Also check: Earlier compatible versions if desired

**Version Number:**
```
1.3.0
```

**Release Name:**
```
Version 1.3.0 - Custom Color Picker
```
or
```
CMarker 1.3.0
```

### 5. Add Release Description

Copy and paste this into the description field:

```
Version 1.3.0 - Color Customization & Position Control

✨ NEW FEATURES:
- Custom color picker for the marker
- Toggle between class color and custom color
- Horizontal position adjustment (X axis)
- Vertical position adjustment (Y axis)

🔧 IMPROVEMENTS:
- Better zoom-based offset calculation
- Improved settings panel UI
- Full custom color support

📋 CHANGES FROM v1.2.0:
- Added color picker button in settings
- New "Use custom color" toggle
- Color button showing selected color
- Reset button now includes color reset

🎮 USAGE:
- Open: Interface → AddOns → CMarker
- Or type: /cmarker on|off

Compatible with World of Warcraft 12.0.1+
```

### 6. Upload ZIP File

**Upload Section:**
- Drag and drop `Cmarker-1.3.0.zip` into the upload area
- Or click to browse and select the file
- Wait for the file to upload (progress bar)

### 7. Select Compatibility

**Game Version:**
- Check `World of Warcraft 12.0.1`
- Optionally check earlier versions like 12.0.0

**Module Versions:**
- Leave empty (not required for simple addons)

### 8. Review and Publish

- Review all information
- Click **"Publish"**
- Wait for moderation (usually 10-30 minutes)

## After Upload

### Verify
1. Check project page updates
2. Download the file from CurseForge to verify
3. Extract and test in fresh WoW installation

### Monitor
- Check comments for user feedback
- Watch for bug reports
- Prepare v1.4.0 if issues arise

## Troubleshooting

### File Won't Upload
- Check file size (should be < 5MB)
- Verify ZIP contains `Cmarker` folder with files
- Try different browser or clear cache

### Version Not Showing
- Verify version number format: `1.3.0`
- Check World of Warcraft version selection
- Wait for moderation queue to complete

### ZIP Structure
Correct:
```
Cmarker-1.3.0.zip
└── source/
    ├── Cmarker.lua
    ├── Cmarker.toc
    └── CharacterMarkerOptions.lua
```

Excluded files (NOT in ZIP):
- .DS_Store (macOS)
- .git* (Git files)
- .gitignore
- .md files (documentation)
- .vscode, .idea (IDE files)
- __pycache__ (Python files)

## Optional Enhancements

### Add Screenshots
At the bottom of the project page:
1. Click "Manage Files" → "Upload Screenshot"
2. Show the marker in action
3. Show the settings panel

### Update Project Description
Edit the main project page to include:
- Feature highlights
- Installation instructions
- FAQ section
- Support contacts

## Notes
- WoW addons can take 10-30min for moderation
- Your file must be in the correct folder structure
- Always test on fresh WoW installation before upload
- Keep version numbering semantic (Major.Minor.Patch)

---

**Need Help?**
- CurseForge Support: https://support.curseforge.com
- WoW Addon Docs: https://www.curseforge.com/wow/addons
EOF
    
    print_success "Detailed instructions generated"
}

# Create summary report
create_summary() {
    print_step "Creating deployment summary..."
    
    local zip_file="$RELEASE_DIR/${PACKAGE_NAME}.zip"
    local zip_size=$(du -h "$zip_file" | cut -f1)
    
    cat > "$RELEASE_DIR/DEPLOYMENT_SUMMARY.txt" << EOF
╔════════════════════════════════════════════════════════════════╗
║            CMarker v${VERSION} - Deployment Summary           ║
║                   $(date '+%Y-%m-%d %H:%M:%S')                   ║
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
    echo "║                  BUILD COMPLETED SUCCESSFULLY                 ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    echo ""
    echo -e "${BLUE}📂 Build Location:${NC}"
    echo "   $PWD/$RELEASE_DIR/"
    echo ""
    echo -e "${BLUE}📦 Files Ready:${NC}"
    echo "   • ${PACKAGE_NAME}.zip                (UPLOAD THIS TO CURSEFORGE)"
    echo "   • CURSEFORGE_INFO.txt               (Release notes & info)"
    echo "   • UPLOAD_INSTRUCTIONS.md            (Step-by-step guide)"
    echo "   • DEPLOYMENT_SUMMARY.txt            (This summary)"
    echo ""
    echo -e "${BLUE}🚀 Next Step:${NC}"
    echo "   1. Open UPLOAD_INSTRUCTIONS.md"
    echo "   2. Follow the step-by-step guide"
    echo "   3. Upload ${PACKAGE_NAME}.zip to CurseForge"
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
    generate_metadata
    generate_instructions
    create_summary
    final_summary
}

# Run main function
main

exit 0
