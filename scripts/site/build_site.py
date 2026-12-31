"""Render the static site for Firebase Hosting.

Reads lib/features/settings/data/legal_content.dart (the single source
of truth shown inside the app) and writes public/privacy.html,
public/terms.html and public/delete-account.html, plus the tester page
public/beta.html. Renders public/sources.html from the action, eco-fact,
Eco-Dex, equivalency and SDG data files, and public/calculator-sources.html
from the food, transport and energy data files.

Also renders the home page public/index.html from home.html and
home_text.json beside this script and cuts the app font down to the
glyphs the pages show. public/site.css, public/home.css, public/page.css,
public/home.js and public/mascots.js are edited in place.

Run from the repo root, in the seed conda env (the font step needs
fonttools and brotli):

    python3 scripts/site/build_site.py
"""

from __future__ import annotations

import html
import json
import re
from pathlib import Path
from urllib.parse import urlparse

BETA_GROUP_URL = 'https://groups.google.com/g/seed-android-testers'
BETA_OPT_IN_URL = 'https://play.google.com/apps/testing/com.seedahabit.app'
BETA_STORE_URL = 'https://play.google.com/store/apps/details?id=com.seedahabit.app'
TESTFLIGHT_APP_URL = 'https://apps.apple.com/app/testflight/id899247664'
TESTFLIGHT_INVITE_URL = 'https://testflight.apple.com/join/tjcFtktN'
# Link previews need an absolute image URL.
SITE_URL = 'https://seedahabit.com'

ROOT = Path(__file__).resolve().parents[2]
DART = ROOT / 'lib' / 'features' / 'settings' / 'data' / 'legal_content.dart'
ARB_DIR = ROOT / 'lib' / 'core' / 'l10n'
OUT = ROOT / 'public'
HERE = Path(__file__).resolve().parent
SPECIES = ROOT / 'data' / 'app' / 'mascot_species.json'
FACTS = ROOT / 'data' / 'app' / 'eco_facts.json'
ACTIONS = ROOT / 'data' / 'seed' / 'co2_actions_database.json'
DEX = ROOT / 'data' / 'app' / 'eco_dex_entries.json'
EQUIVALENCIES = ROOT / 'data' / 'app' / 'impact_equivalencies.json'
CALCULATORS = {
    'food': ('food_items.json', 'items', 'foodCalculatorTitle'),
    'transport': ('transport_modes.json', 'modes', 'transportCalculatorTitle'),
    'energy': ('energy_behaviors.json', 'behaviors', 'energyCalculatorTitle'),
}
SDG_GOALS = ROOT / 'data' / 'app' / 'sdg_goals.json'
SDG_FIGURES = ROOT / 'data' / 'reference' / 'sdg_goal_description_sources.json'
FONT_DIR = ROOT / 'assets' / 'fonts'
FONT_WEIGHTS = {'Medium': 500, 'Bold': 700}
FONT_BASE_RANGE = 'U+0020-007E,U+00A0-00FF'
HOME_SPECIES = 'seed'

LANGS = ['en', 'ja', 'es']
LANG_NAMES = {'en': 'English', 'ja': '日本語', 'es': 'Español'}

STRING_RE = re.compile(r"""'((?:[^'\\]|\\.)*)'|"((?:[^"\\]|\\.)*)\"""")
SECTION_RE = re.compile(
    r'LegalSection\(\s*title:\s*(?P<title>(?:\s*(?:\'(?:[^\'\\]|\\.)*\''
    r'|"(?:[^"\\]|\\.)*"))+),\s*body:\s*(?P<body>(?:\s*(?:\'(?:[^\'\\]|\\.)*\''
    r'|"(?:[^"\\]|\\.)*"))+),?\s*\)',
    re.S,
)
LIST_RE = re.compile(r'const (_\w+) = \[(.*?)\n\];', re.S)


def dart_string(concatenated: str, consts: dict[str, str]) -> str:
    """Join adjacent Dart string literals and resolve escapes/consts."""
    out = []
    for single, double in STRING_RE.findall(concatenated):
        out.append(single if single else double)
    text = ''.join(out)
    text = text.replace('\\n', '\n').replace("\\'", "'").replace('\\"', '"')
    for name, value in consts.items():
        text = text.replace(f'${name}', value)
    return text


def parse_dart() -> tuple[dict[str, str], dict[str, list[tuple[str, str]]]]:
    src = DART.read_text(encoding='utf-8')
    consts = {
        m.group(1): m.group(2)
        for m in re.finditer(r"const (_\w+) = '([^']*)';", src)
    }
    lists: dict[str, list[tuple[str, str]]] = {}
    for name, body in LIST_RE.findall(src):
        sections = [
            (
                dart_string(m.group('title'), consts),
                dart_string(m.group('body'), consts),
            )
            for m in SECTION_RE.finditer(body)
        ]
        if sections:
            lists[name] = sections
    return consts, lists


def arb(lang: str) -> dict[str, str]:
    data = json.loads((ARB_DIR / f'app_{lang}.arb').read_text(encoding='utf-8'))
    return {k: v for k, v in data.items() if not k.startswith('@')}


def body_html(body: str) -> str:
    """Bullet lists become <ul>; other paragraphs become <p>."""
    parts: list[str] = []
    bullets: list[str] = []

    def flush() -> None:
        if bullets:
            parts.append(
                '<ul>' + ''.join(f'<li>{b}</li>' for b in bullets) + '</ul>'
            )
            bullets.clear()

    for para in body.split('\n\n'):
        lines = para.split('\n')
        for line in lines:
            if line.startswith('- '):
                bullets.append(html.escape(line[2:]))
            else:
                flush()
                if line.strip():
                    parts.append(f'<p>{html.escape(line)}</p>')
        flush()
    return ''.join(parts)


LANG_JS = r"""(()=>{const s=document.querySelector('select.lang'),
secs=document.querySelectorAll('body [lang]:not(option,blockquote,.keep)'),
has=l=>[...s.options].some(o=>o.value===l),
save=l=>{try{localStorage.setItem('lang',l)}catch(e){}},
pick=l=>{for(const x of secs)x.hidden=x.lang!==l;s.value=l;
document.documentElement.lang=l;
document.title=document.querySelector('h1').innerText+' - Seed'},
q=new URLSearchParams(location.search).get('lang'),
h=location.hash.slice(1),n=navigator.language.slice(0,2),
asked=has(q)?q:has(h)?h:'';
let saved;try{saved=localStorage.getItem('lang')}catch(e){}
if(asked)save(asked);
const f=document.querySelector('.filter'),i=f?.querySelector('input'),
facts=[...document.querySelectorAll('.fact')],
fold=x=>x.normalize('NFKD').replace(/[\u0300-\u036f]/g,'').toLowerCase(),
shown=e=>{const c=e.cloneNode(true);
for(const x of c.querySelectorAll('[hidden]'))x.remove();
return fold(c.textContent)};
let texts;
const filter=()=>{const t=fold(i.value.trim());texts??=facts.map(shown);
facts.forEach((e,n)=>{e.hidden=!texts[n].includes(t)});
for(const g of document.querySelectorAll('.facts,.group'))
g.hidden=!!t&&!g.querySelector('.fact:not([hidden])');
document.querySelector('.no-match').hidden=facts.some(e=>!e.hidden)};
pick(asked||(has(saved)?saved:has(n)?n:s.options[0].value));
s.hidden=false;has(h)||document.getElementById(h)?.scrollIntoView({behavior:'instant'});
if(f){f.hidden=false;i.oninput=filter;if(i.value)filter()}
s.onchange=()=>{pick(s.value);save(s.value);
texts=null;if(i?.value)filter();const u=new URL(location);
u.searchParams.set('lang',s.value);if(has(u.hash.slice(1)))u.hash='';
history.replaceState(null,'',u)}})();
"""


