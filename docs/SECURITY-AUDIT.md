# EasyTier VPN - Security Audit & Best Practices

## Security Checklist

### ✅ Task 3.3: Security Configuration

This document covers security audit requirements and hardening recommendations for your EasyTier VPN deployment.

---

## 1. Network Secret Strength

### Current Configuration

Check your network secret strength:

```bash
cat /opt/easytier/config/client.conf | grep NETWORK_SECRET
```

### Requirements

- **Minimum Length:** 16 characters
- **Recommended Length:** 32+ characters
- **Character Types:** Uppercase, lowercase, numbers, symbols
- **Avoid:** Dictionary words, predictable patterns

### Generate Strong Secret

```bash
# Generate a 32-character random secret
openssl rand -base64 32

# Or use /dev/urandom
tr -dc 'A-Za-z0-9!@#$%^&*()_+' < /dev/urandom | head -c 32 && echo
```

### Update Network Secret

**On Server:**

```bash
# Edit configuration
sudo nano /home/joeltooni/Documents/vpn/config/.env

# Update NETWORK_SECRET
NETWORK_SECRET="your-new-strong-secret-here"

# Restart service
sudo systemctl restart easytier-root
```

**On All Clients:**

```bash
# Edit client configuration
sudo nano /opt/easytier/config/client.conf

# Update NETWORK_SECRET
NETWORK_SECRET="your-new-strong-secret-here"

# Restart service
sudo systemctl restart easytier-client
```

---

## 2. Private Mode Configuration

### Enable Private Mode

Private mode disables public discovery mechanisms and requires manual peer configuration.

**Current Status Check:**

```bash
ps aux | grep easytier-core | grep -o "no-listener\|private"
```

**Enable on Root Node:**

Edit `/etc/systemd/system/easytier-root.service`:

```ini
ExecStart=/usr/local/bin/easytier-core \
    --ipv4 0.0.0.0 \
    --network-name ${NETWORK_NAME} \
    --network-secret ${NETWORK_SECRET} \
    --no-listener \
    -l ${LOG_LEVEL}
```

Then restart:

```bash
sudo systemctl daemon-reload
sudo systemctl restart easytier-root
```

### Benefits

- Prevents unauthorized discovery
- Forces explicit peer configuration
- Reduces attack surface

---

## 3. Firewall Hardening

### Server Firewall

**Minimum Required Rules (UFW):**

```bash
# Reset to defaults
sudo ufw --force reset

# Default policies
sudo ufw default deny incoming
sudo ufw default allow outgoing

# SSH (change port if using non-standard)
sudo ufw allow 22/tcp

# EasyTier
sudo ufw allow 11010/tcp
sudo ufw allow 11010/udp

# Enable firewall
sudo ufw enable
```

**Restrict Source IPs (Recommended):**

```bash
# Only allow known client IPs
sudo ufw allow from [CLIENT_IP] to any port 11010

# Example
sudo ufw allow from 203.0.113.10 to any port 11010
```

### Client Firewall

**Minimal Rules:**

```bash
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow 22/tcp  # SSH if needed
sudo ufw enable
```

Clients typically don't need incoming rules if using `--peers` flag.

---

## 4. System Hardening

### Disable Root Login (SSH)

```bash
sudo nano /etc/ssh/sshd_config

# Set these values:
PermitRootLogin no
PasswordAuthentication no  # Use SSH keys only
PubkeyAuthentication yes

sudo systemctl restart sshd
```

### Automatic Security Updates

**Ubuntu/Debian:**

```bash
sudo apt install unattended-upgrades
sudo dpkg-reconfigure -plow unattended-upgrades
```

### Limit System User Privileges

The EasyTier systemd service runs as root (required for network interfaces). Verify:

```bash
grep "^User=" /etc/systemd/system/easytier-*.service
```

---

## 5. Logging & Monitoring

### Enable Detailed Logging

**Update Service to Debug Mode (Temporarily):**

```bash
# Edit service file
sudo nano /etc/systemd/system/easytier-root.service

# Change log level
ExecStart=/usr/local/bin/easytier-core ... -l debug

# Restart
sudo systemctl daemon-reload
sudo systemctl restart easytier-root
```

### Monitor Logs for Suspicious Activity

```bash
# Watch logs in real-time
sudo journalctl -u easytier-root -f

# Search for connection attempts
sudo journalctl -u easytier-root | grep -i "connection\|auth\|peer"

# Export logs for analysis
sudo journalctl -u easytier-root --since "1 hour ago" > /tmp/vpn-logs.txt
```

### Set Up Log Rotation

Create `/etc/logrotate.d/easytier`:

```
/var/log/easytier/*.log {
    daily
    rotate 14
    compress
    delaycompress
    notifempty
    create 0640 easytier easytier
    sharedscripts
    postrotate
        systemctl reload easytier-root >/dev/null 2>&1 || true
    endscript
}
```

