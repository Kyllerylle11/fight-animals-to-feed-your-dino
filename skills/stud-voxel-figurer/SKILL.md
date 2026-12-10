---
name: stud-voxel-figurer
description: Lav 3D-figurer (dinoer, dyr, bosser) i Roblox "stud-voxel"-stil, hvor 1 voxel = 1 stud – delt i stive led, klar til animation, med GLB, led.json og 3D-viser. Brug når ejerne beder om en ny dino, et dyr, en boss eller en ny udgave af en figur. Ikke til baner/kort.
---

# Stud-voxel-figurer (stil A)

Ejerne (Theodor og Frederik) er nybegyndere og taler dansk. Svar på dansk og forklar simpelt.
**Al tekst inde i selve spillet er på ENGELSK** (skade-tal, "POOF!", "+1 Rare Meat", "Player", filnavne på lyde). Viser-knapperne og snakken med ejerne er på dansk.
Denne skill laver **figurer**, ikke baner. (Baner bygges af store Parts med studs – se "Studs på banen" i spillets `Stil og referencer.md`.)

## Hvad du laver
En figur bygget af små blokke, hvor hver blok har én firkantet Roblox-stud (som referencerne i `references/dyr/stil-a-*.png`).
Resultatet er:
- `<navn>.glb` – figuren delt i navngivne led (én node pr. del, meshes pr. farve), stud-tekstur med.
- `led.json` – hver dels forælder og omdrejningspunkt (i studs).
- `<navn>.html` – 3D-viser (dreje, zoome, guld/is-variant, "Vis led") med animations-knapper (trin 8).
- `<navn>.json` – rå modeldata.
- Vækst-stadier (Baby, Teen, Mega, Titan) og shop-/index-billeder med gennemsigtig baggrund.
- **Besejr-forløbet** i viseren: træf → vaklen + dødsbrøl → fald om på siden → POOF i blokke → mønter og kød, der flyver til en reference-spiller. Med lyd, spillerens kamera og kød-sjældenheder.
- **Lyde** til spillet (WAV, egne – ingen licens): slag-varianter, artens brøl og dødsbrøl, fald, POOF, mønter, kød.

## Opsætning (én gang)
```
pip install numpy scipy trimesh pillow
# kun til tjek.py (skærmbilleder): pip install playwright && python3 -m playwright install chromium
```

## Arbejdsgang
1. **Afklar kort** (spørg kun om det, der mangler): hvilken art, rolle (baby/starter, almindelig, boss), stemning (**sur** er standard for bosser og vilde dyr – ejerne vil IKKE have søde "google eyes" på dem), hovedfarver, og om den skal kunne animeres (antag ja).
2. **Kopiér skabelonen** til en ny fil og ret den: `scripts/eksempel_ceratosaurus.py` for tobenede (theropoder; godkendt boss), `scripts/eksempel_triceratops_firbenet.py` for firbenede.
3. **Former** (afsnit "Former og proportioner").
4. **Voxeliser** med `F.voxeliser(bloed=('Hals','Hale1'))`.
5. **Mal farver** efter flade-retning (afsnit "Farver").
6. **Pixel-detaljer**: øjne, mund, næsebor, rygkam (afsnit "Ansigt").
7. **Byg og eksporter**: `python3 din_fil.py <ud-mappe> [stadie]` (stadie: boss, baby, teen, mega, titan eller `alle`).
8. **Animationer** (altid, ejerne vil have dem): `python3 scripts/animationer_tobenet.py <ud-mappe>/*/<navn>*.html` (Stå, Gå, Løb, Bid, Klo-slag, Brøl) eller `scripts/animationer_firbenet.py` (Stå, Gå, Løb, Hornstød, Brøl). Kør dem igen efter hver ny eksport (eksporten skriver viseren forfra).
9. **Lyd og Besejr** (altid, ejerne vil have det):
   - **Brøl pr. art** (besluttet 10. dec.: hver dino skal have sit EGET brøl). Tilføj arten i `ARTER` nederst i `scripts/sfx.py` (kopiér `standard` og ret: `f0` = tonehøjde-kurve, `formA`/`formB` = mund-vokal, `fry` = knurren, `skrig`, `hvaes`, `grynt`, `rum`). Rovdyr: højere tone + skrig; planteædere: dybere, hult brøl uden skrig. Store dyr: lavere `f0` og mere `rum`.
   - Lav lydene: `python3 scripts/sfx.py <kodemappe>/sfx` → `combat/hit_01-05.wav`, `defeat/`, `rewards/`, `roars/<art>/roar_01.wav, roar_02.wav, death_roar.wav`. Ejerne kan lide slag-lyden; den skal have variation (5 varianter, tilfældig, aldrig samme to gange i træk).
   - Kødet (én gang): `python3 scripts/koed.py <ud-mappe>/koed`.
   - Læg Besejr-forløbet i viserne (EFTER animations-scriptet): `python3 scripts/doedsfx.py <ud>/koed/koed.json <sfx-mappe> <art> <ud>/*/<navn>*.html`.
   - Kan ikke lytte selv: tjek brøl med tal (spektrum/tyngdepunkt). Et brøl skal have det meste energi i 400–2500 Hz; meget under 400 Hz lyder som en prut. Arterne skal have tydeligt forskelligt tyngdepunkt (fx triceratops ~650 Hz, baryonyx ~1800 Hz). Bed ejerne lytte og sige til.
