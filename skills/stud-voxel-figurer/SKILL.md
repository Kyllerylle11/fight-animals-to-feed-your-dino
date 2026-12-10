---
name: stud-voxel-figurer
description: Lav 3D-figurer (dinoer, dyr, bosser) i Roblox "stud-voxel"-stil, hvor 1 voxel = 1 stud – delt i stive led, klar til animation, med GLB, led.json og 3D-viser. Brug når ejerne beder om en ny dino, et dyr, en boss eller en ny udgave af en figur. Ikke til baner/kort.
---

# Stud-voxel-figurer (stil A)

Ejerne (Theodor og Frederik) er nybegyndere og taler dansk. Svar på dansk og forklar simpelt.
Denne skill laver **figurer**, ikke baner. (Baner bygges af store Parts med studs – se "Studs på banen" i spillets `Stil og referencer.md`.)

## Hvad du laver
En figur bygget af små blokke, hvor hver blok har én firkantet Roblox-stud (som referencerne i `references/dyr/stil-a-*.png`).
Resultatet er:
- `<navn>.glb` – figuren delt i navngivne led (én node pr. del, meshes pr. farve), stud-tekstur med.
- `led.json` – hver dels forælder og omdrejningspunkt (i studs).
- `<navn>.html` – 3D-viser (dreje, zoome, guld/is-variant, "Vis led").
- `<navn>.json` – rå modeldata.

## Opsætning (én gang)
```
pip install numpy scipy trimesh pillow
# kun til tjek.py (skærmbilleder): pip install playwright && python3 -m playwright install chromium
```

## Arbejdsgang
1. **Afklar kort** (spørg kun om det, der mangler): hvilken art, rolle (baby/starter, almindelig, boss), stemning (**sur** er standard for bosser og vilde dyr – ejerne vil IKKE have søde "google eyes" på dem), hovedfarver, og om den skal kunne animeres (antag ja).
2. **Kopiér skabelonen** `scripts/eksempel_ceratosaurus.py` til en ny fil og ret den. Den er den godkendte boss: følg dens opbygning.
3. **Former** (afsnit "Former og proportioner").
4. **Voxeliser** med `F.voxeliser(bloed=('Hals','Hale1'))`.
5. **Mal farver** efter flade-retning (afsnit "Farver").
6. **Pixel-detaljer**: øjne, mund, næsebor, rygkam (afsnit "Ansigt").
7. **Byg og eksporter**: `python3 din_fil.py <ud-mappe>`.
8. **Tjek med øjnene** – altid: `python3 scripts/tjek.py <ud-mappe>/<navn>.html <ud-mappe>/tjek` og SE billederne (vinkler + led-test). Ret og kør igen, til tjeklisten nederst er opfyldt. Mindst 2 runder er normalt.
9. **Aflever**: vis viseren (udgiv den som artifact/side, hvis du kan) og et skærmbillede. Læg GLB + led.json i kodemappen under `test-modeller/<navn>/`, når ejerne beder om det. Commit kun, når de beder om det. Skriv ikke i Obsidian, før ejerne siger til.

## Opløsning (SKALA = voxels pr. design-enhed)
Design-enheder er "studs ved skala 1". Skabelonen er ~71 design-enheder lang.
| Figur | SKALA | Ca. længde i voxels |
|---|---|---|
| Baby/starter (lille, få detaljer) | 0.5–0.7 | 35–50 |
| Almindelig dino/dyr | 0.9–1.0 | 60–70 |
| **Boss (ejernes valg 10. dec.)** | **1.2** | **~88** |
| Titan/slutboss | 1.3–1.5 | 95–110 |
Højere skala = flere og mindre blokke = flere trekanter. Hold dig under ~20k trekanter pr. figur (Roblox: ca. 20k pr. mesh via 3D-importer, 10k via Asset Manager; vi har mange små meshes, så det er sjældent et problem).

## Former og proportioner (vigtigst for animation)
Hver del er sin egen SDF-form (`ellipsoid`, `capsule`, `rbox`, `sphere`) med `F.del_(navn, forælder, pivot, sdf)`.
- **Standard-led (theropod)**: Krop(rod) → Hals → Hoved → Kaebe; Krop → Hale1..Hale4; Krop → LaarV/H → SkinnebenV/H → FodV/H; Krop → OverarmV/H → UnderarmV/H. Brug præcis disse navne (animationer og `tjek.py` regner med dem). Firbenede dyr: Krop → ForbenV/H → ForskinnebenV/H → ForpoteV/H og Bagben…; hold navnene konsekvente.
- **Barnet starter INDE i forælderen** og har en **rund ende ved pivot** (kugle eller kapsel-ende) = led-kappe. Så kommer der ikke huller, når leddet drejer. `F.byg()` lægger desuden skjult fyld ind (delens form dybt inde i naboen).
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
- Animationstest uden Roblox: HTML-side med three.js + GLTFLoader, drej nodene ved navn (kun rotation). GLB-farver er sRGB-værdier → kald `material.color.convertSRGBToLinear()` ved indlæsning, ellers bliver de blege.
- **Ikke testet i Roblox endnu**: import af GLB med UV uden for 0–1 (studs gentages, 1 pr. voxel) og stud-SurfaceAppearance. Test på en enkelt del først og fortæl ejerne resultatet.

## Tjekliste (gå den igennem på billederne fra tjek.py)
- [ ] Studs: præcis 1 pr. voxel, flugter med kanterne, ingen halve studs.
- [ ] Silhuetten kan genkendes fra siden, forfra og skråt; hovedet ~1/4 af længden.
- [ ] Udtrykket passer (sur = lille sænket øje under brynkam; ingen store søde øjne på bosser).
- [ ] Arme og tæer sidder fast; intet svæver; klør kun på spidserne.
- [ ] Horn/pigge/fingre overlevede oprydningen.
- [ ] Ingen store mørke "hjelm"-flader; farverne er mættede, med lys bug og lys top.
- [ ] Led-test (`led_*.png`): ingen huller i led, kæben åbner med mørk mund og tænder, halen bøjer.
- [ ] Trekanter under ~20k; ingen fejl på siden.

## Filer
- `scripts/voxlib.py` – biblioteket (Figur: former, dele, voxeliser, mal, oje, mund, hul, rygkam, byg; eksporter; viser).
- `scripts/eksempel_ceratosaurus.py` – godkendt boss-skabelon (SKALA 1.2, 18 led).
- `scripts/tjek.py` – skærmbilleder + led-test (`--three-lokalt <node_modules/three>` hvis jsdelivr ikke kan nås).
- `assets/stud_1x1_color.png`, `assets/stud_1x1_normal_opengl.png` – stud-tekstur (MIT, se `LICENSE-dudeax-MIT.txt`), 1 stud pr. billede.
- `assets/viser_skabelon.html` – 3D-viseren.
