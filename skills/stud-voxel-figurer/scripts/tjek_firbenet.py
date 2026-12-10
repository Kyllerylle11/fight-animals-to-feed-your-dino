"""Visuelt tjek af en FIRBENET figur (Forben/Bagben-led): skærmbilleder fra 5 vinkler + led-test.
Brug:  python3 tjek.py <figur>.html <ud-mappe> [--three-lokalt <sti til node_modules/three>]
Kræver playwright (pip install playwright && python3 -m playwright install chromium).
Uden net til jsdelivr: installer three lokalt (npm i three@0.170.0) og giv stien med --three-lokalt."""
import asyncio, math, os, sys, json, pathlib
from playwright.async_api import async_playwright

STILLINGER = {   # firbenet: led-navn: [grader om z (op/ned), grader om y (til siden)]
    'loeb': {'Hals': [10, 0], 'Hoved': [-10, 8], 'Kaebe': [-28, 0], 'Hale1': [6, 18], 'Hale2': [6, 20], 'Hale3': [8, 25],
             'ForbenV': [30, 0], 'ForskinnebenV': [-35, 0], 'ForpoteV': [20, 0], 'ForbenH': [-25, 0], 'ForskinnebenH': [15, 0],
             'BagbenV': [-25, 0], 'BagskinnebenV': [20, 0], 'BagbenH': [30, 0], 'BagskinnebenH': [-35, 0], 'BagpoteH': [20, 0]},
    'drej': {'Hals': [-12, -18], 'Hoved': [-15, -15], 'Kaebe': [-20, 0], 'Hale1': [-8, -20], 'Hale2': [-8, -22], 'Hale3': [-10, -25],
             'ForbenV': [-30, 0], 'ForskinnebenV': [40, 0], 'BagbenH': [-30, 0], 'BagskinnebenH': [40, 0]}}
VINKLER = [('skraa', 55, .3, 58), ('side', 0, .12, 58), ('forfra', 90, .12, 56), ('bag', -140, .4, 60), ('naer', 70, .2, 30)]

async def main(html, ud, three):
    os.makedirs(ud, exist_ok=True)
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path=os.environ.get('CHROME_PATH') or None, args=['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'])
        pg = await b.new_page(viewport={'width': 900, 'height': 700})
        if three:
            nm = pathlib.Path(three)
            async def route(r): await r.fulfill(path=str(nm / r.request.url.split('three@0.170.0/')[1]), content_type='application/javascript')
            await pg.route('https://cdn.jsdelivr.net/**', route)
        fejl = []; pg.on('pageerror', lambda e: fejl.append(str(e)))
        await pg.goto(pathlib.Path(html).resolve().as_uri()); await pg.wait_for_function('window.__ready===true', timeout=60000)
        await pg.wait_for_timeout(1200); await pg.add_style_tag(content='.panel{display:none}')
        for navn, az, el, d in VINKLER:
            await pg.evaluate(f'window.__setView({math.radians(az)},{el},{d})'); await pg.wait_for_timeout(500)
            await pg.screenshot(path=os.path.join(ud, f'vinkel_{navn}.png'))
        for st, ang in STILLINGER.items():
            await pg.evaluate(f'window.__pose({json.dumps(ang)})')
            for navn, az, el, d in VINKLER[:2] + VINKLER[4:]:
                await pg.evaluate(f'window.__setView({math.radians(az)},{el},{d})'); await pg.wait_for_timeout(500)
                await pg.screenshot(path=os.path.join(ud, f'led_{st}_{navn}.png'))
        await pg.evaluate('window.__pose({})')
        await b.close()
    print('fejl på siden:', fejl or 'ingen', '| billeder i', ud)

if __name__ == '__main__':
    a = sys.argv[1:]; three = None
    if '--three-lokalt' in a: i = a.index('--three-lokalt'); three = a[i + 1]; del a[i:i + 2]
    asyncio.run(main(a[0], a[1], three))