10. **Tjek med øjnene** – altid: `python3 scripts/tjek.py <ud-mappe>/<navn>.html <ud-mappe>/tjek` (firbenede: `scripts/tjek_firbenet.py`) og SE billederne (vinkler + led-test). Tjek også hale og hals **svinget til siden tæt på** (fx `__pose({Hale1:[0,22],Hale2:[0,28],Hale3:[0,32]})` og zoom ind): ingen revner ved leddene. Ret og kør igen, til tjeklisten nederst er opfyldt. Mindst 2 runder er normalt.
11. **Shop-billeder** (hvis figuren skal i shop, index eller æg-odds): `python3 scripts/shopbillede.py <ud-mappe>/<navn>.html <navn>.png` → 512×512 PNG med gennemsigtig baggrund. I vaulten er det besluttet, at billederne i shoppen tages fra 3D-modellerne.
12. **Aflever**: vis viseren (udgiv den som artifact/side, hvis du kan) og et skærmbillede. Læg GLB + led.json i kodemappen under `test-modeller/<navn>/`, når ejerne beder om det. Commit kun, når de beder om det. Skriv ikke i Obsidian, før ejerne siger til.

## Opløsning (SKALA = voxels pr. design-enhed)
Design-enheder er "studs ved skala 1". Skabelonen er ~71 design-enheder lang. Ejerne vil have MANGE små blokke (10. dec.: "endnu flere voxels").
| Figur / stadie | SKALA | Ca. længde | Ca. trekanter |
|---|---|---|---|
| Baby | 0.8 | ~59 voxels | ~5k |
| Teen | 1.05 | ~77 | ~8k |
| Mega | 1.35 | ~101 | ~13k |
| **Boss (standard)** | **1.5** | **~112** | **~16k** |
| Titan | 1.6 | ~121 | ~18k |
Hold dig under ~20k trekanter pr. figur. Det er summen; hver mesh (del × farve) er langt under Roblox' grænse (ca. 20k via 3D-importer, 10k via Asset Manager).

## Vækst-stadier (Baby → Teen → Mega → Titan)
Samme art, samme farver og samme led – så animationer virker på alle fire. Skabelonens `STADIER` styrer:
- `skala` (flere voxels pr. trin), `hoved` (baby lidt større hoved, 1.25), `horn` (hornlængde 0.35 → 1.3),
- `plader` (rygplader: ingen på baby, tættere på titan), `laarstriber`, `neon` (Titan får lysende øjne).
- Hovedet skaleres om sit led-punkt med `P()`/`R()`, så halsen stadig passer. Øjet bliver større ved høj skala.
Kør `python3 din_fil.py <ud> alle` for alle fire i undermapper. Tjek dem side om side med shop-billederne: hvert trin skal se tydeligt større og vildere ud end det forrige.

