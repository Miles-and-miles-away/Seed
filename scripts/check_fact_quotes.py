"""Check that every eco fact quote is verbatim in its archived source.

Reads the local copies listed in the SeedResources source archive. A quote
may join several excerpts with ' ... '; each excerpt must appear on its own.
Spacing is ignored, because PDF text layers split and join words.
Covers sourceQuote (for sourceUrl) and each additionalSources entry.

Usage:
  python scripts/check_fact_quotes.py [--archive DIR]
  python scripts/check_fact_quotes.py --grep DAY_OR_URL TERM
  python scripts/check_fact_quotes.py --save URL   # archive a new source
  python scripts/check_fact_quotes.py --memo       # write quote_memo.csv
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
from datetime import datetime, timezone
from pathlib import Path
from urllib.parse import urlparse

from bs4 import BeautifulSoup

FACTS = Path(__file__).resolve().parents[1] / 'data/app/eco_facts.json'
DEFAULT_ARCHIVE = Path.home() / 'GitRepos/SeedResources/Sources'
ADDED_DIR = 'eco_facts/_added'
# Smaller responses are bot checks or redirect stubs, not documents.
MIN_DOCUMENT_BYTES = 2000
INDEX_FIELDS = ['url', 'status', 'file', 'content_type', 'bytes', 'sha256',
                'fetched_utc', 'used_by']
EXCERPT_JOIN = ' ... '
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


def pdf_raw(path):
    return subprocess.run(['pdftotext', '-layout', str(path), '-'],
                          capture_output=True, text=True, check=True).stdout


def pdf_clean(raw):
    # Rejoin words that the PDF layout hyphenated across lines.
    return norm(re.sub(r'-\n\s*', '', raw))


def source_text(path):
    if path.suffix == '.pdf':
        return pdf_clean(pdf_raw(path))
    soup = BeautifulSoup(path.read_bytes(), 'html.parser')
    for tag in soup(['script', 'style', 'noscript']):
        tag.decompose()
    return norm(soup.get_text(' '))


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


def check(facts, index, archive):
    failures = missing_copy = unquoted = 0
    for fact in facts:
        day = fact['dayOfYear']
        if not fact.get('sourceQuote'):
            unquoted += 1
        for _, url, quote in citations(fact):
            row = index.get(url)
            if not row:
                missing_copy += 1
                print(f'day {day}: no local copy of {url}')
                continue
            text = squash(source_text(archive / row['file']))
            for excerpt in quote.split(EXCERPT_JOIN):
                if squash(excerpt) not in text:
                    failures += 1
                    print(f'day {day}: not in {url}: {excerpt[:80]!r}')
    print(f'{len(facts)} facts, {unquoted} without a sourceQuote, '
          f'{missing_copy} quotes without a local copy, '
          f'{failures} excerpts not found')
    return failures == 0 and missing_copy == 0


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
    text = source_text(archive / index[url]['file'])
    for m in re.finditer(re.escape(norm(term)), text, re.IGNORECASE):
        print('...' + text[max(0, m.start() - 300):m.end() + 300] + '...\n')


def save(index, archive, url):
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
    rel = f'{ADDED_DIR}/{host}__{slug[:60] or "index"}_{digest}{ext}'
    (archive / rel).parent.mkdir(parents=True, exist_ok=True)
    (archive / rel).write_bytes(body)
    with open(archive / 'index.csv', 'a', encoding='utf-8', newline='') as f:
        csv.DictWriter(f, INDEX_FIELDS).writerow({
            'url': url, 'status': 'ok', 'file': rel,
            'content_type': ctype.split(';')[0], 'bytes': len(body),
            'sha256': hashlib.sha256(body).hexdigest(),
            'fetched_utc': datetime.now(timezone.utc).isoformat(timespec='seconds'),
            'used_by': 'data/app/eco_facts.json',
        })
    print(f'saved {rel} ({len(body)} bytes); check it is the real document')


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--archive', type=Path, default=DEFAULT_ARCHIVE)
    parser.add_argument('--grep', nargs=2, metavar=('DAY_OR_URL', 'TERM'))
    parser.add_argument('--save', metavar='URL')
    parser.add_argument('--memo', action='store_true')
    args = parser.parse_args()
    facts = json.loads(FACTS.read_text(encoding='utf-8'))
    index = load_index(args.archive)
    if args.grep:
        grep(facts, index, args.archive, *args.grep)
    elif args.save:
        save(index, args.archive, args.save)
    elif args.memo:
        memo(facts, index, args.archive)
    else:
        sys.exit(0 if check(facts, index, args.archive) else 1)


if __name__ == '__main__':
    main()
