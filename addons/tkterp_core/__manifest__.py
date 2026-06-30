{
    'name': 'TKTPlastic Core',
    'version': '19.0.1.0.0',
    'summary': 'Core customizations for TKTPlastic',
    'depends': [
        'base',
        'web',
        'l10n_vn',
    ],
    'data': [
        'security/ir.model.access.csv',
        'views/webclient_templates.xml',
    ],
    'assets': {
        'web._assets_primary_variables': [
            ('prepend', 'tkterp_core/static/scss/primary_variables.scss'),
        ],
        'web.assets_backend': [
            'tkterp_core/static/scss/style.scss',
        ],
        'web.assets_frontend': [
            'tkterp_core/static/scss/style.scss',
        ],
    },
    'installable': True,
    'application': False,
    'auto_install': False,
}
