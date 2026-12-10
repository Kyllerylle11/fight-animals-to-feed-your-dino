"""'Besejr!' i figur-viseren: træf, vaklen, fysisk fald om på siden (ruller over fodkanten), fjeder-led, POFF i blokke,
mønter der lander og ligger, flyver til spilleren og forsvinder, kød der tumler og rejser sig svævende med glød, og LYD.
Kræver at animations-scriptet (tobenet/firbenet) er kørt først.
Brug:  python3 doedsfx.py <koed.json> <sfx-mappe> <art> <figur>.html [flere.html ...]
        <art> = mappenavn under sfx/roars/ (fx triceratops); findes den ikke, bruges "standard".
Tekst i selve spillet er på ENGELSK (POOF!, +1 Rare Meat, Player)."""
import sys, json, base64, os

KNAPPER = '''  <div class="row" role="group" aria-label="Besejr">
    <button id="doed">Besejr!</button>
    <select id="rarity" aria-label="Kødets sjældenhed">
      <option value="almindelig">Almindeligt kød</option><option value="sjaelden" selected>Sjældent kød</option>
      <option value="episk">Episk kød</option><option value="legendarisk">Legendarisk kød</option><option value="secret">Secret-kød</option>
    </select>
  </div>
  <div class="row"><button id="lyd" aria-pressed="true">Lyd</button><button id="spillerknap" aria-pressed="true">Spiller</button><button id="spillerkamera" aria-pressed="false">Spillerens kamera</button></div>
  <div class="stats" id="stats"></div>'''

CSS = '<style>#rarity{font:inherit;font-size:13px;padding:6px 8px;border-radius:8px;border:0;background:#2c3550;color:#fff}</style>\n</head>'

