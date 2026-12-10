---
name: stud-voxel-props
description: Lav pynt/props (træer, sten, buske, svampe, planter, hegn, skilte) i Roblox stud-voxel-stil B – 1 blok = 1 stud som dinoerne, men med rolige farver – som GLB med klargoer.luau, 3D-viser og billeder til Claude Design. Brug når ejerne beder om pynt, props, dekoration eller planter til et biom. Ikke til dinoer/dyr (brug stud-voxel-figurer) og ikke til selve banen (store Parts).
---

# Stud-voxel-props (stil B)

Ejerne (Theodor og Frederik) er nybegyndere og taler dansk. Svar på dansk og forklar simpelt.
**Al tekst inde i spillet er på ENGELSK** (Roblox-navne som `OakTree`, skilte). Snakken med ejerne og viserens knapper er på dansk.

Denne skill laver **pynt/props**. Dinoer, dyr og bosser laves med `stud-voxel-figurer`. Banen (jord, klipper, vægge) bygges af store Parts med studs – se "Studs på banen" i spillets `Stil og referencer.md`.

## Stil B – besluttet 10. dec. 2026
Ejerne valgte stil B ud af fire prøver (A: som dinoerne med farve-støj, B: som dinoerne men rolige farver, C: få store kasser, D: kasser med runde hjørner). Dino-stilen med støj var "for hård for øjnene" på pynt; C/D var for simple.
1. **1 blok = 1 stud**, som dinoerne. Studs er altid 1 stud store, så pynten passer til banen. Runde former (kugler, kapsler) bliver til små trapper – det er stilen. Ingen skrå flader.
2. **Rolige farver:** 3 nuancer pr. materiale – **lys top, grundfarve, mørk bund** (`zoner`). ALDRIG farve-støj (`F.stoej`) eller tilfældige pletter.
3. **Detaljer samlet:** bær, mos, prikker og ringe som få, tydelige pletter (`prik`, eller én maske). Mange små prikker = støj.
4. **Tynde ting mindst 2 blokke tykke** (radius ≥ 1 i `capsule`): blade, rødder, stammer, stængler. Ellers hænger blokkene kun sammen på skrå og ser løse ud (bregnen faldt fra hinanden med radius 0,75).
5. **Én del, ingen led.** Pynt står stille (`statisk`). Intet skjult fyld → færre trekanter.
6. **Under 2.000 trekanter pr. prop** (skov-sættet: 280–1.500).
7. **Dinoen går altid gennem pynt** (besluttet 8. dec.) – og fra 10. dec. **smadrer** både dinoen og spilleren pynten, de går ind i; den vokser frem igen efter kort tid (se "I Roblox Studio"). `fast=[kasser]` bruges kun af GLB-vejen.

## Hvad du laver
For et **sæt** (typisk ét biom) giver `eksporter_saet` i ud-mappen:
- `<Sæt>_props.glb` – alle props i én GLB (én import i Studio). Node = `<Navn>`, meshes = `<Navn>_<farve>`.
- `glb/<Navn>.glb` – hver prop for sig.
- `klargoer.luau` – gør importen klar i Studio: farver, pivot midt på bunden, ingen kollision på meshes, usynlige `Solid`-kasser (tag `PropSolid`) → `ServerStorage.Props.<Sæt>.<Navn>`. Sletter aldrig noget.
- `<Sæt>.json` (rå data) og `<Sæt>.html` (3D-viser: drej, zoom, spillerens øjne, klik på en prop).
- `billeder.py` → `oversigt_alle.png`, `oversigt_spiller.png`, ét 512×512-billede pr. prop (gennemsigtig baggrund) og `ark.png`.

## Opsætning (én gang)
```
pip install numpy scipy trimesh pillow
# kun til billeder.py: pip install playwright && python3 -m playwright install chromium   (eller --chrome <sti>)
```

