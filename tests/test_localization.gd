extends SceneTree

const MainScene = preload("res://scenes/main.tscn")
const EXPECTED_LANGUAGES := ["cz", "sk", "en", "de", "uk"]
const EXPECTED_MENU := {
    "cz": "Singleplayer",
    "sk": "Jeden hráč",
    "en": "Singleplayer",
    "de": "Einzelspieler",
    "uk": "Одиночна гра",
}

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var localization_script = load("res://scripts/game_localization.gd")
    if not _check(localization_script != null, "five-language localization resource should exist"):
        quit(1)
        return
    var localization = localization_script.new()
    if not _check(localization.get_supported_languages() == EXPECTED_LANGUAGES, "supported language IDs should be CZ/SK/EN/DE/UK"):
        quit(1)
        return
    for language in EXPECTED_LANGUAGES:
        if not _check(not localization.get_text("menu.singleplayer", language).is_empty(), "menu label should be translated for %s" % language):
            quit(1)
            return

    var main = MainScene.instantiate()
    root.add_child(main)
    await process_frame
    if not _check(is_instance_valid(main._language_button), "menu language selector should exist"):
        quit(1)
        return
    if not _check(main._language_button.get_popup().get_item_count() == 5, "language selector should expose all five locales"):
        quit(1)
        return

    for language in EXPECTED_LANGUAGES:
        main._settings.language = language
        main._show_main_menu()
        await process_frame
        var menu_text := _collect_text(main._screen_root)
        if not _check(menu_text.contains(EXPECTED_MENU[language]), "menu should render in %s" % language):
            quit(1)
            return
        main._start_race(1, 6, "racecar")
        await process_frame
        if not _check(main._current_race.language == language, "race scene should receive %s locale" % language):
            quit(1)
            return
        main._current_race.queue_free()
        main._current_race = null
        await process_frame

    print("PASS: CZ/SK/EN/DE/UK language selector, translated menu and localized race state")
    main.queue_free()
    await process_frame
    quit(0)

func _collect_text(node: Node) -> String:
    var result := ""
    if node is Label or node is Button:
        result += str(node.text) + "\n"
    for child in node.get_children():
        result += _collect_text(child)
    return result

func _check(condition: bool, message: String) -> bool:
    if condition:
        return true
    printerr("FAIL: " + message)
    return false