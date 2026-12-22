"""Check that every eco fact, action and Eco-Dex quote is verbatim in its source.

Reads the local copies listed in the SeedResources source archive. A quote
may join several excerpts with ' ... '; each excerpt must appear on its own.
Spacing is ignored, because PDF text layers split and join words.
Covers sourceQuote (for sourceUrl) and each additionalSources entry of a fact,
and each sources entry of an action.
An Eco-Dex sourceQuote is checked against sourceQuoteUrl when the entry has
one, because the open copy of a source can have another URL.
The --calc mode checks the sources of the calculator files the same way.
An excerpt may also be one table row with its cells joined by ' | ', '^'
or ','. It passes when its cells equal cells of one row, in the same order.
A match does not start or end inside a number like 12,500 or 2.5.
Known limits: a cut can still pass at a decimal comma, a minus sign, a
fraction, the end of "12" in "12 500" or inside a word. Only actions have a
minimum excerpt length. Digits that the copy splits beside a lone digit
("12 9") match as one number, and a note names the excerpt.

Usage:
  python scripts/check_fact_quotes.py [--archive DIR]
  python scripts/check_fact_quotes.py --calc [NAME ...]  # calculator files
  python scripts/check_fact_quotes.py --grep DAY_OR_URL TERM
  python scripts/check_fact_quotes.py --save URL   # archive a new fact source
  python scripts/check_fact_quotes.py --save URL --action-source
  python scripts/check_fact_quotes.py --memo       # facts only: quote_memo.csv
"""
import argparse
import csv
import hashlib
import json
import re
import subprocess
import sys
import tempfile
import unicodedata
import zipfile
from xml.etree import ElementTree
from datetime import datetime, timezone
from functools import lru_cache
from pathlib import Path
from urllib.parse import urlparse

import openpyxl
from bs4 import BeautifulSoup

ROOT = Path(__file__).resolve().parents[1]
FACTS = ROOT / 'data/app/eco_facts.json'
ACTIONS = ROOT / 'data/seed/co2_actions_database.json'
DEX = FACTS.with_name('eco_dex_entries.json')
SDG_FIGURES = FACTS.parents[1] / 'reference/sdg_goal_description_sources.json'
CALC_FILES = {'transport_modes': 'modes', 'energy_behaviors': 'behaviors',
              'food_items': 'items', 'impact_equivalencies': None}
TABLE_SEPARATORS = '|^,'
DEFAULT_ARCHIVE = Path.home() / 'GitRepos/SeedResources/Sources'
FACTS_SAVE = ('data/app/eco_facts.json', 'eco_facts/_added')
ACTIONS_SAVE = ('data/seed/co2_actions_database.json', 'actions/_added')
# Smaller responses are bot checks or redirect stubs, not documents.
MIN_DOCUMENT_BYTES = 2000
INDEX_FIELDS = ['url', 'status', 'file', 'content_type', 'bytes', 'sha256',
                'fetched_utc', 'used_by']
EXCERPT_JOIN = ' ... '
# Facts still hold shorter excerpts, so only actions enforce this.
MIN_ACTION_EXCERPT_CHARS = 20
MEMO_FILE = 'quote_memo.csv'
MEMO_FIELDS = ['day', 'source', 'url', 'file', 'page', 'excerpt']
TYPOGRAPHY = str.maketrans('‘’“”–— ',
                           "''\"\"-- ")


def norm(text):
    # Without the mark, NFKC turns 10⁶ into 106.
    text = re.sub(r'(?<=\d)(?=[⁰¹²³⁴-⁹])', '^', text)
    text = unicodedata.normalize('NFKC', text).translate(TYPOGRAPHY)
    return re.sub(r'\s+', ' ', text).strip()


def squash(text):
    # The mark keeps two numbers apart when the spaces go.
    text = re.sub(r'(?<=\d) (?=\d)|(?<=\d[.,]) (?=\d)', '\x01', norm(text))
    return text.replace(' ', '')


