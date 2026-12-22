extends Control

const RaceScene = preload("res://scenes/race.tscn")
const AudioManagerScript = preload("res://scripts/audio_manager.gd")
const VehicleCatalog = preload("res://scripts/vehicle_catalog.gd")
const GameLocalizationScript = preload("res://scripts/game_localization.gd")

const DEFAULT_CONTROLS := {
    "accelerate": KEY_W,
    "brake": KEY_S,
    "steer_left": KEY_A,
    "steer_right": KEY_D,
}
const CONTROL_TEXT_KEYS := {
    "accelerate": "controls.accelerate",
    "brake": "controls.brake",
    "steer_left": "controls.steer_left",
    "steer_right": "controls.steer_right",
}
const MENU_ICON_PATHS := {
    "menu.singleplayer": "res://assets/ui/menu_play.png",
    "menu.multiplayer": "res://assets/ui/menu_people.png",
    "menu.lobby": "res://assets/ui/menu_lobby.png",
    "menu.settings": "res://assets/ui/menu_settings.png",
}
var _localization = GameLocalizationScript.new()
var _active_page: String = "main"
var _selected_car: String = "racecar"
var _car_preview: RaceCar
var _car_preview_label: Label
var _map_label: Label
var _car_stats_label: Label
var _vehicle_buttons: Dictionary = {}
var _settings: Dictionary = {
    "controls": DEFAULT_CONTROLS.duplicate(),
    "music": 0.28,
    "effects": 0.42,
    "language": "cz",
}
var _screen_root: Control
var _audio_manager: Node
var _current_race: Node
var _pending_binding: String = ""
var _laps_option: OptionButton
var _field_size_option: SpinBox
var _language_button: MenuButton

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _load_settings()
    _apply_controls()
    _audio_manager = AudioManagerScript.new()
    add_child(_audio_manager)
    _audio_manager.set_volumes(float(_settings.music), float(_settings.effects))
    _show_main_menu()

func _language() -> String:
    var code := str(_settings.get("language", "cz")).to_lower()
    return code if _localization.get_supported_languages().has(code) else "cz"

func _text(key: String) -> String:
    return _localization.get_text(key, _language())

func _set_language(language: String) -> void:
    var code := language.to_lower()
    if not _localization.get_supported_languages().has(code):
        return
    var page := _active_page
    _settings.language = code
    _save_settings()
    match page:
        "singleplayer": _show_singleplayer()
        "multiplayer": _show_multiplayer()
        "lobby": _show_lobby()
        "settings": _show_settings()
        _: _show_main_menu()

func _on_language_option_selected(item_id: int) -> void:
    var languages := _localization.get_supported_languages()
    if item_id < 0 or item_id >= languages.size():
        return
    _set_language(languages[item_id])

func _add_language_selector(menu: bool = false) -> void:
    _language_button = MenuButton.new()
    _language_button.name = "LanguageSelector"
    var language := _language()
    _language_button.text = _localization.get_badge(language) + ("  ▼" if menu else "")
    _language_button.icon = load(_localization.get_flag_path(language))
    _language_button.tooltip_text = _localization.get_native_name(language)
    if menu:
        _language_button.position = Vector2(1068, 20)
        _language_button.custom_minimum_size = Vector2(180, 52)
        _language_button.size = Vector2(180, 52)
        _language_button.add_theme_constant_override("h_separation", 10)
        _style_main_language_button(_language_button)
    else:
        _language_button.position = Vector2(1096, 18)
        _language_button.custom_minimum_size = Vector2(146, 48)
        _language_button.size = Vector2(146, 48)
        _style_button(_language_button)
    var popup := _language_button.get_popup()
    var languages := _localization.get_supported_languages()
    for i in range(languages.size()):
        var code := languages[i]
        popup.add_icon_item(load(_localization.get_flag_path(code)), _localization.get_native_name(code), i)
    if menu:
        var popup_style := StyleBoxFlat.new()
        popup_style.bg_color = Color(0.105, 0.075, 0.052, 0.96)
        popup_style.border_color = Color("#f1d8a9")
        popup_style.set_border_width_all(2)
        popup_style.set_corner_radius_all(10)
        popup_style.content_margin_left = 8
        popup_style.content_margin_right = 8
        popup_style.content_margin_top = 8
        popup_style.content_margin_bottom = 8
        popup.add_theme_stylebox_override("panel", popup_style)
        popup.add_theme_color_override("font_color", Color("#fff3d8"))
        popup.add_theme_color_override("font_hover_color", Color("#372519"))
        popup.add_theme_color_override("font_pressed_color", Color("#372519"))
        popup.add_theme_color_override("font_focus_color", Color("#fff3d8"))
        popup.add_theme_font_size_override("font_size", 17)
    popup.id_pressed.connect(_on_language_option_selected)
    _screen_root.add_child(_language_button)

