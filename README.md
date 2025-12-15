# EasyTier VPN Infrastructure Project

## Overview

This project sets up a private VPN infrastructure using EasyTier with a dedicated root node on a cloud VPS and multiple client devices connecting through manual peer configuration.

## Project Structure

```
vpn/
├── README.md                           # This file
├── config/
│   ├── .env.example                    # Environment variables template
│   └── network-config.sh               # Network configuration variables
├── server/
│   ├── 01-server-setup.sh              # Initial server provisioning
│   ├── 02-firewall-setup.sh            # UFW/iptables configuration
│   ├── 03-easytier-install.sh          # EasyTier installation script
│   ├── 04-root-node-test.sh            # Test root node startup
│   └── easytier-root.service           # Systemd service for root node
├── client/
│   ├── client-setup.sh                 # Client configuration script
│   ├── client-connect.sh               # Connect to VPN script
│   └── easytier-client.service         # Systemd service for client
├── scripts/
│   ├── verify-connectivity.sh          # P2P connectivity tests
│   └── troubleshoot.sh                 # Troubleshooting utilities
└── docs/
    ├── CONNECTION-GUIDE.md             # Client connection guide
    └── SECURITY-AUDIT.md               # Security recommendations

```

## Quick Start

### Server Deployment (Quota 1)

```bash
# 1. Set up configuration
cp config/.env.example config/.env
nano config/.env  # Edit with your values

# 2. Run server setup scripts in order
cd server
sudo ./01-server-setup.sh
sudo ./02-firewall-setup.sh
sudo ./03-easytier-install.sh
sudo ./04-root-node-test.sh

# 3. Enable systemd service
sudo cp easytier-root.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable easytier-root
sudo systemctl start easytier-root
```

### Client Setup (Quota 2)

```bash
# On each client device
cd client
sudo ./client-setup.sh
sudo ./client-connect.sh

# Enable auto-start
sudo cp easytier-client.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable easytier-client
sudo systemctl start easytier-client
```

## Requirements

- **Server**: Ubuntu 20.04+ or Debian 11+ with static public IP
- **Clients**: Linux systems with network access to server
- **Ports**: UDP/TCP 11010 (configurable)
- **Network**: Shared secret for authentication

## Documentation

- [Connection Guide](docs/CONNECTION-GUIDE.md) - Step-by-step client setup
- [Security Audit](docs/SECURITY-AUDIT.md) - Security best practices

## Support

For issues and troubleshooting, see `scripts/troubleshoot.sh`