JS = r'''
// ======================= BESEJR: DØD + VFX + LYD + MØNTER + KØD =======================
const KOED = __KOED__;
const LYD_B64 = __LYD__;
const RARITY = { almindelig:{c:'#8fd15e', n:8,  lys:1.2}, sjaelden:{c:'#3aa0ff', n:14, lys:2.2},
                 episk:{c:'#b45cff', n:20, lys:3.0}, legendarisk:{c:'#ffc61f', n:28, lys:3.8}, secret:{c:'#ffffff', n:36, lys:4.5, regnbue:true} };
const U = H / 50, L0 = MODEL.size[0], W0 = MODEL.size[2];
const ss = x => x<=0?0:x>=1?1:x*x*(3-2*x), clamp01 = x => Math.max(0, Math.min(1, x)), lerp = (a,b,x) => a + (b-a)*x;
const FX = new THREE.Group(); scene.add(FX);

// ---------- LYD (WAV syntetiseret i sfx.py, afspilles med WebAudio) ----------
let AC = null, master = null, lydTil = true; const lydBuf = {}, sidstSpillet = {};
async function lydStart(){ if (AC) { if (AC.state === 'suspended') await AC.resume(); return; }
  try { AC = new (window.AudioContext || window.webkitAudioContext)(); master = AC.createGain(); master.gain.value = .75;
    const comp = AC.createDynamicsCompressor(); master.connect(comp); comp.connect(AC.destination);
    await Promise.all(Object.entries(LYD_B64).map(async ([n, b]) => { const bin = Uint8Array.from(atob(b), c => c.charCodeAt(0)); lydBuf[n] = await AC.decodeAudioData(bin.buffer); }));
    window.__lydOK = Object.keys(lydBuf).length;
  } catch(e) { AC = null; } }
function lyd(n, vol=1, rate=1){ if (!AC || !lydTil || !lydBuf[n]) return; const nu = AC.currentTime;
  if (sidstSpillet[n] && nu - sidstSpillet[n] < .035) return; sidstSpillet[n] = nu;
  const s = AC.createBufferSource(); s.buffer = lydBuf[n]; s.playbackRate.value = rate; const g = AC.createGain(); g.gain.value = vol; s.connect(g); g.connect(master); s.start(); }
const RS = Math.max(.8, Math.min(1.6, Math.sqrt(57 / H)));          // små dinoer lyder lysere
document.getElementById('lyd').addEventListener('click', e => { lydTil = !lydTil; e.currentTarget.setAttribute('aria-pressed', String(lydTil)); });

// ---------- tekster og teksturer ----------
function tekstCanvas(str, farve, px){ const c = document.createElement('canvas'); c.width = 1024; c.height = 320; const g = c.getContext('2d');
  g.font = `900 ${px}px "Fredoka One","Arial Rounded MT Bold","Trebuchet MS",sans-serif`; g.textAlign = 'center'; g.textBaseline = 'middle';
  g.lineJoin = 'round'; g.lineWidth = 30; g.strokeStyle = '#111'; g.strokeText(str, 512, 165);
  const gr = g.createLinearGradient(0, 80, 0, 250); gr.addColorStop(0, '#fff'); gr.addColorStop(.45, farve); gr.addColorStop(1, farve); g.fillStyle = gr; g.fillText(str, 512, 160); return c; }
function tekst(str, farve, px=150){ const t = new THREE.CanvasTexture(tekstCanvas(str, farve, px)); t.colorSpace = THREE.SRGBColorSpace;
  const s = new THREE.Sprite(new THREE.SpriteMaterial({map:t, transparent:true, depthTest:false})); s.renderOrder = 10; return s; }
function radialTex(){ const c = document.createElement('canvas'); c.width = c.height = 128; const g = c.getContext('2d');
  const r = g.createRadialGradient(64,64,0,64,64,64); r.addColorStop(0,'rgba(255,255,255,1)'); r.addColorStop(.35,'rgba(255,255,255,.55)'); r.addColorStop(1,'rgba(255,255,255,0)');
  g.fillStyle = r; g.fillRect(0,0,128,128); return new THREE.CanvasTexture(c); }
function stjerneTex(){ const c = document.createElement('canvas'); c.width = c.height = 128; const g = c.getContext('2d'); g.translate(64,64);
  const r = g.createRadialGradient(0,0,0,0,0,64); r.addColorStop(0,'rgba(255,255,255,1)'); r.addColorStop(1,'rgba(255,255,255,0)'); g.fillStyle = r;
  for (const a of [0, Math.PI/2]) { g.save(); g.rotate(a); g.beginPath(); g.ellipse(0,0,62,7,0,0,Math.PI*2); g.fill(); g.restore(); }
  g.beginPath(); g.arc(0,0,14,0,Math.PI*2); g.fill(); return new THREE.CanvasTexture(c); }
function straaleTex(){ const c = document.createElement('canvas'); c.width = 4; c.height = 128; const g = c.getContext('2d');
  const r = g.createLinearGradient(0,128,0,0); r.addColorStop(0,'rgba(255,255,255,.9)'); r.addColorStop(.5,'rgba(255,255,255,.35)'); r.addColorStop(1,'rgba(255,255,255,0)');
  g.fillStyle = r; g.fillRect(0,0,4,128); return new THREE.CanvasTexture(c); }
const GLOED = radialTex(), STJERNE = stjerneTex(), STRAALE = straaleTex();
const addMat = (map, farve='#fff') => new THREE.SpriteMaterial({map, color:farve, transparent:true, blending:THREE.AdditiveBlending, depthWrite:false, toneMapped:false});

// ---------- partikler (InstancedMesh) ----------
const dummy = new THREE.Object3D(), tmpC = new THREE.Color();
function partikler(antal, mat, geo){ const im = new THREE.InstancedMesh(geo, mat, antal); im.instanceMatrix.setUsage(THREE.DynamicDrawUsage);
  im.userData.p = []; im.count = 0; im.frustumCulled = false; FX.add(im); return im; }
const kuber = partikler(420, new THREE.MeshStandardMaterial({map:studColor, normalMap:studNormal, roughness:.6}), new THREE.BoxGeometry(1,1,1));
kuber.castShadow = true;
const gnister = partikler(140, new THREE.MeshBasicMaterial({color:'#fff6b0', toneMapped:false}), new THREE.BoxGeometry(1,1,1));
const roeg = partikler(90, new THREE.MeshStandardMaterial({color:'#ffffff', roughness:1, map:studColor, normalMap:studNormal}), new THREE.BoxGeometry(1,1,1));
const glimt = partikler(120, new THREE.MeshBasicMaterial({color:'#ffffff', toneMapped:false}), new THREE.BoxGeometry(1,1,1));
function skyd(im, pos, vel, str, liv, farve, ekstra={}){ const p = im.userData.p; if (p.length >= im.instanceMatrix.count) return;
  p.push(Object.assign({pos:pos.clone(), vel:vel.clone(), str, liv, alder:0, rot:new THREE.Euler(Math.random()*6,Math.random()*6,0),
    spin:new THREE.Vector3((Math.random()-.5)*10,(Math.random()-.5)*10,(Math.random()-.5)*10), farve}, ekstra)); }
function opdaterPartikler(im, dt, g){ const p = im.userData.p;
  for (let i = p.length-1; i >= 0; i--) { const q = p[i]; q.alder += dt; if (q.alder > q.liv) { p.splice(i,1); continue; }
    if (q.opdater) q.opdater(q, dt); else { q.vel.y -= g*dt; q.vel.multiplyScalar(Math.pow(.6, dt)); q.pos.addScaledVector(q.vel, dt);
      if (q.pos.y < q.str*.5 && q.vel.y < 0) { q.pos.y = q.str*.5; q.vel.y *= -.3; q.vel.x *= .55; q.vel.z *= .55; q.spin.multiplyScalar(.4); } }
    q.rot.x += q.spin.x*dt; q.rot.y += q.spin.y*dt; q.rot.z += q.spin.z*dt; }
  im.count = p.length;
  p.forEach((q, i) => { const x = q.alder/q.liv, k = q.skala ? q.skala(q) : 1 - ss((x - .55)/.45);
    dummy.position.copy(q.pos); dummy.rotation.copy(q.rot); dummy.scale.setScalar(Math.max(.001, q.str * k)); dummy.updateMatrix();
    im.setMatrixAt(i, dummy.matrix); if (q.farve) im.setColorAt(i, tmpC.set(q.farve)); });
  im.instanceMatrix.needsUpdate = true; if (im.instanceColor) im.instanceColor.needsUpdate = true; }
function stoev(pos, antal, spred, farve='#efe6d2'){ for (let i = 0; i < antal; i++) { const a = Math.random()*6.283, v = (4 + Math.random()*9)*U*spred;
  skyd(roeg, pos.clone().add(new THREE.Vector3((Math.random()-.5)*3*U, 0, (Math.random()-.5)*3*U)).setY(1.2*U), new THREE.Vector3(Math.cos(a)*v, (2 + Math.random()*4)*U, Math.sin(a)*v),
    (2.2 + Math.random()*2.5)*U, .9 + Math.random()*.5, farve, {opdater:(q,dt)=>{ q.pos.addScaledVector(q.vel, dt); q.vel.multiplyScalar(Math.pow(.08, dt)); },
    skala:q=>{ const x = q.alder/q.liv; return ss(x/.15) * (1 - ss((x-.3)/.7)); }}); } }

// ---------- figurens materialer og punkter ----------
const figMats = []; group.traverse(o => { if (o.isMesh) { figMats.push(o.material); o.material.userData.em0 = o.material.emissive.clone(); o.material.userData.ei0 = o.material.emissiveIntensity; } });
function glow(styrke, farve='#ffffff'){ for (const m of figMats) { if (styrke > .002) { m.emissive.set(farve); m.emissiveIntensity = styrke; } else { m.emissive.copy(m.userData.em0); m.emissiveIntensity = m.userData.ei0; } } }
function figurPunkter(antal){ const ud = [], meshes = []; let total = 0;
  group.updateMatrixWorld(true); group.traverse(o => { if (o.isMesh) { meshes.push(o); total += o.geometry.attributes.position.count; } });
  for (let i = 0; i < antal; i++) { let r = Math.random()*total, m = meshes[0]; for (const x of meshes) { const n = x.geometry.attributes.position.count; if (r < n) { m = x; break; } r -= n; }
    const a = m.geometry.attributes.position; ud.push({pos:new THREE.Vector3().fromBufferAttribute(a, Math.floor(Math.random()*a.count)).applyMatrix4(m.matrixWorld), farve:'#' + m.material.color.getHexString()}); }
  return ud; }
function verdenPos(n){ const v = new THREE.Vector3(); (segNodes[n] || group).getWorldPosition(v); return v; }

// ---------- reference-spiller (blokfigur, ca. 5 studs høj i spillet) ----------
const SPIL_H = /\(baby\)/.test(MODEL.name) ? 3 : /\(teen\)/.test(MODEL.name) ? 10 : /\(mega\)/.test(MODEL.name) ? 28 : /\(titan\)/.test(MODEL.name) ? 55 : 45;
const PH = 5 * H / SPIL_H, PS = PH / 5;                  // spillerens højde i viserens enheder
const spiller = new THREE.Group(); scene.add(spiller);
(function(){ const kasse = (w,h,d,farve,x,y,z,mats) => { const m = new THREE.Mesh(new THREE.BoxGeometry(w,h,d), mats || new THREE.MeshStandardMaterial({color:farve, roughness:.65}));
    m.position.set(x,y,z); m.castShadow = true; spiller.add(m); return m; };
  const hud = '#f0c08a', troeje = '#e2533d', bukser = '#2d3b58';
  const c = document.createElement('canvas'); c.width = c.height = 64; const g = c.getContext('2d'); g.fillStyle = hud; g.fillRect(0,0,64,64);
  g.fillStyle = '#1b1b1b'; g.fillRect(19,22,7,11); g.fillRect(38,22,7,11); g.lineWidth = 4; g.strokeStyle = '#1b1b1b'; g.beginPath(); g.arc(32,36,12,.25*Math.PI,.75*Math.PI); g.stroke();
  const ft = new THREE.CanvasTexture(c); ft.colorSpace = THREE.SRGBColorSpace; const hm = new THREE.MeshStandardMaterial({color:hud, roughness:.65});
  kasse(.95,2,1,bukser,-.5,1,0); kasse(.95,2,1,bukser,.5,1,0); kasse(2,2,1,troeje,0,3,0);
  spiller.userData.armV = kasse(.95,2,1,hud,-1.5,3,0); spiller.userData.armH = kasse(.95,2,1,hud,1.5,3,0);
  kasse(1.2,1.2,1.2,null,0,4.62,0,[hm,hm,hm,hm,hm,new THREE.MeshStandardMaterial({map:ft, roughness:.65})]);   // ansigtet vender mod dinoen
  spiller.scale.setScalar(PS);
  spiller.position.set(L0*.2, 0, W0/2 + L0*.3 + PH*.6);
  ground.scale.setScalar(4); gC.repeat.set(128, 128); gN.repeat.set(128, 128);   // større jord (samme stud-størrelse) til spillerens kamera spiller.lookAt(0, 0, 0);
})();
const brystPos = () => spiller.localToWorld(new THREE.Vector3(0, 3.2, 0));
const navn = tekst('Player', '#ffffff', 120); navn.material.depthTest = true; spiller.add(navn); navn.position.set(0, 6.6, 0); navn.scale.set(5.2, 1.6, 1);
document.getElementById('spillerknap').addEventListener('click', e => { spiller.visible = !spiller.visible; e.currentTarget.setAttribute('aria-pressed', String(spiller.visible)); });
let spillerHop = 0, coinSum = 0; const coinTxt = tekst('', '#ffd84a'); coinTxt.visible = false; FX.add(coinTxt);
function visCoins(n){ coinTxt.material.map.image = tekstCanvas('+' + n, '#ffd84a', 170); coinTxt.material.map.needsUpdate = true; coinTxt.visible = true; coinTxt.userData.t = 0; }

// ---------- fjeder-led (alt bliver blødt og følger efter med lidt efterslæb) ----------
const LED = {};
function ledInit(){ for (const n in segNodes) { const r = segNodes[n].rotation; LED[n] = {a:[r.z/D, r.y/D, r.x/D], v:[0,0,0]}; } }
function ledStep(maal, dt, k, c){ for (const n in LED) { const m = maal[n] || [0,0,0], Ld = LED[n];
    for (let i = 0; i < 3; i++) { const f = k*((m[i]||0) - Ld.a[i]) - c*Ld.v[i]; Ld.v[i] += f*dt; Ld.a[i] += Ld.v[i]*dt; }
    segNodes[n].rotation.set(Ld.a[2]*D, Ld.a[1]*D, Ld.a[0]*D); } }
function spark(n, z, y=0, x=0){ if (LED[n]) { LED[n].v[0] += z; LED[n].v[1] += y; LED[n].v[2] += x; } }
function stilling(fase, t, s){   // mål-vinkler [z, y, x] i grader pr. fase
  const M = {}; const sæt = (n, z, y=0, x=0) => { M[n] = [z, y, x]; };
  if (fase === 'vakl') { const sw = Math.sin(t*5.6);
    sæt('Krop', -5, 4*sw, s*5); sæt('Hals', -14); sæt('Hoved', -10 + 3*Math.sin(t*3), 6*sw); sæt('Kaebe', -24);
    for (const S of ['V','H']) { const ned = (S === 'V') === (s < 0) ? 1.4 : .7;      // benene på faldsiden giver mest efter
      sæt('Laar'+S, -10*ned); sæt('Skinneben'+S, 24*ned); sæt('Fod'+S, -10*ned); sæt('Overarm'+S, -28); sæt('Underarm'+S, -18);
      sæt('Forben'+S, 12*ned); sæt('Forskinneben'+S, -24*ned); sæt('Bagben'+S, -9*ned); sæt('Bagskinneben'+S, 20*ned); }
    ['Hale1','Hale2','Hale3','Hale4'].forEach((n,i) => sæt(n, -5, 7*Math.sin(t*4 - i*.7))); }
  if (fase === 'fald') { sæt('Krop', -2); sæt('Hals', 10); sæt('Hoved', 12); sæt('Kaebe', -30);
    for (const S of ['V','H']) { sæt('Laar'+S, 16); sæt('Skinneben'+S, 6); sæt('Fod'+S, 4); sæt('Overarm'+S, 35); sæt('Underarm'+S, -8);
      sæt('Forben'+S, 20); sæt('Forskinneben'+S, -6); sæt('Bagben'+S, -14); sæt('Bagskinneben'+S, 8); }
    ['Hale1','Hale2','Hale3','Hale4'].forEach((n,i) => sæt(n, 3 + i*2)); }
  if (fase === 'ligger') { const aande = Math.sin(t*2.4) * Math.max(0, 1 - t/3);
    sæt('Krop', aande*1.5); sæt('Hals', -7); sæt('Hoved', -9); sæt('Kaebe', -34);
    sæt('LaarV', 24); sæt('LaarH', 6); sæt('SkinnebenV', 10); sæt('SkinnebenH', 22); sæt('FodV', 14); sæt('FodH', 8);
    sæt('OverarmV', 22); sæt('OverarmH', 36); sæt('UnderarmV', -26); sæt('UnderarmH', -12);
    sæt('ForbenV', 26); sæt('ForbenH', 14); sæt('ForskinnebenV', -8); sæt('ForskinnebenH', -16); sæt('BagbenV', -22); sæt('BagbenH', -8); sæt('BagskinnebenV', 6); sæt('BagskinnebenH', 14);
    ['Hale1','Hale2','Hale3','Hale4'].forEach((n,i) => sæt(n, -3 - i*2)); }
  return M; }

// ---------- fald: tabel over hvordan figuren ruller om på siden (rul over kontaktpunktet, ingen glid) ----------
const FS = -1;      // falder væk fra spilleren (spilleren står på +z)
function lavFaldTabel(){ group.updateMatrixWorld(true); const P = figurPunkter(1600).map(p => p.pos);
  const com = new THREE.Vector3(); P.forEach(p => com.add(p)); com.divideScalar(P.length);
  const tab = []; let zoff = 0, prev = -1;
  for (let i = 0; i <= 240; i++) { const ph = FS*i*.5*D, c = Math.cos(ph), sn = Math.sin(ph); let mn = 1e9, mi = 0;
    for (let j = 0; j < P.length; j++) { const y = P[j].y*c - P[j].z*sn; if (y < mn) { mn = y; mi = j; } }
    if (prev >= 0) { const pp = FS*(i-1)*.5*D, q = P[prev]; zoff += (q.y*Math.sin(pp) + q.z*Math.cos(pp)) - (q.y*sn + q.z*c); }
    tab.push({lift:-mn, z:zoff, h:-mn + com.y*c - com.z*sn}); prev = mi; }
  let best = 170, hb = 1e9; for (let i = 80; i <= 190; i++) if (tab[i].h < hb - .02) { hb = tab[i].h; best = i; }
  return {tab, hvile: best*.5*D}; }
let kontaktRef = [];
function vaelgKontaktpunkter(){ kontaktRef = []; const meshes = []; group.traverse(o => { if (o.isMesh) meshes.push(o); });
  for (const m of meshes) { const a = m.geometry.attributes.position; const n = Math.max(2, Math.round(a.count/60)); for (let i = 0; i < a.count; i += n) kontaktRef.push([m, i]); } }
function laveste(){ group.updateMatrixWorld(true); const v = new THREE.Vector3(); let mn = 1e9;
  for (const [m, i] of kontaktRef) { v.fromBufferAttribute(m.geometry.attributes.position, i).applyMatrix4(m.matrixWorld); if (v.y < mn) mn = v.y; } return mn; }
function tabelOpslag(T, th){ const f = clamp01(th/D/120)*240, i = Math.min(239, Math.floor(f)), x = f - i, a = T.tab[i], b = T.tab[i+1]; return {lift:lerp(a.lift,b.lift,x), z:lerp(a.z,b.z,x)}; }

// ---------- kød ----------
const koed = new THREE.Group(); koed.visible = false; FX.add(koed);
const koedPkt = [];
(function(){ const kc = KOED.center || 0;
  for (const s of KOED.segments) for (const m of s.meshes) {
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(m.pos, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(m.nrm, 3));
    g.setAttribute('uv', new THREE.Float32BufferAttribute(m.uv, 2)); g.setIndex(m.idx);
    const mesh = new THREE.Mesh(g, new THREE.MeshStandardMaterial({color:m.color, map:studColor, normalMap:studNormal, roughness:.5}));
    mesh.castShadow = true; mesh.position.set(s.pivot[0] - kc, s.pivot[1] - KOED.size[1]/2, s.pivot[2]); koed.add(mesh);
    for (let i = 0; i < m.pos.length; i += 3*7) koedPkt.push(new THREE.Vector3(m.pos[i] + mesh.position.x, m.pos[i+1] + mesh.position.y, m.pos[i+2] + mesh.position.z)); }
})();
const KS = H * .6 / KOED.size[0]; koed.scale.setScalar(KS);
// lyssøjle: blød, rund (kanterne toner ud mod siden), stiger op, striber der bevæger sig opad, hvid kerne + farvet glød
function soejleMat(kerne){ return new THREE.ShaderMaterial({ transparent:true, depthWrite:false, blending: kerne ? THREE.AdditiveBlending : THREE.NormalBlending, side:THREE.DoubleSide, toneMapped:false,
  uniforms:{uFarve:{value:new THREE.Color('#fff')}, uTid:{value:0}, uStyrke:{value:0}, uKerne:{value:kerne}},
  vertexShader:`varying vec2 vUv; varying vec3 vN; varying vec3 vV;
    void main(){ vUv = uv; vec4 mv = modelViewMatrix*vec4(position,1.0); vN = normalize(normalMatrix*normal); vV = normalize(-mv.xyz); gl_Position = projectionMatrix*mv; }`,
  fragmentShader:`uniform vec3 uFarve; uniform float uTid, uStyrke, uKerne; varying vec2 vUv; varying vec3 vN; varying vec3 vV;
    void main(){ float rand = abs(dot(vN, vV)); rand = pow(rand, mix(1.25, 2.6, uKerne));
      float op = pow(1.0 - vUv.y, mix(1.4, 2.2, uKerne)) * smoothstep(0.0, 0.06, vUv.y);
      float strib = 0.72 + 0.28*sin(vUv.x*37.7 + sin(vUv.y*9.0 - uTid*1.3)*1.5) * sin(vUv.y*14.0 - uTid*4.0);
      float a = rand * op * strib * uStyrke;
      vec3 c = mix(uFarve, vec3(1.0), uKerne*0.7 + (1.0 - uKerne)*(0.25*rand));
      gl_FragColor = uKerne > 0.5 ? vec4(c*a, a) : vec4(c, clamp(a*0.75, 0.0, 1.0)); }` }); }
const straale = new THREE.Group();
const soejleYdre = new THREE.Mesh(new THREE.CylinderGeometry(.55, 1, 1, 40, 1, true).translate(0, .5, 0), soejleMat(0));
const soejleKerne = new THREE.Mesh(new THREE.CylinderGeometry(.16, .34, 1, 32, 1, true).translate(0, .5, 0), soejleMat(1));
straale.add(soejleYdre, soejleKerne); straale.userData.mats = [soejleYdre.material, soejleKerne.material];
const SOEJLE = {almindelig:[.8,1.05], sjaelden:[1.2,1.15], episk:[1.55,1.3], legendarisk:[1.95,1.45], secret:[2.3,1.6]};   // [højde × H, styrke]
const disk = new THREE.Mesh(new THREE.PlaneGeometry(1,1), new THREE.MeshBasicMaterial({map:GLOED, transparent:true, blending:THREE.AdditiveBlending, depthWrite:false, toneMapped:false}));
disk.rotation.x = -Math.PI/2; const halo = new THREE.Sprite(addMat(GLOED)); const koedLys = new THREE.PointLight('#ffffff', 0, 60*U, 1.4);
for (const o of [straale, disk, halo, koedLys]) { o.visible = false; FX.add(o); }
const K = {tilstand:'', v:new THREE.Vector3(), w:new THREE.Vector3(), hop:0, t:0, q0:new THREE.Quaternion(), q1:new THREE.Quaternion(), y0:0, yaw:0, ind:0};
const rarity = () => RARITY[document.getElementById('rarity').value];
function rarFarve(r, t){ return r.regnbue ? new THREE.Color().setHSL((t*.35) % 1, .9, .6) : new THREE.Color(r.c); }
function koedBund(){ let mn = 1e9; const v = new THREE.Vector3(); for (const p of koedPkt) { v.copy(p).multiplyScalar(KS).applyQuaternion(koed.quaternion); if (v.y < mn) mn = v.y; } return mn; }

// ---------- mønter ----------
const MS = Math.max(H*.075, Math.min(PH*.6, H*.11));
const moentGeo = new THREE.CylinderGeometry(.5, .5, .14, 20);
const moentMat = new THREE.MeshStandardMaterial({color:'#ffcf2e', metalness:.9, roughness:.22, emissive:'#7a4a00', emissiveIntensity:.55});
const moentKant = new THREE.MeshStandardMaterial({color:'#e3a514', metalness:.9, roughness:.3, emissive:'#5a3500', emissiveIntensity:.5});
const moenter = [];
function nyMoent(){ const m = new THREE.Mesh(moentGeo, [moentKant, moentMat, moentMat]); m.castShadow = true; m.scale.setScalar(MS);
  const blink = new THREE.Sprite(addMat(STJERNE, '#fff3c0')); blink.scale.setScalar(.001); FX.add(blink); m.userData.blink = blink;
  const aura = new THREE.Sprite(addMat(GLOED, '#ffb81f')); aura.material.opacity = .55; aura.scale.setScalar(MS*2.2); m.add(aura); aura.scale.setScalar(2.2); FX.add(m); return m; }

// ---------- tilstand ----------
let doedAktiv = false, dT = 0, fase = '', tLand = -1, tPoff = -1, faldT = null, th = 0, om = 0, sidst = performance.now(), knock = {p:0, v:0}, ringT = -1, poffT = -1;
const tal = [];
const ring = new THREE.Mesh(new THREE.RingGeometry(.8, 1, 64), new THREE.MeshBasicMaterial({color:'#ffffff', transparent:true, side:THREE.DoubleSide, depthWrite:false, toneMapped:false}));
ring.rotation.x = -Math.PI/2; ring.position.y = .3; ring.visible = false; FX.add(ring);
const poffTxt = tekst('POOF!', '#ffe14d'); poffTxt.visible = false; FX.add(poffTxt);
const lysglimt = new THREE.PointLight('#fff2c0', 0, 120*U, 1.2); FX.add(lysglimt);

function nulstil(){
  doedAktiv = false; fase = ''; tLand = tPoff = -1; faldT = null; th = om = 0; knock = {p:0, v:0}; ringT = poffT = -1;
  group.visible = true; group.rotation.set(0,0,0); group.position.set(0,0,0); group.scale.setScalar(1); glow(0);
  for (const im of [kuber, gnister, roeg, glimt]) { im.userData.p.length = 0; im.count = 0; }
  for (const o of [koed, straale, disk, halo, ring, poffTxt, coinTxt]) o.visible = false; koed.scale.setScalar(KS); koedLys.intensity = 0; lysglimt.intensity = 0;
  K.tilstand = ''; moenter.splice(0).forEach(m => { FX.remove(m); FX.remove(m.userData.blink); });
  tal.splice(0).forEach(s => FX.remove(s)); camera.userData.ryst = 0; coinSum = 0; opsamlet = 0; opsamletLyd = false; spillerHop = 0;
}
function startDoed(){ nulstil(); ledInit(); ANIM = 'doed'; doedAktiv = true; dT = 0; fase = 'traef';
  document.querySelectorAll('[data-anim]').forEach(x => x.setAttribute('aria-pressed','false')); }
document.getElementById('doed').addEventListener('click', async () => { await lydStart(); startDoed(); });
window.__doed = (t) => { startDoed(); window.__doedT = t; };

// ---------- slag med variation: tilfældig af 5 varianter, aldrig den samme to gange i træk ----------
let sidsteSlag = 0;
function slagLyd(){ let k; do { k = 1 + Math.floor(Math.random()*5); } while (k === sidsteSlag); sidsteSlag = k;
  lyd('hit_0' + k, .85, (.92 + Math.random()*.16) * Math.sqrt(RS)); }
// ---------- Brøl-knappen spiller artens brøl (skifter mellem roar_01/02) ----------
let broelFase = 0, broelNr = 0;
document.querySelector('[data-anim=broel]')?.addEventListener('click', async () => { await lydStart(); broelFase = -1; });
function broelLyd(sek){ if (ANIM !== 'broel') { broelFase = 0; return; } const p = (sek % 2.4)/2.4;
  if (broelFase === -1 || p < broelFase) { broelNr = 1 - broelNr; lyd(broelNr ? 'roar_01' : 'roar_02', .9, .97 + Math.random()*.06); } broelFase = p; }
// ---------- kamera fra spillerens perspektiv (som Roblox' kamera bag spilleren) ----------
let spillerKam = false; const gemtKam = {pos:new THREE.Vector3(), mal:new THREE.Vector3()};
function spillerKamera(til){ spillerKam = til; document.getElementById('spillerkamera').setAttribute('aria-pressed', String(til));
  if (til) { spiller.visible = true; document.getElementById('spillerknap').setAttribute('aria-pressed','true');
    gemtKam.pos.copy(camera.position); gemtKam.mal.copy(controls.target); controls.autoRotate = false;
    const hoved = spiller.localToWorld(new THREE.Vector3(0, 4.6, 0)), mod = new THREE.Vector3(0, TY*.8, 0).sub(hoved).setY(0).normalize();
    gemtKam.fov = camera.fov; camera.fov = 70; camera.updateProjectionMatrix();
    const hoejre = new THREE.Vector3(-mod.z, 0, mod.x).multiplyScalar(PH*.45);      // lidt ud over skulderen
    controls.target.copy(hoved).addScaledVector(mod, PH*1.5).add(hoejre).add(new THREE.Vector3(0, PH*.35 + H*.06, 0));
    camera.position.copy(hoved).addScaledVector(mod, -PH*2.4).add(hoejre).add(new THREE.Vector3(0, PH*1.1, 0)); controls.update(); }
  else { camera.fov = gemtKam.fov || 35; camera.updateProjectionMatrix(); camera.position.copy(gemtKam.pos); controls.target.copy(gemtKam.mal); controls.update(); } }
document.getElementById('spillerkamera').addEventListener('click', () => spillerKamera(!spillerKam));
window.__spillerKamera = spillerKamera;

function traef(){ const hp = verdenPos('Hoved');
  for (let i = 0; i < 30; i++) { const d = new THREE.Vector3(Math.random()-.5, Math.random()*.9, Math.random()-.5).normalize();
    skyd(gnister, hp, d.multiplyScalar((22 + Math.random()*30)*U), (.6 + Math.random()*.8)*U, .5, null, {skala:q=>1 - ss(q.alder/q.liv)}); }
  const s = tekst('-' + (180 + Math.floor(Math.random()*240)), '#ff5a3c', 170); s.position.copy(hp).add(new THREE.Vector3((Math.random()-.5)*6*U, 7*U, 0));
  s.userData.t0 = dT; FX.add(s); tal.push(s); camera.userData.ryst = Math.max(camera.userData.ryst||0, .55);
  spark('Hals', 160, (Math.random()-.5)*120); spark('Hoved', 220, (Math.random()-.5)*160); spark('Krop', 50); spark('Kaebe', -200); knock.v -= 26*U;
  slagLyd(); }
function landet(){ tLand = dT; fase = 'ligger'; lyd('body_fall', 1.0, RS*.95); camera.userData.ryst = 1.1;
  for (const n in LED) spark(n, (Math.random()-.5)*160, (Math.random()-.5)*60);
  spark('Hoved', -260); spark('Hals', -140);
  const pts = figurPunkter(260).filter(p => p.pos.y < H*.12); for (let i = 0; i < Math.min(26, pts.length); i += 1) stoev(pts[Math.floor(Math.random()*pts.length)].pos, 1, 1.4); }
function poff(){ tPoff = dT; const pts = figurPunkter(380), c = verdenPos('Krop'); group.visible = false; glow(0);
  for (const p of pts) { const d = p.pos.clone().sub(c).setY(0).normalize().multiplyScalar((10 + Math.random()*24)*U); d.y = (12 + Math.random()*24)*U;
    skyd(kuber, p.pos, d, (1.1 + Math.random()*1.3)*U, 1.0 + Math.random()*.9, p.farve); }
  for (let i = 0; i < 40; i++) { const a = Math.random()*6.283, r = Math.random()*H*.45;
    const pos = c.clone().add(new THREE.Vector3(Math.cos(a)*r, (Math.random()-.2)*H*.25, Math.sin(a)*r)); pos.y = Math.max(pos.y, 2*U);
    skyd(roeg, pos, new THREE.Vector3(Math.cos(a)*8*U, (5 + Math.random()*8)*U, Math.sin(a)*8*U), (5 + Math.random()*6)*U, 1.2 + Math.random()*.6, '#ffffff',
      {opdater:(q,dt)=>{ q.pos.addScaledVector(q.vel, dt); q.vel.multiplyScalar(Math.pow(.1, dt)); }, skala:q=>{ const x = q.alder/q.liv; return ss(x/.12)*1.1*(1 - ss((x-.25)/.75)); }}); }
  ring.visible = true; ring.position.set(c.x, .4, c.z); ringT = dT;
  poffTxt.visible = true; poffTxt.position.set(c.x, H*.9, c.z); poffT = dT; lysglimt.position.copy(c).setY(H*.4);
  camera.userData.ryst = 1.6; lyd('poof', 1.0, Math.min(1.15, RS*.85));
  // mønter
  const n = 28; for (let i = 0; i < n; i++) { const m = nyMoent(), a = (i/n)*6.283 + Math.random()*.4, sp = (9 + Math.random()*16)*U;
    m.position.copy(c).setY(H*.35); m.userData = Object.assign(m.userData, {v:new THREE.Vector3(Math.cos(a)*sp, (26 + Math.random()*18)*U, Math.sin(a)*sp),
      w:new THREE.Vector3(Math.random()*14, Math.random()*6, Math.random()*14), tilstand:'luft', idx:i, t:0, klink:false});
    m.quaternion.setFromEuler(new THREE.Euler(Math.random()*6, Math.random()*6, Math.random()*6)); moenter.push(m); }
  setTimeout(() => lyd('coins_spill', .35), 140);
  // kød
  koed.visible = true; koed.position.copy(c).setY(H*.42); koed.quaternion.identity(); K.tilstand = 'luft'; K.hop = 0; K.t = 0; K.ind = 0;
  K.v.set((Math.random()-.5)*8*U, 44*U, 7*U); K.w.set(0, 1.5, 0).add(new THREE.Vector3(Math.random()-.5, 0, Math.random()-.5).normalize().multiplyScalar(7));
}

function doedFrame(dt){
  dT += dt; const t = dT;
  // 1) træf ved 0 og 0.5 s
  for (const ht of [.02, .52]) if (t >= ht && t - dt < ht) traef();
  let blinkHvid = 0; for (const ht of [.02, .52]) if (t >= ht) blinkHvid = Math.max(blinkHvid, 1.5*Math.exp(-(t - ht)/.07));
  knock.v += (-60*knock.p - 12*knock.v)*dt; knock.p += knock.v*dt;
  if (fase === 'traef' && t > 1.05) { fase = 'vakl'; lyd('death_roar', 1.0, .97 + Math.random()*.06); }
  if (fase === 'vakl' && t > 2.15) { fase = 'fald'; faldT = lavFaldTabel(); vaelgKontaktpunkter(); th = .015; om = .35; }
  // 2) led-fjedre
  const maal = fase === 'traef' ? {} : stilling(fase === 'traef' ? 'vakl' : fase, fase === 'ligger' ? t - tLand : t, FS);
  const kk = fase === 'fald' || fase === 'ligger' ? [38, 6.5] : [55, 10];
  ledStep(maal, dt, kk[0], kk[1]);
  // 3) rul om på siden: tipper med tiltagende fart, rammer jorden, lille hop og falder til ro
  if (faldT) { if (fase === 'fald') { om += 8.5*(.3 + Math.sin(th))*dt; th += om*dt; if (th >= faldT.hvile) { th = faldT.hvile; om = -.2*om; landet(); } }
    else { om += (-60*(th - faldT.hvile) - 11*om)*dt; th += om*dt; }
    const o = tabelOpslag(faldT, th); group.rotation.x = FS*th; group.position.set(0, o.lift, o.z);
    group.position.y -= laveste(); }   // altid præcis på jorden, også når benene bevæger sig
  rod.position.set(rodX + knock.p, rodY, 0);
  // 4) ligger: sidste spjæt, bliver lysende og puster sig lidt op, så POFF
  let hvid = blinkHvid;
  if (tLand > 0) { const x = t - tLand;
    if (x > .6 && x - dt <= .6) { spark('LaarH', 260); spark('BagbenH', 260); spark('Hale3', 0, 200); spark('Hale4', 0, 260); }
    const op = ss((x - .9)/.6); hvid = Math.max(hvid, op*(1.2 + .5*Math.sin(x*30)*op));
    group.scale.setScalar(1 + .05*ss((x - 1.25)/.25));
    if (x >= 1.5 && tPoff < 0) poff(); }
  if (group.visible) glow(hvid);
  if (tPoff > 0 && t - tPoff > 11) { nulstil(); ANIM = 'staa'; document.querySelector('[data-anim=staa]')?.setAttribute('aria-pressed','true'); }
}

function opdaterKoed(dt, sek){ if (!koed.visible) return; const r = rarity(); K.t += dt;
  if (K.tilstand === 'luft') { K.v.y -= 95*U*dt; koed.position.addScaledVector(K.v, dt);
    const dq = new THREE.Quaternion().setFromAxisAngle(K.w.clone().normalize(), K.w.length()*dt); koed.quaternion.premultiply(dq);
    const bund = koedBund();
    if (koed.position.y + bund < 0) { koed.position.y = -bund; const fart = -K.v.y;
      if (fart > 0) { K.hop++; lyd('meat_bounce', Math.min(1, fart/(40*U)), RS*1.1); stoev(koed.position.clone(), 6, .8);
        K.v.y = fart*.42; K.v.x *= .6; K.v.z *= .6; K.w.multiplyScalar(.5); camera.userData.ryst = Math.max(camera.userData.ryst||0, .2*fart/(40*U)); }
      if (K.hop >= 3 || K.v.y < 8*U) { K.tilstand = 'rejs'; K.t = 0; K.q0.copy(koed.quaternion); K.y0 = koed.position.y;
        const e = new THREE.Euler().setFromQuaternion(koed.quaternion, 'YXZ'); K.yaw = e.y; K.q1.setFromEuler(new THREE.Euler(0, K.yaw, 0)); lyd('meat_reveal', .55 + .1*r.n/12, 1); } } }
  else { const x = ss(K.t/.9), hover = 3.2*U + Math.max(0, -koedBundOpret());
    if (K.tilstand === 'rejs') { koed.quaternion.slerpQuaternions(K.q0, K.q1, x); koed.position.y = lerp(K.y0, hover, x); if (K.t > .9) { K.tilstand = 'svaev'; K.t = 0; } }
    else if (K.tilstand === 'svaev') { K.yaw += dt*1.1*ss(K.t/.8); koed.quaternion.setFromEuler(new THREE.Euler(0, K.yaw, 0)); koed.position.y = hover + Math.sin(K.t*2.6)*1.3*U*ss(K.t/.6);
      if (K.t > 1.4 && !moenter.length && opsamlet > 0 && spiller.visible) { K.tilstand = 'tilSpiller'; K.t = 0; K.p0 = koed.position.clone(); lyd('pickup_whoosh', .5, .8); } }
    else if (K.tilstand === 'tilSpiller') { const mal = brystPos(), x2 = clamp01(K.t/.85), e = x2*x2*(1.4 - .4*x2);
      const top = K.p0.clone().lerp(mal, .5); top.y = Math.max(K.p0.y, mal.y) + H*.3;
      const a = K.p0.clone().lerp(top, e), b = top.clone().lerp(mal, e); koed.position.copy(a.lerp(b, e)); K.yaw += dt*8;
      koed.quaternion.setFromEuler(new THREE.Euler(0, K.yaw, 0)); koed.scale.setScalar(KS*(1 - .85*ss((x2 - .5)/.5)));
      if (Math.random() < .8) skyd(glimt, koed.position, new THREE.Vector3(), (.5 + Math.random()*.5)*U, .4, '#' + rarFarve(r, sek).getHexString(), {opdater:()=>{}, skala:q=>1 - q.alder/q.liv});
      if (x2 >= 1) { koed.visible = false; K.tilstand = 'faaet'; for (const o of [straale, disk, halo]) o.visible = false; koedLys.intensity = 0;
        lyd('coin_pickup', .5, .7); lyd('meat_reveal', .35, 1.25); spillerHop = 1;
        for (let k = 0; k < 14; k++) { const d = new THREE.Vector3(Math.random()-.5, Math.random(), Math.random()-.5).normalize().multiplyScalar(14*U*Math.max(.6, PS*.4));
          skyd(gnister, mal, d, .5*U*Math.max(1, PS*.6), .5, null, {skala:q=>1 - q.alder/q.liv}); }
        const navne = {almindelig:'Common Meat', sjaelden:'Rare Meat', episk:'Epic Meat', legendarisk:'Legendary Meat', secret:'Secret Meat'};
        const tx = tekst('+1 ' + navne[document.getElementById('rarity').value], r.regnbue ? '#ff7ad9' : r.c, 120); tx.position.copy(spiller.localToWorld(new THREE.Vector3(0, 8.2, 0)));
        tx.userData.t0 = dT; tx.userData.kod = true; FX.add(tx); tal.push(tx); }
      K.ind = 1 - ss(x2/.6); }
    if (K.tilstand === 'rejs') K.ind = x; else if (K.tilstand === 'svaev') K.ind = 1; }
  if (!koed.visible) return;
  const f = rarFarve(r, sek), ind = K.ind, bx = koed.position.x, bz = koed.position.z;
  for (const o of [straale, disk, halo]) o.visible = ind > 0;
  const sj = SOEJLE[document.getElementById('rarity').value] || [1.2, .8], vaekst = ss(ind);
  straale.scale.set(10*U*(.6 + .4*vaekst), H*sj[0]*vaekst + .001, 10*U*(.6 + .4*vaekst)); straale.position.set(bx, 0, bz);
  for (const m of straale.userData.mats) { m.uniforms.uFarve.value.copy(f); m.uniforms.uTid.value = sek; m.uniforms.uStyrke.value = sj[1]*ind*(.88 + .12*Math.sin(sek*3.2)); }
  // små lys-korn der stiger op inde i søjlen
  if (ind > .5 && Math.random() < dt*r.n*1.2) skyd(glimt, new THREE.Vector3(bx + (Math.random()-.5)*4*U, 1.5*U, bz + (Math.random()-.5)*4*U), new THREE.Vector3(0, (14 + Math.random()*14)*U, 0),
    (.35 + Math.random()*.4)*U, 1.4 + Math.random(), '#' + rarFarve(r, sek + Math.random()).getHexString(), {opdater:(q,dt)=>{ q.pos.addScaledVector(q.vel, dt); }, skala:q=>Math.sin(q.alder/q.liv*Math.PI)});
  disk.material.color.copy(f); disk.scale.setScalar(H*.55*(.6 + .4*ind)); disk.position.set(bx, .35, bz); disk.material.opacity = .9*ind;
  halo.material.color.copy(f); halo.scale.setScalar(H*.5*(1 + .06*Math.sin(sek*4))); halo.position.copy(koed.position); halo.material.opacity = .22*ind;
  koedLys.visible = true; koedLys.color.copy(f); koedLys.intensity = r.lys*32*U*ind; koedLys.position.copy(koed.position).add(new THREE.Vector3(0, 5*U, 0));
  if (ind > .5 && glimt.userData.p.length < r.n && Math.random() < dt*r.n*1.6) { const a = Math.random()*6.283, rr = (6 + Math.random()*7)*U;
    skyd(glimt, new THREE.Vector3(bx + Math.cos(a)*rr, 1, bz + Math.sin(a)*rr), new THREE.Vector3(0, (7 + Math.random()*8)*U, 0), (.6 + Math.random()*.7)*U, 1.8,
      '#' + rarFarve(r, sek + Math.random()).getHexString(), {a, rr, opdater:(q,dt)=>{ q.a += dt*2; q.pos.x = bx + Math.cos(q.a)*q.rr; q.pos.z = bz + Math.sin(q.a)*q.rr; q.pos.y += q.vel.y*dt; },
      skala:q=>Math.sin(q.alder/q.liv*Math.PI)}); }
}
function koedBundOpret(){ let mn = 1e9; const v = new THREE.Vector3(), q = new THREE.Quaternion().setFromEuler(new THREE.Euler(0, K.yaw, 0));
  for (const p of koedPkt) { v.copy(p).multiplyScalar(KS).applyQuaternion(q); if (v.y < mn) mn = v.y; } return mn; }

let opsamlet = 0;
function opdaterMoenter(dt, sek){ const mal = brystPos(); let foersteFlyv = false;
  for (let i = moenter.length - 1; i >= 0; i--) { const m = moenter[i], u = m.userData; u.t += dt;
    if (u.tilstand === 'luft') { u.v.y -= 95*U*dt; m.position.addScaledVector(u.v, dt);
      const dq = new THREE.Quaternion().setFromAxisAngle(u.w.clone().normalize(), u.w.length()*dt); m.quaternion.premultiply(dq);
      const ay = Math.abs(new THREE.Vector3(0,1,0).applyQuaternion(m.quaternion).y), lav = MS*(.5*Math.sqrt(Math.max(0, 1 - ay*ay)) + .07*ay);
      if (m.position.y < lav && u.v.y < 0) { m.position.y = lav; const fart = -u.v.y; u.v.y = fart*.45; u.v.x *= .55; u.v.z *= .55; u.w.multiplyScalar(.55);
        if (!u.klink) { u.klink = true; if (u.idx % 5 === 0) lyd('coin_land', .14, .9 + Math.random()*.2); }
        if (fart < 7*U) { u.tilstand = 'ligger'; u.t = 0; u.q0 = m.quaternion.clone(); u.yaw = Math.random()*6.283;
          u.q1 = new THREE.Quaternion().setFromEuler(new THREE.Euler(0, u.yaw, 0)); u.y0 = m.position.y; } } }
    else if (u.tilstand === 'ligger') { const x = ss(u.t/.35); m.quaternion.slerpQuaternions(u.q0, u.q1, x); m.position.y = lerp(u.y0, MS*.08, x);
      if (u.t > 1.0 + u.idx*.07) { u.tilstand = 'flyv'; u.t = 0; u.p0 = m.position.clone(); u.dur = .55 + Math.random()*.2; if (!opsamletLyd) { foersteFlyv = true; } } }
    else if (u.tilstand === 'flyv') { const x = clamp01(u.t/u.dur), e = x*x*(1.4 - .4*x);
      const top = u.p0.clone().lerp(mal, .5); top.y = Math.max(u.p0.y, mal.y) + H*.22;
      const a = u.p0.clone().lerp(top, e), b = top.clone().lerp(mal, e); m.position.copy(a.lerp(b, e));
      m.rotateY(dt*14); m.scale.setScalar(MS*(1 - .55*ss((x - .6)/.4)));
      if (Math.random() < .6) skyd(glimt, m.position, new THREE.Vector3(0, 0, 0), (.35 + Math.random()*.35)*U, .35, '#ffe27a', {opdater:()=>{}, skala:q=>1 - q.alder/q.liv});
      if (x >= 1) { FX.remove(m); FX.remove(u.blink); moenter.splice(i, 1); opsamlet++; coinSum += 5; visCoins(coinSum);
        if (opsamlet % 3 === 1 || !moenter.length) lyd('coin_pickup', .26, Math.min(1.7, 1 + opsamlet*.025)); spillerHop = 1;
        for (let k = 0; k < 5; k++) { const d = new THREE.Vector3(Math.random()-.5, Math.random(), Math.random()-.5).normalize().multiplyScalar(10*U*PS);
          skyd(gnister, mal, d, .35*U*Math.max(1, PS*.6), .35, null, {skala:q=>1 - q.alder/q.liv}); }
        continue; } }
    // blink (stjerne) på mønten
    const bl = u.blink; bl.position.copy(m.position).add(new THREE.Vector3(0, MS*.2, 0)); const tw = Math.max(0, Math.sin(sek*4 + u.idx*2.3));
    bl.scale.setScalar(MS*1.8*Math.pow(tw, 6) + .001); }
  if (foersteFlyv) { opsamletLyd = true; lyd('pickup_whoosh', .6, 1); }
  // spilleren hopper lidt ved hver mønt, og "+N" stiger over hovedet
  spillerHop = Math.max(0, spillerHop - dt*5); const hb = Math.sin(spillerHop*Math.PI)*.12;
  spiller.scale.set(PS*(1 + hb*.5), PS*(1 - hb*.3 + hb), PS*(1 + hb*.5));
  if (spiller.userData.armV) { spiller.userData.armV.rotation.x = -spillerHop*1.6; spiller.userData.armH.rotation.x = -spillerHop*1.6; }
  if (coinTxt.visible) { coinTxt.userData.t += dt; const tt = coinTxt.userData.t, pop = 1 + .25*Math.exp(-tt*10);
    coinTxt.position.copy(spiller.localToWorld(new THREE.Vector3(0, 7.2, 0))); coinTxt.scale.set(PH*1.6*pop, PH*.5*pop, 1);
    coinTxt.material.opacity = moenter.length ? 1 : 1 - ss((tt - 1.2)/.6); if (!moenter.length && tt > 1.8) coinTxt.visible = false; }
}
let opsamletLyd = false;

function opdaterFX(dt, sek){
  opdaterPartikler(kuber, dt, 70*U); opdaterPartikler(gnister, dt, 50*U); opdaterPartikler(roeg, dt, 0); opdaterPartikler(glimt, dt, 0);
  if (ringT >= 0) { const x = (dT - ringT)/.75; ring.scale.setScalar(H*(.2 + 1.2*(1 - Math.pow(1 - clamp01(x), 3)))); ring.material.opacity = Math.max(0, 1 - x); if (x > 1) { ring.visible = false; ringT = -1; } }
  if (poffT >= 0) { const x = dT - poffT, s = x < .14 ? ss(x/.14)*1.3 : 1.3 - .3*ss((x - .14)/.2);
    poffTxt.scale.set(H*1.3*s, H*.41*s, 1); poffTxt.position.y += dt*2.5*U; poffTxt.material.opacity = 1 - ss((x - 1.0)/.45); if (x > 1.5) { poffTxt.visible = false; poffT = -1; }
    lysglimt.intensity = 900*U*Math.exp(-x/.12); }
  for (const s of tal) { const x = dT - s.userData.t0, k = x < .1 ? ss(x/.1)*1.3 : 1.3 - .3*ss((x-.1)/.2);
    if (s.userData.kod) { s.position.y += dt*2*U; s.material.opacity = 1 - ss((x - 1.6)/.5); s.scale.set(PH*3.2*k, PH*1.0*k, 1); continue; }
    s.position.y += dt*9*U*(1 - x); s.material.opacity = 1 - ss((x - .45)/.45); s.scale.set(30*U*k, 9.4*U*k, 1); }
  opdaterKoed(dt, sek); opdaterMoenter(dt, sek);
  const ry = camera.userData.ryst || 0, off = camera.userData.off || (camera.userData.off = new THREE.Vector3());
  camera.position.sub(off); off.set(0,0,0);
  if (ry > 0) { camera.userData.ryst = Math.max(0, ry - dt*2.4); const a = ry*ry*1.1*U; off.set(Math.sin(sek*61)*a, Math.sin(sek*53 + 1)*a, Math.sin(sek*47 + 2)*a); camera.position.add(off); }
}
'''

