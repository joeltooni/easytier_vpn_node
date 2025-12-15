#!/bin/bash
# Task 1.2: Firewall Configuration
# Configure UFW/IPTables to allow EasyTier traffic

set -e

echo "=== EasyTier Firewall Configuration ==="

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo "Please run as root (use sudo)"
    exit 1
fi

# Load configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../config/network-config.sh"

echo "Configuring firewall for port $SERVER_PORT (UDP/TCP)"

# Choose firewall method
if command -v ufw &> /dev/null; then
    echo "Using UFW..."
    
    # Enable UFW if not already enabled
    ufw --force enable
    
    # Allow SSH (prevent lockout)
    ufw allow 22/tcp comment 'SSH'
    
    # Allow EasyTier port
    ufw allow $SERVER_PORT/tcp comment 'EasyTier TCP'
    ufw allow $SERVER_PORT/udp comment 'EasyTier UDP'
    
    # Optional: Allow additional management ports
    # ufw allow 80/tcp comment 'HTTP'
    # ufw allow 443/tcp comment 'HTTPS'
    
    # Reload UFW
    ufw reload
    
    echo ""
    echo "UFW Status:"
    ufw status verbose
    
elif command -v iptables &> /dev/null; then
    echo "Using IPTables..."
    
    # Allow established connections
    iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
    
    # Allow loopback
    iptables -A INPUT -i lo -j ACCEPT
    
    # Allow SSH
    iptables -A INPUT -p tcp --dport 22 -j ACCEPT
    
    # Allow EasyTier
    iptables -A INPUT -p tcp --dport $SERVER_PORT -j ACCEPT
    iptables -A INPUT -p udp --dport $SERVER_PORT -j ACCEPT
    
    # Allow outgoing traffic
    iptables -A OUTPUT -j ACCEPT
    
    # Drop everything else
    iptables -A INPUT -j DROP
    
    # Save rules
    if command -v netfilter-persistent &> /dev/null; then
        netfilter-persistent save
    elif command -v iptables-save &> /dev/null; then
        iptables-save > /etc/iptables/rules.v4
    fi
    
    echo ""
    echo "IPTables Rules:"
    iptables -L -v -n
    
else
    echo "WARNING: No firewall tool found (ufw or iptables)"
    echo "Please configure firewall manually to allow port $SERVER_PORT (UDP/TCP)"
fi

# Verify port accessibility
echo ""
echo "Verifying port binding capability..."
if command -v nc &> /dev/null || apt-get install -y netcat; then
    echo "Port check tools installed."
fi

echo ""
echo "=== Firewall Configuration Complete ==="
echo "Allowed Ports:"
echo "  - SSH: 22/tcp"
echo "  - EasyTier: $SERVER_PORT/tcp"
echo "  - EasyTier: $SERVER_PORT/udp"
echo ""
echo "Next Step: Run ./03-easytier-install.sh"
