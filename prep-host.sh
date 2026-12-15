#!/bin/bash
# prep-host.sh - Prepare Fedora 43 system for OBSBOT Camera Control

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_msg() {
    local color=$1
    shift
    echo -e "${color}$*${NC}"
}

# Check Fedora version compatibility
check_fedora_version() {
    if ! [ -f /etc/fedora-release ]; then
        print_msg "$RED" "❌ This script requires Fedora Linux"
        exit 1
    fi
    
    local version=$(grep -o '[0-9]\+' /etc/fedora-release | head -1)
    if [ "$version" -lt 40 ]; then
        print_msg "$YELLOW" "⚠️  Fedora $version detected. This script is optimized for Fedora 40+"
        print_msg "$YELLOW" "    Qt6 packages may have different names or be unavailable."
    else
        print_msg "$GREEN" "✓ Fedora $version detected (compatible)"
    fi
}

# Check and install Qt6 runtime packages
install_qt6_runtime() {
    print_msg "$BLUE" "📦 Checking Qt6 runtime packages..."
    
    local packages=(
        "qt6-qtbase"
        "qt6-qtbase-gui"
        "qt6-qtmultimedia" 
        "qt6-qtwayland"
    )
    
    local missing=()
    for pkg in "${packages[@]}"; do
        if ! dnf list installed "$pkg" &>/dev/null; then
            missing+=("$pkg")
        else
            print_msg "$GREEN" "  ✓ $pkg (already installed)"
        fi
    done
    
    if [ ${#missing[@]} -gt 0 ]; then
        print_msg "$YELLOW" "Installing missing packages: ${missing[*]}"
        sudo dnf install -y "${missing[@]}"
        print_msg "$GREEN" "✓ Qt6 runtime packages installed"
    else
        print_msg "$GREEN" "✓ All Qt6 runtime packages already installed"
    fi
}

# Install optional packages
install_optional_packages() {
    print_msg "$BLUE" "📦 Checking optional packages..."
    
    local optional=(
        "lsof:Camera usage detection"
        "v4l2loopback:Virtual camera functionality"
        "patchelf:Binary library path fixing (recommended)"
    )
    
    for entry in "${optional[@]}"; do
        local pkg="${entry%%:*}"
        local desc="${entry##*:}"
        
        if ! dnf list installed "$pkg" &>/dev/null; then
            print_msg "$YELLOW" "  ? $pkg - $desc"
            read -p "Install $pkg? [y/N] " -n 1 -r
            echo
            if [[ $REPLY =~ ^[Yy]$ ]]; then
                sudo dnf install -y "$pkg"
                print_msg "$GREEN" "  ✓ $pkg installed"
            else
                print_msg "$BLUE" "  - $pkg skipped"
            fi
        else
            print_msg "$GREEN" "  ✓ $pkg (already installed)"
        fi
    done
}

# Configure user permissions
configure_permissions() {
    print_msg "$BLUE" "👤 Configuring user permissions..."
    
    # Check video group membership
    if ! groups | grep -q video; then
        print_msg "$YELLOW" "Adding user to 'video' group for camera access..."
        sudo usermod -a -G video "$USER"
        print_msg "$YELLOW" "⚠️  You need to log out and back in for group changes to take effect"
    else
        print_msg "$GREEN" "✓ User already in 'video' group"
    fi
}

# Verify Podman installation
verify_podman() {
    print_msg "$BLUE" "🐳 Checking container runtime..."
    
    if ! command -v podman &>/dev/null; then
        print_msg "$YELLOW" "Installing Podman..."
        sudo dnf install -y podman
    fi
    
    local podman_version=$(podman --version | awk '{print $3}')
    print_msg "$GREEN" "✓ Podman $podman_version available"
}

# Create necessary directories
create_directories() {
    print_msg "$BLUE" "📁 Creating user directories..."
    mkdir -p ~/bin ~/.local/lib
    print_msg "$GREEN" "✓ User directories ready"
}

# Main execution
main() {
    print_msg "$GREEN" "🚀 OBSBOT Camera Control - Host Preparation"
    print_msg "$NC" "This script will install Qt6 runtime dependencies and configure permissions."
    echo
    
    check_fedora_version
    verify_podman
    install_qt6_runtime
    install_optional_packages
    configure_permissions
    create_directories
    
    echo
    print_msg "$GREEN" "✅ Host preparation complete!"
    print_msg "$NC" "Next step: Run ./build-and-install.sh"
    
    if groups | grep -q video; then
        print_msg "$GREEN" "Ready to proceed with installation."
    else
        print_msg "$YELLOW" "⚠️  IMPORTANT: Log out and back in before running build script"
        print_msg "$YELLOW" "    (Required for video group membership to take effect)"
    fi
}

main "$@"