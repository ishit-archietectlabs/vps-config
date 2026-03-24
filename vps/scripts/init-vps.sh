#!/bin/bash

set -e

echo "=================================================="
echo "VPS Call System - Initialization Script"
echo "=================================================="

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Check if running on Ubuntu/Debian
if ! command -v apt-get &> /dev/null; then
    echo -e "${RED}Error: This script requires a Debian/Ubuntu system${NC}"
    exit 1
fi

echo -e "${YELLOW}[1/10]${NC} Updating system packages..."
sudo apt-get update
sudo apt-get upgrade -y

echo -e "${YELLOW}[2/10]${NC} Installing dependencies..."
sudo apt-get install -y \
    ca-certificates \
    curl \
    gnupg \
    lsb-release \
    build-essential \
    git \
    net-tools \
    htop \
    wget \
    openssl \
    ufw

echo -e "${YELLOW}[3/10]${NC} Installing Docker..."
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu \
  $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin

echo -e "${YELLOW}[4/10]${NC} Adding user to docker group..."
sudo usermod -aG docker $USER

echo -e "${YELLOW}[5/10]${NC} Installing Certbot for SSL..."
sudo apt-get install -y certbot python3-certbot-nginx

echo -e "${YELLOW}[6/10]${NC} Setting up firewall..."
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow 22/tcp
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw allow 5060/tcp
sudo ufw allow 5060/udp
sudo ufw allow 8089/tcp
echo "y" | sudo ufw enable

echo -e "${YELLOW}[7/10]${NC} Creating directory structure..."
mkdir -p logs/{nginx,asterisk,api,postgres,redis}
mkdir -p certs
mkdir -p monitoring

echo -e "${YELLOW}[8/10]${NC} Creating .env file from template..."
if [ ! -f .env ]; then
    cat > .env << EOF
# VPS Call System Configuration
DOMAIN=call.yourdomain.com
NODE_ENV=production
PORT=3000
LOG_LEVEL=info

# Database Configuration
DB_HOST=postgres
DB_PORT=5432
DB_NAME=voip_system
DB_USER=voip_admin
DB_PASS=$(openssl rand -base64 32)

# JWT Configuration
JWT_SECRET=$(openssl rand -base64 64)

# Grafana Configuration
GRAFANA_PASS=$(openssl rand -base64 16)

# Asterisk Configuration
ASTERISK_TLS_CERT=/etc/letsencrypt/live/call.yourdomain.com/fullchain.pem
ASTERISK_TLS_KEY=/etc/letsencrypt/live/call.yourdomain.com/privkey.pem
EOF
    echo -e "${GREEN}✓ Created .env file${NC}"
else
    echo -e "${YELLOW}⚠ .env file already exists, skipping...${NC}"
fi

echo -e "${YELLOW}[9/10]${NC} Creating SSL certificate placeholder..."
mkdir -p certs/call.yourdomain.com
echo -e "${YELLOW}NOTE: You must run the following to generate SSL certificates:${NC}"
echo -e "${GREEN}sudo certbot certonly --standalone -d call.yourdomain.com${NC}"

echo -e "${YELLOW}[10/10]${NC} Activating docker group..."
# Source the docker group membership so docker commands work without sudo
if [ -f /etc/group ]; then
    sg docker -c 'docker ps > /dev/null 2>&1' && echo -e "${GREEN}✓ Docker group activated${NC}" || {
        echo -e "${YELLOW}⚠ Docker group needs activation${NC}"
        echo -e "${YELLOW}Run this command to activate docker:${NC}"
        echo -e "${GREEN}newgrp docker${NC}"
        echo -e "${YELLOW}Then re-run:${NC}"
        echo -e "${GREEN}docker compose up -d --build${NC}"
        exit 0
    }
fi

echo -e "${YELLOW}Starting Docker services...${NC}"
docker compose up -d --build

echo -e "${GREEN}=================================================="
echo "Installation Complete!"
echo "==================================================${NC}"
echo ""
echo "📋 Next Steps:"
echo "1. Replace 'call.yourdomain.com' with your actual domain in .env"
echo "2. Generate SSL certificate:"
echo "   sudo certbot certonly --standalone -d call.yourdomain.com"
echo "3. Check service status:"
echo "   docker compose ps"
echo "4. View logs:"
echo "   docker compose logs -f api"
echo ""
echo "🔗 Access points:"
echo "   - WebRTC/WSS: wss://call.yourdomain.com/ws"
echo "   - API: https://call.yourdomain.com/api"
echo "   - Grafana: https://call.yourdomain.com:3001"
echo ""
echo "📚 Documentation:"
echo "   - Check README.md for detailed setup guide"
echo "   - Review docker-compose.yml for service configuration"
echo ""
