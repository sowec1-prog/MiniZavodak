# Mini závoďák — herní základ

Godot 4 projekt pro Windows. Kód i grafika jsou vlastní; hra používá jen obecnou inspiraci žánrem top-down závodů malých aut.

## Aktuální stav

- Hlavní menu, garáž s pěti vozidly (`racecar`, `pickup`, `taxi`, `offroader`, `boat`) a jejich jízdními statistikami.
- Singleplayer: jedno hráčské auto a pět NPC; lokální hostovací test podporuje pole 6–10 vozů s NPC doplněním.
- Pět tematických map: kuchyňský stůl, dílenský stůl, zahrada, vana s čluny a kulečníkový stůl. Vana používá pouze čluny; kulečníková mapa zůstává dostupná přes hlasování o mapě.
- Procedurální rekvizity se generují deterministicky podle seedu (nejméně 36 na mapu), vykreslují se ve scéně a kolidují podle typu. Mléko a olej snižují přilnavost; vír přitahuje čluny; kapsy kulečníku zpomalí a vrátí vůz k dalšímu checkpointu.
- Kuchyně/jídelna: svět 6000×3600, uzavřený seedovaný křídový okruh na snídaňovém stole a lince, dřez, sporák a dva dřevěné přejezdy. Lokálně vytvořený 3D PBR podklad, žádný asfalt; kamera sleduje hráče.
- Minutové kolo: skutečný průjezd 92,583 s, konzervativní mez přes 512 seedů nejméně 71,658 s. Kuchyň má rychlostní limit 125 px/s (katalog v nezměněné garáži zůstává stejný); žádné umělé čekání v cíli.
- Auta a pevné rekvizity se oddělují, odrážejí a zpomalují; pohybové podkroky brání průjezdu skrz. Čitelná fyzická Arila leží na stole a nápis Dokonalá káva je na kolizním hrnku. Pád vrací na checkpoint s +3 s penalizací.
- Vozidla mají individuální rychlost, zrychlení, ovladatelnost a hmotnost. Simulace člunu používá vodní režim.
- Seedovaná trať s okraji, startovní čárou a checkpointy; počítání kol a kamera hráče.
- Vozidla používají vlastní PNG sprity v konzistentním top-down stylu; karoserie mají rozdílné tvary, lesk, okna, světla, kola a disky. Pět tematických povrchů má vlastní originální texturu se směrovým teplým světlem; props mají vrstvené stíny a odlesky. Závody vykreslují smykové stopy, prach a vodní brázdu.
- Hlavní menu používá vlastní scénu kuchyňského stolu, velký titul, jasnou hierarchii čtyř hlavních tlačítek a českou vlaječku v rohu. Přepnutí do angličtiny zatím není implementované.
- Menu nastavení ovládání/zvuku a syntetické zvukové stopy.

## Vizuální náhledy

Aktuální kontrolní snímky 1280×720 jsou ve složce `screenshots/`:

- `main-menu.png` — hlavní menu na kuchyňském stole
- `garage.png` — garáž a výběr vozu
- `map-kitchen.png` — kuchyňský stůl
- `map-workshop.png` — dílenský stůl
- `map-garden.png` — zahrada
- `map-bath.png` — vana s čluny
- `map-billiards.png` — kulečníkový stůl

Pět herních spriteů a jejich malovací masky jsou v `assets/vehicles/`; importují se ze zdrojových WEBP v `assets/vehicles/source/` příkazem `python tools/import_vehicle_models.py` (Pillow a NumPy jsou potřeba jen pro regeneraci, ne pro hraní).

Starší `python tools/generate_surface_assets.py` umí přepsat schválené pozadí menu — pro kuchyňskou aktualizaci jej nespouštěj. Samostatný podklad kuchyně se obnovuje lokálně přes `godot --path . --rendering-method forward_plus --script tools/render_kitchen_room.gd`; základní materiály přes `python tools/generate_kitchen_materials.py`.

Aktuální kuchyňské snímky 1280×720: `kitchen-start.png`, `kitchen-crossing.png`, `kitchen-counter.png`, `kitchen-collision.png` (navíc `kitchen-stove.png`). Zachycení: `godot --path . --script tests/capture_kitchen.gd`. Ověření této dodávky: 25/25 testů PASS; podrobnosti a hranice viz `HANDOFF.md`. Implementace a původní 3D render vznikly s pomocí IA.

PNG zdrojové sprity a ikona aplikace jsou ve složce `assets/`. Ikonu Windows tvoří `assets/icon.ico`; obnoví se příkazem `python tools/generate_app_icon.py`.

## Export Windows a instalátor

Exportní preset `Windows Desktop` vytvoří samostatný spustitelný soubor `hraj.exe` v kořeni projektu. Ikona Windows z `assets/icon.ico` se vloží do souboru EXE. `hraj.exe` je v Gitu ignorovaný; hotové binární soubory patří do GitHub Release.

Po exportu `hraj.exe` sestav český uživatelský instalátor příkazem Inno Setup 6 nad `installer/MiniZavodak.iss`. Výstup je `build/MiniZavodak-setup.exe`; instaluje do uživatelské složky Programy, vytvoří zástupce v nabídce Start, nabídne zástupce na ploše a zaregistruje běžnou odinstalaci ve Windows.

## Spuštění

Otevři `project.godot` v Godot 4.7.2 nebo spusť `run_game.bat` (vyžaduje `godot` v PATH). Výchozí závod má tři kola.

## Ovládání

- W / šipka nahoru: plyn
- S / šipka dolů: brzda a zpátečka
- A / šipka vlevo: zatočit vlevo
- D / šipka vpravo: zatočit vpravo
- Escape: pauza / návrat do menu

## Architektura a hranice prototypu

Simulace, katalog vozidel a pravidla závodu jsou oddělené od kreslení. Lokální závodní instance může být základem budoucí autority hostitele. Online transport, synchronizace hráčů a síťové lobby nejsou implementované. Aktuální testy pokrývají logiku lokálního závodu, nikoli síťové hraní.

## Zbývající práce

- Online autoritativní server a skutečné vzdálené lobby.
- Plnohodnotná podpora více lidských hráčů a samostatná kamera každého z nich.
- Sprint A–B, zkratky včetně slepých a rozšíření generátoru tratí.
- Další ladění grafiky, animací a zvukových efektů podle vizuální kontroly.

## Testy

Z kořene projektu:

```text
godot --headless --editor --path . --quit
godot --headless --path . --script tests/test_vehicle_catalog.gd
godot --headless --path . --script tests/test_race_logic.gd
godot --headless --path . --script tests/test_race_scene.gd
godot --headless --path . --script tests/test_main_flow.gd
godot --headless --path . --script tests/test_track_generation.gd
godot --headless --path . --script tests/test_environment_generation.gd
godot --headless --path . --script tests/test_environment_integration.gd
godot --headless --path . --script tests/test_visual_style.gd
```

Snímky se pořizují v běžícím rendereru (ne headless):

```text
godot --path . --script tests/capture_garage.gd
```

Snímky menu, garáže a všech pěti map pořizuje skutečná Godot scéna při rozlišení 1280×720; herní mapy používají běžnou sledovací kameru hry.
