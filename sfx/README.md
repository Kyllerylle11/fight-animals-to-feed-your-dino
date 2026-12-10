# Lydeffekter

Alle lyde er lavet fra bunden med `sfx.py` (ingen licens-problemer). WAV, 44,1 kHz, mono. Filnavnene er på engelsk, fordi de bruges i spillet.
Upload dem til Roblox som lyd og afspil dem med `Sound`-objekter.

## Mapper
| Mappe | Fil | Hvornår |
|---|---|---|
| combat/ | hit_01 … hit_05.wav | Hvert slag. Vælg en tilfældig (aldrig den samme to gange i træk) og sæt PlaybackSpeed 0,9–1,1 |
| roars/<art>/ | roar_01.wav, roar_02.wav | Dinoens brøl (skift mellem de to) |
| roars/<art>/ | death_roar.wav | Når dinoen er besejret og vakler |
| defeat/ | body_fall.wav | Når den rammer jorden |
| defeat/ | poof.wav | Når den springer i blokke |
| rewards/ | coins_spill.wav | Mønterne spredes |
| rewards/ | coin_land.wav | En mønt lander (brug sparsomt) |
| rewards/ | coin_pickup.wav | Mønt/kød samles op (lidt højere PlaybackSpeed for hver) |
| rewards/ | pickup_whoosh.wav | Mønter/kød begynder at flyve til spilleren |
| rewards/ | meat_bounce.wav | Kødet hopper på jorden |
| rewards/ | meat_reveal.wav | Kødets sjældenhed vises |

## Brøl pr. art
Hver dino har sit eget brøl (`roars/triceratops`, `roars/baryonyx`, `roars/ceratosaurus`, `roars/velociraptor`, og `roars/standard` til dinoer uden eget endnu).
Ny dino: tilføj den i `ARTER` nederst i `sfx.py` (kopiér `standard` og ret tonehøjde, vokal, knurren og skrig) og kør `python3 sfx.py .` her i mappen.
