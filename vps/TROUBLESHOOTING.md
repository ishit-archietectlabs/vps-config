# VPS Setup - Troubleshooting Guide

## Script Stopped at Step 4: "Adding user to docker group"

### ✅ Solution 1: Activate Docker Group (Recommended)

The script exits at step 4 because docker group membership requires activation. Run:

```bash
newgrp docker
```

Then re-run the main script or start services:

```bash
cd vps
docker compose up -d --build
```

---

## Script Stopped After Setup - Docker Commands Require Sudo

If docker commands require `sudo`, the group activation didn't work. Options:

### Option A: Use Helper Script
```bash
bash scripts/activate-docker.sh
```

### Option B: Manual Activation
```bash
# Exit and re-login
exit
ssh user@your-vps-ip

# Or activate group in current session
newgrp docker

# Test
docker ps
```

---

## Script Stopped Before Step 10 - Docker Compose Not Starting

### Check What Went Wrong
```bash
sudo docker compose logs
sudo docker compose ps
```

### Common Issues

**Issue: "Permission denied" after adding user to docker group**
```bash
# Apply the new group membership
newgrp docker

# Or re-login
exit
ssh user@your-vps-ip
```

**Issue: SSL certificate not found**
```bash
# Generate certificate manually
sudo certbot certonly --standalone -d call.yourdomain.com

# Then restart services
docker compose restart
```

**Issue: "docker-compose command not found"**
```bash
# Docker Compose V2 syntax (use docker compose, not docker-compose)
docker compose --version

# If needed, install separately
sudo apt install docker-compose
```

---

## Alternative: Use Quick Setup Script

If the main script has issues, use the alternative:

```bash
bash scripts/quick-setup.sh
```

This uses `sudo` for all docker commands and is more robust.

---

## Port Already in Use

If services fail to start with port errors:

```bash
# Check what's using the ports
sudo netstat -tulpn | grep LISTEN

# Common conflicts:
# Port 80/443: Another web server running
# Port 5060: VoIP app or Asterisk already running
# Port 3000: Another Node.js app running
```

**Solution:** Stop conflicting services or change port in docker-compose.yml

---

## Database Connection Issues

If PostgreSQL won't start:

```bash
# Check logs
docker compose logs postgres

# Try rebuilding
docker compose down -v
docker compose up -d --build
```

---

## Need to Restart from Scratch

```bash
# Clean everything
docker compose down -v
docker system prune -a

# Remove logs
rm -rf logs/*

# Reinitialize
bash scripts/init-vps.sh
```

---

## Getting Help

### Check Logs
```bash
docker compose logs -f asterisk
docker compose logs -f api
docker compose logs -f nginx
```

### Run Health Check
```bash
bash scripts/health-check.sh
```

---

## Docker Build Failed: "failed to solve: process ... exit code: 100"

### ✅ Solution

The Dockerfile has been updated to use pre-built Asterisk packages:

```bash
# Clean Docker cache
docker system prune -a --volumes

# Rebuild with fresh cache
cd vps
docker compose build --no-cache asterisk

# Start services
docker compose up -d --build
```

### If That Still Fails

1. **Use alternative setup:**
   ```bash
   docker compose -f docker-compose-prebuilt.yml up -d --build
   ```

2. **Rebuild just the base:**
   ```bash
   docker pull ubuntu:24.04
   docker compose build --no-cache asterisk
   ```

3. **See detailed guide:**
   ```bash
   cat DOCKER_BUILD_FIX.md
   ```

### What Changed
- ✅ No more source compilation (was failing)
- ✅ Uses pre-built `asterisk` package from Ubuntu
- ✅ Much faster (30 seconds vs 30 minutes)
- ✅ Includes all PJSIP/WebRTC modules

---

## Check Configuration
```bash
# Verify .env
cat .env | grep -v "^#"

# Check docker-compose.yml syntax
docker-compose config
```

---

## Quick Commands Reference

```bash
# Service management
docker compose up -d                    # Start services
docker compose down                     # Stop services
docker compose restart                  # Restart all
docker compose restart asterisk         # Restart specific service

# Logging
docker compose logs                     # View logs
docker compose logs -f api              # Follow API logs (Ctrl+C to stop)
docker compose logs --tail=50           # Last 50 lines

# Build management
docker compose build --no-cache asterisk  # Rebuild without cache
docker system prune -a --volumes          # Clean all Docker data

# Status
docker compose ps                       # Service status
docker compose ps -a                    # Include stopped services

# Network
docker network ls                       # List networks
docker network inspect vps-network      # Network details

# Maintenance
docker system prune                     # Clean up unused data
docker volume ls                        # List volumes
docker volume prune                     # Remove unused volumes

# Testing
bash scripts/health-check.sh            # Full system health
curl https://localhost/health -k        # Quick health test
```

---

## SSH and Sudo Best Practices

### Add SSH Key (Disable Password Login)
```bash
ssh-copy-id -i ~/.ssh/id_rsa.pub user@your-vps-ip

# Then edit /etc/ssh/sshd_config
# Set: PasswordAuthentication no
# Then: sudo systemctl restart ssh
```

### Setup Passwordless Sudo for Docker
```bash
sudo visudo

# Add this line:
# user ALL=(ALL) NOPASSWD: /usr/bin/docker
```

---

## If All Else Fails

1. **Check system requirements**
   - Ubuntu 24.04+ or Debian 12+?
   - 2+ vCPU, 4GB RAM, 50GB disk?
   - Public IP address?
   - SSH access working?

2. **Manual step-by-step**
   - Review README.md step by step
   - Edit docker-compose.yml directly
   - Start services individually: `docker run ...`

3. **Contact Support**
   - Check GitHub issues
   - Review Asterisk documentation
   - Check Docker documentation

---

**Most common issue:** Docker group needs activation with `newgrp docker` ✅
