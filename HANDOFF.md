# Mini závoďák — předávka

## Aktuální dodávka: minutová kuchyně, pevné kolize a čitelné rekvizity (22. 12. 2026)

- Svět **6000×3600**, dvě skutečně podporované plochy, dřez jako otvor, pevný sporák a dva dřevěné přejezdy. Originální podklad je lokální 3D PBR render `assets/backgrounds/kitchen_room.png` (**4096×2458**); generátor: `godot --path . --rendering-method forward_plus --script tools/render_kitchen_room.gd`. Jde o render, nikoli fotografii.
- Uzavřený 18bodový křídový okruh, žádný asfalt; bezpečné změny podle seedu, užitečné i slepé odbočky, normální kamera na hráči při zoomu 1,45. Plochy a vybavení zůstávají pevné, seed mění body a rekvizity — nejde o libovolně náhodnou topologii místnosti.
- Běžná fyzika hráče projela celé kolo za **92,583 s**, přes oba přejezdy, bez teleportování či čekání před cílem. Nezávislý test 512 seedů má konzervativní dolní mez **71,658 s** včetně legálních zkratek a poloměrů checkpointů. Kuchyň má vlastní skutečný rychlostní limit **125 px/s**; nejde o časovou závoru v cíli. Ostatní mapy a katalogové údaje v nezměněné garáži tento limit nemění.
- Auta používají orientované tělo 80×40, hmotnostní impulzy, odraz a trvalé oddělování i během cooldownu. Fyzika dělí pohyb na kroky nejvýše 4 px proti průjezdu skrz. Talíře/hrnky jsou pevné kruhy, velká Arila pevný obdélník 130×180; nárazy zpomalí a odrazí.
- **Arila leží na stole**, má celou čitelnou obálku, stránky a stín, viditelný rozměr odpovídá kolizi. **DOKONALÁ KÁVA je čitelný nápis přímo na keramickém hrnku**, nikoli jen logo na sáčku. NPC objíždějí předměty; všech pět dokončilo kolo za **94,800 simulovaných s**.
- Mléko je kluzké, okraje/prkna/dřez umožňují pád. Návrat na validovaný checkpoint, 1 s zastavení a **+3 s** penalizace, bez přidaného kola.
- **25/25 testů PASS** (20 Godot, 5 Python), včetně 31 kolizních kontrol, 89 runtime kontrol a dvou nativních renderových regresí. Úplný běh zkontrolován rodičovským agentem.
- Snímky z připravených skutečných herních stavů, normální follow kamera beze změny zoomu, všechny **1280×720**: `screenshots/kitchen-start.png`, `kitchen-crossing.png`, `kitchen-counter.png`, `kitchen-collision.png`; navíc `kitchen-stove.png`. Kolizní snímek používá opravdový solver, který auta zpomalil a oddělil; není to ruční výsledek odrazu.
- Chráněné `scripts/main.gd`, `scripts/vehicle_palette.gd`, `menu_table.png` a `garage_shelves.png` jsou SHA-256 shodné s počátkem zadání. Menu ani garáž se neměnily.
- Windows export **147 285 360 B**, instalátor **64 629 696 B**. Přes běžné menu a garáž byl spuštěn přesný nový export a vizuálně ověřena nová kuchyň. Instalace do izolované scratch složky, shoda nainstalovaného EXE a vytvoření Start zástupce PASS; následná odinstalace odstranila soubory, nově vytvořeného zástupce i registrační záznam. Před testem nebyla existující instalace ani dotčený zástupce. Desktopový zástupce nebyl v tomto testu zvolen.
- Pomoc IA při implementaci, originálním renderu a ověřování. Toto není fyzický test ani ověření online multiplayeru.
- Publikováno a vzdáleně ověřeno: zdrojový commit **`97c1589be7dbce274e27d3a9792cf9f3de4e81fd`** na `main`; všech 29 souborů dodávky má shodné Git blob ID na `origin/main`. Tento záznam je v následném dokumentačním commitu.
- Stejný Release **`v1.0.0` / ID `492655600`** přepsán v místě, bez nové verze: `hraj.exe` **147 285 360 B**, asset `922908198`, SHA-256 `673600b6464540e2c3f12e17e7399a6285d012bf7b50ddc7f618ab44bc2c89b4`; `MiniZavodak-setup.exe` **64 629 696 B**, asset `922915425`, SHA-256 `9d1dd402bd747382f11e9448acc6ef02f7fd23ca9560e77c77c7c2a561f1c417`. API read-back ověřil tag, ID, názvy, velikosti a digesty; staré zálohy byly odstraněny až po ověření obou nových souborů.
- Předchozí místní změna `screenshots/race-kitchen.png` a nesouvisející artefakt `NUL` zůstaly mimo commit a nebyly smazány.

