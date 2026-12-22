# Vizuální a testovací report — Mini závoďák

**Datum:** 2026-12-22
**Engine:** Godot 4.7.2.stable.official.ed1daf0bf

## Vizuální změny

- Hlavní menu má teplou texturu kuchyňského stolu, původní ilustraci domácí dráhy s herními auty, talíř, hrnek, knihy a příbor.
- Velký titul a čtyři hlavní volby jsou čitelné; česká vlaječka a označení `CZ` jsou v horním rohu.
- Pět herních prostředí používá vlastní textury povrchu: kuchyňský stůl, dílenský stůl, zahrada, vana a kulečníkový stůl. Rekvizity mají doplněné stíny a odlesky.
- Anglický jazyk není implementovaný; položka v nabídce jazyka je proto označená jako připravovaná a vypnutá.

## Ověření

- Import projektu: **PASS** (`godot --headless --editor --path . --quit`)
- `test_vehicle_catalog.gd`: **PASS**
- `test_race_logic.gd`: **PASS**
- `test_race_scene.gd`: **PASS**
- `test_main_flow.gd`: **PASS**
- `test_track_generation.gd`: **PASS**
- `test_environment_generation.gd`: **PASS**
- `test_environment_integration.gd`: **PASS**
- `test_visual_style.gd`: **PASS** — menu, jazykový přepínač a všech pět textur povrchů

**Automatické testy:** 8 prošlo, 0 selhalo.

## Screenshoty

Všechny obrázky jsou z běžící Godot scény ve 1280×720. Mapy používají běžnou sledovací kameru hry; všech sedm PNG souborů prošlo kontrolou rozměrů.

- `screenshots/main-menu.png` — hlavní menu
- `screenshots/garage.png`
- `screenshots/map-kitchen.png` — kuchyňský stůl
- `screenshots/map-workshop.png` — dílenský stůl
- `screenshots/map-garden.png` — zahrada
- `screenshots/map-bath.png` — vana s čluny
- `screenshots/map-billiards.png` — kulečníkový stůl

## Rozsah

Grafika zůstává stylizovaná 2D ilustrace; nejde o 3D ani fotorealistické renderování. Síťové hraní, skutečné online lobby a anglická lokalizace se tímto vizuálním průchodem nemění.