## Former og proportioner (vigtigst for animation)
Hver del er sin egen SDF-form (`ellipsoid`, `capsule`, `rbox`, `sphere`) med `F.del_(navn, forælder, pivot, sdf)`.
- **Standard-led (theropod)**: Krop(rod) → Hals → Hoved → Kaebe; Krop → Hale1..Hale4; Krop → LaarV/H → SkinnebenV/H → FodV/H; Krop → OverarmV/H → UnderarmV/H. Brug præcis disse navne (animationer og `tjek.py` regner med dem). Firbenede dyr: Krop → ForbenV/H → ForskinnebenV/H → ForpoteV/H og Bagben…; hold navnene konsekvente.
- **Barnet starter INDE i forælderen** og har en **rund ende ved pivot** (kugle eller kapsel-ende) = led-kappe. Så kommer der ikke huller, når leddet drejer. `F.byg()` lægger desuden skjult fyld ind: delens egen form inde i naboen **helt ud til overfladen** plus en led-kugle om pivot, i **samme farver som naboens voxels** dér. (Rettet 10. dec.: før lå fyldet 1 blok under overfladen i én fast farve, så der kom en revne med lys farve ved halen, når den svingede.)
- **Firbenede**: Krop → Hals → Hoved → Kaebe; Krop → Hale1..3; Krop → ForbenV/H → ForskinnebenV/H → ForpoteV/H og Krop → BagbenV/H → BagskinnebenV/H → BagpoteV/H (se triceratops-skabelonen). Brede dyr har meget overflade: sænk SKALA lidt (triceratops: mega 1.25, titan 1.4), hvis trekanterne går over 20k.
- **Slank hals og ben** (ejerne: store ben/hals er svære at animere): hals-radius ca. 0.5 × kroppens højde-radius; lår ~(5, 6.4, 2.9); skinneben 2.2→1.8.
- **Hoved ca. 1/4 af længden** (ikke større – "hovedet var for stort" på T. rex v1).
- **Arme starter inde i kroppen**: overarm + underarm frem + 2 små fingre. Aldrig "svævende hænder".
- **Fødder**: solid fodblok + 3 tæer, der starter inde i foden.
- `F.smin` (blød sammensmeltning) KUN mellem krop/hals/hale1. Lemmer er rene stive dele.
- Kæben er sin egen del (kan åbne). Tænder sidder på Hoved.
- **Tynde ting forsvinder** i oprydningen (horn, fingre, tæer, pigge): læg dem i `F.beskyt(...)`.
- Afrunding kommer automatisk: voxeliserede bløde former giver små trapper (1 voxel ad gangen) – det er stilen. Ingen skrå flader.

## Farver
- 2–3 hovedfarver + 1–2 accenter. Brug 3 nuancer af hovedfarven (grund, mørk stribe, lys top) – det giver dybde i trapperne.
- Farverne skal være **mere mættede og mørkere end man tror** (lys og tone mapping bleger dem). Eksempler der virker: rødbrun `#8a3b22`, oliven `#4f8a26`, bug `#e6cc98`.
- Mal efter normaler: underside `F.ny < -0.28` = lys bug (krop, hals, hale, kæbe); top `F.ny > 0.8` = lys top.
- Striber: `F.striber(4.0) & (F.ny > 0.1 + 0.4*F.stoej())` → uregelmæssige pixel-kanter (som referencernes pletter).
- Hovedets top må IKKE være en stor mørk flade (ligner en hjelm) – lad striberne fortsætte over hovedet.
- Klør: kun den yderste spids, mørkebrun/grå (`#4a3a33`), ikke sort.
- Mutationer (guld, is, regnbue) = samme model, andre farver/materiale. Viseren har guld og is.

