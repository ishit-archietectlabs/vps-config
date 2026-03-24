#!/bin/bash

# VPS Call System - Docker Group Activation Helper
# Run this if init-vps.sh exits and requires docker group activation

echo "=========================================="
echo "Docker Group Activation Helper"
echo "=========================================="
echo ""

# Check if user is in docker group
if id -nG "$USER" | grep -qw "docker"; then
    echo "✓ User is already in docker group"
    echo ""
    echo "Testing docker access..."
    if docker ps > /dev/null 2>&1; then
        echo "✓ Docker is working without sudo"
        echo ""
        echo "You can now run:"
        echo "  docker compose up -d --build"
        exit 0
    else
        echo "⚠ Docker group exists but needs session refresh"
    fi
else
    echo "⚠ User is not in docker group yet"
fi

echo ""
echo "To activate docker group membership, run:"
echo ""
echo "  newgrp docker"
echo ""
echo "After that, you can test with:"
echo "  docker ps"
echo ""
echo "Then start the services:"
echo "  docker compose up -d --build"
echo ""
