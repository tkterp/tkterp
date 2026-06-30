#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

# ── Helpers ──────────────────────────────────────────────────────────────────

_usage() {
    cat <<EOF
Usage: $(basename "$0") [OPTIONS]

Bring the TKTErp dev environment fully up (container build, DB bootstrap).

Options:
  --quick        Start containers only (skip DB bootstrap)
  --help         Show this help and exit

For quick cycle (preserves data):
  podman-compose stop && podman-compose start
EOF
    exit 0
}

_wait_for_db() {
    local timeout="${1:-60}"
    echo "Waiting for database (up to ${timeout}s)..."
    for i in $(seq 1 "$timeout"); do
        if podman exec tkterp-db pg_isready -q 2>/dev/null; then
            echo "Database ready."
            return 0
        fi
        sleep 1
    done
    echo "ERROR: Database not ready after ${timeout}s"
    return 1
}

DB_PASS="devodoo"
ADMIN_PASS="devodoo"

# ── Flags ────────────────────────────────────────────────────────────────────

QUICK=false

while [ $# -gt 0 ]; do
    case "$1" in
        --help) _usage ;;
        --quick) QUICK=true ;;
        *) echo "Unknown option: $1"; _usage ;;
    esac
    shift
done

# ── Prerequisites ────────────────────────────────────────────────────────────

echo "=== TKTErp Up ==="

for cmd in podman podman-compose uv; do
    if ! command -v "$cmd" &>/dev/null; then
        echo "ERROR: $cmd not found. Install it first."
        exit 1
    fi
done

# ── .env — auto-generate if missing ──────────────────────────────────────────

if [ ! -f .env ]; then
    cp .env.example .env
    echo "Creating .env with dev passwords..."
    if [[ "$OSTYPE" == "darwin"* ]]; then
        sed -i '' "s/POSTGRES_PASSWORD=.*/POSTGRES_PASSWORD=$DB_PASS/" .env
        sed -i '' "s/^PASSWORD=.*/PASSWORD=$DB_PASS/" .env
        sed -i '' "s/ADMIN_PASSWORD=.*/ADMIN_PASSWORD=$ADMIN_PASS/" .env
        sed -i '' "s/ADMIN_LOGIN_PASSWORD=.*/ADMIN_LOGIN_PASSWORD=$ADMIN_PASS/" .env
    else
        sed -i "s/POSTGRES_PASSWORD=.*/POSTGRES_PASSWORD=$DB_PASS/" .env
        sed -i "s/^PASSWORD=.*/PASSWORD=$DB_PASS/" .env
        sed -i "s/ADMIN_PASSWORD=.*/ADMIN_PASSWORD=$ADMIN_PASS/" .env
        sed -i "s/ADMIN_LOGIN_PASSWORD=.*/ADMIN_LOGIN_PASSWORD=$ADMIN_PASS/" .env
    fi
    echo "  POSTGRES_PASSWORD / PASSWORD = $DB_PASS"
    echo "  ADMIN_PASSWORD               = $ADMIN_PASS"
fi

# shellcheck disable=SC2046
export $(grep -v '^#' .env | xargs)

# ── Config ───────────────────────────────────────────────────────────────────

if [ "$QUICK" = false ]; then
    echo "Generating odoo.conf from template..."
    sed "s|__ADMIN_PASSWORD__|${ADMIN_PASSWORD}|g" odoo.conf.example > odoo.conf
    # Dev overrides — single-process, no limits, no proxy_mode
    sed -i \
        -e 's/^workers = .*/workers = 2/' \
        -e 's/^limit_memory_soft = .*/; limit_memory_soft (dev: disabled)/' \
        -e 's/^limit_memory_hard = .*/; limit_memory_hard (dev: disabled)/' \
        -e 's/^limit_request = .*/; limit_request (dev: disabled)/' \
        -e 's/^limit_time_cpu = .*/; limit_time_cpu (dev: disabled)/' \
        -e 's/^limit_time_real = .*/; limit_time_real (dev: disabled)/' \
        odoo.conf
fi

# ── Data dirs ────────────────────────────────────────────────────────────────

mkdir -p volumes/odoo volumes/db

# ── Start containers ─────────────────────────────────────────────────────────

echo "Starting containers..."
podman-compose up -d --build
_wait_for_db

# ── Bootstrap database ───────────────────────────────────────────────────────

podman-compose stop tkterp-app 2>/dev/null

DB_EXISTS=$(podman exec tkterp-db psql -U "${POSTGRES_USER:-odoo}" -d postgres -tAc \
    "SELECT 1 FROM pg_database WHERE datname='tkterp'" 2>/dev/null || true)

if [ "$DB_EXISTS" != "1" ]; then
    echo "Creating database tkterp..."
    podman-compose run --rm tkterp-app odoo -d tkterp \
        -i tkterp_app --without-demo --stop-after-init
fi

echo "Running Odoo setup..."
podman-compose run --rm -T tkterp-app odoo shell \
    -d tkterp --no-http \
    --db_host=tkterp-db \
    --db_user="$USER" \
    --db_password="$PASSWORD" <<'PYEOF'
import sys
sys.path.insert(0, '/scripts')
import setup_odoo
setup_odoo.setup(env)
PYEOF

podman-compose start tkterp-app
podman-compose restart tkterp-proxy 2>/dev/null

# ── py-pkgs ───────────────────────────────────────────────────────────────────

if [ "$QUICK" = false ]; then
    echo "Syncing py-pkgs for LSP..."
    bash scripts/copy-py-pkgs.sh
fi

# ── Status ───────────────────────────────────────────────────────────────────

echo ""
echo "=== Status ==="
podman-compose ps
echo ""
echo "TKTErp is ready at http://localhost:8080"
echo ""
echo "To stop:  ./dev-down.sh          (full down: wipe data + generated files)"
echo "To quick: podman-compose stop    (preserves data)"
echo "To logs:  podman-compose logs -f"
