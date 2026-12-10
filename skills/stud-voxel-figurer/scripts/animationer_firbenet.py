"""Tilføjer animations-knapper (Stå, Gå, Løb, Hornstød, Brøl) til viseren for FIRBENEDE figurer.
Brug:  python3 animationer_firbenet.py <figur>.html [flere.html ...]   (kør efter eksport)
Led-navne: Krop, Hals, Hoved, Kaebe, Hale1-3, ForbenV/H, ForskinnebenV/H, ForpoteV/H, BagbenV/H, BagskinnebenV/H, BagpoteV/H."""
import sys
KNAPPER = '''  <div class="row" role="group" aria-label="Animation">
    <button data-anim="staa" aria-pressed="true">Stå</button>
    <button data-anim="gaa" aria-pressed="false">Gå</button>
    <button data-anim="loeb" aria-pressed="false">Løb</button>
    <button data-anim="stod" aria-pressed="false">Hornstød</button>
    <button data-anim="broel" aria-pressed="false">Brøl</button>
  </div>
  <div class="stats" id="stats"></div>'''
JS = r'''
// ---------- animationer (kun rotation af led + lidt krop-hop) ----------
const D = Math.PI/180; let ANIM = 'staa'; const t0 = performance.now();
const rod = segNodes['Krop']; const rodY = rod ? rod.position.y : 0, rodX = rod ? rod.position.x : 0;
const H = (MODEL.size && MODEL.size[1]) || 40;
function rot(n, z, y=0){ const nd = segNodes[n]; if (nd) nd.rotation.set(0, y*D, z*D); }
function ben(fase, sving, knae){   // diagonal gang: ForV+BagH sammen, ForH+BagV sammen
  for (const side of ['V','H']) for (const [pre, b, off] of [['For','Forben',0], ['Bag','Bagben',Math.PI]]) {
    const f = fase + off + (side==='H' ? Math.PI : 0), s = Math.sin(f), loft = Math.max(0, Math.cos(f));
    rot(b+side, sving*s); rot(pre+'skinneben'+side, -knae*loft*(pre==='For'?1:-1)); rot(pre+'pote'+side, -sving*.5*s);
  }
}
function animer(sek){
  if (!rod) return;
  for (const n in segNodes) segNodes[n].rotation.set(0,0,0);
  rod.position.set(rodX, rodY, 0);
  const A = ANIM;
  if (A==='staa'){ const b = Math.sin(sek*1.6);
    rod.position.y = rodY + b*H*.006; rot('Hals', b*2); rot('Hoved', Math.sin(sek*.8)*3, Math.sin(sek*.5)*6);
    rot('Hale1', 0, Math.sin(sek*1.1)*6); rot('Hale2', 0, Math.sin(sek*1.1-.6)*8); rot('Hale3', 0, Math.sin(sek*1.1-1.2)*10); }
  if (A==='gaa' || A==='loeb'){ const L = A==='loeb', w = L ? 9 : 4.2, f = sek*w;
    ben(f, L?32:20, L?45:28);
    rod.position.y = rodY + Math.abs(Math.cos(f))*H*(L?.035:.012); rot('Krop', Math.sin(f*2)*(L?3:1.2));
    rot('Hals', Math.sin(f*2+.5)*(L?5:2)); rot('Hoved', (L?-6:0)+Math.sin(f*2+1)*(L?4:2), Math.sin(f)*(L?2:4));
    rot('Hale1', L?6:0, Math.sin(f)*(L?6:8)); rot('Hale2', L?4:0, Math.sin(f-.6)*(L?8:10)); rot('Hale3', L?4:0, Math.sin(f-1.2)*(L?10:12)); }
  if (A==='stod'){ const p = (sek % 1.8)/1.8;   // sænk hovedet, stød frem, træk tilbage
    const ned = p<.45 ? p/.45 : p<.6 ? 1 : 1-(p-.6)/.4, frem = p<.45 ? -p/.45*.6 : p<.6 ? -.6+((p-.45)/.15)*1.6 : 1-(p-.6)/.4;
    rot('Hals', -14*ned); rot('Hoved', -22*ned); rod.position.x = rodX + frem*H*.06;
    rot('Krop', -3*ned); 
    rot('ForbenV', -8*ned); rot('ForbenH', -8*ned); rot('BagbenV', 10*ned); rot('BagbenH', 10*ned);
    rot('ForskinnebenV', 10*ned); rot('ForskinnebenH', 10*ned); rot('BagskinnebenV', -12*ned); rot('BagskinnebenH', -12*ned);
    rot('Hale1', 8*ned, Math.sin(sek*6)*4); rot('Hale2', 4*ned); }
  if (A==='broel'){ const p = (sek % 2.4)/2.4, op = p<.25 ? p/.25 : p<.75 ? 1 : 1-(p-.75)/.25, ryst = (p>.25&&p<.75) ? Math.sin(sek*40)*2.5 : 0;
    rot('Hals', 9*op); rot('Hoved', 5*op + ryst, ryst); rot('Kaebe', -32*op); rot('Krop', 4*op);
    rot('ForbenV', -6*op); rot('ForbenH', -6*op); rod.position.y = rodY + op*H*.02;
    rot('Hale1', -6*op, Math.sin(sek*5)*5*op); rot('Hale2', -4*op); }
}
document.querySelectorAll('[data-anim]').forEach(b => b.addEventListener('click', () => {
  ANIM = b.dataset.anim; document.querySelectorAll('[data-anim]').forEach(x => x.setAttribute('aria-pressed', String(x===b)));
}));
'''
for p in sys.argv[1:]:
    s = open(p, encoding='utf-8').read()
    if 'data-anim' in s: continue
    s = s.replace('  <div class="stats" id="stats"></div>', KNAPPER, 1)
    old = "renderer.setAnimationLoop(() => { controls.update(); renderer.render(scene, camera); });"
    assert old in s
    s = s.replace(old, JS + "renderer.setAnimationLoop(() => { if (!window.__stop) animer((performance.now()-t0)/1000); controls.update(); renderer.render(scene, camera); });", 1)
    s = s.replace("window.__pose = (angles) => {", "window.__pose = (angles) => { window.__stop = true;", 1)
    open(p, 'w', encoding='utf-8').write(s)
    print('ok', p)