func _unhandled_input(event: InputEvent) -> void:
    if _pending_binding.is_empty():
        return
    if event is InputEventKey and event.pressed and not event.echo:
        var key_code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
        _settings.controls[_pending_binding] = key_code
        _pending_binding = ""
        _apply_controls()
        _save_settings()
        _show_settings()
        get_viewport().set_input_as_handled()

func _show_main_menu() -> void:
    _active_page = "main"
    _new_page(true)
    var panel := PanelContainer.new()
    panel.name = "MainMenuCard"
    panel.position = Vector2(40, 88)
    panel.custom_minimum_size = Vector2(448, 540)
    panel.size = Vector2(448, 540)
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color(0.075, 0.055, 0.038, 0.48)
    panel_style.border_color = Color(0.96, 0.82, 0.58, 0.68)
    panel_style.set_border_width_all(1)
    panel_style.set_corner_radius_all(18)
    panel_style.content_margin_left = 20
    panel_style.content_margin_right = 20
    panel_style.content_margin_top = 16
    panel_style.content_margin_bottom = 16
    panel_style.shadow_color = Color(0.08, 0.04, 0.02, 0.26)
    panel_style.shadow_size = 14
    panel_style.shadow_offset = Vector2(0, 5)
    panel.add_theme_stylebox_override("panel", panel_style)
    _screen_root.add_child(panel)

    var column := VBoxContainer.new()
    column.alignment = BoxContainer.ALIGNMENT_CENTER
    column.add_theme_constant_override("separation", 9)
    panel.add_child(column)
    var logo := TextureRect.new()
    logo.name = "MainLogo"
    logo.texture = load("res://assets/ui/menu_logo.png")
    logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    logo.custom_minimum_size = Vector2(398, 78)
    logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.add_child(logo)
    var subtitle := _label(_text("menu.kicker"), 13, Color("#fff0cf"))
    subtitle.name = "MenuSubtitle"
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_color_override("font_outline_color", Color("#342114"))
    subtitle.add_theme_constant_override("outline_size", 2)
    column.add_child(subtitle)
    _add_gap(column, 3)
    var singleplayer_button := _add_main_menu_action(column, "menu.singleplayer", _show_singleplayer, true)
    _add_main_menu_action(column, "menu.multiplayer", _show_multiplayer)
    _add_main_menu_action(column, "menu.lobby", _show_lobby)
    _add_main_menu_action(column, "menu.settings", _show_settings)
    _add_gap(column, 1)

    var quit_button := Button.new()
    quit_button.name = "MainMenuQuit"
    quit_button.text = _text("menu.quit")
    quit_button.custom_minimum_size = Vector2(0, 36)
    quit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    quit_button.focus_mode = Control.FOCUS_ALL
    quit_button.add_theme_font_size_override("font_size", 14)
    quit_button.add_theme_color_override("font_color", Color("#ead9bd"))
    quit_button.add_theme_color_override("font_hover_color", Color("#fff3d8"))
    var quit_normal := StyleBoxFlat.new()
    quit_normal.bg_color = Color(0.08, 0.06, 0.045, 0.32)
    quit_normal.border_color = Color(0.95, 0.83, 0.62, 0.28)
    quit_normal.set_border_width_all(1)
    quit_normal.set_corner_radius_all(9)
    quit_normal.content_margin_left = 12
    quit_normal.content_margin_right = 12
    quit_normal.content_margin_top = 5
    quit_normal.content_margin_bottom = 5
    quit_button.add_theme_stylebox_override("normal", quit_normal)
    var quit_hover := quit_normal.duplicate()
    quit_hover.bg_color = Color(0.25, 0.16, 0.095, 0.70)
    quit_hover.border_color = Color(0.96, 0.82, 0.58, 0.76)
    quit_button.add_theme_stylebox_override("hover", quit_hover)
    var quit_pressed := quit_normal.duplicate()
    quit_pressed.bg_color = Color(0.09, 0.055, 0.035, 0.85)
    quit_button.add_theme_stylebox_override("pressed", quit_pressed)
    var quit_focus := quit_normal.duplicate()
    quit_focus.border_color = Color("#fff2d6")
    quit_focus.set_border_width_all(3)
    quit_button.add_theme_stylebox_override("focus", quit_focus)
    quit_button.pressed.connect(func(): get_tree().quit())
    column.add_child(quit_button)

    var version := _label("v1.0.0", 11, Color("#f3e5c9"))
    version.name = "MenuVersion"
    version.anchor_left = 0.0
    version.anchor_right = 0.0
    version.anchor_top = 1.0
    version.anchor_bottom = 1.0
    version.offset_left = 24
    version.offset_top = -38
    version.offset_right = 110
    version.offset_bottom = -18
    _screen_root.add_child(version)
    var footer := _label(_text("menu.footer"), 11, Color("#f3e5c9"))
    footer.name = "MenuControls"
    footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    footer.anchor_left = 1.0
    footer.anchor_right = 1.0
    footer.anchor_top = 1.0
    footer.anchor_bottom = 1.0
    footer.offset_left = -530
    footer.offset_top = -40
    footer.offset_right = -24
    footer.offset_bottom = -18
    _screen_root.add_child(footer)
    singleplayer_button.grab_focus()


