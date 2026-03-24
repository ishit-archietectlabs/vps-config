# VPS Call System - Quick Start Guide

## 5-Minute Setup

This guide walks you through deploying the entire system in minutes.

---

## Step 1: Create VPS (2 minutes)

**Provider choices:** AWS EC2, GCP Compute Engine, Azure VM, Hetzner, Vultr, DigitalOcean

**Minimum requirements:**
- Ubuntu 24.04 LTS or Debian 12
- 2 vCPU, 4GB RAM, 50GB SSD
- Public IPv4 address
- Allow SSH (port 22)

**Example (Hetzner):**
```bash
# SSH into your VPS
ssh ubuntu@your-vps-ip
```

---

## Step 2: Configure Domain (1 minute)

Point your domain's A record to VPS public IP:

**Example (your DNS provider):**
```
Record Type: A
Name: call
Value: 123.45.67.89 (your VPS IP)
```

Wait for DNS propagation (5-10 minutes).

---

## Step 3: Clone Repository (30 seconds)

```bash
cd /opt
git clone https://github.com/yourusername/vps-call-system.git
cd vps-call-system
```

---

## Step 4: Run Setup Script (1 minute 30 seconds)

```bash
chmod +x scripts/init-vps.sh
sudo ./scripts/init-vps.sh
```

The script will:
- Update system packages
- Install Docker & Docker Compose
- Open firewall ports
- Create `.env` file
- Start all services

---

## Step 5: Configure Environment

Edit `.env` file:

```bash
nano .env
```

Replace:
```env
DOMAIN=call.yourdomain.com  ← Replace with your domain
```

Save and exit (Ctrl+X, Y, Enter).

---

## Step 6: Get SSL Certificate (1 minute)

```bash
sudo certbot certonly --standalone -d call.yourdomain.com
```

**Choose option 2** (Agree to terms)

Certificate saved to: `/etc/letsencrypt/live/call.yourdomain.com/`

---

## Step 7: Verify Setup (30 seconds)

```bash
# Check all services are running
docker compose ps

# Run health check
bash scripts/health-check.sh
```

**Expected output:**
```
✓ nginx - Running
✓ asterisk - Running
✓ api - Running
✓ postgres - Running
✓ redis - Running
```

---

## Done! 🎉

Your VPS Call System is live!

---

## Access Points

| Service | URL | Username | Password |
|---------|-----|----------|----------|
| API | `https://call.yourdomain.com/api` | — | — |
| WebRTC/WSS | `wss://call.yourdomain.com/ws` | — | — |
| Grafana (Monitoring) | `https://call.yourdomain.com:3001` | admin | from .env |

---

## Test Your Setup

### 1. Create Test User via API

```bash
curl -X POST https://call.yourdomain.com/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "username": "testuser",
    "email": "test@example.com",
    "password": "testpass123"
  }' -k
```

**Response:**
```json
{
  "success": true,
  "token": "eyJhbGc...",
  "user": {"id": "uuid", "username": "testuser"}
}
```

### 2. Generate SIP Credentials

```bash
curl -X POST https://call.yourdomain.com/api/provision/credentials \
  -H "Authorization: Bearer <TOKEN_FROM_ABOVE>" \
  -H "Content-Type: application/json" \
  -d '{"deviceName": "MyPhone"}' -k
```

**Response:**
```json
{
  "success": true,
  "credentials": {
    "sipUsername": "testuser@call.yourdomain.com",
    "sipPassword": "generated-password",
    "wsServer": "wss://call.yourdomain.com/ws"
  }
}
```

---

## Next Steps

1. **Setup WebRTC Client** - Use JsSIP or SIP.js to build client app
2. **Configure Trunk** - Add PSTN gateway for external calls (optional)
3. **Mobile Apps** - Deploy iOS/Android apps with embedded SIP
4. **Monitoring** - Set up Grafana dashboards
5. **Backup** - Configure automated database backups

---

## Troubleshooting Quick Fixes

### Services not starting?
```bash
docker compose logs
docker compose restart
```

### SSL certificate error?
```bash
sudo certbot certificates
sudo certbot renew --force-renewal
```

### Can't reach API?
```bash
curl https://call.yourdomain.com/health -k
```

### Check Docker is running?
```bash
docker ps
sudo systemctl status docker
```

---

## Common Commands

```bash
# View logs
docker compose logs -f api          # API logs
docker compose logs -f asterisk     # Asterisk logs
docker compose logs -f nginx        # Nginx logs

# Restart service
docker compose restart asterisk

# Stop all services
docker compose stop

# Start all services
docker compose up -d

# Run health check
bash scripts/health-check.sh

# Database access
docker compose exec postgres psql -U voip_admin -d voip_system
```

---

## Support Reference

If something goes wrong:

1. Read the main [README.md](README.md)
2. Check [Troubleshooting](README.md#-troubleshooting) section
3. Run health check script
4. Check logs with `docker compose logs`
5. Verify DNS with: `nslookup call.yourdomain.com`

---

## Security Checklist

- [ ] Changed all default passwords in .env
- [ ] Firewall only allows 22, 80, 443
- [ ] SSH uses key authentication (not password)
- [ ] SSL certificate is valid
- [ ] Database backups enabled
- [ ] Monitoring activated
- [ ] Regular updates scheduled

---

## Performance Tips

For production use:

1. **Enable clustering** - Run multiple Asterisk instances
2. **Add load balancer** - Use HAProxy or AWS ALB
3. **Use CDN** - Cloudflare for API caching
4. **Increase VM specs** - 4+ vCPU for >100 concurrent calls
5. **Database optimization** - Index frequently queried fields

---

Enjoy your VoIP system! 📞
