"""Conservative page-level scoring. Inspect non-empty deviations manually."""
import argparse
import csv
import json
import re
from collections import Counter
from pathlib import Path

GOLD = json.loads(Path(__file__).with_name('gold.json').read_text())
MODES = ['pdf', 'print', 'printBad', 'ink', 'inkBad']
FIELDS = {'height':'Höhe', 'width':'Breite', 'length':'Länge', 'returnTime':'Rückgabe',
          'returnPlace':'Rückgabeort', 'deposit':'Kaution', 'mileage':'Freikilometer',
          'fuel':'Tankregel', 'breakdown':'Pannenhilfe'}


def normal(field, text):
    s = ' '.join(text.lower().split())
    if field == 'breakdown':
        return re.sub(r'[ ()-]', '', s)
    if field == 'deposit':
        swiss = re.fullmatch(r"chf *(\d{1,3}['’ ]?\d{3}|\d{2,5})(?:[.][–—-]+)?",s)
        if swiss:
            return re.sub(r"\D","",swiss[1]) + ' chf'
        m = re.fullmatch(r'(€|eur|euro)?\s*(\d(?:[., ]?\d{3})|\d{3,4})(?:[.,](?:00|--?))?\s*(€|eur|euro)?', s)
        if m and bool(m[1]) != bool(m[3]):
            return re.sub(r'\D', '', m[2]) + ' eur'
    if field == 'returnTime':
        s = re.sub(r'(\d{2})[-./](\d{2})[-./](20\d{2})', r'\1.\2.\3', s)
        s = re.sub(r'(\d{2})[h:](\d{2})', r'\1:\2', s)
        s = re.sub(r'\s*(?:uhr|uur)\.?$', '', s)
    if field == 'mileage':
        # The original shorthand in gold.json omitted the midweek qualifier.
        # The form explicitly applies the second allowance to both periods.
        if s == '1500 km/week + 600 km/weekend':
            return '1500km/week+600km/weekend-or-midweek'
        if re.fullmatch(r'1500 kilometer per weekverhuur, 600 *km voor weekend of midweek',s):
            return '1500km/week+600km/weekend-or-midweek'
        s = re.sub(r'\s+per\s+', '/', s).replace('kilometer','km')
    if field in ('height','length','width','mileage'):
        s = s.replace(' ','')
    if field == 'fuel' and s == 'bringt es vollgetankt zurück':
        return 'voll zurück'
    return s


def evaluate(folder, gold=GOLD):
    for mode in MODES:
        for key,(number,name,language,fields) in gold.items():
            stem = 'info' if key == 'mobi' and mode == 'pdf' else key
            filename = stem+'-'+mode+('.pdf' if mode == 'pdf' else '.jpg')+'.json'
            data = json.loads((folder/filename).read_text())
            page = number if mode == 'pdf' else 1
            if 'error' in data or len(data['text']) < page:
                raise RuntimeError(filename)
            options = [x for x in data['items'] if x['page'] == page]
            for field in list(fields) + sorted({x['key'] for x in options} - fields.keys()):
                entries = [x for x in options if x['key'] == field]
                target = fields.get(field,'')
                values = [x['value'] for x in entries]
                status = 'zusätzlich' if field not in fields else 'fehlt'
                if values and target:
                    status = 'richtig' if len(values) == 1 and normal(field,values[0]) == normal(field,target) else 'abweichend'
                yield dict(mode=mode, form=key, provider=name, language=language, page=number, field=FIELDS[field],
                           expected=target, actual=' | '.join(values), status=status,
                           ml=any(x.get('ml') for x in entries), crop=any(x.get('crop') for x in entries))


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('folder', type=Path, nargs='?', default=Path('.build/scanner/logs'))
    parser.add_argument('--csv', type=Path)
    parser.add_argument('--additional',action='store_true')
    args = parser.parse_args()
    gold = json.loads((Path(__file__).parent/'additional/gold.json').read_text()) if args.additional else GOLD
    rows = list(evaluate(args.folder,gold))
    for mode in MODES:
        chosen = [r for r in rows if r['mode']==mode]
        print(mode, dict(Counter(r['status'] for r in chosen)))
        for r in chosen:
            if r['status'] in ['abweichend','zusätzlich']:
                print(r['provider'],r['field'],r['expected'],'->',r['actual'])
    if args.csv:
        with args.csv.open('w',encoding='utf-8-sig',newline='') as stream:
            writer = csv.DictWriter(stream,fieldnames=rows[0],delimiter=';')
            writer.writeheader()
            writer.writerows(rows)