func _show_singleplayer() -> void:
    _active_page = "singleplayer"
    _new_page()
    var center := _centered_column(850)
    _add_back_row(center, _text("garage.title"), _text("garage.subtitle"))

    var showroom := HBoxContainer.new()
    showroom.alignment = BoxContainer.ALIGNMENT_CENTER
    showroom.add_theme_constant_override("separation", 14)
    center.add_child(showroom)
    var grid := GridContainer.new()
    grid.columns = 2
    grid.add_theme_constant_override("h_separation", 10)
    grid.add_theme_constant_override("v_separation", 9)
    showroom.add_child(grid)
    _vehicle_buttons.clear()
    for vehicle_id in VehicleCatalog.ids():
        var spec: Dictionary = VehicleCatalog.get_spec(vehicle_id)
        var button := Button.new()
        button.text = _text("car." + vehicle_id)
        button.custom_minimum_size = Vector2(205, 48)
        _style_button(button, vehicle_id == _selected_car)
        button.pressed.connect(_select_vehicle.bind(vehicle_id))
        grid.add_child(button)
        _vehicle_buttons[vehicle_id] = button

    var preview_panel := PanelContainer.new()
    preview_panel.custom_minimum_size = Vector2(290, 230)
    var preview_style := StyleBoxFlat.new()
    preview_style.bg_color = Color("#26363e")
    preview_style.corner_radius_top_left = 12
    preview_style.corner_radius_top_right = 12
    preview_style.corner_radius_bottom_left = 12
    preview_style.corner_radius_bottom_right = 12
    preview_style.content_margin_left = 12
    preview_style.content_margin_right = 12
    preview_style.content_margin_top = 8
    preview_style.content_margin_bottom = 8
    preview_panel.add_theme_stylebox_override("panel", preview_style)
    showroom.add_child(preview_panel)
    var preview_column := VBoxContainer.new()
    preview_column.alignment = BoxContainer.ALIGNMENT_CENTER
    preview_column.add_theme_constant_override("separation", 5)
    preview_panel.add_child(preview_column)
    var preview_area := Control.new()
    preview_area.custom_minimum_size = Vector2(260, 118)
    preview_column.add_child(preview_area)
    _car_preview = RaceCar.new()
    _car_preview.position = Vector2(130, 59)
    _car_preview.scale = Vector2(1.9, 1.9)
    preview_area.add_child(_car_preview)
    _car_preview_label = _label("", 18, Color("#f4bd4f"))
    _car_preview_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    preview_column.add_child(_car_preview_label)
    _map_label = _label("", 14, Color("#d7e0e1"))
    _map_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    preview_column.add_child(_map_label)
    _car_stats_label = _label("", 12, Color("#b9c9cc"))
    _car_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    preview_column.add_child(_car_stats_label)
    _refresh_vehicle_selection()

    var setup := HBoxContainer.new()
    setup.alignment = BoxContainer.ALIGNMENT_CENTER
    setup.add_theme_constant_override("separation", 16)
    center.add_child(setup)
    setup.add_child(_label(_text("garage.mode"), 16, Color("#d7e0e1")))
    _laps_option = OptionButton.new()
    _laps_option.add_item(_text("garage.lap1"), 1)
    _laps_option.add_item(_text("garage.lap3"), 3)
    _laps_option.add_item(_text("garage.lap5"), 5)
    _laps_option.select(1)
    _laps_option.custom_minimum_size = Vector2(150, 42)
    setup.add_child(_laps_option)
    var sprint := Button.new()
    sprint.text = _text("garage.sprint")
    sprint.disabled = true
    sprint.custom_minimum_size = Vector2(190, 42)
    setup.add_child(sprint)

    _add_menu_button(center, _text("garage.start"), func():
        _start_race(_laps_option.get_selected_id(), 6, _selected_car)
    , true)
    _add_back_button(center)

