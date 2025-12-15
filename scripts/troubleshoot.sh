#!/bin/bash
# Task 2.4: Troubleshooting NAT Traversal and Connectivity Issues
# Diagnostic tool for EasyTier problems

echo "=== EasyTier Troubleshooting Tool ==="
echo ""

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo "Note: Some checks require root. Run with sudo for complete diagnostics."
    echo ""
fi

# Function to print section header
print_section() {
    echo ""
    echo "=== $1 ==="
    echo "-------------------------------------------"
}

# 1. Process Status
print_section "1. EasyTier Process Status"
if pgrep -x "easytier-core" > /dev/null; then
    echo "✓ EasyTier is running"
    echo ""
    ps aux | grep easytier-core | grep -v grep
else
    echo "✗ EasyTier is NOT running"
    echo ""
    echo "Start with:"
    echo "  sudo systemctl start easytier-root    # On server"
    echo "  sudo systemctl start easytier-client  # On client"
fi

# 2. Network Interfaces
print_section "2. Virtual Network Interfaces"
if ip addr show | grep -q "10.144"; then
    echo "✓ Virtual network interface found"
    echo ""
    ip addr show | grep -E "^[0-9]+:|inet " | grep -B 1 "10.144"
else
    echo "✗ No virtual interface with 10.144.x.x IP found"
    echo ""
    echo "All interfaces:"
    ip addr show
fi

# 3. Port Listening
print_section "3. Port Status"
if [ "$EUID" -eq 0 ]; then
    SERVER_PORT="${SERVER_PORT:-11010}"
    
    if ss -tulpn | grep -q ":$SERVER_PORT"; then
        echo "✓ Port $SERVER_PORT is listening"
        ss -tulpn | grep ":$SERVER_PORT"
    else
        echo "⚠ Port $SERVER_PORT is NOT listening"
        echo "This is expected on clients if using --peers flag"
    fi
else
    echo "Run with sudo to check port status"
fi

# 4. Firewall Status
print_section "4. Firewall Configuration"
if command -v ufw &> /dev/null; then
    echo "UFW Status:"
    ufw status | grep -E "Status:|11010" || echo "Port 11010 not found in rules"
elif [ "$EUID" -eq 0 ]; then
    echo "IPTables Rules:"
    iptables -L -n | grep -E "11010|Chain" || echo "No specific rules found"
else
    echo "Run with sudo to check firewall"
fi

# 5. Connectivity to Root Node
print_section "5. Root Node Connectivity"
INSTALL_DIR="${INSTALL_DIR:-/opt/easytier}"
CLIENT_CONF="$INSTALL_DIR/config/client.conf"

if [ -f "$CLIENT_CONF" ]; then
    source "$CLIENT_CONF"
    
    if [ -n "$ROOT_NODE_IP" ]; then
        echo "Testing connection to root node: $ROOT_NODE_IP:${ROOT_NODE_PORT:-11010}"
        
        # Test TCP connectivity
        if command -v nc &> /dev/null; then
            if nc -zv -w 3 "$ROOT_NODE_IP" "${ROOT_NODE_PORT:-11010}" 2>&1 | grep -q "succeeded\|open"; then
                echo "✓ TCP connection successful"
            else
                echo "✗ TCP connection failed"
                echo "  - Check if root node is running"
                echo "  - Verify firewall allows port ${ROOT_NODE_PORT:-11010}"
                echo "  - Check if IP $ROOT_NODE_IP is correct"
            fi
        else
            echo "Install netcat to test TCP: sudo apt install netcat"
        fi
        
        # Test ICMP
        echo ""
        echo "Testing ICMP ping to root node..."
        if ping -c 3 -W 2 "$ROOT_NODE_IP" > /dev/null 2>&1; then
            echo "✓ Root node is reachable via ICMP"
        else
            echo "⚠ ICMP ping failed (may be blocked, not critical)"
        fi
    fi
else
    echo "Client configuration not found"
fi

# 6. System Logs
print_section "6. Recent Logs"
if command -v journalctl &> /dev/null; then
    echo "Last 15 log entries:"
    journalctl -u easytier-root -u easytier-client -n 15 --no-pager 2>/dev/null || \
        echo "No systemd logs available"
else
    echo "journalctl not available"
    
    LOG_DIR="${LOG_DIR:-/var/log/easytier}"
    if [ -d "$LOG_DIR" ]; then
        echo "Checking log directory: $LOG_DIR"
        ls -lh "$LOG_DIR"
    fi
fi

# 7. NAT Traversal Info
print_section "7. NAT Traversal Information"
echo "EasyTier supports multiple NAT traversal methods:"
echo "  1. Direct P2P (if both peers have public IPs)"
echo "  2. UPnP/NAT-PMP (automatic port forwarding)"
echo "  3. STUN (for symmetric NAT detection)"
echo "  4. Relay through root node (fallback)"
echo ""
echo "Current configuration:"
if [ -f "$CLIENT_CONF" ]; then
    cat "$CLIENT_CONF"
else
    echo "No client configuration found"
fi

# 8. Recommended Actions
print_section "8. Common Solutions"
echo ""
echo "If P2P connection fails:"
echo "  1. Ensure root node is accessible: nc -zv <ROOT_IP> 11010"
echo "  2. Check firewall on both peers: sudo ufw status"
echo "  3. Verify network-secret matches on all nodes"
echo "  4. Check logs: journalctl -u easytier-client -f"
echo "  5. Try manual relay mode (traffic goes through root node)"
echo ""
echo "If virtual IP not assigned:"
echo "  1. Restart service: sudo systemctl restart easytier-client"
echo "  2. Check for IP conflicts: ip addr show"
echo "  3. Verify network name matches: grep NETWORK_NAME /opt/easytier/config/client.conf"
echo ""
echo "For more help, check logs:"
echo "  Server: journalctl -u easytier-root -f"
echo "  Client: journalctl -u easytier-client -f"

print_section "Troubleshooting Complete"
