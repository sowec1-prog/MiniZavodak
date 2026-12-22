extends RefCounted

const SUPPORTED_LANGUAGES: Array[String] = ["cz", "sk", "en", "de", "uk"]
const NATIVE_NAMES := {
    "cz": "Čeština",
    "sk": "Slovenčina",
    "en": "English",
    "de": "Deutsch",
    "uk": "Українська",
}
const BADGES := {"cz": "CZ", "sk": "SK", "en": "EN", "de": "DE", "uk": "UK"}
const FLAGS := {
    "cz": "res://assets/backgrounds/flag_cz.png",
    "sk": "res://assets/backgrounds/flag_sk.png",
    "en": "res://assets/backgrounds/flag_en.png",
    "de": "res://assets/backgrounds/flag_de.png",
    "uk": "res://assets/backgrounds/flag_uk.png",
}

const TEXT := {
    "menu.kicker": {"cz":"ZÁVODY NA KUCHYŇSKÉM STOLE","sk":"PRETEKY NA KUCHYNSKOM STOLE","en":"RACING ON THE KITCHEN TABLE","de":"RENNEN AUF DEM KÜCHENTISCH","uk":"ПЕРЕГОНИ НА КУХОННОМУ СТОЛІ"},
    "menu.subtitle": {"cz":"Malá auta. Velké domácí okruhy.","sk":"Malé autá. Veľké domáce okruhy.","en":"Tiny cars. Huge home tracks.","de":"Kleine Autos. Große Heimstrecken.","uk":"Малі машинки. Великі домашні траси."},
    "menu.singleplayer": {"cz":"Singleplayer","sk":"Jeden hráč","en":"Singleplayer","de":"Einzelspieler","uk":"Одиночна гра"},
    "menu.multiplayer": {"cz":"Multiplayer","sk":"Viac hráčov","en":"Multiplayer","de":"Mehrspieler","uk":"Мережева гра"},
    "menu.lobby": {"cz":"Lobby","sk":"Lobby","en":"Lobby","de":"Lobby","uk":"Лобі"},
    "menu.settings": {"cz":"Nastavení","sk":"Nastavenia","en":"Settings","de":"Einstellungen","uk":"Налаштування"},
    "menu.quit": {"cz":"Ukončit hru","sk":"Ukončiť hru","en":"Quit game","de":"Spiel beenden","uk":"Вийти з гри"},
    "menu.footer": {"cz":"WASD / ŠIPKY  •  ESC = PAUZA","sk":"WASD / ŠÍPKY  •  ESC = PAUZA","en":"WASD / ARROWS  •  ESC = PAUSE","de":"WASD / PFEILE  •  ESC = PAUSE","uk":"WASD / СТРІЛКИ  •  ESC = ПАУЗА"},
    "garage.title": {"cz":"GARÁŽ","sk":"GARÁŽ","en":"GARAGE","de":"GARAGE","uk":"ГАРАЖ"},
    "garage.subtitle": {"cz":"Každý vůz má vlastní jízdní profil a určuje prostředí tratě.","sk":"Každé auto má vlastný jazdný profil a určuje prostredie trate.","en":"Each car has its own driving style and chooses the track setting.","de":"Jedes Auto hat ein eigenes Fahrprofil und bestimmt die Strecke.","uk":"Кожне авто має власний стиль їзди й обирає середовище траси."},
    "garage.mode": {"cz":"Režim okruh","sk":"Režim okruh","en":"Circuit mode","de":"Rennmodus","uk":"Режим кола"},
    "garage.lap1": {"cz":"1 kolo","sk":"1 kolo","en":"1 lap","de":"1 Runde","uk":"1 коло"},
    "garage.lap3": {"cz":"3 kola","sk":"3 kolá","en":"3 laps","de":"3 Runden","uk":"3 кола"},
    "garage.lap5": {"cz":"5 kol","sk":"5 kôl","en":"5 laps","de":"5 Runden","uk":"5 кіл"},
    "garage.sprint": {"cz":"Sprint A–B  •  PŘIPRAVUJE SE","sk":"Sprint A–B  •  PRIPRAVUJE SA","en":"Sprint A–B  •  COMING SOON","de":"Sprint A–B  •  DEMNÄCHST","uk":"Спринт A–B  •  НЕЗАБАРОМ"},
    "garage.start": {"cz":"START ZÁVODU","sk":"ŠTART PRETEKOV","en":"START RACE","de":"RENNEN STARTEN","uk":"ПОЧАТИ ПЕРЕГОНИ"},
    "garage.map": {"cz":"MAPA","sk":"MAPA","en":"TRACK","de":"STRECKE","uk":"ТРАСА"},
    "car.racecar": {"cz":"Závodák","sk":"Pretekár","en":"Racer","de":"Rennwagen","uk":"Гонщик"},
    "car.pickup": {"cz":"Pickup","sk":"Pickup","en":"Pickup","de":"Pickup","uk":"Пікап"},
    "car.taxi": {"cz":"Taxík","sk":"Taxík","en":"Taxi","de":"Taxi","uk":"Таксі"},
    "car.offroader": {"cz":"Teréňák","sk":"Terénne auto","en":"Off-roader","de":"Geländewagen","uk":"Позашляховик"},
    "car.sports_car": {"cz":"Sporťák","sk":"Športiak","en":"Sports car","de":"Sportwagen","uk":"Спорткар"},
    "car.van": {"cz":"Dodávka","sk":"Dodávka","en":"Van","de":"Transporter","uk":"Фургон"},
    "car.boat": {"cz":"Člun","sk":"Čln","en":"Boat","de":"Boot","uk":"Човен"},
    "car.stats": {"cz":"Rychlost %.0f  ·  Zrychlení %.0f\nOvladatelnost %.2f  ·  Hmotnost %.0f","sk":"Rýchlosť %.0f  ·  Zrýchlenie %.0f\nOvládateľnosť %.2f  ·  Hmotnosť %.0f","en":"Speed %.0f  ·  Acceleration %.0f\nHandling %.2f  ·  Weight %.0f","de":"Tempo %.0f  ·  Beschleunigung %.0f\nHandling %.2f  ·  Gewicht %.0f","uk":"Швидкість %.0f  ·  Розгін %.0f\nКерованість %.2f  ·  Маса %.0f"},
    "map.kitchen": {"cz":"Kuchyňský stůl","sk":"Kuchynský stôl","en":"Kitchen table","de":"Küchentisch","uk":"Кухонний стіл"},
    "map.workshop": {"cz":"Dílenský stůl","sk":"Dielenský stôl","en":"Workshop bench","de":"Werkbank","uk":"Майстерня"},
    "map.garden": {"cz":"Zahrada","sk":"Záhrada","en":"Garden","de":"Garten","uk":"Сад"},
    "map.bath": {"cz":"Vana s čluny","sk":"Vaňa s člnmi","en":"Bath & boats","de":"Badewanne","uk":"Ванна з човнами"},
    "map.billiards": {"cz":"Kulečníkový stůl","sk":"Biliardový stôl","en":"Billiards table","de":"Billardtisch","uk":"Більярдний стіл"},
    "multiplayer.title": {"cz":"MULTIPLAYER","sk":"VIAC HRÁČOV","en":"MULTIPLAYER","de":"MEHRSPIELER","uk":"МЕРЕЖЕВА ГРА"},
    "multiplayer.offline": {"cz":"Síťový server zatím není připojen.","sk":"Sieťový server zatiaľ nie je pripojený.","en":"The network server is not connected yet.","de":"Der Netzwerkserver ist noch nicht verbunden.","uk":"Мережевий сервер ще не підключено."},
    "multiplayer.info": {"cz":"Host rozhodne mapu podle většiny hlasů aut; při remíze ji vybere seedovaný los.\nTeď můžeš otestovat lokální hostovací lobby s doplněním NPC.","sk":"Hostiteľ určí mapu podľa väčšiny hlasov áut; pri remíze rozhodne náhodný seed.\nTeraz môžeš otestovať lokálnu lobby doplnenú o NPC.","en":"The host picks the map by car votes; a seeded draw breaks ties.\nTry a local host lobby with NPC fill-in.","de":"Der Host wählt die Strecke nach Fahrzeugstimmen; bei Gleichstand entscheidet ein Seed-Los.\nTeste eine lokale Lobby mit NPCs.","uk":"Господар обирає трасу за голосами авто; нічию вирішує випадковий seed.\nМожна випробувати локальне лобі з NPC."},
    "multiplayer.local": {"cz":"LOKÁLNÍ HOSTOVACÍ LOBBY","sk":"LOKÁLNE HOSTITEĽSKÉ LOBBY","en":"LOCAL HOST LOBBY","de":"LOKALE HOST-LOBBY","uk":"ЛОКАЛЬНЕ ЛОБІ ГОСПОДАРЯ"},
    "multiplayer.online": {"cz":"ONLINE PŘIPOJENÍ  •  PŘIPRAVUJE SE","sk":"ONLINE PRIPOJENIE  •  PRIPRAVUJE SA","en":"ONLINE PLAY  •  COMING SOON","de":"ONLINE-SPIEL  •  DEMNÄCHST","uk":"ОНЛАЙН  •  НЕЗАБАРОМ"},
    "lobby.title": {"cz":"LOBBY  /  LOKÁLNÍ HOST","sk":"LOBBY  /  LOKÁLNY HOST","en":"LOBBY  /  LOCAL HOST","de":"LOBBY  /  LOKALER HOST","uk":"ЛОБІ  /  ЛОКАЛЬНИЙ ГОСПОДАР"},
    "lobby.subtitle": {"cz":"Prázdná místa vyplní NPC. Online transport není zapojen.","sk":"Voľné miesta vyplnia NPC. Online prenos nie je zapojený.","en":"NPCs fill empty slots. Online play is not connected.","de":"NPCs füllen freie Plätze. Online-Spiel ist nicht verfügbar.","uk":"Вільні місця заповнять NPC. Онлайн-режим не підключено."},
    "lobby.field_size": {"cz":"Počet aut","sk":"Počet áut","en":"Cars","de":"Fahrzeuge","uk":"Автомобілі"},
    "lobby.local_player": {"cz":"MÍSTNÍ HRÁČ / ZÁVODÁK","sk":"MIESTNY HRÁČ / PRETEKÁR","en":"LOCAL PLAYER / RACER","de":"LOKALER SPIELER / RENNFAHRER","uk":"ЛОКАЛЬНИЙ ГРАВЕЦЬ / ГОНЩИК"},
    "lobby.npc_slot": {"cz":"NPC / VOLNÉ MÍSTO","sk":"NPC / VOĽNÉ MIESTO","en":"NPC / OPEN SLOT","de":"NPC / FREIER PLATZ","uk":"NPC / ВІЛЬНЕ МІСЦЕ"},
    "lobby.start": {"cz":"SPUSTIT HOSTOVACÍ TEST","sk":"SPUSTIŤ HOSTITEĽSKÝ TEST","en":"START HOST TEST","de":"HOST-TEST STARTEN","uk":"ЗАПУСТИТИ ТЕСТ ГОСПОДАРЯ"},
    "settings.title": {"cz":"NASTAVENÍ","sk":"NASTAVENIA","en":"SETTINGS","de":"EINSTELLUNGEN","uk":"НАЛАШТУВАННЯ"},
    "settings.subtitle": {"cz":"Ovládání se ukládá lokálně. Zvuk používá syntetické stopy.","sk":"Ovládanie sa ukladá lokálne. Zvuk používa syntetické stopy.","en":"Controls are saved locally. Audio uses generated tracks.","de":"Steuerung wird lokal gespeichert. Der Ton nutzt synthetische Spuren.","uk":"Керування зберігається локально. Звук створюється синтезатором."},
    "settings.controls": {"cz":"OVLÁDÁNÍ","sk":"OVLÁDANIE","en":"CONTROLS","de":"STEUERUNG","uk":"КЕРУВАННЯ"},
    "settings.sound": {"cz":"ZVUK","sk":"ZVUK","en":"AUDIO","de":"TON","uk":"ЗВУК"},
    "settings.music": {"cz":"Hudba","sk":"Hudba","en":"Music","de":"Musik","uk":"Музика"},
    "settings.effects": {"cz":"Efekty / motor","sk":"Efekty / motor","en":"Effects / engine","de":"Effekte / Motor","uk":"Ефекти / двигун"},
    "settings.reset": {"cz":"OBNOVIT VÝCHOZÍ OVLÁDÁNÍ","sk":"OBNOVIŤ PÔVODNÉ OVLÁDANIE","en":"RESET CONTROLS","de":"STEUERUNG ZURÜCKSETZEN","uk":"СКИНУТИ КЕРУВАННЯ"},
    "controls.accelerate": {"cz":"Plyn","sk":"Plyn","en":"Accelerate","de":"Gas","uk":"Прискорення"},
    "controls.brake": {"cz":"Brzda / zpátečka","sk":"Brzda / spiatočka","en":"Brake / reverse","de":"Bremse / Rückwärts","uk":"Гальмо / назад"},
    "controls.steer_left": {"cz":"Zatáčet vlevo","sk":"Zatáčať vľavo","en":"Steer left","de":"Links lenken","uk":"Поворот ліворуч"},
    "controls.steer_right": {"cz":"Zatáčet vpravo","sk":"Zatáčať vpravo","en":"Steer right","de":"Rechts lenken","uk":"Поворот праворуч"},
    "binding.prompt": {"cz":"Stiskni klávesu…","sk":"Stlač kláves…","en":"Press a key…","de":"Taste drücken…","uk":"Натисніть клавішу…"},
    "ui.back": {"cz":"ZPĚT","sk":"SPÄŤ","en":"BACK","de":"ZURÜCK","uk":"НАЗАД"},
    "race.pause_button": {"cz":"Ⅱ  Pauza","sk":"Ⅱ  Pauza","en":"Ⅱ  Pause","de":"Ⅱ  Pause","uk":"Ⅱ  Пауза"},
    "race.pause_title": {"cz":"PAUZA","sk":"PAUZA","en":"PAUSED","de":"PAUSE","uk":"ПАУЗА"},
    "race.resume": {"cz":"Pokračovat","sk":"Pokračovať","en":"Resume","de":"Weiter","uk":"Продовжити"},
    "race.return_menu": {"cz":"Zpět do menu","sk":"Späť do menu","en":"Back to menu","de":"Zurück zum Menü","uk":"До меню"},
    "race.lap": {"cz":"KOLO %d / %d","sk":"KOLO %d / %d","en":"LAP %d / %d","de":"RUNDE %d / %d","uk":"КОЛО %d / %d"},
    "race.finish_short": {"cz":"CÍL","sk":"CIEĽ","en":"FINISH","de":"ZIEL","uk":"ФІНІШ"},
    "race.position": {"cz":"%s   •   #%d / %d","sk":"%s   •   #%d / %d","en":"%s   •   #%d / %d","de":"%s   •   #%d / %d","uk":"%s   •   #%d / %d"},
    "race.seed": {"cz":"OKRUH %04d","sk":"OKRUH %04d","en":"TRACK %04d","de":"STRECKE %04d","uk":"ТРАСА %04d"},
    "race.finish_message": {"cz":"CÍL! Dokončil jsi %d kol.","sk":"CIEĽ! Dokončil si %d kôl.","en":"FINISH! You completed %d laps.","de":"ZIEL! Du hast %d Runden geschafft.","uk":"ФІНІШ! Ви проїхали %d кіл."},
    "shortcut.deadend": {"cz":"SLEPÁ","sk":"SLEPÁ","en":"DEAD END","de":"SACKGASSE","uk":"ТУПИК"},
    "shortcut.label": {"cz":"ZKRATKA","sk":"SKRATKA","en":"SHORTCUT","de":"ABKÜRZUNG","uk":"СКОРОЧЕННЯ"},
}

func get_supported_languages() -> Array[String]:
    return SUPPORTED_LANGUAGES.duplicate()

func get_native_name(language: String) -> String:
    return str(NATIVE_NAMES.get(language.to_lower(), NATIVE_NAMES["cz"]))

func get_badge(language: String) -> String:
    return str(BADGES.get(language.to_lower(), BADGES["cz"]))

func get_flag_path(language: String) -> String:
    return str(FLAGS.get(language.to_lower(), FLAGS["cz"]))

func get_text(key: String, language: String = "cz") -> String:
    var normalized := language.to_lower()
    var row: Dictionary = TEXT.get(key, {})
    return str(row.get(normalized, row.get("en", key)))
