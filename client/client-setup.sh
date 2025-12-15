#!/bin/bash
# Task 2.1 & 2.2: Client Device Setup and Configuration
# Prepares client device and configures connection to root node

set -e

echo "=== EasyTier Client Setup ==="

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo "Please run as root (use sudo)"
    exit 1
fi

# Load configuration (should be copied to client)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/../config/network-config.sh" ]; then
    source "$SCRIPT_DIR/../config/network-config.sh"
else
    echo "Configuration file not found. Please copy config/ directory to this client."
    exit 1
fi

echo "Step 1: System Update"
apt-get update
apt-get install -y curl wget net-tools

echo "Step 2: Detect Architecture"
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

echo "Architecture: $EASYTIER_ARCH"

echo "Step 3: Download EasyTier"
GITHUB_API="https://api.github.com/repos/EasyTier/EasyTier/releases/latest"
DOWNLOAD_URL=$(curl -s $GITHUB_API | grep "browser_download_url.*$EASYTIER_ARCH.*linux.*gz" | cut -d '"' -f 4 | head -n 1)

if [ -z "$DOWNLOAD_URL" ]; then
    echo "ERROR: Could not find download URL"
    exit 1
fi

cd /tmp
FILENAME=$(basename "$DOWNLOAD_URL")
wget -O "$FILENAME" "$DOWNLOAD_URL"
tar -xzf "$FILENAME"

echo "Step 4: Install Binary"
BINARY_PATH=$(find . -name "easytier-core" -type f | head -n 1)
INSTALL_DIR="${INSTALL_DIR:-/opt/easytier}"
mkdir -p "$INSTALL_DIR/bin"
cp "$BINARY_PATH" "$INSTALL_DIR/bin/easytier-core"
chmod +x "$INSTALL_DIR/bin/easytier-core"
ln -sf "$INSTALL_DIR/bin/easytier-core" /usr/local/bin/easytier-core

# Cleanup
rm -rf /tmp/easytier* /tmp/"$FILENAME"

echo "Step 5: Create Client Configuration"
mkdir -p "$INSTALL_DIR/config"

cat > "$INSTALL_DIR/config/client.conf" <<EOF
# EasyTier Client Configuration
NETWORK_NAME="$NETWORK_NAME"
NETWORK_SECRET="$NETWORK_SECRET"
ROOT_NODE_IP="$VPS_PUBLIC_IP"
ROOT_NODE_PORT="$SERVER_PORT"
PEERS="tcp://$VPS_PUBLIC_IP:$SERVER_PORT"
EOF

chmod 600 "$INSTALL_DIR/config/client.conf"

# Create logs directory
LOG_DIR="${LOG_DIR:-/var/log/easytier}"
mkdir -p "$LOG_DIR"

echo "Step 6: Verify Installation"
if easytier-core --version; then
    echo "✓ EasyTier client installed successfully"
else
    echo "✗ Installation verification failed"
    exit 1
fi

echo ""
echo "=== Client Setup Complete ==="
echo "Configuration saved to: $INSTALL_DIR/config/client.conf"
echo "Root Node: tcp://$VPS_PUBLIC_IP:$SERVER_PORT"
echo ""
echo "Next Steps:"
echo "  1. Test connection: ./client-connect.sh"
echo "  2. Install service: sudo cp easytier-client.service /etc/systemd/system/"
echo "  3. Enable service: sudo systemctl enable easytier-client"
echo "  4. Start service: sudo systemctl start easytier-client"
