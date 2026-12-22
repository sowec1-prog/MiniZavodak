# Mini závoďák — herní základ

Godot 4 projekt pro Windows. Kód i grafika jsou vlastní; hra používá jen obecnou inspiraci žánrem top-down závodů malých aut.

## Aktuální stav

- Hlavní menu, garáž se sedmi vozidly a jejich jízdními statistikami.
- Singleplayer: jedno hráčské auto a pět NPC; lokální hostovací test podporuje pole 6–10 vozů s NPC doplněním.
- Pět tematických map: kuchyňský stůl, dílenský stůl, zahrada, vana s čluny a kulečníkový stůl. Volba vozu vybírá prostředí; vana používá pouze čluny.
- Procedurální rekvizity se generují deterministicky podle seedu (nejméně 36 na mapu), vykreslují se ve scéně a kolidují podle typu. Mléko a olej snižují přilnavost; vír přitahuje čluny; kapsy kulečníku zpomalí a vrátí vůz k dalšímu checkpointu.
- Kuchyňské knihy Arila/Odkaz a Dokonalá káva používají vyměnitelné obrázky z `assets/ads/`; jejich místa se generují podle seedu.
- Vozidla mají individuální rychlost, zrychlení, ovladatelnost a hmotnost. Simulace člunu používá vodní režim.
- Seedovaná trať s okraji, startovní čárou a checkpointy; počítání kol a kamera hráče.
- Vozidla používají vlastní PNG sprity generované v konzistentním stylu; karoserie mají tvarové rozdíly, lesk, okna, světla, kola a disky. Mapy se kreslí procedurálně s tematickými rekvizitami; závody vykreslují smykové stopy, prach a vodní brázdu.
- Menu nastavení ovládání/zvuku a syntetické zvukové stopy.

## Vizuální náhledy

Aktuální kontrolní snímky 1280×720 jsou ve složce `screenshots/`:

- `garage.png` — garáž a výběr vozu
- `map-kitchen.png` — kuchyňský stůl
- `map-workshop.png` — dílenský stůl
- `map-garden.png` — zahrada
- `map-bath.png` — vana s čluny
- `map-billiards.png` — kulečníkový stůl

PNG zdrojové sprity jsou v `assets/vehicles/`; regenerují se příkazem `python tools/generate_vehicle_sprites.py` (Pillow je potřeba jen pro regeneraci, ne pro hraní).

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
```

Snímky se pořizují v běžícím rendereru (ne headless):

```text
godot --path . --script tests/capture_garage.gd
```

Snímky tratí pořizuje skutečná závodní scéna při rozlišení 1280×720 se sledovací kamerou hry; patří sem i kulečníková mapa.