---

## 6. Access Control

### Implement IP Whitelisting

**Server-side (UFW):**

```bash
# Allow specific client IPs only
sudo ufw delete allow 11010/tcp
sudo ufw delete allow 11010/udp

# Add each authorized client
sudo ufw allow from 192.0.2.10 to any port 11010 proto tcp
sudo ufw allow from 192.0.2.10 to any port 11010 proto udp
sudo ufw allow from 192.0.2.11 to any port 11010 proto tcp
sudo ufw allow from 192.0.2.11 to any port 11010 proto udp
```

**Using iptables:**

```bash
# Create whitelist chain
sudo iptables -N EASYTIER_WHITELIST

# Add authorized IPs
sudo iptables -A EASYTIER_WHITELIST -s 192.0.2.10 -j ACCEPT
sudo iptables -A EASYTIER_WHITELIST -s 192.0.2.11 -j ACCEPT

# Default deny
sudo iptables -A EASYTIER_WHITELIST -j DROP

# Apply to EasyTier port
sudo iptables -I INPUT -p tcp --dport 11010 -j EASYTIER_WHITELIST
sudo iptables -I INPUT -p udp --dport 11010 -j EASYTIER_WHITELIST

# Save rules
sudo netfilter-persistent save
```

---

## 7. Encryption Verification

EasyTier uses encryption by default. Verify:

```bash
# Check if encryption is supported
easytier-core --help | grep -i crypt
```

EasyTier automatically encrypts traffic using the network secret as the key.

---

## 8. Regular Security Maintenance

### Weekly Tasks

- [ ] Review logs for unauthorized access attempts
- [ ] Verify all services are running as expected
- [ ] Check for EasyTier updates

### Monthly Tasks

- [ ] Audit list of connected devices
- [ ] Review and update firewall rules
- [ ] Test failover/disaster recovery procedures
- [ ] Verify backups of configuration files

### Quarterly Tasks

- [ ] Rotate network secret (coordinate with all clients)
- [ ] Security audit of server OS (updates, patches)
- [ ] Review and update this security document

---

## 9. Incident Response

### Suspected Unauthorized Access

1. **Immediately rotate network secret:**

   ```bash
   # Generate new secret
   NEW_SECRET=$(openssl rand -base64 32)
   
   # Update server
   sudo sed -i "s/NETWORK_SECRET=.*/NETWORK_SECRET=\"$NEW_SECRET\"/" /home/joeltooni/Documents/vpn/config/.env
   sudo systemctl restart easytier-root
   
   # Notify all legitimate clients to update
   ```

2. **Review logs:**

   ```bash
   sudo journalctl -u easytier-root --since "24 hours ago" > /tmp/security-audit.log
   ```

3. **Check connected peers:**

   ```bash
   # View current connections
   sudo ss -tulpn | grep 11010
   ```

4. **Temporarily block suspicious IPs:**

   ```bash
   sudo ufw deny from [SUSPICIOUS_IP]
   ```

---

## 10. Compliance Checklist

- [ ] Strong network secret (32+ characters)
- [ ] Private mode enabled (if applicable)
- [ ] Firewall configured with minimum required rules
- [ ] SSH hardened (no root login, key-based auth)
- [ ] Automatic security updates enabled
- [ ] Logging configured and monitored
- [ ] Regular security audits scheduled
- [ ] Incident response plan documented
- [ ] Configuration backups maintained
- [ ] All clients using latest EasyTier version

---

## 11. Configuration Backup

### Backup Critical Files

```bash
#!/bin/bash
# backup-config.sh

BACKUP_DIR="/root/easytier-backups"
TIMESTAMP=$(date +%Y%m%d-%H%M%S)

mkdir -p "$BACKUP_DIR"

# Backup server configs
tar -czf "$BACKUP_DIR/easytier-config-$TIMESTAMP.tar.gz" \
    /home/joeltooni/Documents/vpn/config \
    /etc/systemd/system/easytier-*.service \
    /opt/easytier/config

echo "Backup created: $BACKUP_DIR/easytier-config-$TIMESTAMP.tar.gz"

# Keep only last 10 backups
ls -t "$BACKUP_DIR"/*.tar.gz | tail -n +11 | xargs rm -f
```

Run weekly:

```bash
sudo crontab -e

# Add line:
0 2 * * 0 /root/backup-config.sh
```

---

## 12. Security Contacts

**VPN Administrator:** [Your Contact Info]  
**Security Incidents:** [Security Email]  
**Emergency Contact:** [Phone Number]

---

## References

- [EasyTier GitHub](https://github.com/EasyTier/EasyTier)
- [Ubuntu Security Guide](https://ubuntu.com/security)
- [CIS Benchmarks](https://www.cisecurity.org/cis-benchmarks/)

---

**Last Updated:** [Date]  
**Next Audit Due:** [Date + 3 months]
