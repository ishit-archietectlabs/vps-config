#!/bin/bash

# VPS Call System - Health Check Script
# This script monitors the health of all VPS services

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_header() {
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}VPS Call System - Health Check${NC}"
    echo -e "${BLUE}Timestamp: $(date)${NC}"
    echo -e "${BLUE}========================================${NC}"
}

check_docker_service() {
    local service_name=$1
    echo -n "Checking $service_name... "
    
    if docker compose ps | grep -q "$service_name.*Up"; then
        echo -e "${GREEN}✓ Running${NC}"
        return 0
    else
        echo -e "${RED}✗ Not running${NC}"
        return 1
    fi
}

check_http_endpoint() {
    local url=$1
    local endpoint_name=$2
    echo -n "Checking $endpoint_name ($url)... "
    
    response=$(curl -s -o /dev/null -w "%{http_code}" --connect-timeout 5 "$url" 2>/dev/null)
    
    if [ "$response" -lt 400 ]; then
        echo -e "${GREEN}✓ Responding (HTTP $response)${NC}"
        return 0
    else
        echo -e "${RED}✗ Error (HTTP $response)${NC}"
        return 1
    fi
}

check_database() {
    echo -n "Checking PostgreSQL database... "
    
    result=$(docker compose exec -T postgres pg_isready -U voip_admin 2>/dev/null)
    
    if echo "$result" | grep -q "accepting connections"; then
        echo -e "${GREEN}✓ Connected${NC}"
        return 0
    else
        echo -e "${RED}✗ Connection failed${NC}"
        return 1
    fi
}

check_redis() {
    echo -n "Checking Redis... "
    
    result=$(docker compose exec -T redis redis-cli ping 2>/dev/null)
    
    if [ "$result" = "PONG" ]; then
        echo -e "${GREEN}✓ Connected${NC}"
        return 0
    else
        echo -e "${RED}✗ Connection failed${NC}"
        return 1
    fi
}

check_asterisk() {
    echo -n "Checking Asterisk core... "
    
    result=$(docker compose exec -T asterisk asterisk -rx "core show version" 2>/dev/null)
    
    if echo "$result" | grep -q "Asterisk"; then
        version=$(echo "$result" | head -1)
        echo -e "${GREEN}✓ Running ($version)${NC}"
        return 0
    else
        echo -e "${RED}✗ Not responding${NC}"
        return 1
    fi
}

check_sip_peers() {
    echo -n "Checking SIP endpoints... "
    
    result=$(docker compose exec -T asterisk asterisk -rx "pjsip show endpoints" 2>/dev/null | grep -c "Endpoint:")
    
    echo -e "${GREEN}✓ $result endpoints found${NC}"
}

check_disk_space() {
    echo -n "Checking disk space... "
    
    usage=$(df / | tail -1 | awk '{print $5}' | sed 's/%//')
    
    if [ "$usage" -lt 80 ]; then
        echo -e "${GREEN}✓ ${usage}% used${NC}"
    elif [ "$usage" -lt 90 ]; then
        echo -e "${YELLOW}⚠ ${usage}% used (Warning)${NC}"
    else
        echo -e "${RED}✗ ${usage}% used (Critical)${NC}"
    fi
}

check_memory() {
    echo -n "Checking memory usage... "
    
    usage=$(free | grep Mem | awk '{printf("%.0f", $3/$2 * 100)}')
    
    if [ "$usage" -lt 80 ]; then
        echo -e "${GREEN}✓ ${usage}% used${NC}"
    elif [ "$usage" -lt 90 ]; then
        echo -e "${YELLOW}⚠ ${usage}% used${NC}"
    else
        echo -e "${RED}✗ ${usage}% used${NC}"
    fi
}

check_recent_errors() {
    echo ""
    echo -e "${BLUE}Recent Errors in Logs:${NC}"
    
    error_count=$(grep -i "error\|exception\|failed" logs/api/combined.log 2>/dev/null | tail -5 | wc -l)
    
    if [ "$error_count" -gt 0 ]; then
        echo -e "${YELLOW}Found $error_count recent errors:${NC}"
        grep -i "error\|exception\|failed" logs/api/combined.log 2>/dev/null | tail -5
    else
        echo -e "${GREEN}✓ No recent errors${NC}"
    fi
}

print_docker_stats() {
    echo ""
    echo -e "${BLUE}Docker Container Stats:${NC}"
    docker stats --no-stream --format "table {{.Container}}\t{{.MemPerc}}\t{{.CPUPerc}}" 2>/dev/null
}

# Main execution
print_header
echo ""

echo -e "${BLUE}--- Container Status ---${NC}"
check_docker_service "nginx"
check_docker_service "asterisk"
check_docker_service "api"
check_docker_service "postgres"
check_docker_service "redis"
check_docker_service "prometheus"
check_docker_service "grafana"

echo ""
echo -e "${BLUE}--- Service Health ---${NC}"
check_database
check_redis
check_asterisk
check_sip_peers

echo ""
echo -e "${BLUE}--- HTTP Endpoints ---${NC}"
check_http_endpoint "https://localhost/health" "Health Endpoint"
check_http_endpoint "https://localhost/api/health" "API Health"

echo ""
echo -e "${BLUE}--- System Resources ---${NC}"
check_disk_space
check_memory

echo ""
print_docker_stats

check_recent_errors

echo ""
echo -e "${BLUE}========================================${NC}"
echo "Health check complete!"
echo -e "${BLUE}========================================${NC}"