@lru_cache(maxsize=None)
def excerpt_pattern(excerpt):
    part = squash(excerpt)
    before = after = ''
    if part[:1].isdigit():
        before = r'(?<!\d)(?<!\d\.)'
        if re.match(r'\d{3}(?!\d)', part):
            before += r'(?<!\d[,\x01])'
    if part[-1:].isdigit():
        after = r'(?!\.?\d)(?!,\d{3}(?!\d))'
    # A copy can print 129 as "12 9", so a gap beside a lone digit is allowed.
    gap = r'(?:(?<!\d\d)\x01|\x01(?!\d\d))?'
    body = re.sub(r'(?<=\d)(?=\d)', lambda _: gap, re.escape(part))
    return re.compile(before + body + after)


def contains(text, excerpt):
    """True when squashed text holds the excerpt and no number is cut."""
    pattern = excerpt_pattern(excerpt)
    match = pattern.pattern and pattern.search(text)
    if not match:
        return False
    if match[0] != squash(excerpt):
        print(f'note: the copy splits a number, check by eye: {excerpt[:80]!r}')
    return True


def load_index(archive):
    with open(archive / 'index.csv', encoding='utf-8') as f:
        rows = [r for r in csv.DictReader(f)
                if r['file'] and r['status'] != 'stub']
    # A raw Wayback copy (id_) also stands for the page that readers open.
    return {
        u: r for r in rows for u in (r['url'].replace('id_/', '/', 1), r['url'])
    }


def pdf_raw(path, *flags):
    return subprocess.run(['pdftotext', *(flags or ['-layout']), str(path), '-'],
                          capture_output=True, text=True, check=True).stdout


def pdf_clean(raw):
    # Rejoin words that the PDF layout hyphenated across lines.
    return norm(re.sub(r'-\n\s*(?![\s\d])', '', raw))


def xlsx_text(path):
    book = openpyxl.load_workbook(path, read_only=True, data_only=True)
    return tuple(norm(' | '.join(str(cell) for cell in row if cell is not None))
                 for sheet in book.worksheets
                 for row in sheet.iter_rows(values_only=True))


ODS = '{urn:oasis:names:tc:opendocument:xmlns:table:1.0}'


def ods_text(path):
    with zipfile.ZipFile(path) as book:
        root = ElementTree.fromstring(book.read('content.xml'))
    return tuple(norm(' | '.join(text for cell in row.iter(f'{ODS}table-cell')
                                 if (text := ' '.join(cell.itertext()).strip())))
                 for row in root.iter(f'{ODS}table-row'))


@lru_cache(maxsize=None)
def source_texts(path):
    """Return separate extractions. An excerpt must match inside one."""
    if path.suffix == '.pdf':
        # Layout mode interleaves columns, reading order splits tables.
        return tuple(pdf_clean(pdf_raw(path, *flags))
                     for flags in ((), ('-nopgbrk',)))
    if path.suffix in ('.xlsx', '.xlsm'):
        return xlsx_text(path)
    if path.suffix == '.ods':
        return ods_text(path)
    if is_html(path):
        return (source_text(path),)
    # A raw line keeps a CSV row whole, the cell text keeps a cell whole.
    raw = path.read_text(encoding='utf-8', errors='replace')
    return (source_text(path), *map(norm, raw.splitlines()))


def source_text(path):
    if path.suffix == '.pdf':
        # Reading order rejoins a sentence the layout mode splits across columns.
        return pdf_clean(pdf_raw(path)) + ' ' + pdf_clean(pdf_raw(path, '-nopgbrk'))
    if path.suffix in ('.xlsx', '.xls', '.csv', '.zip'):
        # NUL survives squash, so a text match stays inside one cell.
        return '\0'.join(norm(v) for row in table_rows(path) for v in row)
    if not is_html(path):
        return norm(path.read_text(encoding='utf-8', errors='replace'))
    soup = BeautifulSoup(path.read_bytes(), 'html.parser')
    for tag in soup(['script', 'style', 'noscript']):
        tag.decompose()
    return norm(soup.get_text(' '))


def is_html(path):
    if path.suffix in ('.html', '.htm', '.xml'):
        return True
    with open(path, 'rb') as f:
        return f.read(64).lstrip().lower().startswith(b'<!doctype html')


def zip_text(path):
    with zipfile.ZipFile(path) as z:
        return '\n'.join(z.read(n).decode('latin-1') for n in z.namelist())


def cell(value):
    if isinstance(value, float):
        return format(value, '.15g')
    return '' if value is None else str(value)


