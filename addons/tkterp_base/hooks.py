"""Post-init hooks for tkterp_base."""

import base64
import os


def post_init_hook(env):
    """Set company logo after module installation."""
    company = env.ref('base.main_company', raise_if_not_found=False)
    if not company:
        return

    logo_path = os.path.join(
        os.path.dirname(__file__),
        'static',
        'tktplastic-logo.png',
    )
    if not os.path.isfile(logo_path):
        return

    with open(logo_path, 'rb') as f:
        raw = f.read()

    company.write(
        {
            'logo_web': base64.b64encode(raw).decode(),
        },
    )
    partner = company.partner_id
    if partner:
        partner.write(
            {
                'image_1920': base64.b64encode(raw).decode(),
            },
        )
