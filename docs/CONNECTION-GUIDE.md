# EasyTier VPN - Client Connection Guide

## Quick Reference

**Network Name:** `ProjectNameVPN` (update in .env)  
**Root Node:** `tcp://[VPS_PUBLIC_IP]:11010`  
**Port:** `11010` (UDP/TCP)

---

## Prerequisites

- Linux-based system (Ubuntu, Debian, etc.)
- Root/sudo access
- Network connectivity to the root node

---

## New Device Setup (Step-by-Step)

### 1. Copy Configuration Files

Transfer these files to the new device:

```bash
scp -r vpn/config user@new-device:/tmp/
scp -r vpn/client user@new-device:/tmp/
```

### 2. Install EasyTier Client

On the new device:

```bash
cd /tmp/client
sudo ./client-setup.sh
```

This script will:

- Install system dependencies
- Download EasyTier binary
- Configure connection to root node
- Create necessary directories

### 3. Test Connection

Before enabling auto-start, test the connection:

```bash
sudo ./client-connect.sh
```

You should see output like:

```
✓ Client connected successfully
Virtual IP: 10.144.0.X
```

Press `Ctrl+C` to stop the test.

### 4. Enable Permanent Service

If the test succeeds, install as a system service:

```bash
sudo cp easytier-client.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable easytier-client
sudo systemctl start easytier-client
```

### 5. Verify Installation

Check service status:

```bash
sudo systemctl status easytier-client
```

Get your virtual IP:

```bash
ip addr show | grep "10.144"
```

### 6. Test Connectivity to Other Peers

From another device on the VPN, ping your virtual IP:

```bash
ping 10.144.0.X
```

---

## Connection Commands Reference

### Manual Connection (No Service)

```bash
easytier-core \
  --network-name "ProjectNameVPN" \
  --network-secret "YourSecretKey" \
  --peers tcp://[VPS_PUBLIC_IP]:11010 \
  -l info
```

### With Custom Virtual IP

```bash
easytier-core \
  --network-name "ProjectNameVPN" \
  --network-secret "YourSecretKey" \
  --peers tcp://[VPS_PUBLIC_IP]:11010 \
  --ip 10.144.0.50 \
  -l info
```

### Multiple Root Nodes (Redundancy)

```bash
easytier-core \
  --network-name "ProjectNameVPN" \
  --network-secret "YourSecretKey" \
  --peers tcp://[VPS1_IP]:11010,tcp://[VPS2_IP]:11010 \
  -l info
```

---

## Service Management

### Start/Stop/Restart

```bash
sudo systemctl start easytier-client
sudo systemctl stop easytier-client
sudo systemctl restart easytier-client
```

### Check Status

```bash
sudo systemctl status easytier-client
```

### View Logs

```bash
# Real-time logs
sudo journalctl -u easytier-client -f

# Last 50 lines
sudo journalctl -u easytier-client -n 50

# Logs since boot
sudo journalctl -u easytier-client -b
```

### Disable Auto-Start

```bash
sudo systemctl disable easytier-client
```

---

## Network Information

### View Virtual IP

```bash
ip addr show | grep "10.144"
```

### View All Interfaces

```bash
ip addr show
```

### View Routing Table

```bash
ip route show
```

---

## Troubleshooting

### Client Won't Connect

1. **Verify root node is reachable:**

   ```bash
   nc -zv [VPS_PUBLIC_IP] 11010
   ```

2. **Check firewall:**

   ```bash
   sudo ufw status
   ```

3. **Verify credentials match:**

   ```bash
   cat /opt/easytier/config/client.conf
   ```

4. **Check logs for errors:**

   ```bash
   sudo journalctl -u easytier-client -n 50
   ```

### No Virtual IP Assigned

1. **Restart service:**

   ```bash
   sudo systemctl restart easytier-client
   ```

2. **Check for conflicting IPs:**

   ```bash
   ip addr show | grep "10.144"
   ```

3. **Verify network name:**

   ```bash
   grep NETWORK_NAME /opt/easytier/config/client.conf
   ```

### Can't Ping Other Peers

1. **Run connectivity test:**

   ```bash
   cd /tmp/scripts
   sudo ./verify-connectivity.sh
   ```

2. **Check if peer is online:**
   - Verify peer's EasyTier service is running
   - Get peer's virtual IP and test: `ping [peer_virtual_ip]`

3. **Check NAT traversal:**

   ```bash
   cd /tmp/scripts
   sudo ./troubleshoot.sh
   ```

---

## Adding Multiple Devices

Repeat the setup process for each device. They will automatically receive virtual IPs in the `10.144.0.0/16` range.

**Recommended IP Assignment Strategy:**

- Root Node: 10.144.0.1 (auto-assigned)
- Important Servers: 10.144.0.10-50 (manually configured)
- Workstations: 10.144.0.100-200 (auto-assigned)
- Mobile Devices: 10.144.1.x (auto-assigned)

To manually assign an IP, add to the connection command:

```bash
--ip 10.144.0.25
```

---

## Security Notes

1. **Keep network-secret confidential** - Anyone with this key can join your VPN
2. **Use strong secrets** - Minimum 16 characters, alphanumeric + symbols
3. **Regular updates** - Keep EasyTier binary updated
4. **Monitor logs** - Check for unauthorized connection attempts

---

## Support

For issues:

1. Run troubleshooting script: `./scripts/troubleshoot.sh`
2. Check logs: `journalctl -u easytier-client -n 100`
3. Verify configuration: `cat /opt/easytier/config/client.conf`

For updates to this network, contact the VPN administrator.