def table_rows(path):
    """Return the cells of each row of a copy, with each sheet name as a row."""
    if path.suffix == '.xlsx':
        import openpyxl
        book = openpyxl.load_workbook(path, read_only=True, data_only=True)
        return [row for sheet in book for row in [[sheet.title]] + [
            [cell(v) for v in r] for r in sheet.iter_rows(values_only=True)]]
    if path.suffix == '.xls':
        import xlrd
        book = xlrd.open_workbook(path)
        return [row for sheet in book.sheets() for row in [[sheet.name]] + [
            [cell(v) for v in sheet.row_values(i)] for i in range(sheet.nrows)]]
    if path.suffix == '.csv':
        with open(path, encoding='utf-8-sig', errors='replace', newline='') as f:
            return list(csv.reader(f))
    if path.suffix == '.zip':
        return [[field.strip('~') for field in line.split('^')]
                for line in zip_text(path).splitlines()]
    if is_html(path):
        soup = BeautifulSoup(path.read_bytes(), 'html.parser')
        return [[e.get_text(' ')
                 for e in r.find_all(['td', 'th', 'ent'], recursive=False)]
                for r in soup.find_all(['tr', 'row'])]
    return []


def row_match(excerpt, rows):
    """True when the excerpt's cells equal cells of one row, in row order.

    rows holds one list of squashed cells per row of the copy.
    """
    sep = next((s for s in TABLE_SEPARATORS if s in excerpt), None)
    if not sep:
        return False
    parts = next(csv.reader([excerpt])) if sep == ',' else excerpt.split(sep)
    cells = [cell for c in parts if (cell := squash(c.strip(' ~')))]
    return len(cells) > 1 and any(
        all(cell in rest for cell in cells) for rest in map(iter, rows))


def pdf_page(pages, excerpt):
    for number, page in enumerate(pages, 1):
        if contains(page, excerpt):
            return str(number)
    for number, pair in enumerate(zip(pages, pages[1:]), 1):
        if contains(''.join(pair), excerpt):
            return f'{number}-{number + 1}'
    return '?'


def citations(fact):
    if fact.get('sourceQuote'):
        yield fact['sourceEn'], fact['sourceUrl'], fact['sourceQuote']
    for extra in fact.get('additionalSources', []):
        yield extra['name'], extra['url'], extra['quote']


def no_text_note(path):
    if path.suffix != '.pdf' or len(source_text(path)) >= MIN_DOCUMENT_BYTES:
        return ''
    return ' (the PDF has almost no text, it can be a scan: check it by eye)'


def verify(cited, index, archive, min_chars=1):
    """Check (label, url, quote) triples. Return (quotes, no copy, not found)."""
    quotes = missing_copy = failures = 0
    for label, url, quote in cited:
        quotes += 1
        row = index.get(url)
        if not row:
            missing_copy += 1
            print(f'{label}: no local copy of {url}')
            continue
        path = archive / row['file']
        texts = [squash(t) for t in source_texts(path)]
        for excerpt in quote.split(EXCERPT_JOIN):
            whole_row = ',' in excerpt and squash(excerpt) in texts
            if len(norm(excerpt)) < min_chars and not whole_row:
                failures += 1
                print(f'{label}: excerpt under {min_chars} characters: {excerpt!r}')
            elif not any(contains(t, excerpt) for t in texts):
                failures += 1
                print(f'{label}: not in {url}: {excerpt[:80]!r}'
                      f'{no_text_note(path)}')
    return quotes, missing_copy, failures


def check(facts, index, archive):
    unquoted = sum(not f.get('sourceQuote') for f in facts)
    cited = [(f'day {f["dayOfYear"]}', url, quote)
             for f in facts for _, url, quote in citations(f)]
    _, missing_copy, failures = verify(cited, index, archive)
    print(f'{len(facts)} facts, {unquoted} without a sourceQuote, '
          f'{missing_copy} quotes without a local copy, '
          f'{failures} excerpts not found')
    return failures == 0 and missing_copy == 0 and not unquoted


def check_actions(actions, index, archive):
    unquoted = [a['action_id'] for a in actions
                if not any(s.get('quote') for s in a['sources'])]
    for action_id in unquoted:
        print(f'action {action_id}: no quote')
    cited = [(f'action {a["action_id"]}', s['url'], s['quote'])
             for a in actions for s in a['sources']]
    quotes, missing_copy, failures = verify(cited, index, archive,
                                            MIN_ACTION_EXCERPT_CHARS)
    print(f'{len(actions)} actions, {len(unquoted)} without a quote, '
          f'{quotes} quotes, {missing_copy} quotes without a local copy, '
          f'{failures} excerpts not found')
    return failures == 0 and missing_copy == 0 and not unquoted


