# Mini závoďák — předávka

## Aktuální etapa

Úpravy se týkají **pouze hlavního menu**. Neměnit mapy, fyziku, kolize, člun ani logiku lobby. Výběr singleplayeru, multiplayeru, lobby a nastavení dál volá původní handlery.

## Menu

- Nové celoobrazovkové teplé dřevěné pozadí bez dráhy a debug značek: `assets/backgrounds/menu_table.png`.
- `assets/backgrounds/menu_table_shared.png` je kopie původního pozadí z HEAD před redizajnem. `_new_page(false)` ho používá, aby garáž, multiplayer, lobby a nastavení nezměnily vzhled.
- Wordmark a ikony: `assets/ui/menu_logo.png`, `menu_play.png`, `menu_people.png`, `menu_lobby.png`, `menu_settings.png`.
- Generátor menu assetů: `tools/generate_menu_assets.py` (Pillow; preferuje Windows font Candara Bold, má fallback).
- Lokalizace zůstává CZ/SK/EN/DE/UK; rozměry textů v hlavních tlačítkách, podtitulu a ukončení pokrývá `tests/test_main_menu_layout.gd`.
- Hlavní menu nepřidává hráčský profil: projekt ho zatím neukládá.

## Vizuální důkazy

Všechny soubory mají 1280×720:

- `screenshots/main-menu.png`
- `screenshots/main-menu-focus-singleplayer.png`
- `screenshots/main-menu-language-open.png`

Zachycení stavů: `tests/capture_main_menu_states.gd`.

## Ověření

1. `godot --headless --editor --path . --quit`
2. Spusť všechny `tests/test_*.gd` přes `godot --headless --path . --script <test>` (každý samostatný proces; ukončení s nenulovým kódem je chyba).
3. Pro vizuální screenshoty spusť bez `--headless`: `godot --path . --script tests/capture_main_menu_states.gd`.
4. Zkontroluj, že staging/commit obsahuje jen hlavní menu, jeho assety, tři screenshoty, testy a tento HANDOFF. `NUL` je lokální Windows artefakt, nestagovat.

Tato etapa nevyžaduje export hry ani změnu GitHub Release; po jednom menu-only commitu pushni `main` a ověř remote SHA.
