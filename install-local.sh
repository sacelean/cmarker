#!/bin/bash

###############################################################################
# CMarker - Local Development Deployment Script
# Deploys addon to World of Warcraft for local testing
# Version: 1.0
###############################################################################

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Configuration
ADDON_NAME="Cmarker"
ADDON_DIR="$(pwd)"
SOURCE_DIR="$(pwd)/source"

# WoW paths for different systems
if [[ "$OSTYPE" == "darwin"* ]]; then
    # macOS - try multiple common locations
    if [ -d "/Applications/World of Warcraft/_retail_/Interface/Addons" ]; then
        WOW_RETAIL="/Applications/World of Warcraft/_retail_/Interface/Addons"
    elif [ -d "$HOME/Library/Application Support/World of Warcraft/Interface/Addons" ]; then
        WOW_RETAIL="$HOME/Library/Application Support/World of Warcraft/Interface/Addons"
    else
        WOW_RETAIL="/Applications/World of Warcraft/_retail_/Interface/Addons"
    fi
elif [[ "$OSTYPE" == "msys" || "$OSTYPE" == "win32" ]]; then
    # Windows
    WOW_PATH="$PROGRAMFILES/World of Warcraft"
    WOW_RETAIL="$WOW_PATH/Interface/Addons"
else
    # Linux or other
    WOW_RETAIL="$HOME/.wine/drive_c/Program Files/World of Warcraft/Interface/Addons"
fi

# Required files
REQUIRED_FILES=("Cmarker.lua" "Cmarker.toc" "CharacterMarkerOptions.lua")

###############################################################################
# Functions
###############################################################################

