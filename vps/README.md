# VPS Call System - Complete Infrastructure

A production-ready, self-hosted VoIP/WebRTC calling system using Asterisk, WebSocket (WSS), and PostgreSQL. Zero client-side network configuration required.

## 📋 Table of Contents

- [Architecture](#architecture)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Configuration](#configuration)
- [Services](#services)
- [Security](#security)
- [Monitoring](#monitoring)
- [Troubleshooting](#troubleshooting)
- [Deployment](#deployment)

---

## 🏗 Architecture

```
┌─────────────────────────────────────────────────┐
│              Client Apps                        │
│  (Browser, iOS, Android - No NAT/Port Forward)  │
└──────────────┬──────────────────────────────────┘
               │ WSS/TLS (443)
               ↓
┌─────────────────────────────────────────────────┐
│           NGINX (Reverse Proxy)                 │
│   - TLS Termination                             │
│   - Rate Limiting                               │
│   - Routing                                     │
└──────────┬────────────────────────┬─────────────┘
           │                        │
           ↓                        ↓
    ┌──────────────┐         ┌──────────────┐
    │  Asterisk    │         │  Node.js     │
    │  (SIP Core)  │         │  (API)       │
    │  - WebRTC    │         │  - Auth      │
    │  - WSS       │         │  - Users     │
    │  - Calls     │         │  - Provision │
    └──────┬───────┘         └──────┬───────┘
           │                        │
    ┌──────┴────────────────────────┴──────┐
    │                                       │
    ↓                                       ↓
┌──────────────┐                  ┌──────────────┐
│  PostgreSQL  │                  │  Redis       │
│  (Database)  │                  │  (Cache)     │
└──────────────┘                  └──────────────┘
    │
    ↓
┌──────────────────────────────────┐
│  Prometheus + Grafana            │
│  (Monitoring & Metrics)          │
└──────────────────────────────────┘
```

---

## ✅ Prerequisites

- **VPS with public IPv4** (AWS EC2, GCP, Azure, Hetzner, Vultr)
- **Ubuntu 24.04 LTS or Debian 12**
- **2+ vCPU, 4GB RAM, 50GB SSD**
- **Domain with A record pointing to VPS IP**
- **SSH access to VPS**

---

## 🚀 Quick Start

### 1. SSH into your VPS

```bash
ssh ubuntu@your-vps-ip
```

### 2. Clone the repository

```bash
cd /opt
git clone https://github.com/yourusername/vps-call-system.git
cd vps-call-system
```

### 3. Run initialization script

```bash
chmod +x scripts/init-vps.sh
./scripts/init-vps.sh
```

This script:
- Updates system packages
- Installs Docker & Docker Compose
- Installs Certbot for SSL
- Configures firewall (UFW)
- Creates `.env` file
- Starts all services

### 4. Configure your domain

Edit `.env` and replace `call.yourdomain.com` with your actual domain:

```bash
nano .env
# Change DOMAIN=call.yourdomain.com
```

### 5. Generate SSL Certificate

```bash
sudo certbot certonly --standalone -d call.yourdomain.com
```

### 6. Verify services are running

```bash
docker compose ps
bash scripts/health-check.sh
```

---

## ⚙️ Configuration

### Environment Variables (.env)

```env
DOMAIN=call.yourdomain.com           # Your domain
DB_NAME=voip_system                 # Database name
DB_USER=voip_admin                  # Database user
DB_PASS=<random-password>           # Database password (generated)
JWT_SECRET=<long-random-string>     # JWT signing key (generated)
NODE_ENV=production
LOG_LEVEL=info
GRAFANA_PASS=<random-password>      # Grafana admin password (generated)
```

### Asterisk Configuration

Key files in `asterisk/`:

- **pjsip.conf**: PJSIP endpoints, auth, transports
- **extensions.conf**: Dialplan (call routing)
- **http.conf**: HTTP/WebSocket settings
- **modules.conf**: Module loading

Edit these files and restart:

```bash
docker compose restart asterisk
```

### Nginx Configuration

Edit `nginx/nginx.conf` to customize:
- SSL settings
- Rate limiting
- Additional routes
- Security headers

Apply changes:

```bash
docker compose restart nginx
```

---

## 🔧 Services

### Nginx (Port 80, 443)

Reverse proxy with TLS termination. Routes:
- `wss://call.yourdomain.com/ws` → Asterisk WebSocket
- `https://call.yourdomain.com/api` → Node.js API
- `https://call.yourdomain.com/metrics` → Prometheus

### Asterisk (Port 5060, 8089)

SIP core for call handling:
- PJSIP for modern SIP stack
- WSS (secure WebSocket) for WebRTC
- Dual TCP/UDP transports
- Built-in media relay for NAT clients

### Node.js API (Port 3000)

Provisioning, authentication, user management:
- `/api/auth/login` - User login
- `/api/auth/register` - New user registration
- `/api/provision/credentials` - Generate SIP credentials
- `/api/calls/cdr` - Call detail records
- `/health` - Health check endpoint

### PostgreSQL (Port 5432)

Primary database:
- Users, SIP credentials, call records
- Sessions, API keys, contacts
- Automatic schema initialization

### Redis (Port 6379)

Session cache for API:
- User sessions
- Rate limit counters
- Temporary data

### Prometheus (Port 9090)

Metrics collection:
- System metrics (CPU, memory, disk)
- Service metrics (Asterisk, Nginx, API)
- 15-day retention

### Grafana (Port 3001)

Visualization dashboard:
- Default user: `admin`
- Password: from `GRAFANA_PASS` in `.env`
- Connect to Prometheus for metrics

---

## 🔒 Security

### SSL/TLS

- Auto-renew certificates with Certbot
- TLS 1.2+ enforced
- Perfect Forward Secrecy (PFS) enabled

Renew certificates manually:

```bash
sudo certbot renew
docker compose exec nginx nginx -s reload
```

### Firewall

UFW automatically configured:
- SSH: 22 (from your IP only)
- HTTP: 80 (redirects to HTTPS)
- HTTPS: 443 (main endpoint)
- SIP: 5060 TCP/UDP (internal)
- WebSocket: 8089 (internal)

Add custom rules:

```bash
sudo ufw allow from 203.0.113.0 to any port 22
```

### Authentication

- JWT tokens with 24-hour expiration
- bcrypt password hashing
- SIP credentials separate from user auth
- API rate limiting per endpoint

### Secrets Management

- `.env` file contains sensitive data
- Use secrets manager in production (HashiCorp Vault, AWS Secrets Manager)
- Never commit `.env` to git

---

## 📊 Monitoring

### Health Checks

Run manual health check:

```bash
bash scripts/health-check.sh
```

Checks:
- Docker container status
- Service health endpoints
- Database connectivity
- Redis connectivity
- Asterisk core
- System resources (disk, memory)
- Recent error logs

### Grafana Dashboard

Access at: `https://call.yourdomain.com:3001`

Default credentials:
- Username: `admin`
- Password: from `.env` GRAFANA_PASS

### Prometheus Metrics

Access at: `https://call.yourdomain.com/metrics`

Example queries:
```promql
# API response time
rate(http_request_duration_seconds_sum[5m])

# Asterisk active calls
asterisk_sip_active_calls

# Memory usage
node_memory_MemAvailable_bytes
```

### Log Files

```bash
# API logs
docker compose logs -f api

# Asterisk logs
docker compose logs -f asterisk
tail -f logs/asterisk/full

# Nginx logs
docker compose logs -f nginx
tail -f logs/nginx/access.log

# PostgreSQL logs
docker compose logs -f postgres
```

---

## 🐛 Troubleshooting

### Services not starting

```bash
# Check service status
docker compose ps

# View specific service logs
docker compose logs asterisk

# Restart service
docker compose restart asterisk
```

### SSL certificate issues

```bash
# Check certificate status
sudo certbot certificates

# Renew certificate
sudo certbot renew --force-renewal

# Reload Nginx
docker compose exec nginx nginx -s reload
```

### Database connection errors

```bash
# Check PostgreSQL
docker compose exec postgres psql -U voip_admin -d voip_system -c "\dt"

# Check Redis connection
docker compose exec redis redis-cli ping
```

### WebSocket connection fails

Check Nginx configuration:
```bash
docker compose exec nginx nginx -t

# View Asterisk WebSocket status
docker compose exec asterisk asterisk -rx "pjsip show endpoints"
```

### High CPU/Memory usage

```bash
# Check Docker stats
docker stats

# Check system resources
free -h
df -h

# Kill and recreate problematic service
docker compose up -d --force-recreate asterisk
```

---

## 🚢 Deployment

### Initial Deployment

1. Run initialization script (see Quick Start)
2. Configure DNS and SSL
3. Run health checks
4. Test with sample clients

### Continuous Deployment

Use deploy script for safe updates:

```bash
chmod +x scripts/deploy.sh
./scripts/deploy.sh
```

Features:
- Automatic database backup
- Service health validation
- Rollback on failure
- Old backup cleanup

### Scaling (Optional)

For >100 concurrent calls:

1. **Load Balancer**: Add HAProxy/AWS NLB in front
2. **Multi-Asterisk**: Run multiple Asterisk instances
3. **Shared Storage**: Use S3 for call recordings
4. **CDN**: Add media server closer to clients

---

## 📞 Example: Making a Call

### 1. Register via API

```bash
# Register user
curl -X POST https://call.yourdomain.com/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{"username":"user1","email":"user1@example.com","password":"pass123"}'

# Response
{
  "token": "eyJhbGc...",
  "user": {"id":"uuid","username":"user1"}
}
```

### 2. Get SIP Credentials

```bash
curl -X POST https://call.yourdomain.com/api/provision/credentials \
  -H "Authorization: Bearer eyJhbGc..." \
  -H "Content-Type: application/json" \
  -d '{"deviceName":"MyPhone"}'

# Response
{
  "sipUsername": "user1@call.yourdomain.com",
  "sipPassword": "generated-password"
}
```

### 3. Connect WebRTC Client

```javascript
// Browser JavaScript
const ua = new JsSIP.UA({
  ws_servers: 'wss://call.yourdomain.com/ws',
  uri: 'sip:user1@call.yourdomain.com',
  password: 'generated-password'
});

ua.start();

// Make call
const options = {
  mediaConstraints: { audio: true, video: true }
};
ua.call('sip:user2@call.yourdomain.com', options);
```

---

## 📚 Additional Resources

- [Asterisk Documentation](https://wiki.asterisk.org/)
- [PJSIP Module](https://wiki.asterisk.org/wiki/display/AST/PJSIP+Module+Documentation)
- [JsSIP](https://jssip.net/)
- [Docker Compose Documentation](https://docs.docker.com/compose/)

---

## 🆘 Support

For issues or questions:

1. Check troubleshooting section above
2. Review service logs
3. Consult Asterisk/Docker documentation
4. Run health check script

---

## 📝 License

MIT

---

## 🙏 Contributing

Contributions welcome! Please submit pull requests with:
- Clear description of changes
- Tests for new features
- Documentation updates