def check_dex(entries, index, archive):
    failures = missing_copy = 0
    unquoted = [e['id'] for e in entries if not e.get('sourceQuote')]
    for entry in entries:
        if entry['id'] in unquoted:
            continue
        url = entry.get('sourceQuoteUrl', entry['sourceUrl'])
        row = index.get(url)
        if not row:
            missing_copy += 1
            print(f'{entry["id"]}: no local copy of {url}')
            continue
        if not entry.get('sourceAccessed'):
            failures += 1
            print(f'{entry["id"]}: sourceQuote without sourceAccessed')
        text = squash(source_text(archive / row['file']))
        for excerpt in entry['sourceQuote'].split(EXCERPT_JOIN):
            if not contains(text, excerpt):
                failures += 1
                print(f'{entry["id"]}: not in {url}: {excerpt[:80]!r}')
    print(f'{len(entries)} Eco-Dex entries, {len(unquoted)} without a '
          f'sourceQuote ({", ".join(unquoted)}), '
          f'{missing_copy} quotes without a local copy, '
          f'{failures} excerpts not found or undated')
    return failures == 0 and missing_copy == 0 and not unquoted


def check_calc(name, index, archive):
    data = json.loads(FACTS.with_name(f'{name}.json').read_text(encoding='utf-8'))
    texts, tables = {}, {}
    found = table_found = failures = missing_copy = 0
    items = data[CALC_FILES[name]] if CALC_FILES[name] else data
    for item in items:
        label = item.get('id') or item['type']
        if not item.get('sources'):
            print(f'{label}: no sources')
        for source in item.get('sources', []):
            url = source['url']
            row = index.get(url)
            if not row:
                missing_copy += 1
                print(f'{label}: no local copy of {url}')
                continue
            path = archive / row['file']
            if path not in texts:
                texts[path] = squash(source_text(path))
            for excerpt in source['quote'].split(EXCERPT_JOIN):
                if contains(texts[path], excerpt):
                    found += 1
                    continue
                if path not in tables:
                    tables[path] = [[squash(v) for v in r]
                                    for r in table_rows(path)]
                if row_match(excerpt, tables[path]):
                    table_found += 1
                else:
                    failures += 1
                    print(f'{label}: not in {url}: {excerpt[:80]!r}'
                          f'{no_text_note(path)}')
    print(f'{name}: {found} excerpts found, {table_found} table rows matched '
          f'cell by cell, {failures} excerpts not found, '
          f'{missing_copy} quotes without a local copy')
    return failures == 0 and missing_copy == 0


def check_sdg(index, archive):
    figures = json.loads(SDG_FIGURES.read_text(encoding='utf-8'))['figures']
    failures = 0
    for figure in figures:
        label = f'goal {figure["goal"]} {figure["figureEn"]!r}'
        urls = [figure.get(k) for k in ('quoteUrl', 'archiveUrl', 'url')]
        row = next((index[u] for u in urls if u in index), None)
        if not row or not figure.get('accessed'):
            failures += 1
            print(f'{label}: no local copy or no accessed date')
            continue
        path = archive / row['file']
        text = squash(source_text(path))
        rows = [[squash(v) for v in r] for r in table_rows(path)]
        for excerpt in figure['quote'].split(EXCERPT_JOIN):
            if not contains(text, excerpt) and not row_match(excerpt, rows):
                failures += 1
                print(f'{label}: not in {row["url"]}: {excerpt[:80]!r}')
    print(f'{len(figures)} SDG figures, {failures} excerpts not found, '
          'without a local copy or undated')
    return failures == 0


