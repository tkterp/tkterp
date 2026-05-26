#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

# ── Usage ────────────────────────────────────────────────────────────────────

_usage() {
    cat <<EOF
Usage: $(basename "$0") [OPTIONS]

Tear down the TKTErp dev environment.

Options:
  --reset        Stop containers and WIPE all database and filestore data
  --prune        Like --reset, plus prune unused container images
  --hard         Full clean: --prune + remove odoo.conf, cached images
  --yes          Skip confirmation prompt (use with --reset/--prune/--hard)
  --help         Show this help and exit

By default (no flags): stop containers only, data is preserved.
EOF
    exit 0
}

# ── Flags ────────────────────────────────────────────────────────────────────

RESET=false
PRUNE=false
HARD=false
YES=false

while [ $# -gt 0 ]; do
    case "$1" in
        --help) _usage ;;
        --reset) RESET=true ;;
        --prune) PRUNE=true ;;
        --hard) HARD=true ;;
        --yes) YES=true ;;
        *) echo "Unknown option: $1"; _usage ;;
    esac
    shift
done

# ── Confirmation for destructive actions ─────────────────────────────────────

if [ "$HARD" = true ] || [ "$PRUNE" = true ] || [ "$RESET" = true ]; then
    if [ "$YES" = false ]; then
        echo "WARNING: This will DELETE data!"
        read -p "Are you sure? (y/N): " CONFIRM
        if [ "$CONFIRM" != "y" ] && [ "$CONFIRM" != "Y" ]; then
            echo "Cancelled."
            exit 0
        fi
    fi
fi

echo "=== TKTErp Down ==="

# ── Stop containers ─────────────────────────────────────────────────────────

echo "Stopping containers..."
podman-compose down 2>/dev/null || true

# py-pkgs is a dead symlink once containers stop
rm -f py-pkgs 2>/dev/null || true

# ── Reset: wipe data ────────────────────────────────────────────────────────

if [ "$RESET" = true ] || [ "$PRUNE" = true ] || [ "$HARD" = true ]; then
    echo "Removing database and filestore data..."
    if [ -d volumes/db ]; then
        podman unshare find volumes/db/ -mindepth 1 -delete 2>/dev/null || true
    fi
    if [ -d volumes/odoo ]; then
        podman unshare find volumes/odoo/ -mindepth 1 -delete 2>/dev/null || true
    fi
    mkdir -p volumes/odoo volumes/db
fi

# ── Clean: remove generated files ────────────────────────────────────────────

if [ "$HARD" = true ]; then
    echo "Removing generated files..."
    rm -f odoo.conf py-pkgs 2>/dev/null || true
fi

# ── Prune images ─────────────────────────────────────────────────────────────

if [ "$PRUNE" = true ] || [ "$HARD" = true ]; then
    echo "Pruning unused container images..."
    podman image prune -f 2>/dev/null || true
fi

echo ""
echo "Done."
echo ""
echo "To start fresh:  ./dev-up.sh"
echo "To quick start:  ./dev-up.sh --quick"
