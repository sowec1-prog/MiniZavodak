extends SceneTree

const MainScene = preload("res://scenes/main.tscn")
const LANGUAGES := ["cz", "sk", "en", "de", "uk"]
const MENU_KEYS := ["menu.singleplayer", "menu.multiplayer", "menu.lobby", "menu.settings"]

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    root.size = Vector2i(1280, 720)
    var main = MainScene.instantiate()
    root.add_child(main)
    await process_frame
    await process_frame

    var logo: Node = main._screen_root.find_child("MainLogo", true, false)
    if not _check(logo is TextureRect and logo.texture != null, "single-piece menu logo texture should be visible"):
        quit(1)
        return
    var subtitle: Node = main._screen_root.find_child("MenuSubtitle", true, false)
    if not _check(subtitle is Label, "localized table-racing subtitle should exist below the logo"):
        quit(1)
        return
    var card: Node = main._screen_root.find_child("MainMenuCard", true, false)
    if not _check(card is PanelContainer and card.size.x < 560.0, "button backing should be compact, not a 40-percent black slab"):
        quit(1)
        return
    var card_style: StyleBoxFlat = card.get_theme_stylebox("panel") as StyleBoxFlat
    if not _check(card_style != null and card_style.bg_color.a < 0.60, "menu backing should stay translucent so the tabletop remains visible"):
        quit(1)
        return

    for language in LANGUAGES:
        main._settings.language = language
        main._show_main_menu()
        await process_frame
        await process_frame
        var buttons: Array = get_nodes_in_group("main_menu_action")
        if not _check(buttons.size() == MENU_KEYS.size(), "%s should show four primary menu actions" % language):
            quit(1)
            return
        var font: Font = buttons[0].get_theme_font("font")
        for index in range(buttons.size()):
            var button: Button = buttons[index]
            var translated: String = main._text(MENU_KEYS[index])
            if not _check(button.text == translated, "%s action %s should use its localized label" % [language, MENU_KEYS[index]]):
                quit(1)
                return
            if not _check(button.icon != null, "%s action %s should have an icon" % [language, MENU_KEYS[index]]):
                quit(1)
                return
            if not _check(button.focus_mode == Control.FOCUS_ALL, "%s action %s should accept keyboard focus" % [language, MENU_KEYS[index]]):
                quit(1)
                return
            for state in ["normal", "hover", "pressed", "focus"]:
                if not _check(button.has_theme_stylebox_override(state), "%s action %s should define %s state" % [language, MENU_KEYS[index], state]):
                    quit(1)
                    return
            var font_size := button.get_theme_font_size("font_size")
            var label_width := font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
            var available_width := button.size.x - 124.0
            if not _check(label_width <= available_width, "%s label '%s' should fit without clipping" % [language, button.text]):
                quit(1)
                return
        var current_card: PanelContainer = main._screen_root.find_child("MainMenuCard", true, false)
        var current_subtitle: Label = main._screen_root.find_child("MenuSubtitle", true, false)
        var subtitle_font: Font = current_subtitle.get_theme_font("font")
        var subtitle_width := subtitle_font.get_string_size(current_subtitle.text, HORIZONTAL_ALIGNMENT_LEFT, -1, current_subtitle.get_theme_font_size("font_size")).x
        if not _check(subtitle_width <= current_card.size.x - 42.0, "%s subtitle should fit inside the menu card" % language):
            quit(1)
            return
        var quit_button: Button = main._screen_root.find_child("MainMenuQuit", true, false)
        var quit_font: Font = quit_button.get_theme_font("font")
        var quit_width := quit_font.get_string_size(quit_button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, quit_button.get_theme_font_size("font_size")).x
        if not _check(quit_width <= quit_button.size.x - 30.0, "%s quit label should fit without clipping" % language):
            quit(1)
            return
        var language_button: MenuButton = main._language_button
        if not _check(language_button.text.begins_with(language.to_upper()) and language_button.text.contains("▼"), "%s selector should show its code and dropdown arrow" % language):
            quit(1)
            return
        var popup := language_button.get_popup()
        if not _check(popup.get_item_count() == LANGUAGES.size(), "%s selector should expose five locales" % language):
            quit(1)
            return
        for index in range(LANGUAGES.size()):
            var native_name: String = main._localization.get_native_name(LANGUAGES[index])
            if not _check(popup.get_item_text(index) == native_name, "%s language popup should preserve native name %s" % [language, native_name]):
                quit(1)
                return
        buttons[0].grab_focus()
        await process_frame
        if not _check(buttons[0].has_focus(), "%s Singleplayer action should receive keyboard focus" % language):
            quit(1)
            return

    print("PASS: menu composition, compact panel, four icon actions, focus/pressed states, and CZ/SK/EN/DE/UK text fit")
    main.queue_free()
    await process_frame
    quit(0)

func _check(condition: bool, message: String) -> bool:
    if condition:
        return true
    printerr("FAIL: " + message)
    return false
