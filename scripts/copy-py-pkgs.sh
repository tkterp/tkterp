#!/bin/bash
set -e

rm -rf py-pkgs && mkdir py-pkgs

echo "Copying dist-packages (skipping odoo)..."
podman exec tkterp-app tar -cf - -C /usr/lib/python3/dist-packages --exclude='odoo*' . \
    | tar -xf - -C py-pkgs/

du -sh py-pkgs/ 2>/dev/null
echo "Done. Odoo source lives at refs/odoo/odoo/ — point LSP there."
