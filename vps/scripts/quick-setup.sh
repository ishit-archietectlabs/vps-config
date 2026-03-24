#!/bin/bash

# VPS Call System - Quick Standalone Setup
# Use this if init-vps.sh has issues with docker group setup

set -e

echo "=========================================="
echo "VPS Call System - Quick Setup (Alt)"
echo "=========================================="
echo ""
echo "This script will complete setup using sudo for docker commands"
echo ""

if [ ! -d "vps" ]; then
    echo "Error: Run this from the vps-call-system directory"
    exit 1
fi

cd vps

echo "[1] Updating .env from template..."
if [ ! -f .env ]; then
    cp .env.example .env
    echo "✓ Created .env from template"
    echo "⚠ IMPORTANT: Edit .env and replace 'call.yourdomain.com' with your domain"
else
    echo "⚠ .env already exists, skipping"
fi

echo ""
echo "[2] Creating log directories..."
mkdir -p logs/{nginx,asterisk,api,postgres,redis}

echo ""
echo "[3] Creating monitoring directories..."
mkdir -p certs monitoring

echo ""
echo "[4] Starting Docker services (using sudo)..."
sudo docker compose up -d --build

echo ""
echo "[5] Waiting for services to initialize..."
sleep 10

echo ""
echo "[6] Checking service status..."
sudo docker compose ps

echo ""
echo "=========================================="
echo "Setup Complete!"
echo "=========================================="
echo ""
echo "Next steps:"
echo "1. Edit .env and replace domain: nano .env"
echo "2. Generate SSL: sudo certbot certonly --standalone -d call.yourdomain.com"
echo "3. Check logs: sudo docker compose logs -f api"
echo "4. View services: docker compose ps (or 'sudo docker compose ps')"
echo ""
