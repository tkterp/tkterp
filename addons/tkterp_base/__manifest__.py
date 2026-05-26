{
    'name': 'TKTPlastic Base',
    'version': '1.0',
    'category': 'Sales',
    'summary': 'Base module for TKTPlastic customizations',
    'depends': [
        'base',
        'web_responsive',
        'web_no_bubble',
    ],
    'data': [
        'security/ir.model.access.csv',
        'views/webclient_templates.xml',
    ],
    'assets': {
        'web._assets_primary_variables': [
            ('prepend', 'tkterp_base/static/src/scss/primary_variables.scss'),
        ],
        'web.assets_backend': [
            'tkterp_base/static/src/scss/style.scss',
        ],
        'web.assets_frontend': [
            'tkterp_base/static/src/scss/style.scss',
        ],
    },
    'post_init_hook': 'post_init_hook',
    'installable': True,
    'application': False,
    'auto_install': False,
}