func _select_vehicle(vehicle_id: String) -> void:
    _selected_car = vehicle_id
    _refresh_vehicle_selection()

func _refresh_vehicle_selection() -> void:
    if not is_instance_valid(_car_preview) or not is_instance_valid(_map_label):
        return
    var spec: Dictionary = VehicleCatalog.get_spec(_selected_car)
    var display_name := _text("car." + _selected_car)
    _car_preview.configure(Vector2(130, 59), 0.0, _selected_car, display_name, true, 1.0, spec)
    _car_preview.scale = Vector2(1.9, 1.9)
    _car_preview_label.text = display_name
    _map_label.text = _text("garage.map") + "  •  " + _text("map." + str(spec.map)).to_upper()
    _car_stats_label.text = _text("car.stats") % [spec.max_speed, spec.acceleration, spec.handling, spec.mass]
    for vehicle_id in _vehicle_buttons:
        var button: Button = _vehicle_buttons[vehicle_id]
        var button_spec: Dictionary = VehicleCatalog.get_spec(str(vehicle_id))
        button.text = _text("car." + str(vehicle_id)) + ("  ✓" if str(vehicle_id) == _selected_car else "")
        _style_button(button, str(vehicle_id) == _selected_car)

func _show_multiplayer() -> void:
    _active_page = "multiplayer"
    _new_page()
    var center := _centered_column(620)
    _add_back_row(center, _text("multiplayer.title"), _text("multiplayer.offline"))
    var info := _panel_label(_text("multiplayer.info"))
    center.add_child(info)
    _add_gap(center, 8)
    _add_menu_button(center, _text("multiplayer.local"), _show_lobby, true)
    var online := Button.new()
    online.text = _text("multiplayer.online")
    online.disabled = true
    online.custom_minimum_size = Vector2(0, 52)
    center.add_child(online)
    _add_back_button(center)

func _show_lobby() -> void:
    _active_page = "lobby"
    _new_page()
    var center := _centered_column(720)
    _add_back_row(center, _text("lobby.title"), _text("lobby.subtitle"))
    var setup := HBoxContainer.new()
    setup.alignment = BoxContainer.ALIGNMENT_CENTER
    setup.add_theme_constant_override("separation", 12)
    center.add_child(setup)
    setup.add_child(_label(_text("lobby.field_size"), 16, Color("#d7e0e1")))
    _field_size_option = SpinBox.new()
    _field_size_option.min_value = 6
    _field_size_option.max_value = 10
    _field_size_option.step = 1
    _field_size_option.value = 6
    _field_size_option.custom_minimum_size = Vector2(100, 42)
    setup.add_child(_field_size_option)

    var slots := GridContainer.new()
    slots.columns = 2
    slots.add_theme_constant_override("h_separation", 12)
    slots.add_theme_constant_override("v_separation", 8)
    center.add_child(slots)
    for i in range(10):
        var slot := _panel_label(("01  •  " + _text("lobby.local_player")) if i == 0 else "%02d  •  %s" % [i + 1, _text("lobby.npc_slot")])
        slots.add_child(slot)

    _add_menu_button(center, _text("lobby.start"), func():
        _start_race(3, int(_field_size_option.value))
    , true)
    _add_back_button(center)

