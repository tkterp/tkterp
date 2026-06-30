import base64
import os

ADMIN_LOGIN_PASSWORD = os.environ['ADMIN_LOGIN_PASSWORD']


def setup(env):
    _set_admin_password(env)
    _activate_vi_language(env)
    _set_company_info(env)
    _set_admin_language(env)
    _set_company_logo(env)
    _load_chart_template(env)
    env.cr.commit()
    _log('Setup complete')


def _set_admin_password(env):
    admin = env.ref('base.user_admin', raise_if_not_found=False)
    if admin:
        admin.password = ADMIN_LOGIN_PASSWORD
        _log('Admin password set')


def _activate_vi_language(env):
    env.ref('base.lang_vi_VN').action_unarchive()
    _log('Vietnamese language activated')


def _set_company_info(env):
    company = env.ref('base.main_company', raise_if_not_found=False)
    if not company:
        return
    partner = company.partner_id
    partner.write({
        'name': 'Công Ty Cổ Phần Bao Bì Nhựa TKT Việt Nam',
        'phone': '+84 274 3800 811',
        'email': 'info@tktplastic.com',
        'website': 'www.tktplastic.com',
        'street': 'Thừa đất số 623, tờ bản đồ số 59, đường tự mở, khu phố 7',
        'street2': 'Lot 623, Map No 59, Self-Open Street, Block 7, Tân Uyên Ward, Ho Chi Minh City, Vietnam',
        'city': 'Phường Tân Uyên',
        'state_id': env.ref('base.state_vn_VN-SG').id,
        'country_id': env.ref('base.vn').id,
        'zip': '75419',
    })
    company._onchange_country_id()
    env.ref('base.partner_root').write({'lang': 'vi_VN'})
    _log('Company info set')


def _set_admin_language(env):
    admin = env.ref('base.user_admin', raise_if_not_found=False)
    if admin:
        admin.partner_id.lang = 'vi_VN'
        admin.lang = 'vi_VN'


def _set_company_logo(env):
    company = env.ref('base.main_company', raise_if_not_found=False)
    if not company:
        return
    logo_path = '/mnt/extra-addons/tkterp_core/static/img/res_company_logo.png'
    if os.path.isfile(logo_path):
        with open(logo_path, 'rb') as f:
            company.write({'logo': base64.b64encode(f.read()).decode()})
        _log('Company logo set')


def _load_chart_template(env):
    company = env.ref('base.main_company', raise_if_not_found=False)
    if not company:
        return
    if company.chart_template != 'vn':
        env['account.chart.template'].try_loading('vn', company)
        _log('VN chart template loaded')


def _log(*args):
    print(*args)  # noqa: T201