## Arbejdsgang
1. **Afklar kort** (spørg kun om det, der mangler): hvilket biom/sæt, hvilke props, størrelser. Læs spillets `Stil og referencer.md` (palet pr. biom) og `Idé og design.md`. Størrelser: spiller 5 studs; træer 25–30 studs (en Mega-dino på 16–40 studs skal kunne blive større end træerne).
2. **Kopiér skabelonen** `scripts/eksempel_skov.py` til en ny fil (fx `props_savanne.py`) og ret den.
3. **Former** pr. prop: `F = ny((x0, x1, y0, y1, z0, z1))` i studs → `F.del_(navn, None/forælder, (0,0,0), sdf)` med `F.ellipsoid`, `F.sphere`, `F.capsule`, `F.rbox`, `F.union`, `F.smin`. Flere dele er fint (kun til farvning – `statisk` samler dem). Tynde ting: `F.beskyt(sdf)` FØR `voks(F)`, eller `voks(F, oprydning=False)`.
4. **Voxeliser**: `voks(F)` (klipper alt under jorden væk).
5. **Farver**: `k = farver(F, bark=PALET['bark'], blad=PALET['blad'])` → `zoner(F, F.er('Krone'), *k['blad'], top=0.5, bund=-0.4)`. Accenter: `accent(F, 'baer')`, `prik(F, [(x, y, side)], kode)`.
6. **Saml**: `return statisk(F, 'Løvtræ', 'OakTree', fast=[(-2, 0, -2, 3, 14, 3)])` (dansk navn, engelsk PascalCase-navn, kasser spilleren ikke går igennem).
7. **Byg og eksporter**: `python3 props_savanne.py <ud-mappe>` → kalder `eksporter_saet(props, ud, 'Savanna')`. Sæt-navnet er engelsk (`Forest`, `Savanna`, `Frostpeak`, `Magma`, `Hub`).
8. **Tjek med øjnene** – altid: `python3 scripts/billeder.py <ud>/<Sæt>.html <ud>/billeder [--three-lokalt <node_modules/three>]` og SE `ark.png`, `oversigt_alle.png` og `oversigt_spiller.png`. Gå tjeklisten igennem, ret og kør igen (mindst 2 runder er normalt).
9. **Vis ejerne i Claude Design** (ejernes ønske 10. dec.): læg billederne på et lærred af Design-typen – ét props-ark pr. sæt (kort pr. prop: billede, dansk + engelsk navn, mål i studs, trekanter) plus en tavle med stil-regler og palet. Udgiv 3D-viseren (`<Sæt>.html`) som en side og link til den fra lærredet ("Se dem i 3D"). Theodors første lærred: "Wildwood Forest props". Claude Design kan ikke lave 3D-modellerne – de laves altid med denne skill.
10. **Læg i kodemappen**, når ejerne beder om det: `test-modeller/props/<sæt>/` (script + GLB'er + `klargoer.luau` + billeder). Commit kun, når de beder om det. Skriv ikke i Obsidian, før ejerne siger til.

## I Roblox Studio – som Parts (anbefalet, testet i Wildwood Forest 10. dec.)
Props bygges af **Parts** med stud-materialet, ikke af importerede meshes: ingen upload, studs flugter med banen, og blokkene kan flyve fra hinanden med fysik.
1. `python3 scripts/til_parts.py <sæt-script.py> <Sæt> byg_<sæt>_props.luau` → kør filen i Studio (MCP `execute_luau`). Den bygger skabeloner i `ServerStorage.Props.<Sæt>.<Navn>` (Anchored, ingen kollision/query/touch, pivot midt på bunden, `ModelStreamingMode = Atomic`). Den sletter aldrig noget.
   - Kasse-tricket: blokke INDE i propen kan ikke ses, så de må bruges af alle farver → store kasser. Skov-sættet: træ 76–158 Parts, sten/busk/svamp 21–49, bregne 131. Hold et sæt på ~40 props under ~3.500 Parts.
2. **Stil dem på kortet** med et tools-script i spillets kode (Wildwood Forest: `tools/placer_props_forest.luau`): flyt den gamle pynt til en backup i ServerStorage (slet ikke), stil props på hele studs og i 90°-trin, **aldrig på stien**, med afstand imellem (færre props er bedre – ejernes ønske), og giv hver prop tagget `SmashableProp`.
3. **Smadring og genvækst** (spillets kode, `Configs.Props`): `PropService` (server) tjekker 10 gange i sekundet, om en dino (tag `Dino`) eller en spiller er gået IND i en props kasse → attribut `Smashed = true`, propen bliver usynlig og kommer igen efter `RegrowSeconds` (15). `PropSmash` (klient) laver effekten: en lokal kopi svejses i stykker (4×4×4 studs), flyver væk med fysik (kollisionsgruppen `PropDebris`, lette stykker), fader ud efter ~2 sek., og propen vokser op igen med et lille hop.
4. Tjek i en playtest: løb ind i en prop (smadres, stykker flyver), vent på genvækst, og lad dinoen løbe igennem en busk.
5. Variation: drej i 90°-trin, ikke skalér (skalering ændrer stud-størrelsen).

### Alternativ: GLB + 3D Importer (ikke testet)
`eksporter_saet` skriver også `<Sæt>_props.glb` og `klargoer.luau`. Importer GLB'en med 3D Importer, kald den `<Sæt>_Props_Import` i ServerStorage, og kør `klargoer.luau` (drejer 180° ligesom dinoernes, sætter farver, laver `Solid`-kasser med tagget `PropSolid`). Meshes kan ikke falde fra hinanden i stykker, så brug Parts-vejen, når props skal kunne smadres.

## Paletter
Skoven (godkendt 10. dec.) står i `PALET` og `ACCENT` i `scripts/proplib.py`: bark `#7a4a26`, blade `#4f9a2a`, gran `#2f7a3a`, bregne `#5aa82e`, sten `#8c8f96` (hver med lys top og mørk bund) + mos, bær, svamp, ved. Paletterne for savanne, snebjerg og vulkan er **ikke besluttet endnu** – foreslå 2–3 hovedfarver pr. biom og spørg ejerne. Farver skal være mættede og lidt mørkere, end man tror (lys og tone mapping bleger dem).

## Props-katalog (hvad spillet skal bruge, fra vaulten 10. dec.)
- **Wildwood Forest (M1):** løvtræ, grantræ, kampesten, små sten, busk, bregne, svamp, træstub (skabelonen). Banen v2 (`tools/byg_wildwood_forest.luau`) har også forhistoriske planter bygget af Parts: araukaria, junglertræ, træbregne, cykas, padderokker, blomster, træstamme, rede med æg, dinosaurskelet – de kan laves om til stil B.
- **Ved hver port:** skilt med level-krav og secret-nedtælling, æg-stander.
- **Hubben:** æg-podier (tutorial: 4 æg), hegn og navneskilt i plottene, kampesten i træningsområdet.
- **Senere biomer (M6):** pynt til Sunscorch Savanna, Frostpeak og Magma Mountain.

## Tjekliste (på billederne fra billeder.py)
- [ ] Studs: præcis 1 pr. blok, flugter med kanterne. Studs har samme størrelse som banens.
- [ ] Ingen farve-støj: hver flade er én rolig farve; kun lys top, grundfarve og mørk bund + få samlede accenter.
- [ ] Silhuetten kan genkendes fra oven og fra spillerens øjne; størrelsen passer til spilleren (5 studs).
- [ ] Intet hænger kun sammen på skrå; ingen løse blokke; intet svæver; bunden står på y = 0.
- [ ] Tynde ting (blade, rødder, horn) overlevede oprydningen.
- [ ] Under 2.000 trekanter pr. prop; `fast`-kasser dækker stammer og store sten.
- [ ] Hver prop har et engelsk PascalCase-navn, og `til_parts.py` giver et rimeligt antal Parts (træ under ~160).
- [ ] I Studio: props står på jorden, ikke på stien; smadring og genvækst virker i en playtest; ingen fejl i konsollen.

## Filer
- `scripts/proplib.py` – props-biblioteket: `ny`, `voks`, `farver`, `accent`, `zoner`, `prik`, `statisk`, `eksporter_saet` (GLB, klargoer.luau, viser), `PALET`, `ACCENT`.
- `scripts/eksempel_skov.py` – godkendt skabelon: Wildwood Forest, 8 props.
- `scripts/billeder.py` – oversigt, spillerens øjne, ét billede pr. prop og et ark.
- `scripts/til_parts.py` – props som Roblox-Parts: få store kasser pr. prop → Luau-script, der bygger skabeloner i `ServerStorage.Props.<Sæt>`.
- `scripts/voxlib.py` – samme motor som `stud-voxel-figurer` (former, voxelisering, greedy mesh med UV = 1 stud pr. blok).
- `assets/saet_skabelon.html` – 3D-viseren for et sæt.
- `assets/stud_1x1_color.png`, `assets/stud_1x1_normal_opengl.png` – stud-tekstur (MIT, se `LICENSE-dudeax-MIT.txt`).