func _show_settings() -> void:
    _active_page = "settings"
    _new_page()
    var center := _centered_column(690)
    _add_back_row(center, _text("settings.title"), _text("settings.subtitle"))
    var controls_title := _label(_text("settings.controls"), 19, Color("#f4bd4f"))
    center.add_child(controls_title)
    for action in DEFAULT_CONTROLS.keys():
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 12)
        center.add_child(row)
        var caption := _label(_text(CONTROL_TEXT_KEYS[action]), 16, Color("#e8e4de"))
        caption.custom_minimum_size = Vector2(240, 38)
        row.add_child(caption)
        var key_button := Button.new()
        key_button.text = _key_name(int(_settings.controls[action]))
        key_button.custom_minimum_size = Vector2(170, 38)
        _style_button(key_button)
        key_button.pressed.connect(func(): _arm_key_binding(action, key_button))
        row.add_child(key_button)

    center.add_child(_label(_text("settings.sound"), 19, Color("#f4bd4f")))
    _add_volume_row(center, _text("settings.music"), "music")
    _add_volume_row(center, _text("settings.effects"), "effects")
    _add_menu_button(center, _text("settings.reset"), func():
        _settings.controls = DEFAULT_CONTROLS.duplicate()
        _apply_controls()
        _save_settings()
        _show_settings()
    )
    _add_back_button(center)

func _add_volume_row(parent: VBoxContainer, title: String, key: String) -> void:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 12)
    parent.add_child(row)
    var caption := _label(title, 15, Color("#e8e4de"))
    caption.custom_minimum_size = Vector2(150, 36)
    row.add_child(caption)
    var slider := HSlider.new()
    slider.min_value = 0.0
    slider.max_value = 1.0
    slider.step = 0.01
    slider.value = float(_settings[key])
    slider.custom_minimum_size = Vector2(300, 30)
    slider.value_changed.connect(func(value: float): _on_volume_changed(key, value))
    row.add_child(slider)
    var percent := _label("%d%%" % int(float(_settings[key]) * 100.0), 14, Color("#b9c9cc"))
    percent.custom_minimum_size = Vector2(48, 30)
    row.add_child(percent)
    slider.value_changed.connect(func(value: float): percent.text = "%d%%" % int(value * 100.0))

func _arm_key_binding(action: String, button: Button) -> void:
    _pending_binding = action
    button.text = _text("binding.prompt")

func _apply_controls() -> void:
    var alternates := {
        "accelerate": KEY_UP,
        "brake": KEY_DOWN,
        "steer_left": KEY_LEFT,
        "steer_right": KEY_RIGHT,
    }
    for action in DEFAULT_CONTROLS.keys():
        if not InputMap.has_action(action):
            InputMap.add_action(action)
        InputMap.action_erase_events(action)
        var key_event := InputEventKey.new()
        key_event.physical_keycode = int(_settings.controls.get(action, DEFAULT_CONTROLS[action]))
        InputMap.action_add_event(action, key_event)
        var alternate := InputEventKey.new()
        alternate.physical_keycode = int(alternates[action])
        InputMap.action_add_event(action, alternate)

func _load_settings() -> void:
    var config := ConfigFile.new()
    if config.load("user://settings.cfg") != OK:
        _settings.controls = DEFAULT_CONTROLS.duplicate()
        return
    for action in DEFAULT_CONTROLS.keys():
        _settings.controls[action] = int(config.get_value("controls", action, DEFAULT_CONTROLS[action]))
    _settings.music = float(config.get_value("audio", "music", 0.28))
    _settings.effects = float(config.get_value("audio", "effects", 0.42))
    var saved_language := str(config.get_value("ui", "language", "cz")).to_lower()
    _settings.language = saved_language if _localization.get_supported_languages().has(saved_language) else "cz"

func _save_settings() -> void:
    var config := ConfigFile.new()
    for action in DEFAULT_CONTROLS.keys():
        config.set_value("controls", action, int(_settings.controls[action]))
    config.set_value("audio", "music", float(_settings.music))
    config.set_value("audio", "effects", float(_settings.effects))
    config.set_value("ui", "language", _language())
    config.save("user://settings.cfg")

func _on_volume_changed(key: String, value: float) -> void:
    _settings[key] = value
    _audio_manager.set_volumes(float(_settings.music), float(_settings.effects))
    _save_settings()

func _start_race(laps: int, field_size: int, vehicle_id: String = "racecar", map_votes: Array = [], p_seed: int = 0) -> void:
    _clear_page()
    var race = RaceScene.instantiate()
    var race_seed := p_seed if p_seed != 0 else int(Time.get_ticks_usec() % 2147483647)
    race.configure(laps, race_seed, field_size, vehicle_id, map_votes, _language())
    race.menu_requested.connect(_show_main_menu)
    race.engine_speed_changed.connect(Callable(_audio_manager, "set_engine_speed"))
    add_child(race)
    _current_race = race

