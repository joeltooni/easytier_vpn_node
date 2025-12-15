#!/bin/bash
# Task 1.3: Download and Install EasyTier
# Downloads the latest easytier-core binary

set -e

echo "=== EasyTier Installation ==="

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo "Please run as root (use sudo)"
    exit 1
fi

# Load configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../config/network-config.sh"

# Detect architecture
ARCH=$(uname -m)
case $ARCH in
    x86_64)
        EASYTIER_ARCH="x86_64"
        ;;
    aarch64|arm64)
        EASYTIER_ARCH="aarch64"
        ;;
    armv7l)
        EASYTIER_ARCH="armv7"
        ;;
    *)
        echo "ERROR: Unsupported architecture: $ARCH"
        exit 1
        ;;
esac

echo "Detected Architecture: $EASYTIER_ARCH"

# Get latest release URL
echo "Fetching latest EasyTier release..."
GITHUB_API="https://api.github.com/repos/EasyTier/EasyTier/releases/latest"
DOWNLOAD_URL=$(curl -s $GITHUB_API | grep "browser_download_url.*$EASYTIER_ARCH.*linux.*gz" | cut -d '"' -f 4 | head -n 1)

if [ -z "$DOWNLOAD_URL" ]; then
    echo "ERROR: Could not find download URL for architecture $EASYTIER_ARCH"
    echo "Please download manually from: https://github.com/EasyTier/EasyTier/releases"
    exit 1
fi

echo "Download URL: $DOWNLOAD_URL"
FILENAME=$(basename "$DOWNLOAD_URL")

# Download
echo "Downloading EasyTier..."
cd /tmp
wget -O "$FILENAME" "$DOWNLOAD_URL"

# Extract
echo "Extracting archive..."
tar -xzf "$FILENAME"

# Find the binary
BINARY_PATH=$(find . -name "easytier-core" -type f | head -n 1)

if [ -z "$BINARY_PATH" ]; then
    echo "ERROR: easytier-core binary not found in archive"
    exit 1
fi

# Install
echo "Installing to $INSTALL_DIR..."
mkdir -p "$INSTALL_DIR/bin"
cp "$BINARY_PATH" "$INSTALL_DIR/bin/easytier-core"
chmod +x "$INSTALL_DIR/bin/easytier-core"
ln -sf "$INSTALL_DIR/bin/easytier-core" /usr/local/bin/easytier-core

# Cleanup
rm -rf /tmp/easytier* /tmp/"$FILENAME"

# Verify installation
echo ""
echo "Verifying installation..."
if easytier-core --version; then
    echo "✓ EasyTier installed successfully"
else
    echo "✗ Installation verification failed"
    exit 1
fi

# Set permissions
chown -R easytier:easytier "$INSTALL_DIR"
mkdir -p "$LOG_DIR"
chown easytier:easytier "$LOG_DIR"

echo ""
echo "=== Installation Complete ==="
echo "Binary location: $INSTALL_DIR/bin/easytier-core"
echo "Symlink: /usr/local/bin/easytier-core"
echo ""
echo "Next Step: Run ./04-root-node-test.sh"
