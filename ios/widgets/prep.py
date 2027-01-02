"""Picks cards for the widgets and makes a blank copy (no name, no text)."""
import json, os, random, sys
from PIL import Image, ImageDraw
web, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
files = json.load(open(f'{web}/campaign-files.json'))
era = files['data/era-cards.json']
era = json.loads(era) if isinstance(era, str) else era
era = era if isinstance(era, list) else next(v for v in era.values() if isinstance(v, list))
content = json.load(open(f'{web}/content.json'))
def find(o):
    if isinstance(o, dict):
        if isinstance(o.get('46986414'), list) and str(o['46986414'][0]) in ('Common', 'Rare', 'Super Rare', 'Ultra Rare'):
            return o
        o = list(o.values())
    for v in o if isinstance(o, list) else []:
        hit = find(v)
        if hit:
            return hit
rare = find(content)
rank = {'Common': 0, 'Rare': 1, 'Super Rare': 2, 'Ultra Rare': 3}
random.seed(1)
pool, count = [], {}
for c in random.sample(era, len(era)):
    i, t = c.get('id'), c.get('type', '')
    src = f'{web}/assets/cards/{i}.jpg'
    if str(i) not in rare or not os.path.exists(src):
        continue
    r = rank.get(rare[str(i)][0], 4)
    if count.get(r, 0) >= 40:
        continue
    count[r] = count.get(r, 0) + 1
    im = Image.open(src).convert('RGB').resize((288, 420))
    im.resize((216, 315)).save(f'{out}/{i}.jpg', quality=82)
    d = ImageDraw.Draw(im)
    for box, probe in (((15, 14, 244, 43), (13, 28)), ((19, 315, 269, 397), (22, 318))):
        d.rectangle(box, fill=im.getpixel(probe))
    im.resize((216, 315)).save(f'{out}/{i}b.jpg', quality=82)
    pool.append({'id': i, 'n': c['name'], 'k': 1 if 'Spell' in t else 2 if 'Trap' in t else 0, 'r': r})
json.dump(pool, open(f'{out}/cards.json', 'w'))
print('cards', len(pool), count)

# duelist faces, named by character number
faces = 0
for n, ch in enumerate(content['characters']):
    name = ch.get('sprite', '')
    hit = next((p for p in (f'{web}/assets/{d}/{name}' for d in ('characters', 'sprites', 'duelists', '')) if name and os.path.isfile(p)), None)
    if hit:
        im = Image.open(hit).convert('RGBA'); im.thumbnail((110, 150)); im.save(f'{out}/s{n}.png'); faces += 1
print('faces', faces)
