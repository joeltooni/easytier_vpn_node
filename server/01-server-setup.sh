#!/bin/bash
# Task 1.1: Server Provisioning and Initial Setup
# This script prepares the Ubuntu/Debian VPS for EasyTier installation

set -e

echo "=== EasyTier Server Provisioning ==="

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo "Please run as root (use sudo)"
    exit 1
fi

# Load configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../config/network-config.sh"

echo "Step 1: System Update"
apt-get update
apt-get upgrade -y

echo "Step 2: Install Required Dependencies"
apt-get install -y \
    curl \
    wget \
    net-tools \
    ufw \
    iptables \
    iptables-persistent \
    systemd \
    ca-certificates \
    gnupg \
    lsb-release

echo "Step 3: Create Installation Directory"
mkdir -p "$INSTALL_DIR"
mkdir -p "$LOG_DIR"

echo "Step 4: Verify Static Public IP"
PUBLIC_IP=$(curl -s https://api.ipify.org)
echo "Detected Public IP: $PUBLIC_IP"

if [ -z "$PUBLIC_IP" ]; then
    echo "WARNING: Could not detect public IP. Please verify manually."
    exit 1
fi

# Save detected IP to config
if [ -f "$SCRIPT_DIR/../config/.env" ]; then
    sed -i "s/VPS_PUBLIC_IP=\".*\"/VPS_PUBLIC_IP=\"$PUBLIC_IP\"/" "$SCRIPT_DIR/../config/.env"
fi

echo "Step 5: System Optimization for VPN"
# Enable IP forwarding
echo "net.ipv4.ip_forward=1" >> /etc/sysctl.conf
echo "net.ipv6.conf.all.forwarding=1" >> /etc/sysctl.conf
sysctl -p

# Optimize network buffers
cat >> /etc/sysctl.conf <<EOF

# EasyTier Network Optimizations
net.core.rmem_max=26214400
net.core.rmem_default=26214400
net.core.wmem_max=26214400
net.core.wmem_default=26214400
net.ipv4.tcp_rmem=4096 87380 26214400
net.ipv4.tcp_wmem=4096 65536 26214400
EOF
sysctl -p

echo "Step 6: Create EasyTier System User"
if ! id -u easytier > /dev/null 2>&1; then
    useradd -r -s /bin/false -d "$INSTALL_DIR" easytier
    echo "Created system user: easytier"
fi

echo ""
echo "=== Server Provisioning Complete ==="
echo "Public IP: $PUBLIC_IP"
echo "Installation Directory: $INSTALL_DIR"
echo ""
echo "Next Step: Run ./02-firewall-setup.sh"
