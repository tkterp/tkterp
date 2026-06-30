#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

_usage() {
    cat <<EOF
Usage: $(basename "$0") [OPTIONS]

Bring the TKTErp dev environment fully down.

Default: stop containers, remove data volumes, remove generated files.
Use podman-compose stop/start for quick stop/start (preserves data).

Options:
  --quick        Stop containers only (preserve data, keep generated files)
  --help         Show this help and exit
EOF
    exit 0
}

QUICK=false
while [ $# -gt 0 ]; do
    case "$1" in
        --help) _usage ;;
        --quick) QUICK=true ;;
        *) echo "Unknown option: $1"; _usage ;;
    esac
    shift
done

echo "=== TKTErp Down ==="

echo "Stopping containers..."
podman-compose down 2>/dev/null || true

rm -f py-pkgs 2>/dev/null || true

if [ "$QUICK" = false ]; then
    echo "Removing database and filestore data..."
    if [ -d volumes/db ]; then
        podman unshare find volumes/db/ -mindepth 1 -delete 2>/dev/null || true
    fi
    if [ -d volumes/odoo ]; then
        podman unshare find volumes/odoo/ -mindepth 1 -delete 2>/dev/null || true
    fi
    mkdir -p volumes/odoo volumes/db

    echo "Removing generated files..."
    rm -f odoo.conf py-pkgs 2>/dev/null || true
fi

echo ""
echo "Done."
echo ""
echo "To start fresh:  ./dev-up.sh"
echo "To quick start:  podman-compose start"
