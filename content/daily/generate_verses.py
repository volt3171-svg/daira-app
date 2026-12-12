"""Build the asset from the original Tanzil UTF-8 download and metadata XML.
Run from the project root: python3 content/daily/generate_verses.py TEXT XML
Sources: https://tanzil.net/download/ and https://tanzil.net/docs/quran_metadata
Only complete, unchanged source lines are used. See assets/tanzil-license.txt.
"""
import json, re, sys, unicodedata, xml.etree.ElementTree as ET
from pathlib import Path

verses = {}
for line in Path(sys.argv[1]).read_text(encoding='utf-8').splitlines():
    bits = line.split('|', 2)
    if len(bits) == 3 and all(x.isascii() and x.isdecimal() for x in bits[:2]):
        verses[tuple(map(int, bits[:2]))] = bits[2]
assert len(verses) == 6236
names = {int(row.attrib['index']): row.attrib['name'] for row in ET.parse(sys.argv[2]).findall('./suras/sura')}
assert len(names) == 114
refs = Path('content/daily/verse-refs.txt').read_text().split()

def key(text):
    return ''.join(c for c in unicodedata.normalize('NFKD', text) if unicodedata.category(c).startswith('L') and c != '\u0640').replace('ٱ', 'ا')

rows, seen = [], set()
for item in refs:
    surah, spans = item.split(':')
    for span in spans.split(','):
        ends = span.split('-')
        for verse in range(int(ends[0]), int(ends[-1])+1):
            s = int(surah)
            text = verses[s, verse]
            normalized = key(text)
            if normalized in seen:
                continue
            seen.add(normalized)
            rows.append({'text':text, 'surah':names[s], 'surah_number':s, 'verse':verse})
assert len(rows) >= 300 and len({(r['surah_number'],r['verse']) for r in rows}) == len(rows)
assert all(r['text'] == verses[r['surah_number'],r['verse']] for r in rows)
Path('assets/daily_messages.json').write_text(json.dumps(rows, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')
print(f'{len(rows)} exact complete verses, unique after normalization')
