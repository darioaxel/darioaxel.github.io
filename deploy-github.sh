#!/bin/bash

# =============================================================================
# SCRIPT DE DEPLOY PARA GITHUB ACTIONS (Usuario: deploy)
# =============================================================================

set -e

# Modo CI: pnpm aborta operaciones sin confirmación si no hay TTY
export CI=true

APP_DIR="/apps/app1"
BACKUP_DIR="/apps/backups"

# Colores
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[OK]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

echo ""
echo "╔══════════════════════════════════════════════════════════════════╗"
echo "║           DEPLOY AUTOMÁTICO - GitHub Actions                     ║"
echo "╚══════════════════════════════════════════════════════════════════╝"
echo ""

# Verificar que estamos en el directorio correcto
cd "$APP_DIR"
log_info "Directorio de trabajo: $(pwd)"

# =============================================================================
# BACKUP
# =============================================================================

log_info "Creando backup..."
mkdir -p "$BACKUP_DIR"
BACKUP_FILE="$BACKUP_DIR/app1-backup-$(date +%Y%m%d-%H%M%S).tar.gz"

# Backup de la carpeta public (el sitio actual)
if [ -d "src/.vuepress/dist" ]; then
    tar -czf "$BACKUP_FILE" src/.vuepress/dist/ 2>/dev/null || true
    log_success "Backup creado: $BACKUP_FILE"
else
    log_warning "No se encontró carpeta dist para backup"
fi

# Limpiar backups antiguos (mantener últimos 5)
ls -t "$BACKUP_DIR"/app1-backup-*.tar.gz 2>/dev/null | tail -n +6 | xargs -r rm -f

# =============================================================================
# ACTUALIZAR CÓDIGO
# =============================================================================

log_info "Actualizando código desde GitHub..."

# Configurar git (por si acaso)
git config user.email "deploy@darioaxel.dev" 2>/dev/null || true
git config user.name "Deploy Bot" 2>/dev/null || true

# Hacer fetch
git fetch origin

# Detectar la rama principal (main o master)
if git show-ref --verify --quiet refs/remotes/origin/main; then
    BRANCH="main"
elif git show-ref --verify --quiet refs/remotes/origin/master; then
    BRANCH="master"
else
    log_error "No se encontró rama main ni master"
    exit 1
fi

log_info "Usando rama: $BRANCH"

# Reset hard para tener exactamente lo que hay en GitHub.
# Si GitHub Actions indica el commit que compiló (DEPLOY_SHA), usar ese mismo.
git reset --hard "${DEPLOY_SHA:-origin/$BRANCH}"
log_success "Código actualizado a: $(git rev-parse --short HEAD)"

# =============================================================================
# BUILD DE LA DOCUMENTACIÓN (VuePress)
# =============================================================================

if [ -n "${DIST_TARBALL:-}" ]; then
    # Build hecho en GitHub Actions: solo hay que descomprimirlo (sin Node en el servidor)
    if [ ! -f "$DIST_TARBALL" ]; then
        log_error "No existe el build subido: $DIST_TARBALL"
        exit 1
    fi
    log_info "Usando build generado en GitHub Actions: $DIST_TARBALL"
    rm -rf src/.vuepress/dist.new
    mkdir -p src/.vuepress/dist.new
    tar -xzf "$DIST_TARBALL" -C src/.vuepress/dist.new
    if [ ! -f src/.vuepress/dist.new/index.html ]; then
        log_error "El build subido no contiene index.html"
        exit 1
    fi
    rm -rf src/.vuepress/dist
    mv src/.vuepress/dist.new src/.vuepress/dist
    rm -f "$DIST_TARBALL"
    log_success "Build instalado en src/.vuepress/dist/"
else
    # Build local en el servidor (fallback, consume mucha memoria)
    log_info "Instalando dependencias..."
    pnpm install --frozen-lockfile

    log_info "Generando build de VuePress..."
    NODE_OPTIONS=--max_old_space_size=3072 pnpm run docs:build
    log_success "Build generado en src/.vuepress/dist/"
fi

# =============================================================================
# BUILD Y DEPLOY (Docker)
# =============================================================================

log_info "Construyendo imagen (el contenedor actual sigue sirviendo la web)..."
docker compose build --pull

log_info "Reemplazando contenedor y esperando a que esté healthy..."
if docker compose up -d --wait --wait-timeout 90; then
    log_success "Contenedor app1 en marcha y healthy"
else
    log_error "El contenedor no llegó a estado healthy"
    docker compose ps
    docker logs app1 --tail 30
    exit 1
fi

# =============================================================================
# RESUMEN
# =============================================================================

echo ""
echo "╔══════════════════════════════════════════════════════════════════╗"
echo "║                    DEPLOY COMPLETADO ✅                          ║"
echo "╚══════════════════════════════════════════════════════════════════╝"
echo ""
echo "📅 Fecha: $(date)"
echo "🔀 Commit: $(git rev-parse --short HEAD)"
echo "👤 Usuario: $(whoami)"
echo "🐋 Contenedor: $(docker ps --filter name=app1 --format 'table {{.Names}}\t{{.Status}}' | tail -1)"
echo ""
echo "🌐 URL de producción: https://www.darioaxel.dev"
echo ""
