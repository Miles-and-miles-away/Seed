#!/usr/bin/env python3
"""Self-check for the table-row matcher of check_fact_quotes.py.

    python scripts/test_check_fact_quotes.py
"""
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import check_fact_quotes as c  # noqa: E402

ROWS = [{c.squash(v) for v in row} for row in [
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

with tempfile.TemporaryDirectory() as tmp:
    table = Path(tmp) / 't.csv'
    table.write_text('Beef,99.48\nLamb,"Dinde, viande, crue"\n', encoding='utf-8')
    text = c.squash(c.source_text(table))
    rows = [{c.squash(v) for v in row} for row in c.table_rows(table)]
    nested = Path(tmp) / 'n.html'
    nested.write_text('<table><tr><td><table><tr><td>Lamb</td><td>24</td></tr>'
                      '<tr><td>Beef</td><td>99</td></tr></table></td></tr></table>',
                      encoding='utf-8')
    nested_rows = [{c.squash(v) for v in row} for row in c.table_rows(nested)]
# A text match must not cross cells or rows, or cut a cell.
assert c.squash('99.48') in text
assert c.squash('99.48 Lamb') not in text
assert c.squash('Beef,99.4') not in text
assert c.row_match('Lamb,"Dinde, viande, crue"', rows)
# Cells of two nested rows.
assert c.row_match('Lamb | 24', nested_rows)
assert not c.row_match('Lamb | 99', nested_rows)
print('ok')
