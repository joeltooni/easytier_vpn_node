#!/bin/bash
# Manual Client Connection Script
# Use this to test client connectivity before installing as a service

set -e

echo "=== EasyTier Client Connection ==="

# Load client configuration
INSTALL_DIR="${INSTALL_DIR:-/opt/easytier}"
CLIENT_CONF="$INSTALL_DIR/config/client.conf"

if [ -f "$CLIENT_CONF" ]; then
    source "$CLIENT_CONF"
else
    echo "ERROR: Client configuration not found at $CLIENT_CONF"
    echo "Please run ./client-setup.sh first"
    exit 1
fi

echo "Network: $NETWORK_NAME"
echo "Connecting to: $PEERS"
echo ""
echo "Press Ctrl+C to disconnect"
echo ""

# Build connection command
CMD="easytier-core \
    --network-name \"$NETWORK_NAME\" \
    --network-secret \"$NETWORK_SECRET\" \
    --peers $PEERS \
    -l info"

echo "Executing: $CMD"
echo ""

# Connect
eval $CMD &
CLIENT_PID=$!

# Wait for connection
sleep 5

if ps -p $CLIENT_PID > /dev/null; then
    echo "✓ Client connected successfully (PID: $CLIENT_PID)"
    echo ""
    
    # Show network interfaces
    echo "Virtual Network Interfaces:"
    ip addr show | grep -A 2 "easytier\|tun" || echo "No VPN interface found yet (may take a moment)"
    
    echo ""
    echo "Client is running. Press Ctrl+C to stop."
    
    # Wait for user to stop
    wait $CLIENT_PID
else
    echo "✗ Client failed to connect"
    exit 1
fi

echo ""
echo "Client disconnected."
