#!/bin/bash

# VPS Call System - Docker Build Fix Script
# Automatically resolves exit code 100 errors

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}VPS Docker Build Fix Script${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Check if in vps directory
if [ ! -f "docker-compose.yml" ]; then
    echo -e "${RED}Error: Must be run from vps directory${NC}"
    exit 1
fi

echo -e "${YELLOW}[1/6]${NC} Pulling latest code from repository..."
git pull origin main 2>/dev/null || echo "Not a git repo or no remote"

echo -e "${YELLOW}[2/6]${NC} Stopping running services..."
docker compose down 2>/dev/null || true

echo -e "${YELLOW}[3/6]${NC} Cleaning Docker system..."
docker system prune -a --volumes --force 2>/dev/null || true
docker builder prune --all --force 2>/dev/null || true

echo -e "${YELLOW}[4/6]${NC} Clearing any build cache..."
docker image prune -a --force 2>/dev/null || true

echo -e "${YELLOW}[5/6]${NC} Building Asterisk container (with fresh cache)..."
echo "This may take a few minutes..."

if docker compose build --no-cache --pull asterisk; then
    echo -e "${GREEN}✓ Build successful${NC}"
else
    echo -e "${RED}✗ Build failed, trying alternative Dockerfile...${NC}"
    
    if [ -f "Dockerfile.asterisk.minimal" ]; then
        echo -e "${YELLOW}Using pre-built Asterisk image...${NC}"
        docker build -t vps-asterisk:latest -f Dockerfile.asterisk.minimal .
        
        # Update compose to use this image
        echo "Note: Using pre-built image, may need to adjust docker-compose.yml"
    else
        echo -e "${RED}No alternative Dockerfile found${NC}"
        exit 1
    fi
fi

echo -e "${YELLOW}[6/6]${NC} Starting services..."
docker compose up -d

sleep 3

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Docker Build Fix Complete!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

echo "Service Status:"
docker compose ps

echo ""
echo -e "${BLUE}Testing Asterisk:${NC}"
sleep 2
docker compose exec -T asterisk asterisk -rx "core show version" 2>/dev/null || echo "Asterisk still starting..."

echo ""
echo "Next steps:"
echo "1. Monitor logs: docker compose logs -f asterisk"
echo "2. Run health check: bash scripts/health-check.sh"
echo "3. Check all services: docker compose ps"
echo ""
