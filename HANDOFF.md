# Mini závoďák — předávka

## Předchozí etapa: hlavní menu

Menu-only commit `179b63477f838d6eec25197a67e2ef4191d049bd` je pushnutý na `main`. Menu, mapy, fyzika, kolize a lobby nebyly součástí nynější etapy modelů.

## Aktuální etapa: modely vozidel a člunu

- Vyměněno všech sedm Sprite2D assetů: `racecar`, `pickup`, `taxi`, `offroader`, `sports_car`, `van`, `boat`.
- Textury zůstávají 768×432 RGBA s průhledným pozadím a dosavadní orientací/škálou. `tools/render_vehicle_sprites.gd` je autoritativní 3D renderer; `tools/generate_vehicle_sprites.py` ho spouští.
- Auta mají rozlišené karoserie, lak, stínování, kola s disky, skla, světla a typové znaky (křídlo, korba, TAXI, offroad kola/spare, dlouhá dodávka). Člun má trup, palubu, motor vzadu a vodní stopu.
- Garážové screenshoty všech sedmi vozidel a dvě závodní scény jsou v `screenshots/`, 1280×720. Vizuální kontrola: garážová vozidla jsou rozpoznatelná a nezakrytá; v `race-kitchen.png` je šest různých aut odděleně, v `race-bath-boat.png` šest člunů odděleně.
- Zachycení: `tests/capture_vehicle_states.gd`. Test kvality textur: `tests/test_vehicle_art_quality.py`.

Přesné screenshoty:

- `screenshots/garage-racecar.png`
- `screenshots/garage-pickup.png`
- `screenshots/garage-taxi.png`
- `screenshots/garage-offroad.png`
- `screenshots/garage-sports.png`
- `screenshots/garage-van.png`
- `screenshots/garage-boat.png`
- `screenshots/race-kitchen.png`
- `screenshots/race-bath-boat.png`

## Ověření

- `python tools/generate_vehicle_sprites.py` — PASS.
- `python tests/test_vehicle_art_quality.py` — PASS.
- Všech 13 `tests/test_*.gd` — PASS.
- Kompletní běh: **14/14 testů PASS**.
- Screenshot capture script doběhl úspěšně; všech devět souborů má 1280×720.
- Modelový commit: `fa0325258cfd976eff1fa48ba810160c74fb8a55` (pushnutý na `main`).

## Windows export a Release 1.0.0

- `hraj.exe` byl znovu exportován přes Godot 4.7.2; velikost **127 726 640 B**. Smoke test: běžel 5 sekund a měl viditelné okno `Mini závoďák`; potom byl zavřen.
- Inno Setup 6.7.3 úspěšně sestavil `build/MiniZavodak-setup.exe`, **45 612 734 B**.
- Stávající GitHub Release `v1.0.0` (release ID `492655600`) byl aktualizován v místě, bez nové verze. `hraj.exe` a `MiniZavodak-setup.exe` byly přečteny zpět z release API se shodnými názvy a velikostmi; původní assets už v release nejsou.
- Tento odstavec a hash zdrojového commitu jsou v navazujícím dokumentačním commitu; hlavní modelový commit zůstává uveden výše.

## Bezpečnost a rozsah

Nesměňovat do této etapy změny menu, map, fyziky, kolizí ani lobby. Necommitovat lokální artefakt `NUL` ani žádná hesla, Wi-Fi údaje či tokeny. Při publikaci Release 1.0.0 ponechat stejný tag/verzi.