## Ansigt (pixel-detaljer, i voxel-enheder)
- **Sur (standard for bosser/vilde)**: lille øje (4–5 × 2), sænket 1 voxel under en mørk **brynkam der hælder ned mod snuden** (`rbox(..., rotz=-15)`); gul iris + **lodret sort pupil**; brynets farve "tynger" øjets forreste-øverste pixel. `F.oje(x, y, ['BEPEE', '.EPEE'])` med `F.koder = {'E': øje, 'P': pupil, 'B': bryn}`.
- **Sød (kun babyer/starters, hvis ejerne beder om det)**: øjne FORFRA, 3×3 sort + 1×1 hvidt glimt øverst-ude, ingen bryn.
- **Mund** = negativ form: 1 voxel fordybning langs siden med mørk bund + overtænder hver 2. voxel (`F.mund(...)`). Gane (hovedets underside) og tunge (kæbens top) mørkerøde, så munden ser rigtig ud, når den åbner.
- **Næsebor** = 1-voxel huller (`F.hul`). **Rygkam/plader** = små knopper langs rygraden (`F.rygkam`).
- Små mørke enkelt-voxels på lyse flader læses som "huller/fejl" – undgå dem.

## Animation og Roblox (rig)
- Valgt: **stive dele + Motor6D** (passer til blok-stil, billigt). Skinning (bones) er muligt, fordi Roblox binder led ved navn i samme Model, men koster ~10–15 % ekstra GPU og har kendte fejl med flere meshes på ét skelet.
- I Roblox: én Model pr. led-del (farve-MeshParts svejset til en "del-rod"), Motor6D mellem del-rødderne i pivot-punkterne fra `led.json`. Del-navne = led-navne.
- Animationerne i viseren (trin 8) drejer kun led ved navn + lidt hop i Krop, præcis som Motor6D kan i Roblox.
- Animationstest uden Roblox: HTML-side med three.js + GLTFLoader, drej nodene ved navn (kun rotation). GLB-farver er sRGB-værdier → kald `material.color.convertSRGBToLinear()` ved indlæsning, ellers bliver de blege.
- **Testet i Roblox Studio 10. dec.** (EditableMesh + SurfaceAppearance, bossens hoved):
  - ✅ UV uden for 0–1 gentages: præcis 1 stud pr. voxel, flugter med kanterne. Metoden virker.
  - ✅ `SurfaceAppearance.Color` farver den hvide stud-tekstur (én tekstur til alle farver).
  - ⚠️ Med standard-lys (Ambient 70,70,70, Brightness 3) ser studs flade ud, hvis man kun bruger normalkortet. Brug farvekortet med bagt skygge (AO) – `assets/stud_1x1_color.png` har det. Ser studsene fordybede ud i stedet for hævede, så vend den grønne kanal i normalkortet.
  - ⚠️ Meshes lavet med EditableMesh i Studio gemmes IKKE med placen. Til spillet: importer GLB'en med 3D Importer (uploader meshes). Om importeren accepterer UV uden for 0–1, er ikke testet endnu – test med én del først. Virker det ikke: del store flader op eller bag studs ind i et farvekort pr. del.

