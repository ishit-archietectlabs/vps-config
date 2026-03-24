# VPS - Docker Build Troubleshooting

## Problem: "failed to solve: process ... did not complete successfully: exit code: 100"

This error occurs during `docker compose up -d --build` when Asterisk Dockerfile fails during apt-get install.

**Cause:** Building Asterisk from source requires many dependencies, some of which may not be available in Ubuntu 24.04.

---

## ✅ Solution 1: Use Pre-Built Asterisk Packages (RECOMMENDED)

The Dockerfile has been updated to use pre-built Asterisk packages from Ubuntu repositories instead of compiling from source.

```bash
cd vps
docker compose build --no-cache asterisk
docker compose up -d --build
```

### What Changed:
- ✅ Uses `apt-get install asterisk` (pre-built packages)
- ✅ Much faster (seconds instead of 30+ minutes)
- ✅ No compilation errors
- ✅ All WebRTC/PJSIP modules included

---

## Solution 2: Clean Docker and Rebuild

If the build still fails, clean Docker cache:

```bash
# Remove all docker build artifacts
docker system prune -a --volumes

# Rebuild
cd vps
docker compose up -d --build
```

---

## Solution 3: Use the Alternative Docker Compose

If main composition still fails, use the pre-built composition:

```bash
cd vps
docker compose -f docker-compose-prebuilt.yml up -d --build
```

---

## ✅ Verify Asterisk Installation

After successful startup:

```bash
# Check if Asterisk is running
docker compose ps asterisk

# View Asterisk logs
docker compose logs asterisk

# Execute command inside container
docker compose exec asterisk asterisk -rx "core show version"

# Check PJSIP modules loaded
docker compose exec asterisk asterisk -rx "module show like pjsip"

# Check WebSocket status
docker compose exec asterisk asterisk -rx "pjsip show endpoints"
```

---

## Common Build Issues & Fixes

### Issue: "Unable to locate package asterisk-res-pjsip"

**Fix:** Update apt cache
```bash
docker system prune -a --volumes
cd vps
docker compose build --no-cache asterisk
```

### Issue: "E: Package 'asterisk' has no installation candidate"

**Fix:** Use official Asterisk PPA
```bash
# This is handled in updated Dockerfile
# It now uses Ubuntu's default repositories which have Asterisk
```

### Issue: "Build context exceeds maximum allowed size"

**Fix:** Check .dockerignore and remove large files
```bash
# Rebuild ignoring large files
docker compose build --no-cache asterisk
```

### Issue: Timeout waiting for build to complete

**Fix:** Increase Docker timeout
```bash
# For Docker Desktop on Windows:
# Settings > Resources > Increase memory/CPU

# Then rebuild:
docker compose build --no-cache asterisk
```

---

## Manual Verification Steps

### 1. Check Docker Build Output
```bash
docker compose build --no-cache asterisk 2>&1 | tail -50
```

### 2. Test Build Without Compose
```bash
cd vps
docker build -t asterisk-test -f Dockerfile.asterisk .
```

### 3. Start Services Step by Step
```bash
# Start just Asterisk
docker compose up -d postgres redis
docker compose up -d asterisk

# Check logs
docker compose logs -f asterisk
```

### 4. Connect to Container and Debug
```bash
# Get shell access
docker compose exec asterisk bash

# Inside container:
asterisk -v
asterisk -rx "core show version"
asterisk -rx "pjsip show endpoints"
```

---

## Full Recovery Procedure

If nothing works, do a complete clean start:

```bash
# 1. Stop all services
cd vps
docker compose down -v

# 2. Remove all Docker things
docker system prune -a --volumes

# 3. Clean local files
rm -rf logs/* certs/*
mkdir -p logs/{nginx,asterisk,api,postgres,redis}

# 4. Fresh start
docker compose up -d --build

# 5. Monitor startup
docker compose logs -f
```

---

## Expected Build Output

Successful build should show:

```
Building asterisk
Sending build context to Docker daemon
...
Step 1/10 : FROM ubuntu:24.04
...
Step 4/10 : RUN asterisk -v || (echo "Asterisk installation failed" && exit 1)
Asterisk 18.x.x or 20.x.x
...
Successfully tagged vps-asterisk
```

---

## Performance Optimization

First build may take time. Subsequent builds are faster:

```bash
# Monitor build progress
docker compose build --progress=plain asterisk

# Use BuildKit for faster builds (Docker 23.0+)
DOCKER_BUILDKIT=1 docker compose build asterisk
```

---

## Next Steps After Successful Build

1. **Verify all services running:**
   ```bash
   docker compose ps
   ```

2. **Check health:**
   ```bash
   bash scripts/health-check.sh
   ```

3. **View logs:**
   ```bash
   docker compose logs -f api
   docker compose logs -f asterisk
   docker compose logs -f nginx
   ```

4. **Configure SSL:**
   ```bash
   # Edit .env first with your domain
   sudo certbot certonly --standalone -d call.yourdomain.com
   ```

5. **Test API:**
   ```bash
   curl https://localhost/health -k
   ```

---

## Getting Help

### Check Detailed Logs
```bash
docker compose logs asterisk 2>&1 | head -100
docker compose build --progress=plain asterisk 2>&1
```

### Check Docker Daemon
```bash
docker version
docker info
```

### Check System Resources
```bash
docker stats
free -h
df -h
```

---

## Summary of Changes

✅ **Updated Dockerfile.asterisk** to use pre-built packages
✅ **Added error handling** for failed builds
✅ **Created recovery procedures**
✅ **Simplified build process** (no compilation needed)

**Result:** Much faster, more reliable Asterisk container setup! 🚀