func _new_page(menu: bool = false) -> void:
    _clear_page()
    _screen_root = Control.new()
    _screen_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(_screen_root)
    var background := TextureRect.new()
    background.name = "MenuBackground"
    background.texture = load("res://assets/backgrounds/menu_table.png" if menu else "res://assets/backgrounds/menu_table_shared.png")
    background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    background.stretch_mode = TextureRect.STRETCH_SCALE
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _screen_root.add_child(background)
    if not menu:
        var tint := ColorRect.new()
        tint.color = Color(0.035, 0.045, 0.055, 0.55)
        tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        _screen_root.add_child(tint)
    _add_language_selector(menu)

func _clear_page() -> void:
    _pending_binding = ""
    _language_button = null
    if is_instance_valid(_current_race):
        _current_race.queue_free()
    _current_race = null
    if is_instance_valid(_screen_root):
        _screen_root.queue_free()
    _screen_root = null

func _centered_column(width: float) -> VBoxContainer:
    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _screen_root.add_child(center)
    var column := VBoxContainer.new()
    column.custom_minimum_size = Vector2(width, 0)
    column.alignment = BoxContainer.ALIGNMENT_CENTER
    column.add_theme_constant_override("separation", 11)
    center.add_child(column)
    return column

func _add_back_row(parent: VBoxContainer, title: String, subtitle: String) -> void:
    var heading := _label(title, 34, Color("#f4bd4f"))
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    parent.add_child(heading)
    var description := _label(subtitle, 16, Color("#b9c9cc"))
    description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    parent.add_child(description)
    _add_gap(parent, 8)

func _add_back_button(parent: VBoxContainer) -> void:
    _add_gap(parent, 4)
    _add_menu_button(parent, _text("ui.back"), _show_main_menu)

func _add_menu_button(parent: VBoxContainer, text: String, callback: Callable, primary: bool = false) -> Button:
    var button := Button.new()
    button.text = text
    button.custom_minimum_size = Vector2(0, 56)
    _style_button(button, primary)
    button.pressed.connect(callback)
    parent.add_child(button)
    return button

func _style_button(button: Button, primary: bool = false) -> void:
    button.add_theme_font_size_override("font_size", 20)
    button.add_theme_color_override("font_color", Color("#17242b" if primary else "#e8e4de"))
    button.add_theme_color_override("font_hover_color", Color("#17242b"))
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color("#f4bd4f" if primary else "#2c3b43")
    normal.border_color = Color("#fff0c8" if primary else "#9ba6a5")
    normal.set_border_width_all(2)
    normal.corner_radius_top_left = 10
    normal.corner_radius_top_right = 10
    normal.corner_radius_bottom_left = 10
    normal.corner_radius_bottom_right = 10
    normal.content_margin_left = 16
    normal.content_margin_right = 16
    normal.content_margin_top = 8
    normal.content_margin_bottom = 8
    button.add_theme_stylebox_override("normal", normal)
    var hover := normal.duplicate()
    hover.bg_color = Color("#ffd36d" if primary else "#3a505a")
    hover.shadow_color = Color(0.02, 0.04, 0.05, 0.25)
    hover.shadow_size = 7
    button.add_theme_stylebox_override("hover", hover)
    var pressed := normal.duplicate()
    pressed.bg_color = Color("#d79e31" if primary else "#21323a")
    button.add_theme_stylebox_override("pressed", pressed)

func _add_main_menu_action(parent: VBoxContainer, key: String, callback: Callable, primary: bool = false) -> Button:
    var button := Button.new()
    button.name = key.replace(".", "_")
    button.text = _text(key)
    button.icon = load(MENU_ICON_PATHS[key])
    button.set_meta("menu_key", key)
    button.add_to_group("main_menu_action")
    button.custom_minimum_size = Vector2(0, 57)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.alignment = HORIZONTAL_ALIGNMENT_LEFT
    button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
    button.focus_mode = Control.FOCUS_ALL
    button.add_theme_constant_override("h_separation", 14)
    button.add_theme_font_size_override("font_size", 19)
    button.pressed.connect(callback)
    _style_main_menu_action(button, primary)
    parent.add_child(button)
    return button