## Tjekliste (gå den igennem på billederne fra tjek.py)
- [ ] Studs: præcis 1 pr. voxel, flugter med kanterne, ingen halve studs.
- [ ] Silhuetten kan genkendes fra siden, forfra og skråt; hovedet ~1/4 af længden.
- [ ] Udtrykket passer (sur = lille sænket øje under brynkam; ingen store søde øjne på bosser).
- [ ] Arme og tæer sidder fast; intet svæver; klør kun på spidserne.
- [ ] Horn/pigge/fingre overlevede oprydningen.
- [ ] Ingen store mørke "hjelm"-flader; farverne er mættede, med lys bug og lys top.
- [ ] Led-test (`led_*.png`): ingen huller i led, kæben åbner med mørk mund og tænder, halen bøjer.
- [ ] Hale/hals svinget til siden, set tæt på: ingen revner eller fremmede farver ved leddene.
- [ ] Animations-knapperne virker (Gå/Løb flytter benene på skift, Brøl åbner munden).
- [ ] Trekanter under ~20k; ingen fejl på siden.
- [ ] Besejr (`window.__doed(t)` giver et billede ved tid t): ligger på jorden hele faldet (svæver ikke), POOF, mønter lander og flyver til spilleren, kødet rejser sig og flyver til spilleren.
- [ ] Spillerens kamera (`window.__spillerKamera(true)`): man ser spilleren bagfra og dinoen foran.
- [ ] Lyd: `window.__lydOK` = antal lyde (16) efter klik på Besejr; brølet har sin egen art.

## Filer
- `scripts/voxlib.py` – biblioteket (Figur: former, dele, voxeliser, mal, oje, mund, hul, rygkam, byg; eksporter; viser).
- `scripts/eksempel_ceratosaurus.py` – godkendt boss-skabelon, tobenet (SKALA 1.5, 18 led, vækst-stadier).
- `scripts/eksempel_triceratops_firbenet.py` – skabelon for firbenede (horn, nakkeskjold, pigge der vokser med stadiet).
- `scripts/animationer_tobenet.py`, `scripts/animationer_firbenet.py` – lægger animations-knapper ind i viseren.
- `scripts/tjek_firbenet.py` – som tjek.py, men med led-test for firbenede.
- `scripts/eksempel_baryonyx.py` – tobenet eksempel (lang snude, kæmpeklo der vokser med stadiet).
- `scripts/sfx.py` – alle lyde + brøl-generator med en "stemme" pr. art (`ARTER`).
- `scripts/koed.py` – kød-droppet (voxel-kølle med knogle; sjældenhed vises med glød, ikke ny model).
- `scripts/doedsfx.py` – Besejr-forløbet + lyd + reference-spiller + spillerens kamera i viseren.

## Besejr-forløbet (sådan virker det)
- Træf: hvidt blink, gnister, skade-tal, tilfældig slag-lyd. Vaklen: artens `death_roar`.
- Fald: led på **fjedre** (blødt med efterslæb). Figuren ruller over fodkanten (tabel over rul uden glid) og holdes **præcist på jorden hvert billede** (laveste punkt af den aktuelle stilling), lander med dunk + støv + lille hop.
- POOF: figuren springer i ca. 380 blokke i sine egne farver + røg + chokbølge + kamera-ryst.
- Mønter: ligger 1 sek., flyver i bue til spilleren, "+N" over hovedet. Kødet tumler, rejser sig svævende med en blød lyssøjle (hvid kerne + farvet glød, striber der stiger, højere jo sjældnere) efter sjældenhed (Common/Rare/Epic/Legendary/Secret), og flyver bagefter til spilleren ("+1 Rare Meat").
- Reference-spilleren er en blokfigur (ca. 5 studs) i rigtig størrelse efter vækst-tabellen (Baby 3, Teen 10, Mega 28, Titan 55 studs). "Spillerens kamera" = Roblox-agtigt kamera bag spilleren, FOV 70.
- I Roblox laves effekterne med ParticleEmitter, Beam og PointLight; lydene uploades og spilles med Sound.
- `scripts/shopbillede.py` – shop-/index-billede (PNG, gennemsigtig baggrund).
- `scripts/tjek.py` – skærmbilleder + led-test (`--three-lokalt <node_modules/three>` hvis jsdelivr ikke kan nås).
- `assets/stud_1x1_color.png`, `assets/stud_1x1_normal_opengl.png` – stud-tekstur (MIT, se `LICENSE-dudeax-MIT.txt`), 1 stud pr. billede.
- `assets/viser_skabelon.html` – 3D-viseren.
