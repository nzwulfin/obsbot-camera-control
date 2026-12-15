#!/bin/bash
# build-and-install.sh - Build OBSBOT Camera Control with Podman and install to ~/bin
#
# Usage:
#   ./build-and-install.sh              # build + install (default)
#   ./build-and-install.sh --build-only # build only; binaries left in ./dist/
#   ./build-and-install.sh --install-only # install from existing ./dist/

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

# Check prerequisites
check_prerequisites() {
    print_msg "$BLUE" "🔍 Checking prerequisites..."
    
    # Check for Podman
    if ! command -v podman &>/dev/null; then
        print_msg "$RED" "❌ Podman not found. Run ./prep-host.sh first."
        exit 1
    fi
    
    # Check for Qt6 runtime packages
    local missing_qt=()
    local qt_packages=("qt6-qtbase" "qt6-qtbase-gui" "qt6-qtmultimedia" "qt6-qtwayland")
    
    for pkg in "${qt_packages[@]}"; do
        if ! dnf list installed "$pkg" &>/dev/null; then
            missing_qt+=("$pkg")
        fi
    done
    
    if [ ${#missing_qt[@]} -gt 0 ]; then
        print_msg "$RED" "❌ Missing Qt6 packages: ${missing_qt[*]}"
        print_msg "$YELLOW" "Run ./prep-host.sh to install required packages."
        exit 1
    fi
    
    print_msg "$GREEN" "✓ Prerequisites satisfied"
}

# Build with Podman
build_with_container() {
    print_msg "$GREEN" "🔨 Building OBSBOT Camera Control with Podman..."

    # Create output directory
    mkdir -p ./dist

    # Build with Podman export
    print_msg "$BLUE" "Running container build (this may take a few minutes)..."
    podman build --target=export --output=./dist .

    # Make binaries executable
    chmod +x ./dist/obsbot-gui ./dist/obsbot-cli

    print_msg "$GREEN" "✓ Container build complete"
}

# Fix library paths in binaries
fix_library_paths() {
    local user_lib_dir="$HOME/.local/lib"
    
    # Check if patchelf is available
    if command -v patchelf &>/dev/null; then
        print_msg "$BLUE" "Using patchelf to fix library paths..."
        patchelf --set-rpath "$user_lib_dir" ~/bin/obsbot-gui 2>/dev/null || true
        patchelf --set-rpath "$user_lib_dir" ~/bin/obsbot-cli 2>/dev/null || true
        print_msg "$GREEN" "  ✓ Fixed library paths with patchelf"
    else
        # Create wrapper scripts that set LD_LIBRARY_PATH
        print_msg "$BLUE" "Creating wrapper scripts with LD_LIBRARY_PATH..."
        
        # Backup original binaries
        mv ~/bin/obsbot-gui ~/bin/obsbot-gui.bin
        mv ~/bin/obsbot-cli ~/bin/obsbot-cli.bin
        
        # Create wrapper for GUI
        cat > ~/bin/obsbot-gui << EOF
#!/bin/bash
export LD_LIBRARY_PATH="$user_lib_dir:\$LD_LIBRARY_PATH"
exec "\$(dirname "\$0")/obsbot-gui.bin" "\$@"
EOF
        chmod +x ~/bin/obsbot-gui
        
        # Create wrapper for CLI
        cat > ~/bin/obsbot-cli << EOF
#!/bin/bash
export LD_LIBRARY_PATH="$user_lib_dir:\$LD_LIBRARY_PATH"
exec "\$(dirname "\$0")/obsbot-cli.bin" "\$@"
EOF
        chmod +x ~/bin/obsbot-cli
        
        print_msg "$GREEN" "  ✓ Created wrapper scripts with library paths"
    fi
}

# Install to user directories
install_to_user() {
    print_msg "$GREEN" "📦 Installing to user directories..."
    
    # Create user directories
    mkdir -p ~/bin ~/.local/lib
    
    # Install binaries
    print_msg "$BLUE" "Installing binaries to ~/bin/..."
    install -m 755 ./dist/obsbot-gui ~/bin/
    install -m 755 ./dist/obsbot-cli ~/bin/
    print_msg "$GREEN" "  ✓ Installed obsbot-gui and obsbot-cli"
    
    # Install SDK library
    print_msg "$BLUE" "Installing SDK library to ~/.local/lib/..."
    install -m 755 ./dist/libdev.so.1.0.0 ~/.local/lib/
    
    # Create symlinks for SDK library
    cd ~/.local/lib/
    ln -sf libdev.so.1.0.0 libdev.so.1
    ln -sf libdev.so.1.0.0 libdev.so
    cd - > /dev/null
    print_msg "$GREEN" "  ✓ Installed SDK library with symlinks"
    
    # Fix library paths in binaries
    print_msg "$BLUE" "Fixing library paths..."
    fix_library_paths
}

# Install GNOME desktop integration
install_desktop_integration() {
    print_msg "$BLUE" "🖥️  Installing GNOME desktop integration..."
    
    mkdir -p ~/.local/share/applications/
    
    # Create desktop file with full path to executable
    cat > ~/.local/share/applications/obsbot-control.desktop << EOF
[Desktop Entry]
Version=1.0
Name=OBSBOT Camera Control
Comment=Control OBSBOT cameras with PTZ and auto-framing  
Exec=%h/bin/obsbot-gui
Icon=camera
Terminal=false
Type=Application
Categories=AudioVideo;Photography;
Keywords=obsbot;camera;webcam;ptz;streaming;
StartupWMClass=obsbot-gui
EOF

    # Update desktop database if available
    if command -v update-desktop-database &>/dev/null; then
        update-desktop-database ~/.local/share/applications/ 2>/dev/null || true
        print_msg "$GREEN" "  ✓ Updated desktop database"
    fi
    
    print_msg "$GREEN" "✓ Desktop integration installed"
}

# Check PATH configuration
check_path_config() {
    print_msg "$BLUE" "🛤️  Checking PATH configuration..."
    
    if [[ ":$PATH:" == *":$HOME/bin:"* ]]; then
        print_msg "$GREEN" "✓ ~/bin is already in your PATH"
    else
        print_msg "$YELLOW" "⚠️  ~/bin is not in your PATH"
        echo ""
        print_msg "$NC" "To use the installed applications from anywhere, add ~/bin to your PATH:"
        
        # Detect shell and suggest appropriate config file
        local shell_config=""
        if [ -n "$BASH_VERSION" ]; then
            shell_config="~/.bashrc"
        elif [ -n "$ZSH_VERSION" ]; then
            shell_config="~/.zshrc"
        else
            # Try to detect from SHELL variable
            case "$SHELL" in
                */bash) shell_config="~/.bashrc" ;;
                */zsh) shell_config="~/.zshrc" ;;
                *) shell_config="your shell config file" ;;
            esac
        fi
        
        print_msg "$GREEN" "  Add this line to $shell_config:"
        print_msg "$BLUE" "    export PATH=\"\$HOME/bin:\$PATH\""
        echo ""
        print_msg "$YELLOW" "  Or run this command to add it automatically:"
        print_msg "$BLUE" "    echo 'export PATH=\"\$HOME/bin:\$PATH\"' >> $shell_config"
        print_msg "$BLUE" "    source $shell_config"
    fi
}