func _style_main_menu_action(button: Button, primary: bool = false) -> void:
    button.add_theme_color_override("font_color", Color("#fff4dd"))
    button.add_theme_color_override("font_hover_color", Color("#fff9ec"))
    button.add_theme_color_override("font_pressed_color", Color("#f3e1bf"))
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color(0.36, 0.19, 0.105, 0.94) if primary else Color(0.13, 0.09, 0.06, 0.82)
    normal.border_color = Color(0.97, 0.82, 0.55, 0.84) if primary else Color(0.95, 0.84, 0.66, 0.48)
    normal.set_border_width_all(1)
    normal.set_corner_radius_all(11)
    normal.content_margin_left = 16
    normal.content_margin_right = 14
    normal.content_margin_top = 8
    normal.content_margin_bottom = 8
    normal.shadow_color = Color(0.05, 0.025, 0.012, 0.30)
    normal.shadow_size = 5
    normal.shadow_offset = Vector2(0, 3)
    button.add_theme_stylebox_override("normal", normal)
    var hover := normal.duplicate()
    hover.bg_color = Color(0.54, 0.30, 0.14, 0.98) if primary else Color(0.27, 0.18, 0.11, 0.96)
    hover.border_color = Color("#fff0cb")
    hover.shadow_color = Color(0.04, 0.02, 0.01, 0.42)
    hover.shadow_size = 10
    hover.shadow_offset = Vector2(0, 5)
    button.add_theme_stylebox_override("hover", hover)
    var pressed := normal.duplicate()
    pressed.bg_color = Color(0.25, 0.12, 0.065, 0.98) if primary else Color(0.085, 0.055, 0.035, 0.98)
    pressed.shadow_size = 1
    pressed.shadow_offset = Vector2(0, 1)
    button.add_theme_stylebox_override("pressed", pressed)
    var focus := normal.duplicate()
    focus.border_color = Color("#fff1d1")
    focus.set_border_width_all(3)
    focus.shadow_color = Color(0.05, 0.025, 0.01, 0.42)
    focus.shadow_size = 10
    button.add_theme_stylebox_override("focus", focus)

func _style_main_language_button(button: MenuButton) -> void:
    button.focus_mode = Control.FOCUS_ALL
    button.add_theme_font_size_override("font_size", 16)
    button.add_theme_color_override("font_color", Color("#fff1d3"))
    button.add_theme_color_override("font_hover_color", Color("#fff9eb"))
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color(0.13, 0.09, 0.06, 0.88)
    normal.border_color = Color(0.97, 0.85, 0.65, 0.72)
    normal.set_border_width_all(1)
    normal.set_corner_radius_all(12)
    normal.content_margin_left = 11
    normal.content_margin_right = 13
    normal.content_margin_top = 7
    normal.content_margin_bottom = 7
    button.add_theme_stylebox_override("normal", normal)
    var hover := normal.duplicate()
    hover.bg_color = Color(0.27, 0.18, 0.11, 0.98)
    hover.border_color = Color("#fff0cb")
    button.add_theme_stylebox_override("hover", hover)
    var pressed := normal.duplicate()
    pressed.bg_color = Color(0.075, 0.05, 0.032, 0.98)
    button.add_theme_stylebox_override("pressed", pressed)
    var focus := normal.duplicate()
    focus.border_color = Color("#fff1d1")
    focus.set_border_width_all(3)
    button.add_theme_stylebox_override("focus", focus)

func _label(text: String, size: int, color: Color) -> Label:
    var label := Label.new()
    label.text = text
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", color)
    return label

func _panel_label(text: String) -> PanelContainer:
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(300, 46)
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#26363e")
    style.corner_radius_top_left = 8
    style.corner_radius_top_right = 8
    style.corner_radius_bottom_left = 8
    style.corner_radius_bottom_right = 8
    style.content_margin_left = 12
    style.content_margin_right = 12
    style.content_margin_top = 8
    style.content_margin_bottom = 8
    panel.add_theme_stylebox_override("panel", style)
    panel.add_child(_label(text, 14, Color("#e8e4de")))
    return panel

func _add_gap(parent: VBoxContainer, pixels: float) -> void:
    var gap := Control.new()
    gap.custom_minimum_size = Vector2(0, pixels)
    parent.add_child(gap)

func _key_name(key_code: int) -> String:
    return OS.get_keycode_string(key_code)