def tr(texts: dict[str, str]) -> str:
    return ''.join(
        f'<span lang="{lang}"{"" if lang == "en" else " hidden"}>'
        f'{html.escape(texts[lang])}</span>'
        for lang in LANGS
    )


def arb_text(key: str) -> dict[str, str]:
    return {lang: arb(lang)[key] for lang in LANGS}


STYLES = (
    '<link rel="preload" href="/fonts/mplus-rounded-1c-700.woff2" as="font" '
    'type="font/woff2" crossorigin>\n'
    '<link rel="stylesheet" href="/site.css">'
)
BRAND = """<a class="brand" href="/">
<svg viewBox="0 0 24 24" aria-hidden="true"><path fill="currentColor"
d="M20 3C10 3 4 8.5 4 15c0 1.6.4 3 1 4.2L3.5 20.7 4.9 22l1.7-1.7
C7.7 20.8 9 21 10.5 21 17 21 21 14.5 21 4V3z"/></svg>
Seed
</a>"""
HILL = """<svg class="hill" viewBox="0 0 1440 220" preserveAspectRatio="none"
aria-hidden="true">
<path class="hill-back" d="M0 150 C 280 40 520 60 760 120 S 1240 170
1440 70 V220 H0z"/>
<path class="hill-front" d="M0 120 C 240 190 520 200 800 130 S 1260 60
1440 140 V220 H0z"/>
</svg>"""


def home_text() -> dict[str, dict[str, str]]:
    return json.loads((HERE / 'home_text.json').read_text(encoding='utf-8'))


def footer(email: str) -> str:
    return f"""<footer>
<div class="wrap foot">
<p><a href="mailto:{email}">{email}</a></p>
<nav>
<a href="/privacy">{tr(arb_text('privacyPolicyTitle'))}</a>
<a href="/terms">{tr(arb_text('termsOfServiceTitle'))}</a>
<a href="/delete-account">{tr(arb_text('accountSettingsDeleteAccount'))}</a>
<a href="/sources">{tr(SOURCES_TITLE)}</a>
<a href="/calculator-sources">{tr(SOURCES_CALC_TITLE)}</a>
</nav>
</div>
</footer>"""


