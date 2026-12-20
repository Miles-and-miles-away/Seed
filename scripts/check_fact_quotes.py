"""Check that every eco fact and action quote is verbatim in its source.

Reads the local copies listed in the SeedResources source archive. A quote
may join several excerpts with ' ... '; each excerpt must appear on its own.
Spacing is ignored, because PDF text layers split and join words.
Covers sourceQuote (for sourceUrl) and each additionalSources entry of a fact,
and each sources entry of an action.

Usage:
  python scripts/check_fact_quotes.py [--archive DIR]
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
    text = unicodedata.normalize('NFKC', text).translate(TYPOGRAPHY)
    return re.sub(r'\s+', ' ', text).strip()


def squash(text):
    return re.sub(r'\s+', '', norm(text))


def load_index(archive):
    with open(archive / 'index.csv', encoding='utf-8') as f:
        return {r['url']: r for r in csv.DictReader(f) if r['file']}


def pdf_raw(path, layout=True):
    args = ['pdftotext', *(['-layout'] if layout else []), str(path), '-']
    return subprocess.run(args, capture_output=True, text=True, check=True).stdout


def pdf_clean(raw):
    # Rejoin words that the PDF layout hyphenated across lines.
    return norm(re.sub(r'-\n\s*', '', raw))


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
        return tuple(pdf_clean(pdf_raw(path, layout)) for layout in (True, False))
    if path.suffix in ('.xlsx', '.xlsm'):
        return xlsx_text(path)
    if path.suffix == '.ods':
        return ods_text(path)
    soup = BeautifulSoup(path.read_bytes(), 'html.parser')
    for tag in soup(['script', 'style', 'noscript']):
        tag.decompose()
    return (norm(soup.get_text(' ')),)


def pdf_page(pages, excerpt):
    for number, page in enumerate(pages, 1):
        if excerpt in page:
            return str(number)
    for number, pair in enumerate(zip(pages, pages[1:]), 1):
        if excerpt in ''.join(pair):
            return f'{number}-{number + 1}'
    return '?'


def citations(fact):
    if fact.get('sourceQuote'):
        yield fact['sourceEn'], fact['sourceUrl'], fact['sourceQuote']
    for extra in fact.get('additionalSources', []):
        yield extra['name'], extra['url'], extra['quote']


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
        texts = [squash(t) for t in source_texts(archive / row['file'])]
        for excerpt in quote.split(EXCERPT_JOIN):
            if len(norm(excerpt)) < min_chars:
                failures += 1
                print(f'{label}: excerpt under {min_chars} characters: {excerpt!r}')
            elif not any(squash(excerpt) in t for t in texts):
                failures += 1
                print(f'{label}: not in {url}: {excerpt[:80]!r}')
    return quotes, missing_copy, failures


def check(facts, index, archive):
    unquoted = sum(not f.get('sourceQuote') for f in facts)
    cited = [(f'day {f["dayOfYear"]}', url, quote)
             for f in facts for _, url, quote in citations(f)]
    _, missing_copy, failures = verify(cited, index, archive)
    print(f'{len(facts)} facts, {unquoted} without a sourceQuote, '
          f'{missing_copy} quotes without a local copy, '
          f'{failures} excerpts not found')
    return failures == 0 and missing_copy == 0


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
                    'page': pdf_page(pages, squash(excerpt)) if is_pdf else '',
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
    else:
        actions = json.loads(ACTIONS.read_text(encoding='utf-8'))['actions']
        facts_ok = check(facts, index, args.archive)
        actions_ok = check_actions(actions, index, args.archive)
        sys.exit(0 if facts_ok and actions_ok else 1)


if __name__ == '__main__':
    main()
