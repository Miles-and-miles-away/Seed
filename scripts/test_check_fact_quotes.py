#!/usr/bin/env python3
"""Self-check for the matching and the pass or fail result of check_fact_quotes.py.

    python scripts/test_check_fact_quotes.py
"""
import io
import json
import sys
import tempfile
from contextlib import redirect_stdout
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import check_fact_quotes as c  # noqa: E402

ROWS = [[c.squash(v) for v in row] for row in [
    ['Passenger vehicles', 'Motorbike', 'Average', 'km', 'kg CO2e', '0.11367'],
    ['01036', '0100', 'Cheese, ricotta, whole milk'],
    ['Onions & Leeks', '29', '14', '12'],
]]

assert c.cell(0.11367000000000001) == '0.11367'
assert c.cell(248.0) == '248'
assert c.cell(None) == ''
assert c.row_match('Passenger vehicles | Motorbike | km | 0.11367', ROWS)
assert c.row_match('~01036~^~0100~^~Cheese, ricotta, whole milk~', ROWS)
assert c.row_match('Onions & Leeks,29,14', ROWS)
# Cells of two rows, a cut cell, a changed value, a single cell.
assert not c.row_match('Motorbike | 0100', ROWS)
assert not c.row_match('Cheese, ricotta | 01036', ROWS)
assert not c.row_match('Motorbike | 0.1137', ROWS)
assert not c.row_match('Motorbike', ROWS)
assert not c.row_match('Motorbike | ', ROWS)
# Cells in another order than the row, and a repeated cell.
assert not c.row_match('Onions & Leeks | 14 | 29', ROWS)
assert not c.row_match('Onions & Leeks | 29 | Onions & Leeks', ROWS)

with tempfile.TemporaryDirectory() as tmp:
    table = Path(tmp) / 't.csv'
    table.write_text('Beef,99.48\nLamb,"Dinde, viande, crue"\n', encoding='utf-8')
    text = c.squash(c.source_text(table))
    rows = [[c.squash(v) for v in row] for row in c.table_rows(table)]
    nested = Path(tmp) / 'n.html'
    nested.write_text('<table><tr><td><table><tr><td>Lamb</td><td>24</td></tr>'
                      '<tr><td>Beef</td><td>99</td></tr></table></td></tr></table>',
                      encoding='utf-8')
    nested_rows = [[c.squash(v) for v in row] for row in c.table_rows(nested)]
# A text match must not cross cells or rows, or cut a cell.
assert c.squash('99.48') in text
assert c.squash('99.48 Lamb') not in text
assert c.squash('Beef,99.4') not in text
assert c.row_match('Lamb,"Dinde, viande, crue"', rows)
# Cells of two nested rows.
assert c.row_match('Lamb | 24', nested_rows)
assert not c.row_match('Lamb | 99', nested_rows)

PAGE = ('Transport can cut 25 % in 2030, at a cost of 2.5 % and 12,500 jobs. '
        'It emits 10⁶ tonnes. Ages 25 10 people. The PDF text has 12 9.92 GW. '
        'It made 12 500 posts by 2030. 40 cities joined.')


def verify(quote, min_chars=1):
    return c.verify([('x', 'u', quote)], INDEX, ARCHIVE, min_chars)[2] == 0


def printed(function, *args):
    with redirect_stdout(io.StringIO()) as out:
        function(*args)
    return out.getvalue()