def page(
    title: dict[str, str],
    sections_by_lang: dict[str, str],
    email: str,
    description: str = '',
    hero: str = '',
    head: str = '',
    pill: bool = True,
    after: str = '',
) -> str:
    langs = [lang for lang in LANGS if sections_by_lang.get(lang)]
    options = ''.join(
        f'<option value="{lang}" lang="{lang}">{LANG_NAMES[lang]}</option>'
        for lang in langs
    )
    multi = len(langs) > 1
    switcher = (
        '<select class="lang" aria-label="Language / 言語 / Idioma" hidden>'
        f'{options}</select>\n'
    ) if multi else ''
    beta = (
        f'<a class="pill" href="/beta">{tr(home_text()["nav_beta"])}</a>\n'
        if pill
        else ''
    )
    script = '<script src="/lang.js"></script>\n' if multi else ''
    blocks = ''.join(
        f'<section lang="{lang}">{sections_by_lang[lang]}</section>'
        for lang in langs
    )
    desc = (
        f'<meta name="description" content="{html.escape(description)}">\n'
        if description
        else ''
    )
    return f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
{desc}{head}<title>{html.escape(title['en'])} - Seed</title>
{STYLES}
<link rel="stylesheet" href="/page.css">
</head>
<body>
<header class="nav">
{BRAND}
<nav>
{switcher}{beta}</nav>
</header>
<main>
<div class="top">
<div class="wrap"><h1>{tr(title)}</h1></div>
{HILL}
</div>
<div class="ground">
<article class="sheet">
{hero}{blocks}{after}
</article>
</div>
</main>
{footer(email)}
{script}</body>
</html>
"""


def legal_page(
    title: dict[str, str],
    lists: dict[str, list[tuple[str, str]]],
    prefix: str,
    email: str,
) -> str:
    by_lang = {}
    for lang in LANGS:
        sections = lists[f'_{prefix}{lang.capitalize()}']
        by_lang[lang] = ''.join(
            f'<h2>{html.escape(t)}</h2>{body_html(b)}' for t, b in sections
        )
    return page(title, by_lang, email)


DELETE_TEXT = {
    'en': {
        'intro': 'You can delete your Seed account and all associated data '
        'at any time from inside the app.',
        'steps': 'In the app, open {path}. Confirm the dialog and your '
        'account is deleted.',
        'what': 'Deleting your account permanently removes your profile, '
        'action history, daily summaries, mascot progress and settings '
        'from our servers. This cannot be undone. Backup copies are '
        'deleted within 7 days.',
        'alt': 'If you can no longer sign in, email {email} from the address '
        'registered on the account. Before deleting anything, we will reply '
        'to that address and ask you to confirm.',
    },
    'ja': {
        'intro': 'Seedのアカウントと関連するすべてのデータは、いつでもアプリ内'
        'から削除できます。',
        'steps': 'アプリで {path} を開き、確認ダイアログで承認するとアカウント'
        'が削除されます。',
        'what': 'アカウントを削除すると、プロフィール、アクション履歴、日次'
        'サマリー、マスコットの進行状況、設定がサーバーから完全に削除されます。'
        'この操作は取り消せません。'
        'バックアップの複製は7日以内に削除されます。',
        'alt': 'サインインできない場合は、アカウントに登録したメールアドレス'
        'から {email} にご連絡ください。削除の前に、そのアドレス宛てに確認'
        'のメールをお送りします。',
    },
    'es': {
        'intro': 'Puede eliminar su cuenta de Seed y todos los datos '
        'asociados en cualquier momento desde la aplicación.',
        'steps': 'En la aplicación, abra {path}. Confirme el diálogo y su '
        'cuenta quedará eliminada.',
        'what': 'Eliminar su cuenta borra permanentemente de nuestros '
        'servidores su perfil, historial de acciones, resúmenes diarios, '
        'progreso de la mascota y ajustes. Esta acción no se puede deshacer. '
        'Las copias de seguridad se eliminan en un plazo de 7 días.',
        'alt': 'Si ya no puede iniciar sesión, escriba a {email} desde la '
        'dirección registrada en la cuenta. Antes de eliminar nada, le '
        'responderemos a esa dirección para que lo confirme.',
    },
}


def delete_page(email: str) -> str:
    by_lang = {}
    for lang in LANGS:
        strings = arb(lang)
        path = ' > '.join(
            html.escape(strings[k])
            for k in (
                'navProfile',
                'settingsTitle',
                'settingsAccount',
                'accountSettingsDeleteAccount',
            )
        )
        t = DELETE_TEXT[lang]
        mail = f'<a href="mailto:{email}">{email}</a>'
        steps = html.escape(t['steps']).replace('{path}', f'<code>{path}</code>')
        alt = html.escape(t['alt']).replace('{email}', mail)
        by_lang[lang] = (
            f'<p>{html.escape(t["intro"])}</p>'
            f'<p>{steps}</p>'
            f'<p>{html.escape(t["what"])}</p>'
            f'<p>{alt}</p>'
        )
    title = {
        'en': 'Delete Your Account',
        'ja': 'アカウントの削除',
        'es': 'Eliminar su cuenta',
    }
    return page(title, by_lang, email)


NOT_FOUND_TEXT = {
    'en': 'This page does not exist.',
    'ja': 'このページは存在しません。',
    'es': 'Esta página no existe.',
}


def not_found_page(email: str) -> str:
    by_lang = {
        lang: f'<p>{html.escape(text)}</p>' for lang, text in NOT_FOUND_TEXT.items()
    }
    title = {
        'en': 'Page Not Found',
        'ja': 'ページが見つかりません',
        'es': 'Página no encontrada',
    }
    return page(title, by_lang, email)


SOURCES_TITLE = {'en': 'Sources', 'ja': '出典', 'es': 'Fuentes'}
SOURCES_INTRO = {
    'en': 'The CO2 savings of the actions in Seed and every daily Eco-Fact '
    'are based on published sources. Each entry below shows its sources and a '
    'short quote from each. For an Eco-Fact, the quote supports the fact. For '
    'an action, the quotes give the inputs, and Seed calculates the saving '
    'from them. Inputs that no source gives are stated as assumptions. Web '
    'pages change, so each quote shows the date we retrieved the page. If you '
    'find an error, email {email}.',
    'ja': 'SeedのアクションのCO2削減量と毎日のエコファクトは、公表された'
    '出典に基づいています。以下の各項目には、出典と、各出典からの短い引用を'
    '載せています。エコファクトでは、引用がその内容を裏付けています。'
    'アクションでは、引用が計算に使う値を示し、Seedがその値から削減量を計算'
    'しています。出典にない値は、仮定として記載しています。ウェブページは'
    '変更されることがあるため、各引用にはページを取得した日付を記載しています。'
    '誤りを見つけた場合は、{email} までご連絡ください。',
    'es': 'Los ahorros de CO2 de las acciones de Seed y cada eco-dato diario '
    'se basan en fuentes publicadas. Cada entrada de esta página muestra sus '
    'fuentes y una cita breve de cada una. En un eco-dato, la cita respalda el '
    'dato. En una acción, las citas dan los valores de partida, y Seed calcula '
    'el ahorro a partir de ellos. Los valores que no da ninguna fuente se '
    'indican como suposiciones. Las páginas web cambian, por lo que cada cita '
    'indica la fecha en que consultamos la página. Si encuentras un error, '
    'escribe a {email}.',
}
SOURCES_ACTIONS = {'en': 'Actions', 'ja': 'アクション', 'es': 'Acciones'}
SOURCES_FACTS = {'en': 'Eco-Facts', 'ja': 'エコファクト', 'es': 'Eco-datos'}
SOURCES_SAVING = {
    'en': 'CO2 saving: {value}',
    'ja': 'CO2削減量：{value}',
    'es': 'Ahorro de CO2: {value}',
}
SOURCES_NO_SAVING = {
    'en': 'Seed claims no CO2 saving for this action.',
    'ja': 'Seedは、このアクションによるCO2削減量を主張していません。',
    'es': 'Seed no afirma ningún ahorro de CO2 con esta acción.',
}
SOURCES_DAY = {'en': 'Day {n}', 'ja': '{n}日目', 'es': 'Día {n}'}
SOURCES_RETRIEVED = {
    'en': 'Retrieved {date}', 'ja': '取得日：{date}', 'es': 'Consultado el {date}',
}
SOURCES_FILTER = {
    'en': 'Search the entries',
    'ja': '項目を検索',
    'es': 'Buscar en las entradas',
}
SOURCES_NO_MATCH = {
    'en': 'No entry matches your search.',
    'ja': '検索に一致する項目はありません。',
    'es': 'Ninguna entrada coincide con tu búsqueda.',
}
SOURCES_ARCHIVED = {
    'en': 'Archived copy', 'ja': 'アーカイブ版', 'es': 'Copia archivada',
}
SOURCES_CALCULATION = {
    'en': 'How Seed calculates it (in English):',
    'ja': 'Seedの計算方法（英語）：',
    'es': 'Cómo lo calcula Seed (en inglés):',
}
SOURCES_NO_QUOTE = {
    'en': 'Quote not yet recorded.',
    'ja': '引用はまだ記録されていません。',
    'es': 'Cita aún no registrada.',
}


JAPANESE = re.compile('[\u3040-\u30ff\u4e00-\u9fff]')
QUOTE_LANGS = {
    'ja': JAPANESE,
    'es': re.compile(r'\b(el|los|las|del)\b'),
    'fr': re.compile(r"\b(les|une|du)\b|\b[LlDd]['’](?:[ée]|im|em)"),
    'de': re.compile(r'\b(der|und|eine)\b'),
}


def filter_box() -> str:
    return (
        f'<label class="filter" hidden>{tr(SOURCES_FILTER)}'
        '<input type="search"></label>'
        f'<p class="no-match" role="status" hidden>{tr(SOURCES_NO_MATCH)}</p>'
    )


def citation(
    name: str, url: str, quote: str | None, accessed: str | None,
    archive: str | None = None,
) -> str:
    link = f'<a href="{html.escape(url)}" rel="noopener">{html.escape(name)}</a>'
    if archive:
        link += (
            f' · <a href="{html.escape(archive)}" rel="noopener">'
            f'{tr(SOURCES_ARCHIVED)}</a>'
        )
    if not quote:
        return f'<p class="cite">{link} · {tr(SOURCES_NO_QUOTE)}</p>'
    retrieved = {
        lang: SOURCES_RETRIEVED[lang].format(date=accessed) for lang in LANGS
    }
    quote_lang = next(
        (lang for lang, words in QUOTE_LANGS.items() if words.search(quote)), 'en'
    )
    return (
        f'<blockquote lang="{quote_lang}">{html.escape(quote)}</blockquote>'
        f'<p class="cite">{link} · {tr(retrieved)}</p>'
    )


def fact_entry(fact: dict) -> str:
    n = fact['dayOfYear']
    name = {lang: fact['name' + lang.capitalize()] for lang in LANGS}
    day = {lang: SOURCES_DAY[lang].format(n=n) for lang in LANGS}
    text = {lang: fact['fact' + lang.capitalize()] for lang in LANGS}
    evidence = citation(
        fact['sourceEn'], fact['sourceUrl'],
        fact.get('sourceQuote'), fact.get('sourceAccessed'),
        fact.get('sourceArchiveUrl'),
    ) + ''.join(
        citation(
            s['name'], s['url'], s['quote'], s['accessed'], s.get('archiveUrl')
        )
        for s in fact.get('additionalSources', [])
    )
    headline = {
        lang: fact.get('headline' + lang.capitalize(), '') for lang in LANGS
    }
    lead = f'<strong>{tr(headline)}</strong> ' if headline['en'] else ''
    return (
        f'<div class="fact" id="day-{n}"><h3>{tr(day)}: {tr(name)}</h3>'
        f'<p>{lead}{tr(text)}</p>{evidence}</div>'
    )


def co2_compact(grams: int, lang: str) -> str:
    """Mirror of formatCO2Compact in lib/core/utils/helpers.dart."""
    if int(grams / 100 + 0.5) >= 10000:
        value, unit, digits = grams / 1_000_000, 't', 1
    elif grams >= 1000:
        value, unit, digits = grams / 1000, 'kg', 1
    else:
        value, unit, digits = grams, 'g', 0
    number = f'{int(value * 10 ** digits + 0.5) / 10 ** digits:.{digits}f}'
    return f'{number.replace(".", "," if lang == "es" else ".")}\u00a0{unit}'


def action_entry(action: dict) -> str:
    grams = action['co2_grams']
    name = {lang: action['name_' + lang] for lang in LANGS}
    text = {lang: action['description_' + lang] for lang in LANGS}
    saving = (
        {lang: SOURCES_SAVING[lang].format(value=co2_compact(grams, lang))
         for lang in LANGS}
        if grams else SOURCES_NO_SAVING
    )
    evidence = ''.join(
        citation(
            s['name'], s['url'], s['quote'], s['accessed'], s.get('archiveUrl')
        )
        for s in action['sources']
    )
    notes = action.get('calculation_notes')
    calculation = (
        f'<p>{tr(SOURCES_CALCULATION)} '
        f'<span class="keep" lang="en">{html.escape(notes)}</span></p>'
        if notes else ''
    )
    return (
        f'<div class="fact" id="action-{action["action_id"]}">'
        f'<h4>{tr(name)}</h4><p>{tr(text)}</p><p>{tr(saving)}</p>'
        f'{calculation}{evidence}</div>'
    )


def actions_section() -> str:
    actions = json.loads(ACTIONS.read_text(encoding='utf-8'))['actions']
    categories: dict[str, list[dict]] = {}
    for action in actions:
        categories.setdefault(action['category'], []).append(action)
    return ''.join(
        '<div class="group">'
        f'<h3>{tr(arb_text("category" + category.capitalize()))}</h3>'
        + ''.join(action_entry(a) for a in group) + '</div>'
        for category, group in categories.items()
    )


SOURCES_DEX_INTRO = {
    'en': 'The Eco-Dex entries follow. Where a quote comes from another '
    'page, such as an open copy or a summary of the source, the link goes '
    'to that page.',
    'ja': '続いて、エコ図鑑の各項目を掲載します。引用が出典の公開コピーや'
    '要約など別のページからのものである場合、リンクはそのページを指します。',
    'es': 'A continuación figuran las entradas del Eco-Dex. Cuando una cita '
    'procede de otra página, como una copia abierta o un resumen de la '
    'fuente, el enlace lleva a esa página.',
}
SOURCES_DEX_CITED = {
    'en': 'Source cited in the app:',
    'ja': 'アプリで示す出典：',
    'es': 'Fuente citada en la aplicación:',
}


def host_name(url: str) -> str:
    if '/europepmc/' in url:
        return 'Europe PMC'
    return urlparse(url).hostname.removeprefix('www.')


def host_link(url: str) -> str:
    host = html.escape(host_name(url))
    return f'<a href="{html.escape(url)}" rel="noopener">{host}</a>'


def dex_entry(entry: dict) -> str:
    name = {lang: entry['name' + lang.capitalize()] for lang in LANGS}
    text = {lang: entry['fact' + lang.capitalize()] for lang in LANGS}
    url = entry.get('sourceQuoteUrl', entry['sourceUrl'])
    evidence = citation(
        host_name(url), url,
        entry.get('sourceQuote'), entry.get('sourceAccessed'),
    )
    if url != entry['sourceUrl']:
        evidence += (
            f'<p class="cite">{tr(SOURCES_DEX_CITED)} '
            f'{host_link(entry["sourceUrl"])}</p>'
        )
    return (
        f'<div class="fact" id="{entry["id"]}"><h3>{tr(name)}</h3>'
        f'<p>{tr(text)}</p>{evidence}</div>'
    )


def dex_section() -> str:
    entries = json.loads(DEX.read_text(encoding='utf-8'))['entries']
    return (
        f'<div class="facts"><h2 id="eco-dex">{tr(arb_text("ecoDexTitle"))}</h2>'
        f'<p>{tr(SOURCES_DEX_INTRO)}</p>'
        + ''.join(dex_entry(e) for e in entries) + '</div>'
    )


SOURCES_EQUIV_TITLE = {
    'en': 'Impact equivalencies',
    'ja': 'インパクトの換算',
    'es': 'Equivalencias de impacto',
}
SOURCES_EQUIV_UNIT = {
    'en': 'One unit is {grams} g.',
    'ja': '1単位は {grams} g です。',
    'es': 'Una unidad equivale a {grams} g.',
}
SOURCES_EQUIV_NOTES = {
    'trees': {
        'en': 'Note: the US EPA text says "per year". Its two input '
              'figures equal the 10-year sums of the US DOE 1998 table, '
              'so Seed reads 60 kg as the total for 10 years, about 6 kg '
              'per year.',
        'ja': '注: US EPA の本文には「1年あたり」とあります。ただし、'
              '元になる2つの数値は US DOE 1998 の表の10年間の合計と'
              '一致するため、Seed では 60 kg を10年間の合計'
              '（1年あたり約 6 kg）として扱っています。',
        'es': 'Nota: el texto de la US EPA dice «por año». Sus dos cifras '
              'de partida coinciden con las sumas de 10 años de la tabla '
              'de US DOE 1998, por lo que Seed interpreta los 60 kg como '
              'el total de 10 años, unos 6 kg al año.',
    },
}


def equivalency_entry(item: dict) -> str:
    key = 'equiv' + item['type'][0].upper() + item['type'][1:]
    grams = f'{item["gramsPerUnit"]:,}'
    unit = {lang: SOURCES_EQUIV_UNIT[lang].format(grams=grams) for lang in LANGS}
    unit['es'] = SOURCES_EQUIV_UNIT['es'].format(
        grams=grams.translate(str.maketrans(',.', '.,'))
    )
    evidence = ''.join(
        citation(
            s['name'], s['url'], s['quote'], s['accessed'], s.get('archiveUrl')
        )
        for s in item['sources']
    )
    note = SOURCES_EQUIV_NOTES.get(item['type'])
    return (
        f'<div class="fact" id="equiv-{item["type"]}">'
        f'<h3>{tr(arb_text(key + "Label"))}</h3>'
        f'<p>{tr(arb_text(key + "Explainer"))} {tr(unit)}</p>{evidence}'
        + (f'<p>{tr(note)}</p>' if note else '') + '</div>'
    )


def equivalency_section() -> str:
    items = json.loads(EQUIVALENCIES.read_text(encoding='utf-8'))
    return (
        f'<div class="facts"><h2 id="equivalencies">{tr(SOURCES_EQUIV_TITLE)}</h2>'
        + ''.join(equivalency_entry(i) for i in items) + '</div>'
    )


def sdg_entry(goal: dict, figures: list[dict]) -> str:
    number = goal['number']
    for figure in figures:
        assert figure['figureEn'] in goal['description'], figure['figureEn']
    title = {
        lang: arb(lang)['sdgGoalNumberTitle']
        .replace('{number}', str(number))
        .replace('{title}', goal['title' + SDG_SUFFIX[lang]])
        for lang in LANGS
    }
    text = {lang: goal['description' + SDG_SUFFIX[lang]] for lang in LANGS}
    evidence = ''.join(
        citation(f['source'], f.get('quoteUrl', f['url']), f['quote'],
                 f['accessed'], f.get('archiveUrl'))
        + (f'<p class="cite">{tr(SOURCES_SDG_PAGE)} {host_link(f["url"])}</p>'
           if 'quoteUrl' in f else '')
        for f in figures
    )
    return (
        f'<div class="fact" id="sdg-{number}"><h3>{tr(title)}</h3>'
        f'<p>{tr(text)}</p>{evidence}</div>'
    )


def sdg_section() -> str:
    figures = json.loads(SDG_FIGURES.read_text(encoding='utf-8'))['figures']
    goals = json.loads(SDG_GOALS.read_text(encoding='utf-8'))
    by_goal = [(g, [f for f in figures if f['goal'] == g['number']]) for g in goals]
    entries = ''.join(sdg_entry(g, rows) for g, rows in by_goal if rows)
    return (
        f'<div class="facts"><h2 id="sdgs">{tr(SOURCES_SDG_TITLE)}</h2>'
        f'{entries}</div>'
    )


SDG_SUFFIX = {'en': '', 'ja': 'Ja', 'es': 'Es'}
SOURCES_SDG_TITLE = {
    'en': 'Sustainable Development Goals',
    'ja': '持続可能な開発目標',
    'es': 'Objetivos de Desarrollo Sostenible',
}
SOURCES_SDG_PAGE = {
    'en': 'Web page of this data:',
    'ja': 'このデータのウェブページ：',
    'es': 'Página web de estos datos:',
}
SOURCES_CALC_TITLE = {
    'en': 'Calculator sources',
    'ja': '計算ツールの出典',
    'es': 'Fuentes de las calculadoras',
}
SOURCES_CALC_INTRO = {
    'en': 'The figures in the Seed calculators come from published sources. '
    'Each entry below shows the figure, how Seed calculates it, and a short '
    'quote from each source. Some quotes are rows of a data table. Each '
    'quote shows the date we retrieved the page. If you find an error, '
    'email {email}.',
    'ja': 'Seedの計算ツールの数値は、公表された出典に基づいています。'
    '以下の各項目には、数値、計算方法、各出典からの短い引用を載せています。'
    '引用の一部はデータ表の行です。各引用にはページを取得した日付を'
    '記載しています。誤りを見つけた場合は、{email} までご連絡ください。',
    'es': 'Las cifras de las calculadoras de Seed proceden de fuentes '
    'publicadas. Cada entrada de esta página muestra la cifra, cómo la '
    'calcula Seed y una cita breve de cada fuente. Algunas citas son filas '
    'de una tabla de datos. Cada cita indica la fecha en que consultamos '
    'la página. Si encuentras un error, escribe a {email}.',
}


def decimal(value: float, lang: str, digits: int, fixed: bool = False) -> str:
    text = f'{value:,.{digits}f}'
    if not fixed and '.' in text:
        text = text.rstrip('0').rstrip('.')
    if lang != 'es':
        return text
    # Spanish groups thousands only from 10,000.
    return (text if value >= 10000 else text.replace(',', '')).translate(
        str.maketrans(',.', '.,')
    )


def calculator_factor(kind: str, item: dict) -> dict[str, str]:
    if kind == 'food':
        value = item['kg_co2e_per_kg']
        digits = 0 if value >= 10 else 1
        key, name, fixed = 'foodItemFactorPerKg', 'value', True
    elif kind == 'transport':
        value, digits = int(item['g_co2e_per_km'] + 0.5), 0
        name, fixed = 'grams', True
        key = 'transportModeFactorPer' + (
            'Vehicle' if item['per_vehicle'] else 'Passenger'
        )
    else:
        value, name, fixed = item['kwh_per_unit'], 'kwh', False
        digits = 4 if value < 0.01 else 3 if value < 1 else 2
        key = 'energyFactorPer' + item['unit'].capitalize()
    return {
        lang: arb(lang)[key].replace(
            '{' + name + '}', decimal(value, lang, digits, fixed)
        )
        for lang in LANGS
    }


def calculator_entry(kind: str, item: dict) -> str:
    name = {lang: item[f'name_{lang}'] for lang in LANGS}
    notes = {
        lang: item['calculation_notes' + ('' if lang == 'en' else f'_{lang}')]
        for lang in LANGS
    }
    about = {
        lang: item.get('about' + ('' if lang == 'en' else f'_{lang}'), '')
        for lang in LANGS
    }
    intro = f'<p>{tr(about)}</p>' if about['en'] else ''
    evidence = ''.join(
        citation(
            s['name'], s['url'], s['quote'], s['accessed'], s.get('archiveUrl')
        )
        for s in item['sources']
    ) or f'<p class="cite">{tr(arb_text("energyScienceNoSources"))}</p>'
    return (
        f'<div class="fact" id="{kind}-{item["id"]}"><h3>{tr(name)}</h3>'
        f'<p><strong>{tr(calculator_factor(kind, item))}</strong></p>{intro}'
        f'<p>{tr(arb_text("scienceNotesHeading"))}: {tr(notes)}</p>'
        f'{evidence}</div>'
    )


def jump_links(links: dict[str, dict[str, str]]) -> str:
    return '<p>' + ' · '.join(
        f'<a href="{href}">{tr(label)}</a>' for href, label in links.items()
    ) + '</p>'


def methodology_entry(kind: str, grid: int | None) -> str:
    blocks = ''
    for lang in LANGS:
        body = arb(lang)[f'{kind}MethodologyBody'].replace('{grid}', str(grid))
        body = bold(body_html(re.sub(r'(?m)^### (.+)$', r'**\1**', body)))
        hidden = '' if lang == 'en' else ' hidden'
        blocks += f'<div lang="{lang}"{hidden}>{body}</div>'
    return (
        f'<div class="fact" id="{kind}-methodology">'
        f'<h3>{tr(arb_text(f"{kind}MethodologyTitle"))}</h3>{blocks}</div>'
    )


def calculator_sources_page(email: str) -> str:
    sections = ''
    for kind, (file, key, title) in CALCULATORS.items():
        items = json.loads(FACTS.with_name(file).read_text(encoding='utf-8'))
        grid = items['metadata'].get('grid_factor_g_per_kwh')
        sections += (
            f'<div class="facts"><h2 id="{kind}">{tr(arb_text(title))}</h2>'
            + methodology_entry(kind, grid)
            + ''.join(calculator_entry(kind, i) for i in items[key]) + '</div>'
        )
    jump = jump_links({
        **{f'#{kind}': arb_text(title)
           for kind, (_, _, title) in CALCULATORS.items()},
        '/sources': SOURCES_TITLE,
    })
    return page(SOURCES_CALC_TITLE, intro_by_lang(SOURCES_CALC_INTRO, email),
                email,
                after=f'{filter_box()}<div class="facts">{jump}</div>{sections}')


def intro_by_lang(intro: dict[str, str], email: str) -> dict[str, str]:
    return {
        lang: '<p>{}</p>'.format(
            html.escape(intro[lang]).replace(
                '{email}', f'<a href="mailto:{email}">{email}</a>'
            )
        )
        for lang in LANGS
    }


def sources_page(email: str) -> str:
    facts = json.loads(FACTS.read_text(encoding='utf-8'))
    by_lang = intro_by_lang(SOURCES_INTRO, email)
    entries = ''.join(fact_entry(f) for f in facts)
    jump = jump_links({
        '#actions': SOURCES_ACTIONS,
        '#eco-facts': SOURCES_FACTS,
        '#eco-dex': arb_text('ecoDexTitle'),
        '#equivalencies': SOURCES_EQUIV_TITLE,
        '#sdgs': SOURCES_SDG_TITLE,
        '/calculator-sources': SOURCES_CALC_TITLE,
    })
    return page(
        SOURCES_TITLE, by_lang, email,
        after=f'{filter_box()}<div class="facts">{jump}</div><div class="facts">'
        f'<h2 id="actions">{tr(SOURCES_ACTIONS)}</h2>{actions_section()}</div>'
        f'<div class="facts"><h2 id="eco-facts">{tr(SOURCES_FACTS)}</h2>{entries}</div>'
        + dex_section() + equivalency_section() + sdg_section(),
    )


HOME_BETA_BUTTON = {
    'en': 'Help test Seed: join the beta',
    'ja': 'Seedのテストに参加する',
    'es': 'Ayuda a probar Seed: únete a la prueba',
}


def evolution_strip() -> str:
    stages = next(
        s for s in json.loads(SPECIES.read_text(encoding='utf-8'))
        if s['id'] == HOME_SPECIES
    )['evolutionStages']
    level = arb_text('levelLabel')
    return '\n'.join(
        f'<figure><canvas class="mascot" data-species="{HOME_SPECIES}" '
        f'data-stage="{number}" aria-hidden="true"></canvas>'
        f'<figcaption><b>{tr({g: st["name" + g.capitalize()] for g in LANGS})}</b>'
        f'{tr({g: level[g].replace("{level}", str(st["level"])) for g in LANGS})}'
        '</figcaption></figure>'
        for number, st in enumerate(stages, 1)
    )


def index_page(email: str) -> str:
    texts = home_text()
    texts |= {'tagline': arb_text('appTagline'), 'cta': HOME_BETA_BUTTON}
    raw = {
        'styles': STYLES,
        'brand': BRAND,
        'hill': HILL,
        'evolution': evolution_strip(),
        'footer': footer(email),
    }
    return re.sub(
        r'\{\{(\w+)\}\}',
        lambda m: raw.get(m[1]) or tr(texts[m[1]]),
        (HERE / 'home.html').read_text(encoding='utf-8'),
    )


def subset_fonts(text: str) -> None:
    from fontTools import subset

    (OUT / 'fonts').mkdir(exist_ok=True)
    for name, weight in FONT_WEIGHTS.items():
        subset.main([
            str(FONT_DIR / f'MPLUSRounded1c-{name}.ttf'),
            f'--text={text}',
            f'--unicodes={FONT_BASE_RANGE}',
            '--name-IDs=*',
            '--flavor=woff2',
            f'--output-file={OUT / "fonts" / f"mplus-rounded-1c-{weight}.woff2"}',
        ])


BETA_IMAGE_ALT = {
    'en': 'Four Seed screens: the home screen with the mascot, logging an '
    'action, the Climate Action goal, and the fact pairs game',
    'ja': 'Seedの4つの画面：マスコットのいるホーム画面、アクションの記録、'
    '目標「気候変動に具体的な対策を」、ファクトペアのゲーム',
    'es': 'Cuatro pantallas de Seed: la pantalla de inicio con la mascota, '
    'el registro de una acción, el objetivo «Acción por el clima» y el juego '
    'Parejas de datos',
}
BETA_HERO = ''.join(
    f'<div lang="{lang}"{"" if lang == "en" else " hidden"}>'
    '<img class="preview" src="/images/seed-preview.webp" width="1400" height="744" '
    f'alt="{html.escape(BETA_IMAGE_ALT[lang])}"></div>'
    for lang in LANGS
)

BETA_TEXT = {
    'en': {
        'lead': 'Seed is a free daily habit tracker for sustainability. Log the '
        'everyday things you already do, or want to do more of: taking the '
        'train instead of driving, a meat-free dinner, drying washing on the '
        'line. Each one earns points based on roughly how much CO2 it saves, '
        'and your mascot grows as you go.',
        'about': 'The estimates come from published research and official data, '
        'with sources cited in the app, and actions are linked to the UN '
        'Sustainable Development Goals. There are daily and longer challenges, '
        'an Eco-Dex of facts you unlock as you log, a couple of quiz games, and '
        'calculators for comparing journeys, meals and home appliances.',
        'why': 'Seed is the passion project of one developer, Miles. It has no '
        'hidden costs, no data sales, just good old science communication '
        'fun. Right now it needs help finding bugs and improving usability: what is confusing or broken, '
        'whether a number or translation looks wrong, and whether it actually '
        'makes you want to keep logging.',
        'agree_title': "What you're agreeing to",
        'agree': [
            'About 2 minutes to join.',
            'On Android, leaving Seed installed for a fortnight (14 days). You '
            'do not need to use it every day.',
            'Creating an account. You can delete it, and your data, from inside '
            'the app at any time.',
            'Free, with no ads and no payment.',
            'No emails from the group, and no spam.',
            'Updates arrive automatically through Google Play or TestFlight.',
            'Leaving whenever you like once the 14 days are up.',
        ],
        'android_title': 'On Android',
        'steps': [
            (
                'Join the Google Group',
                'Use the Google account that the Play Store on your phone uses. '
                'Tap the button, then join the group.',
                'Join the Google Group',
            ),
            (
                'Become a tester',
                'Open the invite while signed in to the same Google account, '
                'then tap Become a tester.',
                'Open the test invite',
            ),
            (
                'Install Seed from Google Play',
                'Install Seed like any other app. **Google Play can take 10 to '
                '15 minutes to add you**, and until then it says "Item not found". '
                'This is normal: wait a little and try again.',
                'Install Seed from Google Play',
            ),
        ],
        'ios_title': 'On iPhone',
        'ios_steps': [
            (
                'Install TestFlight',
                "TestFlight is Apple's free app for trying apps before they "
                'reach the App Store.',
                'Get TestFlight on the App Store',
            ),
            (
                'Open the invite link',
                'Open the link on your iPhone, then tap Accept, then Install.',
                'Open the Seed invite',
            ),
        ],
        'faq_title': 'Questions',
        'faq': [
            (
                'Why Google Groups?',
                'Google Play lets developers invite testers through a Google '
                'Group. Joining the group is all it takes, so you never need to '
                'send anyone your email address.',
            ),
            (
                'Who can see that I joined?',
                'Other members cannot. Only the developer, as the group owner, '
                "can see members' email addresses. They are used only to run "
                'this test and are never shared.',
            ),
            (
                'Is it safe? Is it finished?',
                'Yes, it is safe. Seed installs through Google Play or '
                'TestFlight like any other app, it is covered by the Seed '
                '{privacy}, and you can {delete} at any time. It is not quite '
                'finished, and that is where you come in: your feedback shapes '
                'the final polish before launch.',
            ),
            (
                'When will Seed be released?',
                'There is no date yet. On Android there is one hurdle first: '
                'Google will not let a new app be published until at least 12 '
                'testers have stayed opted in for 14 days in a row. That is why '
                'Android testers matter most right now: every tester who stays '
                'for the fortnight brings the launch closer.',
            ),
            (
                'Does testing on iPhone help too?',
                'Yes. Apple has no 12-tester rule, so iPhone testers do not '
                'unlock the Android launch, but your feedback is just as useful.',
            ),
            (
                'I installed Seed through Aurora or an APK. Does that count?',
                'No. Google only counts Google accounts that joined the test '
                'through Google Play, so please follow the steps above as well. '
                'If you already have the APK installed, uninstall it before '
                'installing Seed from Google Play.',
            ),
        ],
        'privacy': 'Privacy Policy',
        'delete': 'delete your account and data',
        'contact': 'Found a bug, a confusing screen, or a number that looks '
        'wrong? Use the feedback form in the app under Profile > Settings > '
        'Send Feedback, or email {email}. Thank you so much for your help.',
    },
    'ja': {
        'lead': 'Seedは、サステナブルな暮らしのための無料の習慣トラッカーです。'
        '車の代わりに電車を使う、肉を使わない夕食にする、洗濯物を外に干すなど、'
        'すでにしていることや、もっと増やしたいことを記録しましょう。アクション'
        'ごとに減らせるCO2のおおよその量に応じてポイントがもらえ、マスコットも'
        '成長していきます。',
        'about': '推定値は公表された研究や公的なデータに基づいており、出典は'
        'アプリ内に記載しています。アクションは国連の持続可能な開発目標（SDGs）'
        'と結びついています。毎日のチャレンジや複数日チャレンジ、記録するたびに'
        '地球の豆知識が解放されるエコ図鑑、ちょっとしたクイズゲーム、移動・'
        '食事・家電を比べられる計算ツールもあります。',
        'why': 'Seedは、ひとりの開発者Milesが情熱を注いで作っているアプリです。'
        '隠れた費用も、データの販売もありません。あるのは、科学を楽しく伝えたい'
        'という思いだけです。今は、バグ探しと使いやすさの改善に協力してくださる方を募集しています。分かりにくいところや動かない'
        'ところ、数字や翻訳のおかしな点、そして記録を続けたくなるかどうかを、'
        'ぜひ教えてください。',
        'agree_title': '参加にあたってお願いすること',
        'agree': [
            '参加にかかる時間は約2分です。',
            'Androidの場合は、14日間Seedをインストールしたままにしてください。'
            '毎日使う必要はありません。',
            'アカウントの作成が必要です。アカウントとデータは、アプリ内から'
            'いつでも削除できます。',
            '無料で、広告や支払いは一切ありません。',
            'グループからメールが届くことはなく、迷惑メールもありません。',
            'アップデートはGoogle PlayまたはTestFlightから自動で届きます。',
            '14日が過ぎたら、いつでもテストをやめられます。',
        ],
        'android_title': 'Androidの場合',
        'steps': [
            (
                'Google グループに参加する',
                'スマートフォンのPlay ストアで使っているGoogle アカウントを'
                '使ってください。ボタンをタップして、グループに参加します。',
                'Google グループに参加',
            ),
            (
                'テスターになる',
                '同じGoogle アカウントでログインしたまま招待ページを開き、'
                'テスターになるためのボタンをタップしてください。',
                'テストへの招待を開く',
            ),
            (
                'Google PlayからSeedをインストールする',
                'ほかのアプリと同じようにSeedをインストールできます。**参加が反映される'
                'まで10〜15分ほどかかり**、その間Google Playには「見つかりません」と'
                '表示されます。故障ではないので、少し待ってからもう一度お試しください。',
                'Google PlayからSeedをインストール',
            ),
        ],
        'ios_title': 'iPhoneの場合',
        'ios_steps': [
            (
                'TestFlightをインストールする',
                'TestFlightは、App Storeで公開される前のアプリを試すための'
                'Appleの無料アプリです。',
                'App StoreでTestFlightを入手',
            ),
            (
                '招待リンクを開く',
                'iPhoneでリンクを開き、TestFlightで招待を受け入れてから'
                'インストールしてください。',
                'Seedの招待を開く',
            ),
        ],
        'faq_title': 'よくある質問',
        'faq': [
            (
                'なぜGoogle グループを使うのですか？',
                'Google Playでは、Google グループを通じてテスターを招待できます。'
                'グループに参加するだけでよいので、誰かにメールアドレスを送る'
                '必要はありません。',
            ),
            (
                '参加したことは、誰から見えますか？',
                'ほかのメンバーには見えません。グループのオーナーである開発者だけが'
                'メンバーのメールアドレスを確認できます。このアドレスはテストの'
                '運営にのみ使用し、ほかの人と共有することはありません。',
            ),
            (
                '安全ですか？完成していますか？',
                'はい、安全です。Seedはほかのアプリと同じように、Google Play'
                'またはTestFlightからインストールします。このテストにはSeedの'
                '{privacy}が適用され、{delete}はいつでも削除できます。まだ完成は'
                'していませんが、だからこそ皆さんの力が必要です。いただいた'
                'ご意見が、公開前の最後の仕上げに活かされます。',
            ),
            (
                'Seedはいつ公開されますか？',
                '公開日はまだ決まっていません。Androidでは、その前にひとつ条件が'
                'あります。Googleのルールでは、新しいアプリを公開するには、'
                '12人以上のテスターが14日間続けてテストに参加している必要が'
                'あります。今いちばん必要なのがAndroidのテスターなのはそのためで、'
                '14日間参加してくださるテスターが増えるほど、公開が近づきます。',
            ),
            (
                'iPhoneでのテストも役に立ちますか？',
                'はい。Appleには「テスター12人」のような条件がないため、iPhone'
                'でのテストはAndroidの公開条件の人数には含まれませんが、いただく'
                'ご意見は同じくらい役に立ちます。',
            ),
            (
                'AuroraやAPKでSeedをインストールしました。数に入りますか？',
                'いいえ。数に入るのは、Google Playからテストに参加したGoogle '
                'アカウントだけです。お手数ですが、上の手順でも参加してください。'
                'APKをインストール済みの場合は、先にアンインストールしてから'
                'Google PlayでSeedをインストールしてください。',
            ),
        ],
        'privacy': 'プライバシーポリシー',
        'delete': 'アカウントとデータ',
        'contact': 'バグや分かりにくい画面、おかしな数字を見つけたら、アプリの'
        '「プロフ」>「設定」>「フィードバックを送る」のフォームから、または'
        '{email}宛てのメールでお知らせください。ご協力、本当にありがとう'
        'ございます。',
    },
    'es': {
        'lead': 'Seed es una aplicación gratuita para crear hábitos sostenibles '
        'en el día a día. Registra lo que ya haces, o lo que quieres hacer más: '
        'ir en tren en vez de en coche, una cena sin carne, tender la ropa. '
        'Cada acción suma puntos según una estimación del CO2 que ahorra, y '
        'tu mascota crece contigo.',
        'about': 'Las estimaciones se basan en investigaciones publicadas y '
        'datos oficiales, con las fuentes citadas en la aplicación, y las '
        'acciones están vinculadas a los Objetivos de Desarrollo Sostenible de '
        'la ONU. Hay desafíos diarios y más largos, un Eco-Dex de datos que '
        'desbloqueas a medida que registras acciones, un par de juegos de '
        'preguntas y calculadoras para comparar trayectos, comidas y '
        'electrodomésticos.',
        'why': 'Seed es el proyecto personal de un solo desarrollador, Miles, '
        'hecho con pasión. No tiene costes ocultos ni venta de datos: solo '
        'divulgación científica de la buena, hecha para disfrutar. Ahora mismo '
        'necesita ayuda para encontrar errores y mejorar la usabilidad: qué resulta '
        'confuso o no funciona, si algún número o traducción parece incorrecto '
        'y si de verdad te anima a seguir registrando acciones.',
        'agree_title': 'A qué te comprometes',
        'agree': [
            'Unirte lleva unos 2 minutos.',
            'En Android, mantener Seed instalada durante 14 días. No hace falta '
            'usarla a diario.',
            'Crear una cuenta. Puedes eliminarla, junto con tus datos, desde la '
            'propia aplicación cuando quieras.',
            'Es gratis, sin anuncios y sin pagos.',
            'No recibirás correos del grupo, ni spam.',
            'Las actualizaciones llegan solas a través de Google Play o '
            'TestFlight.',
            'Pasados los 14 días, puedes salir cuando quieras.',
        ],
        'android_title': 'En Android',
        'steps': [
            (
                'Únete al grupo de Google',
                'Usa la cuenta de Google que usas en la Play Store de tu móvil. '
                'Toca el botón y únete al grupo.',
                'Unirse al grupo de Google',
            ),
            (
                'Hazte tester',
                'Abre la invitación con la misma cuenta de Google y toca el '
                'botón para hacerte tester.',
                'Abrir la invitación',
            ),
            (
                'Instala Seed desde Google Play',
                'Instala Seed como cualquier otra aplicación. **Google Play puede '
                'tardar de 10 a 15 minutos en añadirte** y, mientras tanto, dirá '
                'que no encuentra la aplicación. Es normal: espera un poco y '
                'vuelve a intentarlo.',
                'Instalar Seed desde Google Play',
            ),
        ],
        'ios_title': 'En iPhone',
        'ios_steps': [
            (
                'Instala TestFlight',
                'TestFlight es la aplicación gratuita de Apple para probar '
                'aplicaciones antes de que lleguen a la App Store.',
                'Descargar TestFlight en la App Store',
            ),
            (
                'Abre el enlace de invitación',
                'Abre el enlace en tu iPhone, acepta la invitación en TestFlight '
                'y después instala Seed.',
                'Abrir la invitación de Seed',
            ),
        ],
        'faq_title': 'Preguntas frecuentes',
        'faq': [
            (
                '¿Por qué Grupos de Google?',
                'Google Play permite invitar a testers a través de un grupo de '
                'Google. Basta con unirte al grupo, así que no tienes que enviar '
                'tu dirección de correo a nadie.',
            ),
            (
                '¿Quién puede ver que me he unido?',
                'Los demás miembros, no. Solo el desarrollador, como propietario '
                'del grupo, puede ver las direcciones de correo de los miembros. '
                'Se usan únicamente para gestionar esta prueba y nunca se '
                'comparten.',
            ),
            (
                '¿Es segura? ¿Está terminada?',
                'Sí, es segura. Seed se instala desde Google Play o TestFlight '
                'como cualquier otra aplicación, se aplica la {privacy} de Seed '
                'y puedes {delete} en cualquier momento. Aún no está terminada '
                'del todo, y ahí es donde entras tú: tus comentarios dan forma '
                'a los últimos retoques antes del lanzamiento.',
            ),
            (
                '¿Cuándo se publicará Seed?',
                'Todavía no hay fecha. En Android hay antes un obstáculo: '
                'Google no permite publicar una aplicación nueva hasta que al '
                'menos 12 testers hayan permanecido en la prueba durante 14 '
                'días seguidos. Por eso ahora mismo hacen más falta testers en '
                'Android: cada tester que se queda los 14 días acerca el '
                'lanzamiento.',
            ),
            (
                '¿Sirve también probarla en iPhone?',
                'Sí. Apple no exige 12 testers, así que los testers de iPhone no '
                'cuentan para el lanzamiento en Android, pero tus comentarios son '
                'igual de útiles.',
            ),
            (
                'He instalado Seed con Aurora o con un APK. ¿Cuenta?',
                'No. Google solo contabiliza las cuentas de Google que se hayan '
                'unido a '
                'la prueba a través de Google Play, así que sigue también los '
                'pasos de arriba. Si ya tienes instalado el APK, desinstálalo '
                'antes de instalar Seed desde Google Play.',
            ),
        ],
        'privacy': 'Política de privacidad',
        'delete': 'eliminar tu cuenta y tus datos',
        'contact': '¿Has encontrado un error, una pantalla confusa o un número '
        'que no cuadra? Usa el formulario de la aplicación en «Perfil > Ajustes '
        '> Enviar comentarios» o escribe a {email}. ¡Muchas gracias por tu '
        'ayuda!',
    },
}


def linked(text: str, links: dict[str, str]) -> str:
    out = html.escape(text)
    for key, anchor in links.items():
        out = out.replace(f'{{{key}}}', anchor)
    return out


def bold(escaped: str) -> str:
    return re.sub(r'\*\*(.+?)\*\*', r'<strong>\1</strong>', escaped)


def beta_steps(steps: list[tuple[str, str, str]], urls: tuple[str, ...]) -> str:
    if len(steps) != len(urls):
        raise ValueError(f'{len(steps)} steps for {len(urls)} URLs')
    items = ''.join(
        f'<li><h3>{html.escape(title)}</h3><p>{bold(html.escape(body))}</p>'
        f'<a class="btn" href="{html.escape(url)}">{html.escape(label)}</a>'
        '</li>'
        for (title, body, label), url in zip(steps, urls)
    )
    return f'<ol class="steps" role="list">{items}</ol>'


def beta_meta(title: str, description: str) -> str:
    tags = {
        'og:type': 'website',
        'og:url': f'{SITE_URL}/beta',
        'og:title': title,
        'og:description': description,
        # A JPEG copy of the hero: some link previews may not read WebP.
        'og:image': f'{SITE_URL}/images/seed-preview.jpg',
        'og:image:width': '1400',
        'og:image:height': '744',
        'og:image:alt': BETA_IMAGE_ALT['en'],
    }
    return ''.join(
        f'<meta property="{key}" content="{html.escape(value)}">\n'
        for key, value in tags.items()
    ) + '<meta name="twitter:card" content="summary_large_image">\n'


def beta_page(email: str) -> str:
    android_urls = (BETA_GROUP_URL, BETA_OPT_IN_URL, BETA_STORE_URL)
    ios_urls = (TESTFLIGHT_APP_URL, TESTFLIGHT_INVITE_URL)
    by_lang = {}
    for lang in LANGS:
        t = BETA_TEXT[lang]
        links = {
            'email': f'<a href="mailto:{email}">{email}</a>',
            'privacy': f'<a href="/privacy">{html.escape(t["privacy"])}</a>',
            'delete': f'<a href="/delete-account">{html.escape(t["delete"])}</a>',
        }
        agree = ''.join(f'<li>{html.escape(a)}</li>' for a in t['agree'])
        faq = ''.join(
            f'<h3>{html.escape(q)}</h3><p>{linked(a, links)}</p>'
            for q, a in t['faq']
        )
        by_lang[lang] = (
            f'<p class="lead">{html.escape(t["lead"])}</p>'
            f'<p>{html.escape(t["about"])}</p>'
            f'<p>{html.escape(t["why"])}</p>'
            f'<div class="agree"><h2>{html.escape(t["agree_title"])}</h2>'
            f'<ul>{agree}</ul></div>'
            f'<h2>{html.escape(t["android_title"])}</h2>'
            f'{beta_steps(t["steps"], android_urls)}'
            f'<h2>{html.escape(t["ios_title"])}</h2>'
            f'{beta_steps(t["ios_steps"], ios_urls)}'
            f'<h2>{html.escape(t["faq_title"])}</h2>{faq}'
            f'<p>{linked(t["contact"], links)}</p>'
        )
    title = {
        'en': 'Help test Seed',
        'ja': 'Seedのテストにご協力ください',
        'es': 'Ayuda a probar Seed',
    }
    description = (
        'Help Seed launch. Join the test on Android or iPhone in '
        'about 2 minutes: free, no ads, no payment.'
    )
    return page(
        title,
        by_lang,
        email,
        description=description,
        hero=BETA_HERO,
        head=beta_meta(title['en'], description),
        pill=False,
    )


def main() -> None:
    consts, lists = parse_dart()
    email = consts['_contactEmail']
    OUT.mkdir(exist_ok=True)
    (OUT / 'lang.js').write_text(LANG_JS, encoding='utf-8')
    pages = {
        'privacy': legal_page(
            arb_text('privacyPolicyTitle'), lists, 'privacy', email
        ),
        'terms': legal_page(arb_text('termsOfServiceTitle'), lists, 'terms', email),
        'delete-account': delete_page(email),
        'beta': beta_page(email),
        'index': index_page(email),
        '404': not_found_page(email),
    }
    # Fact text would pull thousands of kanji into every page's font.
    subset_source = ''.join(pages.values()) + '‘’“”–—…' + ''.join(
        str(v) for k, v in globals().items() if k.startswith('SOURCES_')
    )
    pages['sources'] = sources_page(email)
    pages['calculator-sources'] = calculator_sources_page(email)
    for name, text in pages.items():
        (OUT / f'{name}.html').write_text(text, encoding='utf-8')
    if FONT_DIR.exists():
        subset_fonts(subset_source)
    else:
        print(f'fonts: skipped, {FONT_DIR} not found')
    for name, sections in lists.items():
        print(f'{name}: {len(sections)} sections')


if __name__ == '__main__':
    main()
