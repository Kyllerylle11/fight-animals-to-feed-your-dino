"""Shop-/index-billede af en figur: PNG med gennemsigtig baggrund, skråt forfra, beskåret og kvadratisk.
Brug:  python3 shopbillede.py <figur>.html <ud>.png [--str 512] [--three-lokalt <node_modules/three>]
Kræver playwright (se tjek.py). Billedet kan uploades til Roblox og bruges i ImageLabel (shop, index, æg-odds)."""
import asyncio, os, sys, pathlib, io
from playwright.async_api import async_playwright
from PIL import Image

async def main(html, ud, str_, three):
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path=os.environ.get('CHROME_PATH') or None,
                                    args=['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'])
        pg = await b.new_page(viewport={'width': 1200, 'height': 1200})
        if three:
            nm = pathlib.Path(three)
            async def route(r): await r.fulfill(path=str(nm / r.request.url.split('three@0.170.0/')[1]), content_type='application/javascript')
            await pg.route('https://cdn.jsdelivr.net/**', route)
        await pg.goto(pathlib.Path(html).resolve().as_uri()); await pg.wait_for_function('window.__ready===true', timeout=60000)
        await pg.add_style_tag(content='.panel{display:none} html,body{background:transparent!important}')
        await pg.evaluate('window.__shop()'); await pg.wait_for_timeout(900)
        png = await pg.screenshot(omit_background=True)
        await b.close()
    im = Image.open(io.BytesIO(png)).convert('RGBA')
    bbox = im.getchannel('A').point(lambda a: 255 if a > 8 else 0).getbbox()
    im = im.crop(bbox)
    side = int(max(im.size) * 1.08)
    sq = Image.new('RGBA', (side, side), (0, 0, 0, 0)); sq.paste(im, ((side - im.width) // 2, (side - im.height) // 2))
    sq.resize((str_, str_), Image.LANCZOS).save(ud)
    print('gemt', ud, f'{str_}x{str_}')

if __name__ == '__main__':
    a = sys.argv[1:]; three = None; s = 512
    if '--three-lokalt' in a: i = a.index('--three-lokalt'); three = a[i + 1]; del a[i:i + 2]
    if '--str' in a: i = a.index('--str'); s = int(a[i + 1]); del a[i:i + 2]
    asyncio.run(main(a[0], a[1], s, three))