def memo(facts, index, archive):
    """Write the internal record of where each excerpt is on disk."""
    rows = []
    for fact in facts:
        for name, url, quote in citations(fact):
            path = archive / index[url]['file']
            is_pdf = path.suffix == '.pdf'
            pages = [squash(pdf_clean(p)) for p in pdf_raw(path).split('\f')] \
                if is_pdf else []
            for excerpt in quote.split(EXCERPT_JOIN):
                rows.append({
                    'day': fact['dayOfYear'], 'source': name, 'url': url,
                    'file': str(path),
                    'page': pdf_page(pages, excerpt) if is_pdf else '',
                    'excerpt': excerpt,
                })
    with open(archive / MEMO_FILE, 'w', encoding='utf-8', newline='') as f:
        writer = csv.DictWriter(f, MEMO_FIELDS)
        writer.writeheader()
        writer.writerows(rows)
    print(f'wrote {archive / MEMO_FILE} ({len(rows)} excerpts)')


def grep(facts, index, archive, target, term):
    url = target
    if target.isdigit():
        url = next(f for f in facts if f['dayOfYear'] == int(target))['sourceUrl']
    text = '\n'.join(source_texts(archive / index[url]['file']))
    for m in re.finditer(re.escape(norm(term)), text, re.IGNORECASE):
        print('...' + text[max(0, m.start() - 300):m.end() + 300] + '...\n')


def save(index, archive, url, used_by, added_dir):
    if url in index:
        print(f'already archived: {index[url]["file"]}')
        return
    with tempfile.NamedTemporaryFile() as tmp:
        code, _, ctype = subprocess.run(
            ['curl', '-sSL', '--max-time', '60', '-o', tmp.name,
             '-w', '%{http_code} %{content_type}', url],
            capture_output=True, text=True, check=True).stdout.partition(' ')
        body = Path(tmp.name).read_bytes()
    if not code.startswith('2') or len(body) < MIN_DOCUMENT_BYTES:
        sys.exit(f'not saved: HTTP {code}, {len(body)} bytes')
    ext = '.pdf' if body[:4] == b'%PDF' else '.html'
    parsed = urlparse(url)
    slug = re.sub(r'[^A-Za-z0-9]+', '-', parsed.path + parsed.query).strip('-')
    host = parsed.hostname.removeprefix('www.').replace('.', '-')
    digest = hashlib.sha256(url.encode()).hexdigest()[:8]
    rel = f'{added_dir}/{host}__{slug[:60] or "index"}_{digest}{ext}'
    (archive / rel).parent.mkdir(parents=True, exist_ok=True)
    (archive / rel).write_bytes(body)
    with open(archive / 'index.csv', 'a', encoding='utf-8', newline='') as f:
        csv.DictWriter(f, INDEX_FIELDS).writerow({
            'url': url, 'status': 'ok', 'file': rel,
            'content_type': ctype.split(';')[0], 'bytes': len(body),
            'sha256': hashlib.sha256(body).hexdigest(),
            'fetched_utc': datetime.now(timezone.utc).isoformat(timespec='seconds'),
            'used_by': used_by,
        })
    print(f'saved {rel} ({len(body)} bytes); check it is the real document')


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--archive', type=Path, default=DEFAULT_ARCHIVE)
    parser.add_argument('--grep', nargs=2, metavar=('DAY_OR_URL', 'TERM'))
    parser.add_argument('--save', metavar='URL')
    parser.add_argument('--action-source', action='store_true',
                        help='with --save: archive under actions/_added')
    parser.add_argument('--memo', action='store_true')
    parser.add_argument('--calc', nargs='*', choices=CALC_FILES)
    args = parser.parse_args()
    facts = json.loads(FACTS.read_text(encoding='utf-8'))
    index = load_index(args.archive)
    if args.grep:
        grep(facts, index, args.archive, *args.grep)
    elif args.save:
        save(index, args.archive, args.save,
             *(ACTIONS_SAVE if args.action_source else FACTS_SAVE))
    elif args.memo:
        memo(facts, index, args.archive)
    elif args.calc is not None:
        names = args.calc or CALC_FILES
        ok = all([check_calc(name, index, args.archive) for name in names])
        sys.exit(0 if ok else 1)
    else:
        actions = json.loads(ACTIONS.read_text(encoding='utf-8'))['actions']
        entries = json.loads(DEX.read_text(encoding='utf-8'))['entries']
        ok = check(facts, index, args.archive)
        ok = check_actions(actions, index, args.archive) and ok
        ok = check_dex(entries, index, args.archive) and ok
        ok = check_sdg(index, args.archive) and ok
        sys.exit(0 if ok else 1)


if __name__ == '__main__':
    main()
