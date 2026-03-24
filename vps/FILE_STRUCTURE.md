# VPS Infrastructure - Complete File Structure

This document provides an overview of all files and their purposes.

---

## 📁 Directory Structure

```
vps/
├── docker-compose.yml               ← Main Docker orchestration
├── Dockerfile.asterisk              ← Asterisk container build
├── .env.example                     ← Environment variables template
├── .gitignore                       ← Git ignore rules
├── README.md                        ← Full documentation
├── QUICKSTART.md                    ← 5-minute setup guide
│
├── nginx/
│   └── nginx.conf                   ← Reverse proxy configuration
│
├── asterisk/
│   ├── pjsip.conf                   ← SIP endpoints and auth
│   ├── extensions.conf              ← Call routing (dialplan)
│   ├── http.conf                    ← HTTP/WebSocket settings
│   └── modules.conf                 ← Module loading config
│
├── api/
│   ├── package.json                 ← Node.js dependencies
│   ├── server.js                    ← Express app entry point
│   ├── auth.js                      ← Authentication logic
│   ├── routes/
│   │   ├── auth.js                  ← Login/register/verify endpoints
│   │   ├── provisioning.js          ← SIP credential generation
│   │   ├── calls.js                 ← Call records & CDR
│   │   └── health.js                ← Health check endpoints
│   └── middleware/
│       └── auth.js                  ← JWT & API key verification
│
├── db/
│   └── schema.sql                   ← PostgreSQL schema & tables
│
├── scripts/
│   ├── init-vps.sh                  ← Initial VPS setup
│   ├── health-check.sh              ← Service health monitoring
│   └── deploy.sh                    ← Safe deployment with backups
│
├── monitoring/
│   └── prometheus.yml               ← Metrics collection config
│
├── logs/                            ← Log directory (auto-created)
│   ├── nginx/
│   ├── asterisk/
│   ├── api/
│   ├── postgres/
│   └── redis/
│
└── certs/                           ← SSL certificates (auto-mounted)
    └── call.yourdomain.com/
```

---

## 📄 Core Files

### docker-compose.yml
**Purpose:** Orchestrates all Docker containers as a single system

**Services:**
- nginx (reverse proxy)
- asterisk (SIP core)
- api (Node.js provisioning)
- postgres (primary database)
- redis (session cache)
- prometheus (metrics collection)
- grafana (visualization dashboard)

**Key features:**
- Health checks for each service
- Volume mounts for persistent data
- Network isolation (vps-network)
- Environment variable injection

---

### Dockerfile.asterisk
**Purpose:** Builds Asterisk container with PJSIP support

**What it does:**
1. Installs dependencies (libjansson, libssl, etc.)
2. Compiles Asterisk 20+ with PJSIP bundled
3. Creates asterisk user
4. Copies configuration files
5. Sets up health checks
6. Starts Asterisk as PID 1

---

### nginx/nginx.conf
**Purpose:** Reverse proxy and TLS termination

**Routes:**
- `wss://domain/ws` → Asterisk WebSocket (8089)
- `https://domain/api` → Node.js API (3000)
- `https://domain/metrics` → Prometheus (9090)
- `https://domain:3001` → Grafana (3000)

**Security features:**
- Automatic HTTP→HTTPS redirect
- TLS 1.2+ enforcement
- Security headers (HSTS, CSP, X-Frame-Options)
- Rate limiting per endpoint
- DDoS protection via limit_req

---

### asterisk/pjsip.conf
**Purpose:** Defines SIP endpoints, authentication, and transports

**Key sections:**
- `[transport-tcp]` - TCP SIP (5060)
- `[transport-udp]` - UDP SIP (5060)
- `[transport-wss]` - WebSocket TLS (8089)
- `[webrtc-client]` - Template for WebRTC users
- `[token-user]` - JWT-based endpoints
- `[user1], [user2]` - Example configured users

---

### asterisk/extensions.conf
**Purpose:** Call routing logic (dialplan)

**Contexts:**
- `[from-webrtc]` - Incoming WebRTC calls
- `[from-internal]` - Inter-VPS calls
- `[from-trunk]` - External/PSTN calls
- `[voicemail]` - Voicemail destinations
- `[default]` - Fallback routing

---

### api/server.js
**Purpose:** Express.js application entry point

**Initializes:**
- Helmet (security headers)
- CORS middleware
- Morgan (HTTP logging)
- Rate limiting
- Routes (auth, provision, calls, health)
- Error handling

---

### api/auth.js
**Purpose:** Authentication and credential management

**Functions:**
- `generateToken()` - Create JWT
- `verifyToken()` - Validate JWT
- `hashPassword()` - bcrypt hashing
- `registerUser()` - New user signup
- `loginUser()` - Authentication
- `generateSIPCredentials()` - Create SIP login
- `verifySIPCredentials()` - Asterisk auth callback

---

### db/schema.sql
**Purpose:** PostgreSQL database schema

**Tables:**
- `users` - User accounts
- `sip_credentials` - Device credentials
- `call_records` - CDR (Call Detail Records)
- `sessions` - Active user sessions
- `sip_trunks` - External SIP providers
- `call_routes` - Routing rules
- `api_keys` - Service-to-service auth
- `contacts` - User phonebook
- `system_logs` - Audit trail

