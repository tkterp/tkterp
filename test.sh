DB="${TKTERP_DB:-tkterp}"
SCRIPT=$(<./scripts/setup_odoo.py)

podman exec tkterp-app odoo shell -d "$DB" --no-http <<PYEOF
${SCRIPT}
setup(env)
PYEOF
