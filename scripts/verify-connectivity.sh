#!/bin/bash
# Task 2.3: P2P Connectivity Verification
# Test connectivity between VPN peers

echo "=== EasyTier P2P Connectivity Tests ==="

# Check if easytier is running
if ! pgrep -x "easytier-core" > /dev/null; then
    echo "ERROR: EasyTier is not running on this device"
    echo "Start it with: sudo systemctl start easytier-client (or easytier-root)"
    exit 1
fi

echo "✓ EasyTier is running"
echo ""

# Get virtual IP
echo "Step 1: Identify Virtual IP Address"
VIRTUAL_IP=$(ip addr show | grep -oP '10\.144\.\d+\.\d+(?=/\d+)' | head -n 1)

if [ -z "$VIRTUAL_IP" ]; then
    echo "WARNING: Could not detect virtual IP (10.144.x.x range)"
    echo "Checking all interfaces..."
    ip addr show
    echo ""
    read -p "Enter your virtual IP manually: " VIRTUAL_IP
fi

echo "Your Virtual IP: $VIRTUAL_IP"
echo ""

# Show all interfaces
echo "Step 2: Network Interfaces"
echo "------------------------"
ip addr show | grep -E "^[0-9]+:|inet " | grep -A 1 "easytier\|tun\|tap"
echo ""

# Ping test
echo "Step 3: Connectivity Tests"
echo "------------------------"

# Test peers
echo "Enter peer virtual IPs to test (comma-separated), or press Enter to skip:"
read -p "Peer IPs: " PEER_IPS

if [ -n "$PEER_IPS" ]; then
    IFS=',' read -ra PEERS <<< "$PEER_IPS"
    
    for peer in "${PEERS[@]}"; do
        peer=$(echo "$peer" | xargs)  # trim whitespace
        echo ""
        echo "Testing connection to $peer..."
        
        if ping -c 3 -W 2 "$peer"; then
            echo "✓ SUCCESS: Can reach $peer"
        else
            echo "✗ FAILED: Cannot reach $peer"
            echo "  Possible causes:"
            echo "  - Peer is not connected to the VPN"
            echo "  - NAT traversal issue (check Task 2.4)"
            echo "  - Firewall blocking ICMP/ping"
        fi
    done
else
    echo "No peers specified. Skipping ping tests."
fi

echo ""
echo "Step 4: Connection Details"
echo "------------------------"

# Check connection status using logs
if command -v journalctl &> /dev/null; then
    echo "Recent EasyTier logs:"
    journalctl -u easytier-client -n 20 --no-pager 2>/dev/null || \
    journalctl -u easytier-root -n 20 --no-pager 2>/dev/null || \
    echo "No systemd logs available"
fi

echo ""
echo "=== Connectivity Test Complete ==="
echo ""
echo "Summary:"
echo "  Your Virtual IP: $VIRTUAL_IP"
echo "  Status: $(pgrep -x easytier-core > /dev/null && echo 'Connected' || echo 'Disconnected')"
echo ""
echo "To test from another device, run:"
echo "  ping $VIRTUAL_IP"