**Indexes:** Full-text search, timestamps, foreign keys

---

### scripts/init-vps.sh
**Purpose:** One-command VPS initialization

**Steps:**
1. Update packages
2. Install Docker & Docker Compose
3. Install Certbot
4. Configure firewall (UFW)
5. Create directory structure
6. Generate .env file
7. Request SSL certificate
8. Start Docker services

**Run once:** `sudo ./scripts/init-vps.sh`

---

### scripts/health-check.sh
**Purpose:** Monitor service health

**Checks:**
- Docker container status
- HTTP endpoints
- Database connectivity
- Redis connectivity
- Asterisk core status
- SIP endpoints
- System resources (CPU, memory, disk)
- Recent error logs

**Run regularly:** `bash scripts/health-check.sh`

---

### scripts/deploy.sh
**Purpose:** Safe production deployments

**Features:**
- Automatic database backup
- Environment validation
- Git pull (if repo)
- Build services
- Health checks
- Database migrations
- Rollback on failure
- Clean up old backups

**Run for updates:** `./scripts/deploy.sh`

---

### monitoring/prometheus.yml
**Purpose:** Configure Prometheus metrics collection

**Job scrapes:**
- prometheus self-monitoring
- node exporter (system metrics)
- nginx status endpoint
- API application metrics
- Asterisk manager info
- PostgreSQL via exporter
- Redis via exporter

---

### .env.example
**Purpose:** Template for environment configuration

**Variables:**
- DOMAIN - Your domain
- DB credentials - PostgreSQL access
- JWT_SECRET - Token signing key
- GRAFANA_PASS - Admin password
- Asterisk TLS paths
- Optional: Email, monitoring settings

---

## 🔄 Data Flow

### User Registration
```
Browser
  ↓
POST /api/auth/register
  ↓
Node.js API
  ↓
PostgreSQL (save user, hash password)
  ↓
Return JWT token + user info
```

### Call Setup
```
WebRTC Client
  ↓
WSS connect wss://domain/ws
  ↓
Nginx TLS termination
  ↓
Asterisk PJSIP WebSocket
  ↓
Register PJSIP endpoint with credentials
  ↓
Ready to dial
```

### Incoming Call
```
WebRTC Client A
  ↓
INVITE sip:user2@domain
  ↓
Asterisk PJSIP proxy
  ↓
Route via extensions.conf dialplan
  ↓
INVITE sip:user2@domain
  ↓
WebRTC Client B
  ↓
200 OK (ring tone)
  ↓
RTP media relay through Asterisk
```

---

## 🚀 Startup Sequence

1. **Docker starts containers in order**
   - postgres (wait for healthcheck)
   - redis (standalone startup)
   - asterisk (waits for network)
   - api (connects to db/redis)
   - nginx (proxy to asterisk + api)
   - prometheus + grafana

2. **PostgreSQL initialization**
   - schema.sql executed
   - Tables created
   - Indexes built
   - Users table populated

3. **Asterisk startup**
   - Modules loaded
   - pjsip.conf parsed
   - extensions.conf loaded
   - WebSocket transport ready

4. **API startup**
   - npm dependencies verified
   - Database connection pool established
   - Server listening on 3000

5. **Nginx startup**
   - nginx.conf validated
   - TLS certs mounted
   - Proxy rules loaded
   - Rate limiters initialized

6. **Health checks**
   - All containers verify healthy status
   - System ready for traffic

---

## 🔧 Configuration Override

Edit files directly for advanced config:

```bash
# Edit Asterisk dialplan
nano asterisk/extensions.conf
docker compose restart asterisk

# Edit API routes
nano api/routes/calls.js
docker compose restart api

# Edit Nginx routing
nano nginx/nginx.conf
docker compose restart nginx

# Edit environment
nano .env
docker compose restart
```

---

## 💾 Backup & Restore

### Create backup
```bash
./scripts/deploy.sh  # Automatic backup before deploy
```

### Manual backup
```bash
docker compose exec -T postgres pg_dump -U voip_admin voip_system > backup.sql
tar -czf config-backup.tar.gz asterisk/ api/ nginx/ .env
```

### Restore
```bash
docker compose exec -T postgres psql -U voip_admin voip_system < backup.sql
tar -xzf config-backup.tar.gz
```

---

## 📊 Monitoring Access

- **Prometheus:** `https://domain:9090`
- **Grafana:** `https://domain:3001` (admin / from .env)
- **API Health:** `https://domain/health`
- **Nginx Status:** `http://localhost:8080/nginx_status` (internal)

---

## 🔐 Security Notes

- All passwords stored with bcrypt
- JWT tokens expire in 24 hours
- TLS 1.2+ enforced
- Firewall whitelist only needed ports
- Rate limiting on auth endpoints
- No hardcoded secrets in code
- Database behind Docker network
- Redis cache behind Docker network

---

For more details, see [README.md](README.md) and [QUICKSTART.md](QUICKSTART.md).