# Clean up build artifacts
cleanup() {
    print_msg "$BLUE" "🧹 Cleaning up build artifacts..."
    rm -rf ./dist
    print_msg "$GREEN" "✓ Cleanup complete"
}

# Main execution
main() {
    local do_build=true
    local do_install=true

    for arg in "$@"; do
        case "$arg" in
            --build-only)
                do_install=false
                ;;
            --install-only)
                do_build=false
                ;;
            --help|-h)
                echo "Usage: $0 [--build-only | --install-only]"
                echo "  (no flags)       build + install to ~/bin"
                echo "  --build-only     build only; binaries left in ./dist/"
                echo "  --install-only   install from existing ./dist/ without rebuilding"
                exit 0
                ;;
            *)
                print_msg "$RED" "Unknown option: $arg"
                echo "Usage: $0 [--build-only | --install-only]"
                exit 1
                ;;
        esac
    done

    if $do_build && ! $do_install; then
        print_msg "$GREEN" "🚀 OBSBOT Camera Control - Build only"
        print_msg "$NC" "Binaries will be left in ./dist/ for testing"
    elif ! $do_build && $do_install; then
        print_msg "$GREEN" "🚀 OBSBOT Camera Control - Install only"
        print_msg "$NC" "Installing from existing ./dist/ to ~/bin"
    else
        print_msg "$GREEN" "🚀 OBSBOT Camera Control - Build and Install"
        print_msg "$NC" "This script will build the application in a container and install to ~/bin"
    fi
    echo

    if $do_build; then
        build_with_container
        echo
    fi

    if $do_install; then
        if [ ! -f ./dist/obsbot-gui ]; then
            print_msg "$RED" "❌ ./dist/obsbot-gui not found. Run without --install-only first."
            exit 1
        fi

        install_to_user
        echo

        install_desktop_integration
        echo

        check_path_config
        echo

        cleanup
        echo

        print_msg "$GREEN" "✅ Installation complete!"
        echo
        print_msg "$NC" "🎯 How to use:"
        if [[ ":$PATH:" == *":$HOME/bin:"* ]]; then
            print_msg "$GREEN" "  • Run: obsbot-gui (GUI application)"
            print_msg "$GREEN" "  • Run: obsbot-cli (command-line tool)"
        else
            print_msg "$YELLOW" "  • Run: ~/bin/obsbot-gui (GUI application)"
            print_msg "$YELLOW" "  • Run: ~/bin/obsbot-cli (command-line tool)"
            print_msg "$BLUE" "  • Or add ~/bin to PATH as shown above"
        fi
        print_msg "$GREEN" "  • Find 'OBSBOT Camera Control' in GNOME Activities"
        echo
        print_msg "$BLUE" "📂 Files installed:"
        print_msg "$NC" "  • ~/bin/obsbot-gui, ~/bin/obsbot-cli"
        print_msg "$NC" "  • ~/.local/lib/libdev.so*"
        print_msg "$NC" "  • ~/.local/share/applications/obsbot-control.desktop"
        echo
        print_msg "$NC" "🗑️  To uninstall: ./uninstall.sh"
    else
        print_msg "$GREEN" "✅ Build complete!"
        echo
        print_msg "$NC" "🎯 Binaries available in ./dist/:"
        print_msg "$GREEN" "  • ./dist/obsbot-gui"
        print_msg "$GREEN" "  • ./dist/obsbot-cli"
        print_msg "$BLUE" "  • ./dist/libdev.so.1.0.0 (required at runtime)"
        echo
        print_msg "$NC" "To run (libdev.so is in ./dist/, not on the system path):"
        print_msg "$BLUE" "  LD_LIBRARY_PATH=./dist ./dist/obsbot-gui"
        echo
        print_msg "$NC" "To install: ./build-and-install.sh --install-only"
        print_msg "$NC" "To build + install in one step: ./build-and-install.sh"
    fi
}

main "$@"
