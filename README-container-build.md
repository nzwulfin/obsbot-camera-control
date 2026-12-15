# Container-Based Build for OBSBOT Camera Control

This directory contains scripts for building OBSBOT Camera Control using containers, avoiding the need to install build tools directly on your system.

## Quick Start (3 Steps)

```bash
# 1. Prepare host system (install Qt6 runtime, configure permissions)
./prep-host.sh

# 2. Build and install application
./build-and-install.sh

# 3. Use the application
obsbot-gui  # GUI application
# or find "OBSBOT Camera Control" in GNOME Activities
```

## Optimized for Fedora 43

This build system is specifically designed for **Fedora 43 with Wayland/GNOME** and provides:

✅ **Container isolation** - Build tools never touch your host system  
✅ **Podman native** - Uses Fedora's preferred container runtime  
✅ **Qt6 Wayland support** - Native integration with modern display server  
✅ **User-space installation** - Installs to `~/bin` (no system pollution)  
✅ **Easy removal** - Clean uninstall with `./uninstall.sh`  

## Scripts Overview

### `prep-host.sh` - System Preparation
- Installs Qt6 runtime packages via DNF
- Configures user permissions for camera access  
- Verifies Podman availability
- Creates necessary user directories
- **Run once** before building

### `build-and-install.sh` - Main Build Script
- Uses Fedora 43 container for isolated building
- Extracts binaries using Podman's `--output` feature
- Installs to `~/bin/` and `~/.local/lib/`
- Sets up GNOME desktop integration
- Configures library paths automatically

### `uninstall.sh` - Clean Removal
- Removes all installed application files
- Handles configuration and snapshot directories
- Interactive confirmation for user data
- Preserves system Qt6 packages

## Installation Locations

```
~/bin/                          # User binaries (add to PATH)
├── obsbot-gui                  # GUI application  
└── obsbot-cli                  # CLI tool

~/.local/lib/                   # User libraries
└── libdev.so.1.0.2            # OBSBOT SDK library (+ symlinks)

~/.local/share/applications/    # Desktop integration
└── obsbot-control.desktop      # GNOME application entry

~/.config/obsbot-control/       # Application configuration (created at runtime)
~/Pictures/obsbot-control/      # Snapshots (if saved)
```

## Requirements

### System Requirements
- **Fedora 43** (optimized for this version)
- **Wayland/GNOME** desktop environment
- **Podman** container runtime
- **Qt6** runtime libraries

### Hardware Requirements  
- **OBSBOT camera** (Tiny 2, Meet 2, etc.)
- **USB port** for camera control
- **Video device access** for camera preview

## Container Build Process

The build uses a multi-stage Fedora 43 container:

1. **Builder stage**: Installs development packages, compiles C++/Qt6 code
2. **Export stage**: Extracts only the final binaries and SDK library
3. **Host installation**: Copies binaries to user directories

**Benefits:**
- **Perfect ABI match** - Same Fedora 43 environment
- **No build dependencies** - Tools isolated in container
- **Reproducible builds** - Consistent results
- **Minimal footprint** - Only runtime files on host

## Troubleshooting

### Library Path Issues
If you see `libdev.so.1.0.2: cannot open shared object file`:

```bash
# The build script automatically fixes this, but if needed:
# Option 1: Install patchelf for proper RPATH fixing
sudo dnf install patchelf

# Option 2: Manual fix with wrapper scripts (automatic fallback)
# Creates wrapper scripts that set LD_LIBRARY_PATH
```

### Camera Access Issues
```bash
# Add user to video group
sudo usermod -a -G video $USER
# Log out and back in for group changes
```

### PATH Configuration
```bash
# Add ~/bin to PATH permanently
echo 'export PATH="$HOME/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
```

### Missing Qt6 Packages
```bash
# Install Qt6 runtime manually
sudo dnf install qt6-qtbase qt6-qtbase-gui qt6-qtmultimedia qt6-qtwayland
```

## Advanced Usage

### Build Only (No Install)
```bash
# Create container and extract binaries to ./dist/
podman build --target=export --output=./dist .
```

### Custom Installation
```bash
# Manual installation to different location
install -m 755 ./dist/obsbot-gui /path/to/bin/
install -m 755 ./dist/libdev.so.1.0.2 /path/to/lib/
```

### System Package Installation
```bash
# Use traditional system installation (requires build tools)
./build.sh install --confirm
```

## Security Notes

- **Rootless containers** - Podman runs without root privileges
- **SELinux integration** - Proper security context handling  
- **User-space only** - No system-wide modifications
- **USB/video access** - Requires user in `video` group

## Support

For issues with the container build system:
1. Ensure Fedora 43 compatibility
2. Verify Podman installation: `podman --version`
3. Check Qt6 packages: `dnf list installed qt6-*`
4. Review script output for specific errors

The application maintains the same functionality whether built traditionally or via containers.