## Historie: první kuchyňská dodávka — následující údaje jsou starší

## Předchozí dodávka: první mapa kuchyně / jídelna

- Mapa `kitchen` má svět **4000×2400**, snídaňový stůl a kamennou linku s dřezem a čtyřplotýnkovým sporákem. Dva dřevěné přejezdy vedou na linku a zpět.
- Trať je uzavřený 18bodový křídový okruh přímo na povrchu, bez asfaltu či šedého oválu. Délka přes 7500 herních px; kamera sleduje hráče při původním zoomu 1,45.
- Seed mění bezpečné body okruhu, rekvizity a 0–2 odbočky; některé jsou slepé. Zkratky nepřeskakují přejezdy.
- Kolizní předměty zpomalují, mléko snižuje přilnavost. Pád přes okraj/prkno nebo do dřezu vrací na poslední validovaný checkpoint, zastaví auto na 1 s a přidá **3 s** penalizace, bez udělení kola.
- Arila a Odkaz jsou malé fyzické knihy v trase; Dokonalá káva je štítek na kolizním sáčku, nikoli billboard. Kuchyňské sprity rekvizit se nyní vejdou celé do obdélníku místo oříznutého texture tile.
- Menu a garáž byly při této etapě chráněny porovnáním SHA-256 před/po: žádná změna oproti stavu při zadání. Dřívější hotové srovnání poliček je pouze uložené v samostatném předchozím commitu `1cc65d8`.
- **22/22 testů PASS** (18 Godot, 4 Python). Geometrie prověřena na 128 seedech; runtime test má 89 kontrol. Průjezdový test dokončí celé kolo běžnou fyzikou hráče a přes obě prkna, bez teleportování.
- `tests/capture_kitchen.gd` zachycuje skutečnou scénu ve čtyřech připravených herních stavech, s normální hráčovou kamerou a beze změny zoomu: `screenshots/kitchen-start.png`, `kitchen-crossing.png`, `kitchen-counter.png`, `kitchen-stove.png`. Vše **1280×720**, vizuálně zkontrolováno.
- Windows EXE i instalátor znovu sestaveny. Skutečné `hraj.exe` bylo spuštěno a přes normální menu/garáž otevřelo novou kuchyň; viditelné okno ověřeno. Nová instalace/odinstalace nebyla prováděna.
- Publikováno: zdrojový commit `7a12873e398b682826211bec9dbd78a927b11c92` na `main`, vzdálený SHA i klíčové soubory/screenshoty ověřeny po fetch.
- Stejný Release `v1.0.0` / ID `492655600` přepsán v místě: `hraj.exe` **135 914 576 B** (asset `922734954`), `MiniZavodak-setup.exe` **53 269 964 B** (asset `922741773`). API read-back ověřil názvy, velikosti a SHA-256 digesty proti lokálním souborům; záložní staré assety byly odstraněny až po úspěšném ověření. Tag ani verze se neměnily.
- Tento záznam o publikaci je v následném dokumentačním commitu; herní obsah je ve zdrojovém commitu výše.

## Historie před kuchyňskou mapou — níže uvedené velikosti a testové počty jsou starší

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
