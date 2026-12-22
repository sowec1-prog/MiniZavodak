# Mini závoďák — předávka

## Aktuální dodávka: kuchyňské menu a poličková garáž (22. 12. 2026)

- Dodaná pozadí `assets/backgrounds/menu_table.png` a `garage_shelves.png`, bez zapečených textů. Menu má samostatná tlačítka vlevo; ostatní stránky si ponechaly sdílené pozadí.
- Pět klikacích modelů na poličkách, zlaté zvýraznění výběru, detailní náhled a funkční paleta 16×16 (256 barev). Barvy se ukládají do profilu a přenášejí do závodu; maskovaný shader barví jen karoserii.
- Součástí návaznosti je opravený import celých modelů a odstranění dodávky/sporťáku. Kulečníková mapa zůstává.
- **17/17 testů PASS** (15 Godot, 2 Python), oba capture skripty PASS. Vizuálně ověřené `screenshots/main-menu.png` a `screenshots/garage.png`, oba **1280×720**.
- Godot 4.7.2: nově sestavený `hraj.exe` **132 253 648 B**; skutečné okno exportu 1280×720 zachyceno přes Win32 PrintWindow a vizuálně ověřeno s novou garáží.
- Inno Setup 6.7.3: `build/MiniZavodak-setup.exe` **49 845 735 B**, sestavení PASS. Instalace/odinstalace této nové sestavy nebyla znovu prováděna.
- Síťový test ověřuje barvy v lokálním host/client harnessu, nikoli plnou online hru z UI.
- Publikace dokončena: zdrojový commit `db930c4c663165d73f059c8ecb2f0d4884380313` pushnutý na `main`; fetch/read-back potvrdil shodný SHA i strom menu, pozadí a screenshotů.
- Stávající Release `v1.0.0`, ID `492655600`, přepsán v místě: `hraj.exe` asset ID `922516034` (**132 253 648 B**) a instalátor ID `922522654` (**49 845 735 B**). API read-back ověřil názvy, velikosti i SHA-256 digesty; záložní staré assety odstraněny až po ověření. Tag/verze zachovány. Tento záznam je v navazujícím dokumentačním commitu.
- Necommitovat `NUL`, EXE, cache, přístupové údaje ani lokální profily.
- Pozor: starší `tools/generate_surface_assets.py` umí přepsat dodané `menu_table.png`; bez záměru nahrazovat nové pozadí jej znovu nespouštět.

## Historické poznámky — následující velikosti a stav publikace jsou starší

## Aktuální změna: odebrání dvou vozidel

- Garáž a katalog nyní obsahují pouze `racecar`, `pickup`, `taxi`, `offroader` a `boat`.
- `sports_car` a `van` jsou odstraněné z katalogu, lokalizace, herních assetů, masek i screenshotů.
- Kulečníková mapa zůstává zachována; její integrační test ji spouští s `racecar` a mapovým hlasem.
- Změny této úpravy jsou lokální a zatím nejsou pushnuté na GitHub.

## Předchozí etapa: hlavní menu

Menu-only commit `179b63477f838d6eec25197a67e2ef4191d049bd` je pushnutý na `main`. Menu, mapy, fyzika, kolize a lobby nebyly součástí nynější etapy modelů.

## Historický záznam: první etapa modelů (původně sedm vozidel)

- Původní modelová etapa měla sedm vozidel; aktuální katalog a assety byly následně zredukovány na `racecar`, `pickup`, `taxi`, `offroader` a `boat`.
- Aktuální uživatelské WEBP zdroje jsou v `assets/vehicles/source/` a PNG/masky se regenerují přes `python tools/import_vehicle_models.py`.
- Zůstaly typové detaily závodáku, pickupu, taxi, teréňáku a člunu; staré assety dodávky a sporťáku jsou odstraněné.
- Aktuální capture má pět garážových screenshotů a dvě šestivozidlové závodní scény, všechny 1280×720.
- Zachycení: `tests/capture_vehicle_states.gd`. Test kvality textur: `tests/test_vehicle_art_quality.py`.

Přesné screenshoty:

- `screenshots/garage-racecar.png`
- `screenshots/garage-pickup.png`
- `screenshots/garage-taxi.png`
- `screenshots/garage-offroad.png`
- `screenshots/garage-boat.png`
- `screenshots/race-kitchen.png`
- `screenshots/race-bath-boat.png`

## Aktuální ověření

- `python tools/import_vehicle_models.py` — PASS.
- `python tests/test_vehicle_art_quality.py` — PASS.
- `14` Godot testů a `2` Python testy — **16/16 PASS**.
- Garážové a závodní capture skripty doběhly úspěšně; nové snímky mají 1280×720.
- Lokální `hraj.exe` je znovu sestavený (**128 534 584 B**) a spuštění prošlo bez chyby.
- Publikovaný základ před současnými místními změnami: `5b99494b9e8ca36f3612e58bb03d6e3bac48f47a` (`main` = `origin/main`). Starší modelový commit `fa0325258cfd976eff1fa48ba810160c74fb8a55` je historický.

## Předchozí Windows export a Release 1.0.0

- `hraj.exe` byl znovu exportován přes Godot 4.7.2; velikost **127 726 640 B**. Smoke test: běžel 5 sekund a měl viditelné okno `Mini závoďák`; potom byl zavřen.
- Inno Setup 6.7.3 úspěšně sestavil `build/MiniZavodak-setup.exe`, **45 612 734 B**.
- Stávající GitHub Release `v1.0.0` (release ID `492655600`) byl aktualizován v místě, bez nové verze. `hraj.exe` a `MiniZavodak-setup.exe` byly přečteny zpět z release API se shodnými názvy a velikostmi; původní assets už v release nejsou.
- Tento odstavec a hash zdrojového commitu jsou v navazujícím dokumentačním commitu; hlavní modelový commit zůstává uveden výše.

## Bezpečnost a rozsah

Nesměňovat do této etapy změny menu, map, fyziky, kolizí ani lobby. Necommitovat lokální artefakt `NUL` ani žádná hesla, Wi-Fi údaje či tokeny. Při publikaci Release 1.0.0 ponechat stejný tag/verzi.