print_header() {
    echo -e "${CYAN}"
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║      CMarker - Local Development Deployment Script             ║"
    echo "║              Deploy to World of Warcraft                       ║"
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

print_warning() {
    echo -e "${MAGENTA}[!]${NC} $1"
}

# Check if running from addon directory
check_directory() {
    print_step "Checking directory..."
    
    for file in "${REQUIRED_FILES[@]}"; do
        if [ ! -f "$SOURCE_DIR/$file" ]; then
            print_error "File not found: $SOURCE_DIR/$file"
            print_info "Make sure you're in the cmarker addon directory"
            exit 1
        fi
    done
    
    print_success "All required files found"
}

# Find WoW installation
find_wow_installation() {
    print_step "Finding World of Warcraft installation..."
    
    if [ ! -d "$WOW_RETAIL" ]; then
        print_warning "Default WoW path not found: $WOW_RETAIL"
        echo ""
        echo -e "${CYAN}Possible WoW locations:${NC}"
        
        if [[ "$OSTYPE" == "darwin"* ]]; then
            echo "  macOS:"
            echo "    ~/Library/Application Support/World of Warcraft"
            echo "    /Applications/World of Warcraft"
        elif [[ "$OSTYPE" == "msys" || "$OSTYPE" == "win32" ]]; then
            echo "  Windows:"
            echo "    C:\\Program Files\\World of Warcraft"
            echo "    C:\\Program Files (x86)\\World of Warcraft"
        fi
        
        echo ""
        read -p "Enter WoW addons path (or 'skip' to enter manually): " custom_path
        
        if [ "$custom_path" != "skip" ] && [ -d "$custom_path" ]; then
            WOW_RETAIL="$custom_path"
        else
            read -p "Enter full path to WoW addons folder: " WOW_RETAIL
        fi
    fi
    
    if [ ! -d "$WOW_RETAIL" ]; then
        print_error "WoW addons directory not found: $WOW_RETAIL"
        exit 1
    fi
    
    print_success "Found WoW addons folder: $WOW_RETAIL"
}

# Backup existing addon
backup_addon() {
    local addon_path="$WOW_RETAIL/$ADDON_NAME"
    
    if [ -d "$addon_path" ] || [ -L "$addon_path" ]; then
        print_step "Removing existing addon..."
        rm -rf "$addon_path"
        print_success "Existing addon removed"
    fi
}

# Create addon directory
create_addon_directory() {
    print_step "Creating addon directory structure..."
    
    local addon_path="$WOW_RETAIL/$ADDON_NAME"
    mkdir -p "$addon_path"
    
    print_success "Directory created: $addon_path"
}

# Copy addon files
copy_addon_files() {
    print_step "Copying addon files..."
    
    local addon_path="$WOW_RETAIL/$ADDON_NAME"
    
    for file in "${REQUIRED_FILES[@]}"; do
        cp "$SOURCE_DIR/$file" "$addon_path/"
        print_success "Copied: $file"
    done
}

# Create symlink option (faster for development)
create_dev_symlink() {
    print_info ""
    read -p "Create development symlink for faster updates? (y/n): " create_symlink
    
    if [ "$create_symlink" = "y" ] || [ "$create_symlink" = "Y" ]; then
        print_step "Creating development symlink..."
        
        local addon_path="$WOW_RETAIL/$ADDON_NAME"
        
        # Remove copied files if they exist
        if [ -d "$addon_path" ] && [ ! -L "$addon_path" ]; then
            rm -rf "$addon_path"
        fi
        
        # Create symlink
        ln -s "$SOURCE_DIR" "$addon_path"
        
        print_success "Symlink created!"
        print_info "Any changes to local files will immediately appear in WoW"
        print_warning "Note: Restart WoW or /reload to see changes"
    else
        print_info "Skipped symlink creation"
    fi
}

# Show installation info
show_installation_info() {
    print_step "Installation information..."
    
    local addon_path="$WOW_RETAIL/$ADDON_NAME"
    
    echo ""
    echo -e "${BLUE}📂 Installation Details:${NC}"
    echo "   Addon Name: $ADDON_NAME"
    echo "   Version: 1.3.0"
    echo "   Location: $addon_path"
    echo "   Status: Fresh installation (previous version removed)"
    
    if [ -L "$addon_path" ]; then
        echo "   Type: Symlink (development)"
        echo "   Source: $ADDON_DIR"
    else
        echo "   Type: Regular copy"
    fi
    
    echo ""
    echo -e "${BLUE}🎮 Next Steps:${NC}"
    echo "   1. Start or restart World of Warcraft"
    echo "   2. Go to: Addons → cmarker (should appear in list)"
    echo "   3. Or type in game: /reload (to reload without restart)"
    echo ""
    echo -e "${BLUE}🔄 For Development:${NC}"
    echo "   • Edit local files in: $ADDON_DIR"
    echo "   • In-game: /reload (to see changes)"
    echo "   • Or restart WoW for full reload"
    echo ""
    echo -e "${BLUE}⚙️ Commands:${NC}"
    echo "   /cmarker on|off    - Toggle marker"
    echo "   /cmarker reset     - Reset to defaults"
    echo ""
    echo -e "${BLUE}⚙️ Settings:${NC}"
    echo "   Interface → AddOns → CMarker"
    echo ""
}

# UnInstall option
uninstall_addon() {
    print_info ""
    read -p "Would you like to uninstall $ADDON_NAME from WoW? (y/n): " uninstall
    
    if [ "$uninstall" = "y" ] || [ "$uninstall" = "Y" ]; then
        local addon_path="$WOW_RETAIL/$ADDON_NAME"
        
        if [ -d "$addon_path" ] || [ -L "$addon_path" ]; then
            print_step "Removing addon..."
            rm -rf "$addon_path"
            print_success "Addon uninstalled: $addon_path"
        else
            print_warning "Addon not found at: $addon_path"
        fi
    fi
}

# Show deployment status
deployment_status() {
    echo ""
    echo -e "${GREEN}"
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║               DEPLOYMENT COMPLETED SUCCESSFULLY               ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

# Interactive menu
show_menu() {
    echo ""
    echo -e "${CYAN}What would you like to do?${NC}"
    echo "  1) Install/Update addon to WoW"
    echo "  2) Uninstall addon from WoW"
    echo "  3) Show addon location"
    echo "  4) Reload WoW (requires /reload in-game)"
    echo "  5) Exit"
    echo ""
    read -p "Choose option (1-5): " menu_choice
    
    case $menu_choice in
        1)
            install_addon
            ;;
        2)
            uninstall_addon
            ;;
        3)
            echo ""
            echo "Addon location: $WOW_RETAIL/$ADDON_NAME"
            echo ""
            ;;
        4)
            echo ""
            echo -e "${YELLOW}Type this in World of Warcraft:${NC}"
            echo "  /reload"
            echo ""
            ;;
        5)
            echo "Goodbye!"
            exit 0
            ;;
        *)
            print_error "Invalid option"
            show_menu
            ;;
    esac
}

# Main install process
install_addon() {
    check_directory
    find_wow_installation
    backup_addon
    create_addon_directory
    copy_addon_files
    create_dev_symlink
    show_installation_info
    deployment_status
}

###############################################################################
# Main Script
###############################################################################

main() {
    print_header
    
    # Check if running with arguments
    if [ $# -eq 0 ]; then
        # Interactive mode
        show_menu
    else
        # Command line mode
        case "$1" in
            install)
                install_addon
                ;;
            uninstall)
                check_directory
                find_wow_installation
                uninstall_addon
                ;;
            symlink)
                check_directory
                find_wow_installation
                create_dev_symlink
                ;;
            location)
                find_wow_installation
                echo "Addon location: $WOW_RETAIL/$ADDON_NAME"
                ;;
            help|--help|-h)
                echo "Usage: $0 [command]"
                echo ""
                echo "Commands:"
                echo "  install      Install/update addon to WoW"
                echo "  uninstall    Remove addon from WoW"
                echo "  symlink      Create development symlink"
                echo "  location     Show WoW addon location"
                echo "  help         Show this help message"
                echo ""
                echo "Run without arguments for interactive mode"
                ;;
            *)
                print_error "Unknown command: $1"
                echo "Run '$0 help' for usage information"
                exit 1
                ;;
        esac
    fi
}

# Run main
main "$@"

exit 0
