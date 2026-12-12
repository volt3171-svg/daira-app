"""Build assets/daily_messages.json from the measured Quran pool.

Input : /tmp/all-fit.json - every verse of the Tanzil Uthmani text with the
        number of rendered lines at the Home verse width on a 360dp screen
        (produced by test/verse_pool_measure_test.dart, real TextPainter).
        /tmp/tanzil-daira.txt - the original Tanzil UTF-8 download.
        content/daily/fragments-excluded.txt - verses a human judged to be
        mid-sentence fragments that do not read on their own.
Output: assets/daily_messages.json - verses that fit in at most two lines,
        de-duplicated by normalised text, in mushaf order.

Every kept verse is re-checked character for character against the source file.
Run from the project root: python3 content/daily/build_pool.py
"""
import json, unicodedata
from pathlib import Path

MEASURE = Path('/tmp/all-fit.json')
SOURCE = Path('/tmp/tanzil-daira.txt')
EXCLUDED = Path('content/daily/fragments-excluded.txt')
OUT = Path('assets/daily_messages.json')
MAX_LINES = 2

verses = {}
for line in SOURCE.read_text(encoding='utf-8').splitlines():
    bits = line.split('|', 2)
    if len(bits) == 3 and bits[0].isascii() and bits[0].isdecimal() and bits[1].isascii() and bits[1].isdecimal():
        verses[(int(bits[0]), int(bits[1]))] = bits[2]
assert len(verses) == 6236, len(verses)

import re
excluded = {
    (int(m.group(1)), int(m.group(2)))
    for m in re.finditer(r'^(\d+):(\d+)$', EXCLUDED.read_text(encoding='utf-8'), re.M)
}
measured = json.loads(MEASURE.read_text(encoding='utf-8'))
assert len(measured) == 6236, len(measured)

def key(text):
    return ''.join(
        c for c in unicodedata.normalize('NFKD', text)
        if unicodedata.category(c).startswith('L') and c != '\u0640'
    ).replace('ٱ', 'ا')

rows, seen = [], set()
dropped_long = dropped_fragment = dropped_repeat = 0
for item in measured:
    ref = (item['surah_number'], item['verse'])
    if item['lines'] > MAX_LINES:
        dropped_long += 1
        continue
    if ref in excluded:
        dropped_fragment += 1
        continue
    text = verses[ref]
    assert text == item['text'], ref
    if key(text) in seen:
        dropped_repeat += 1
        continue
    seen.add(key(text))
    rows.append({
        'text': text,
        'surah': item['surah'],
        'surah_number': ref[0],
        'verse': ref[1],
    })

assert len(excluded) == dropped_fragment, (len(excluded), dropped_fragment)
assert len(rows) >= 1000, len(rows)
assert all(r['text'] == verses[(r['surah_number'], r['verse'])] for r in rows)
assert len({(r['surah_number'], r['verse']) for r in rows}) == len(rows)
OUT.write_text(json.dumps(rows, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
print(f'kept {len(rows)} | dropped: {dropped_long} over {MAX_LINES} lines, '
      f'{dropped_fragment} fragments, {dropped_repeat} repeats')
