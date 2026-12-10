"""Billeder af et props-sæt: oversigt, spillerens øjne, ét billede pr. prop (512x512, gennemsigtig baggrund) og et ark.
Brug:  python3 billeder.py <saet>.html <ud-mappe> [--three-lokalt <node_modules/three>] [--chrome <sti til chrome>]
Kræver playwright (pip install playwright && python3 -m playwright install chromium) – eller giv en eksisterende Chrome med --chrome.
Uden net til jsdelivr: npm i three@0.170.0 og giv stien med --three-lokalt.
Billederne bruges til at SE props med øjnene (tjek) og lægges på lærredet i Claude Design."""
import asyncio, sys, os, pathlib, io
from playwright.async_api import async_playwright
from PIL import Image

ARGS = ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist']

async def main(html, ud, three, chrome):
    os.makedirs(ud, exist_ok=True)
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path=chrome or os.environ.get('CHROME_PATH') or None, args=ARGS)
        pg = await b.new_page(viewport={'width': 1400, 'height': 900})
        if three:
            nm = pathlib.Path(three)
            async def route(r): await r.fulfill(path=str(nm / r.request.url.split('three@0.170.0/')[1]), content_type='application/javascript')
            await pg.route('https://cdn.jsdelivr.net/**', route)
        fejl = []; pg.on('pageerror', lambda e: fejl.append(str(e)))
        await pg.goto(pathlib.Path(html).resolve().as_uri()); await pg.wait_for_function('window.__ready===true', timeout=60000)
        await pg.wait_for_timeout(1500)
        navne = await pg.evaluate('window.__navne')
        for v in ['alle', 'spiller']:
            await pg.evaluate(f'window.__view({v!r})'); await pg.wait_for_timeout(700)
            await pg.screenshot(path=os.path.join(ud, f'oversigt_{v}.png'))
        await pg.add_style_tag(content='.panel{display:none} html,body{background:transparent!important}')
        await pg.set_viewport_size({'width': 1000, 'height': 1000})
        for n in navne:
            await pg.evaluate(f'window.__enkelt({n!r})'); await pg.wait_for_timeout(700)
            im = Image.open(io.BytesIO(await pg.screenshot(omit_background=True))).convert('RGBA')
            im = im.crop(im.getchannel('A').point(lambda a: 255 if a > 8 else 0).getbbox())
            side = int(max(im.size) * 1.1); sq = Image.new('RGBA', (side, side)); sq.paste(im, ((side - im.width) // 2, (side - im.height) // 2))
            sq.resize((512, 512), Image.LANCZOS).save(os.path.join(ud, f'{n}.png'))
        await b.close()
    # ark: alle props på én himmelblå plade (til at kigge på i chatten)
    kol = 4; rk = (len(navne) + kol - 1) // kol
    ark = Image.new('RGBA', (kol * 256, rk * 256), (143, 208, 255, 255))
    for i, n in enumerate(navne):
        ark.alpha_composite(Image.open(os.path.join(ud, f'{n}.png')).convert('RGBA').resize((256, 256)), ((i % kol) * 256, (i // kol) * 256))
    ark.save(os.path.join(ud, 'ark.png'))
    print('fejl på siden:', fejl or 'ingen', '| billeder i', ud)

if __name__ == '__main__':
    a = sys.argv[1:]; three = chrome = None
    if '--three-lokalt' in a: i = a.index('--three-lokalt'); three = a[i + 1]; del a[i:i + 2]
    if '--chrome' in a: i = a.index('--chrome'); chrome = a[i + 1]; del a[i:i + 2]
    asyncio.run(main(a[0], a[1], three, chrome))
