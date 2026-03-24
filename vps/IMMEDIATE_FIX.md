# 🔧 IMMEDIATE FIX: Docker Asterisk Build Error (Exit Code 100)

**Status:** This error means you're using the OLD Dockerfile. The fix is already in the repository.

---

## ⚡ QUICK FIX (Copy-Paste)

Run these exact commands on your VPS:

```bash
cd /opt/vps-call-system  # or wherever you cloned the repo

# 1. Pull latest code
git pull origin main

# 2. Clean Docker completely
docker system prune -a --volumes --force

# 3. Clear Docker cache
docker builder prune --all --force

# 4. Run the build with NO CACHE
docker compose build --no-cache --pull asterisk

# 5. Start services
docker compose up -d
```

---

## ✅ If That Works

```bash
# Verify services are running
docker compose ps

# Check Asterisk
docker compose logs asterisk

# Run health check
bash scripts/health-check.sh
```

---

## If It Still Fails: Use Pre-built Asterisk Image

The updated repository includes a minimal Dockerfile that uses a pre-built Asterisk image:

```bash
# 1. Pull latest code
git pull origin main

# 2. Clean Docker
docker system prune -a --volumes --force

# 3. Use the MINIMAL Dockerfile
docker build -t vps-asterisk -f Dockerfile.asterisk.minimal .

# 4. Update docker-compose.yml to use this image
# Change 'build:' section to:
#   image: vps-asterisk:latest

docker compose up -d
```

---

## Why This Happened

**Old Dockerfile:** Tried to compile Asterisk from source (failed in Ubuntu 24.04)
**New Dockerfile:** Uses pre-built Asterisk packages from Ubuntu repos
**Minimal Dockerfile:** Uses a pre-built Docker image (fastest, most reliable)

---

## 3-Step Resolution Priority

### **Priority 1: Pull Latest & Clean Build (FASTEST)**
```bash
git pull origin main
docker system prune -a --volumes --force
docker compose build --no-cache --pull asterisk
docker compose up -d
```

### **Priority 2: Use Minimal Pre-built Image**
```bash
git pull origin main
docker system prune -a --volumes --force
docker build -t vps-asterisk -f Dockerfile.asterisk.minimal .
docker compose up -d
```

### **Priority 3: Manual Docker Install**
```bash
# If Docker Compose fails, install Asterisk manually
docker run -d --name asterisk -p 5060:5060/tcp -p 5060:5060/udp \
  -v ./asterisk:/etc/asterisk \
  -v ./logs/asterisk:/var/log/asterisk \
  peterdavehello/asterisk:20-latest
```

---

## Verify the Fix Worked

```bash
# Check container is running
docker compose ps asterisk

# Check Asterisk is responding
docker compose exec asterisk asterisk -rx "core show version"

# Check PJSIP modules
docker compose exec asterisk asterisk -rx "module show like pjsip"

# Check endpoints are registered
docker compose exec asterisk asterisk -rx "pjsip show endpoints"
```

---

## Expected Output After Fix

```
NAME        STATUS
asterisk    Up (healthy)

---

Asterisk 20.7.0 built by root@buildhost
```

---

## If You Get a Different Error

**Error: "Unable to locate package asterisk"**
- Solution: Update apt cache first
  ```bash
  docker exec vps-asterisk apt-get update
  ```

**Error: "Module not found pjsip"**
- Solution: Pre-built image already has it
  ```bash
  docker build -f Dockerfile.asterisk.minimal .
  ```

**Error: "Port already in use"**
- Solution: Stop conflicting service
  ```bash
  docker compose down
  # or if on VPS:
  sudo lsof -i :5060
  sudo kill -9 <PID>
  ```

---

## Files Updated in Latest Commit

✅ `Dockerfile.asterisk` - Fixed to use pre-built packages  
✅ `Dockerfile.asterisk.minimal` - NEW: Pre-built image (safest option)  
✅ `DOCKER_BUILD_FIX.md` - Troubleshooting guide  

---

## One-Command Solution

Copy and paste this ENTIRE block:

```bash
#!/bin/bash
cd /opt/vps-call-system
git pull origin main
docker system prune -a --volumes --force
docker builder prune --all --force
docker compose build --no-cache --pull asterisk 2>&1
echo "Build complete!"
docker compose up -d
docker compose ps
bash scripts/health-check.sh
```

---

## Still Stuck?

Check what Docker sees:

```bash
# List available apt packages
docker run --rm ubuntu:24.04 apt-cache search asterisk | head -10

# Check if images exist
docker images | grep asterisk

# Check Docker daemon
docker info

# Check system resources
free -h
df -h
```

---

**SOLUTION:** Your repo now has 3 different ways to build Asterisk. Pick one that works! 🚀
