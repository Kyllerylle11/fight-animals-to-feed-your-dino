"""Tilføjer animations-knapper (Stå, Gå, Løb, Bid, Klo-slag, Brøl) til viseren for TOBENEDE figurer (theropoder).
Brug:  python3 animationer_tobenet.py <figur>.html [flere.html ...]   (kør efter eksport)
Led-navne som i skabelonen: Krop, Hals, Hoved, Kaebe, Hale1-4, LaarV/H, SkinnebenV/H, FodV/H, OverarmV/H, UnderarmV/H."""
import sys
KNAPPER = '''  <div class="row" role="group" aria-label="Animation">
    <button data-anim="staa" aria-pressed="true">Stå</button>
    <button data-anim="gaa" aria-pressed="false">Gå</button>
    <button data-anim="loeb" aria-pressed="false">Løb</button>
    <button data-anim="bid" aria-pressed="false">Bid</button>
    <button data-anim="klo" aria-pressed="false">Klo-slag</button>
    <button data-anim="broel" aria-pressed="false">Brøl</button>
  </div>
  <div class="stats" id="stats"></div>'''
JS = r'''
// ---------- animationer for tobenede dinoer (kun rotation af led + lidt krop-hop) ----------
const D = Math.PI/180; let ANIM = 'staa'; const t0 = performance.now();
const rod = segNodes['Krop']; const rodY = rod ? rod.position.y : 0, rodX = rod ? rod.position.x : 0;
const H = (MODEL.size && MODEL.size[1]) || 40;
function rot(n, z, y=0, x=0){ const nd = segNodes[n]; if (nd) nd.rotation.set(x*D, y*D, z*D); }
function hale(a, b, sek, f){ rot('Hale1', a, Math.sin(sek*f)*b); rot('Hale2', a*.6, Math.sin(sek*f-.6)*b*1.3); rot('Hale3', a*.4, Math.sin(sek*f-1.2)*b*1.6); rot('Hale4', a*.3, Math.sin(sek*f-1.8)*b*2); }
function ben(f, sving, knae){
  for (const [S, off] of [['V',0],['H',Math.PI]]) { const s = Math.sin(f+off), loft = Math.max(0, Math.cos(f+off));
    rot('Laar'+S, sving*s); rot('Skinneben'+S, -knae*loft); rot('Fod'+S, -sving*.6*s + knae*.4*loft); }
}
function animer(sek){
  if (!rod) return;
  for (const n in segNodes) segNodes[n].rotation.set(0,0,0);
  rod.position.set(rodX, rodY, 0);
  const A = ANIM;
  if (A==='staa'){ const b = Math.sin(sek*1.6);
    rod.position.y = rodY + b*H*.006; rot('Hals', b*2); rot('Hoved', Math.sin(sek*.8)*3, Math.sin(sek*.5)*7);
    rot('OverarmV', b*4); rot('OverarmH', -b*4); hale(0, 5, sek, 1.1); }
  if (A==='gaa' || A==='loeb'){ const L = A==='loeb', f = sek*(L?8:4);
    ben(f, L?38:24, L?55:30);
    rod.position.y = rodY + (Math.abs(Math.cos(f))*(L?.04:.015) - (L?.03:.0))*H; rot('Krop', (L?-8:-2) + Math.sin(f*2)*(L?2:1));
    rot('Hals', (L?6:0) + Math.sin(f*2+.5)*(L?4:2)); rot('Hoved', (L?2:0)+Math.sin(f*2+1)*(L?3:2), Math.sin(f)*3);
    rot('OverarmV', Math.sin(f)*(L?15:8)); rot('OverarmH', -Math.sin(f)*(L?15:8)); rot('UnderarmV', L?-25:-10); rot('UnderarmH', L?-25:-10);
    hale(L?8:2, L?6:9, f, 1); }
  if (A==='bid'){ const p = (sek % 1.2)/1.2, ud = p<.35 ? p/.35 : p<.5 ? 1 : 1-(p-.5)/.5, aaben = p<.3 ? p/.3 : p<.4 ? 1-(p-.3)/.1 : 0;
    rot('Krop', -6*ud); rot('Hals', -10*ud); rot('Hoved', 6*ud - 4*aaben); rot('Kaebe', -32*aaben); rod.position.x = rodX + ud*H*.06;
    rot('LaarV', 14*ud); rot('SkinnebenV', -10*ud); rot('LaarH', -12*ud); hale(10*ud, 4, sek, 5); }
  if (A==='klo'){ const p = (sek % 1.4)/1.4, op = p<.35 ? p/.35 : p<.5 ? 1-(p-.35)/.15*2 : p<.7 ? -1 : -1+(p-.7)/.3;
    rot('Krop', -4 - 4*Math.max(0,-op)); rot('OverarmV', 60*op); rot('UnderarmV', 20*op - 10); rot('OverarmH', 50*op*.8); rot('UnderarmH', 20*op - 10);
    rot('Hals', 4*op); rot('Hoved', 3*op); rot('Kaebe', -12*Math.max(0, op)); hale(4, 5, sek, 3); }
  if (A==='broel'){ const p = (sek % 2.4)/2.4, op = p<.25 ? p/.25 : p<.75 ? 1 : 1-(p-.75)/.25, ryst = (p>.25&&p<.75) ? Math.sin(sek*40)*2.5 : 0;
    rot('Krop', 8*op); rot('Hals', 14*op); rot('Hoved', 8*op + ryst, ryst); rot('Kaebe', -38*op);
    rot('OverarmV', 25*op); rot('OverarmH', 25*op); rot('LaarV', -6*op); rot('LaarH', -6*op); rot('SkinnebenV', 6*op); rot('SkinnebenH', 6*op);
    rod.position.y = rodY + op*H*.01; hale(-6*op, 6*op, sek, 5); }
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
    open(p, 'w', encoding='utf-8').write(s); print('ok', p)
