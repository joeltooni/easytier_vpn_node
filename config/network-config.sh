#!/bin/bash
# Network Configuration Variables
# Source this file in other scripts: source config/network-config.sh

# Load environment variables
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/.env" ]; then
    set -a
    source "$SCRIPT_DIR/.env"
    set +a
else
    echo "Warning: .env file not found. Using defaults."
fi

# Set defaults if not defined
NETWORK_NAME="${NETWORK_NAME:-ProjectNameVPN}"
NETWORK_SECRET="${NETWORK_SECRET:-ChangeThisSecretKey}"
SERVER_PORT="${SERVER_PORT:-11010}"
INSTALL_DIR="${INSTALL_DIR:-/opt/easytier}"
LOG_DIR="${LOG_DIR:-/var/log/easytier}"
LOG_LEVEL="${LOG_LEVEL:-info}"

# Detect public IP if not set
if [ -z "$VPS_PUBLIC_IP" ] || [ "$VPS_PUBLIC_IP" = "0.0.0.0" ]; then
    VPS_PUBLIC_IP=$(curl -s https://api.ipify.org 2>/dev/null || hostname -I | awk '{print $1}')
fi

# Export variables for use in other scripts
export NETWORK_NAME
export NETWORK_SECRET
export VPS_PUBLIC_IP
export SERVER_PORT
export INSTALL_DIR
export LOG_DIR
export LOG_LEVEL
export ENABLE_PRIVATE_MODE
export CUSTOM_VIP

# Function to validate configuration
validate_config() {
    local errors=0
    
    if [ "$NETWORK_SECRET" = "ChangeThisSecretKey" ] || [ "$NETWORK_SECRET" = "YourSecretKey" ]; then
        echo "ERROR: Please change the default NETWORK_SECRET in .env file"
        errors=$((errors + 1))
    fi
    
    if [ -z "$VPS_PUBLIC_IP" ]; then
        echo "ERROR: Could not detect public IP. Please set VPS_PUBLIC_IP in .env file"
        errors=$((errors + 1))
    fi
    
    if [ $errors -gt 0 ]; then
        return 1
    fi
    
    return 0
}

# Display current configuration
show_config() {
    echo "=== EasyTier Configuration ==="
    echo "Network Name: $NETWORK_NAME"
    echo "Network Secret: ${NETWORK_SECRET:0:4}***" 
    echo "Server IP: $VPS_PUBLIC_IP"
    echo "Server Port: $SERVER_PORT"
    echo "Install Dir: $INSTALL_DIR"
    echo "Log Dir: $LOG_DIR"
    echo "=============================="
}
