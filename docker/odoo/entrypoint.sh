#!/bin/bash
set -e

REQUIREMENTS_PATH="${CUSTOM_REQUIREMENTS_PATH:-/mnt/extra-addons/requirements.txt}"

if [ -f "$REQUIREMENTS_PATH" ]; then
    pip3 install --break-system-packages -r "$REQUIREMENTS_PATH"
fi

exec /entrypoint.sh "$@"
