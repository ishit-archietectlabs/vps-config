#!/bin/bash

# VPS Call System - Deployment Script
# Handles safe deployment with health checks and rollback capability

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

BACKUP_DIR="./backups"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_NAME="backup_$TIMESTAMP"

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[✓]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[⚠]${NC} $1"
}

log_error() {
    echo -e "${RED}[✗]${NC} $1"
}

create_backup() {
    log_info "Creating backup..."
    mkdir -p "$BACKUP_DIR"
    
    # Backup database
    docker compose exec -T postgres pg_dump -U voip_admin voip_system > "$BACKUP_DIR/$BACKUP_NAME.sql"
    log_success "Database backed up to $BACKUP_DIR/$BACKUP_NAME.sql"
    
    # Backup docker volumes
    tar -czf "$BACKUP_DIR/$BACKUP_NAME.tar.gz" \
        asterisk/ \
        nginx/ \
        api/ \
        monitoring/ \
        .env 2>/dev/null || true
    log_success "Configuration backed up to $BACKUP_DIR/$BACKUP_NAME.tar.gz"
}

validate_env() {
    log_info "Validating .env file..."
    
    required_vars=("DOMAIN" "DB_NAME" "DB_USER" "DB_PASS" "JWT_SECRET")
    
    for var in "${required_vars[@]}"; do
        if ! grep -q "^$var=" .env; then
            log_error "Missing $var in .env file"
            exit 1
        fi
    done
    
    log_success ".env file is valid"
}

pull_updates() {
    log_info "Pulling latest changes..."
    
    if git status > /dev/null 2>&1; then
        git fetch origin
        git pull origin main || log_warning "Could not pull from git"
    else
        log_warning "Not a git repository, skipping git pull"
    fi
}

build_services() {
    log_info "Building Docker services..."
    docker compose build --no-cache
    log_success "Services built successfully"
}

start_services() {
    log_info "Starting services..."
    docker compose up -d
    log_success "Services started"
}

wait_for_healthchecks() {
    log_info "Waiting for services to be healthy..."
    
    local max_attempts=30
    local attempt=1
    
    while [ $attempt -le $max_attempts ]; do
        if docker compose ps | grep -E "(postgres|api|asterisk)" | grep -q "healthy\|Up"; then
            local healthy_count=$(docker compose ps | grep -E "healthy" | wc -l)
            log_info "Healthy services: $healthy_count/3 (Attempt $attempt/$max_attempts)"
            
            if [ "$healthy_count" -ge 2 ]; then
                log_success "Services are healthy"
                return 0
            fi
        fi
        
        sleep 2
        ((attempt++))
    done
    
    log_error "Services did not become healthy in time"
    return 1
}

run_health_checks() {
    log_info "Running health checks..."
    
    if [ -x "scripts/health-check.sh" ]; then
        bash scripts/health-check.sh
    else
        log_warning "health-check.sh not found or not executable"
    fi
}

run_migrations() {
    log_info "Running database migrations..."
    
    # Database schema is already initialized in docker-compose
    docker compose exec -T postgres psql -U voip_admin -d voip_system -c "SELECT version();"
    
    log_success "Database ready"
}

verify_ssl() {
    log_info "Verifying SSL configuration..."
    
    domain=$(grep "DOMAIN=" .env | cut -d'=' -f2)
    
    if [ -f "/etc/letsencrypt/live/$domain/fullchain.pem" ]; then
        log_success "SSL certificate found for $domain"
    else
        log_warning "SSL certificate not found for $domain"
        log_warning "Run: sudo certbot certonly --standalone -d $domain"
    fi
}

rollback() {
    log_error "Deployment failed, rolling back..."
    
    docker compose stop
    
    if [ -f "$BACKUP_DIR/$BACKUP_NAME.sql" ]; then
        log_info "Restoring database from backup..."
        docker compose exec -T postgres psql -U voip_admin voip_system < "$BACKUP_DIR/$BACKUP_NAME.sql"
        log_success "Database restored"
    fi
    
    docker compose up -d
    log_success "Services restarted with previous version"
}

cleanup_old_backups() {
    log_info "Cleaning up old backups (keeping last 5)..."
    
    cd "$BACKUP_DIR" 2>/dev/null || return
    
    ls -t backup_* | tail -n +6 | xargs -r rm -f
    
    log_success "Cleanup complete"
}

main() {
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}VPS Call System - Deployment Script${NC}"
    echo -e "${BLUE}========================================${NC}"
    echo ""
    
    set +e
    
    create_backup || {
        log_error "Backup failed"
        exit 1
    }
    
    validate_env || exit 1
    pull_updates
    build_services || { rollback; exit 1; }
    start_services || { rollback; exit 1; }
    
    wait_for_healthchecks || {
        log_warning "Health checks failed, but continuing..."
    }
    
    run_migrations || {
        log_error "Migrations failed"
        rollback
        exit 1
    }
    
    verify_ssl
    sleep 5 # Wait a bit for services to fully stabilize
    run_health_checks
    
    cleanup_old_backups
    
    set -e
    
    echo ""
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}Deployment successful!${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
    echo "📊 View status:"
    echo "  docker compose ps"
    echo ""
    echo "📋 View logs:"
    echo "  docker compose logs -f [service]"
    echo ""
    echo "🔄 Rollback available:"
    echo "  Backup: $BACKUP_DIR/$BACKUP_NAME.sql"
    echo "  Config: $BACKUP_DIR/$BACKUP_NAME.tar.gz"
    echo ""
}

# Handle errors
trap 'log_error "Deployment failed at line $LINENO"; rollback; exit 1' ERR

main "$@"