LOOP_OLD = "renderer.setAnimationLoop(() => { if (!window.__stop) animer((performance.now()-t0)/1000); controls.update(); renderer.render(scene, camera); });"
LOOP_NEW = """renderer.setAnimationLoop(() => { const nu = performance.now(); let dt = Math.min(.05, (nu - sidst)/1000); sidst = nu; const sek = (nu - t0)/1000;
  if (window.__doedT !== undefined) { const maal = window.__doedT; window.__doedT = undefined; let tt = 0; while (tt < maal) { const h = 1/120; tt += h; doedFrame(h); opdaterFX(h, sek + tt); } dt = 0; }
  if (doedAktiv && ANIM !== 'doed') nulstil();
  const trin = Math.max(1, Math.ceil(dt*120)), h = dt/trin;
  for (let i = 0; i < trin && dt > 0; i++) { if (ANIM === 'doed' && doedAktiv) doedFrame(h); opdaterFX(h, sek); }
  if (!(ANIM === 'doed' && doedAktiv) && !window.__stop) animer(sek);
  broelLyd(sek);
  controls.update(); renderer.render(scene, camera); });"""

koed = json.load(open(sys.argv[1]))
rod_, art = sys.argv[2], sys.argv[3]
if not os.path.isdir(os.path.join(rod_, 'roars', art)): art = 'standard'
sfx = {}
for under in ('combat', 'defeat', 'rewards', os.path.join('roars', art)):
    for f in sorted(os.listdir(os.path.join(rod_, under))):
        if f.endswith('.wav'): sfx[os.path.splitext(f)[0]] = base64.b64encode(open(os.path.join(rod_, under, f), 'rb').read()).decode()
for p in sys.argv[4:]:
    s = open(p, encoding='utf-8').read()
    if 'id="doed"' in s: print('springer over (allerede med)', p); continue
    assert LOOP_OLD in s, 'kør animations-scriptet først: ' + p
    s = s.replace('  <div class="stats" id="stats"></div>', KNAPPER, 1).replace('</head>', CSS, 1)
    s = s.replace(LOOP_OLD, JS.replace('__KOED__', json.dumps(koed)).replace('__LYD__', json.dumps(sfx)) + LOOP_NEW, 1)
    open(p, 'w', encoding='utf-8').write(s); print('ok', p)
