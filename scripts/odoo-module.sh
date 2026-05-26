#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Source .env for DB credentials
set -a
. "$SCRIPT_DIR/../.env" 2>/dev/null || true
set +a

DB="${TKTERP_DB:-tkterp}"

_usage() {
    cat <<EOF
Usage: $(basename "$0") -i|-u <modules> [--no-demo]
       $(basename "$0") --list

  -i <modules>     Install modules and their dependencies
  -u <modules>     Update modules (after code changes)
  --list           Refresh module list (before installing NEW modules)
  --no-demo        Skip demo data

Examples:
  $(basename "$0") -i tkterp_app --no-demo
  $(basename "$0") -u tkterp_sale_management
  $(basename "$0") --list

DB overrides: TKTERP_DB=mydb $(basename "$0") -u my_module
EOF
    exit 0
}

NO_DEMO=false
while [ $# -gt 0 ]; do
    case "$1" in
        --help) _usage ;;
        --no-demo) NO_DEMO=true; shift ;;
        -i) ACTION="install"; shift
            while [ $# -gt 0 ] && [ "${1:0:1}" != "-" ]; do
                MODULES="$MODULES $1"; shift
            done ;;
        -u) ACTION="upgrade"; shift
            while [ $# -gt 0 ] && [ "${1:0:1}" != "-" ]; do
                MODULES="$MODULES $1"; shift
            done ;;
        --list) ACTION="list"; shift ;;
        *) echo "Unknown option: $1"; _usage ;;
    esac
done

if [ -z "$ACTION" ]; then
    _usage
fi

echo "odoo-module: $ACTION $MODULES"

DB_ARGS="--db_host=${HOST:-tkterp-db} --db_user=${USER:-odoo} --db_password=${PASSWORD:-odoo}"

OODOO_SCRIPT=""

case "$ACTION" in
    install)
        for mod in $MODULES; do
            OODOO_SCRIPT="${OODOO_SCRIPT}
env['ir.module.module'].search([('name','=','$mod')]).button_immediate_install()
env.cr.commit()"
        done
        ;;
    upgrade)
        for mod in $MODULES; do
            OODOO_SCRIPT="${OODOO_SCRIPT}
env['ir.module.module'].search([('name','=','$mod')]).button_immediate_upgrade()
env.cr.commit()"
        done
        ;;
    list)
        OODOO_SCRIPT="
env['ir.module.module'].update_list()
env.cr.commit()"
        ;;
esac

MAINTENANCE_FILE="nginx/flags/MAINTENANCE_MODE"

# Enable maintenance mode
touch "$MAINTENANCE_FILE" 2>/dev/null || true

# Upgrade in-process via shell
podman exec tkterp-app odoo shell -d "$DB" --no-http $DB_ARGS <<PYEOF
${OODOO_SCRIPT}
PYEOF

# Disable maintenance mode
rm -f "$MAINTENANCE_FILE" 2>/dev/null || true

echo "Done."