with tempfile.TemporaryDirectory() as tmp:
    ARCHIVE = Path(tmp)
    INDEX = {'u': {'url': 'u', 'file': 'page.html'}, 'csv': {'file': 'rows.csv'}}
    (ARCHIVE / 'page.html').write_text(
        f'<meta charset="utf-8"><p>{PAGE}</p>', encoding='utf-8')
    (ARCHIVE / 'rows.csv').write_text('Food,Water\nBeef,99.48\nLamb,24\nkm\n',
                                      encoding='utf-8')
    assert verify('Transport can cut 25 % ... It emits 10⁶ tonnes')
    assert verify('129.92 GW')
    # A person must see each match that joins a split number.
    assert 'splits a number' in printed(verify, '129.92 GW')
    assert not printed(verify, '12,500 jobs')
    # A changed word, a cut number, joined numbers and a lost exponent.
    assert not verify('Transport cannot cut 25 %')
    assert not verify('5 % in 2030')
    assert not verify('5 % and 12,500 jobs')
    assert not verify('500 jobs')
    assert not verify('500 posts')
    assert not verify('at a cost of 2.5 % and 12')
    assert not verify('by 2030.40 cities')
    assert not verify('at a cost of 2')
    assert not verify('Ages 2510 people')
    assert not verify('It emits 106 tonnes')
    assert not verify('Transport can cut 25 % ... ')
    assert not verify('at a cost', min_chars=20)
    assert c.verify([('x', 'absent', 'q')], INDEX, ARCHIVE) == (1, 1, 0)

    def verify_csv(quote, min_chars=1):
        return c.verify([('x', 'csv', quote)], INDEX, ARCHIVE, min_chars)[2] == 0

    assert verify_csv('Beef,99.48')
    # A whole row has a meaning of its own, however short it is.
    assert verify_csv('Beef,99.48', min_chars=20)
    assert not verify_csv('Lamb', min_chars=20)
    assert not verify_csv('km', min_chars=20)
    assert not verify_csv('eef,99.48', min_chars=20)
    assert not verify_csv('Beef,99.4')
    assert not verify_csv('Beef,99.48 Lamb,24')

    dex = {'id': 'x', 'sourceUrl': 'u', 'sourceAccessed': '2026-01-01',
           'sourceQuote': '25 % in 2030'}
    assert c.check_dex([dex], INDEX, ARCHIVE)
    assert not c.check_dex([{**dex, 'sourceQuote': ' ... '}], INDEX, ARCHIVE)
    assert not c.check_dex([{**dex, 'sourceQuote': ''}], INDEX, ARCHIVE)
    assert not c.check_dex([{**dex, 'sourceAccessed': ''}], INDEX, ARCHIVE)
    fact = {'dayOfYear': 1, 'sourceEn': 'x', 'sourceUrl': 'u'}
    assert c.check([{**fact, 'sourceQuote': '25 % in 2030'}], INDEX, ARCHIVE)
    assert not c.check([fact], INDEX, ARCHIVE)
    assert not c.check([{**fact, 'sourceUrl': 'absent', 'sourceQuote': 'q'}],
                       INDEX, ARCHIVE)

    def check_action(quote):
        return c.check_actions(
            [{'action_id': 'x', 'sources': [{'url': 'u', 'quote': quote}]}],
            INDEX, ARCHIVE)

    assert check_action('Transport can cut 25 %')
    assert not check_action('at a cost')
    assert not c.check_actions([{'action_id': 'x', 'sources': []}],
                               INDEX, ARCHIVE)

    c.SDG_FIGURES = ARCHIVE / 'figures.json'

    def check_figure(quote):
        c.SDG_FIGURES.write_text(json.dumps({'figures': [
            {'goal': 1, 'figureEn': 'x', 'url': 'u', 'quote': quote,
             'accessed': '2026-01-01'}]}), encoding='utf-8')
        return c.check_sdg(INDEX, ARCHIVE)

    assert check_figure('25 % in 2030')
    assert not check_figure('5 % in 2030')

    c.FACTS = ARCHIVE / 'eco_facts.json'
    CALC = ARCHIVE / 'impact_equivalencies.json'

    def check_equivalency(url, quote):
        CALC.write_text(json.dumps(
            [{'type': 'x', 'sources': [{'url': url, 'quote': quote}]}]),
            encoding='utf-8')
        return c.check_calc('impact_equivalencies', INDEX, ARCHIVE)

    assert check_equivalency('csv', 'Beef | 99.48')
    assert not check_equivalency('csv', '99.48 | Beef')
    assert not check_equivalency('absent', 'Beef | 99.48')
    CALC.write_text('[{"type": "x"}]', encoding='utf-8')
    assert 'x: no sources' in printed(
        c.check_calc, 'impact_equivalencies', INDEX, ARCHIVE)

    (ARCHIVE / 'index.csv').write_text(
        'url,status,file\nu,manual,real.pdf\nu,stub,stub.html\n'
        'w/1id_/p,ok,raw.html\n',
        encoding='utf-8')
    assert c.load_index(ARCHIVE)['u']['file'] == 'real.pdf'
    assert c.load_index(ARCHIVE)['w/1/p']['file'] == 'raw.html'

assert c.pdf_clean('sustain-\nable 10-\n15 %') == 'sustainable 10- 15 %'
PAGES = [c.squash(p) for p in ('A wind', 'farm. It has 12 9.92 GW.')]
assert c.pdf_page(PAGES, '129.92 GW') == '2'
assert c.pdf_page(PAGES, 'wind farm') == '1-2'
assert c.pdf_page(PAGES, 'solar') == '?'
c.source_text = lambda path: ''
assert 'almost no text' in c.no_text_note(Path('scan.pdf'))
assert not c.no_text_note(Path('page.html'))
print('ok')
