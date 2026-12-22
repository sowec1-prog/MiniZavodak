extends Control

const RaceScene = preload("res://scenes/race.tscn")
const AudioManagerScript = preload("res://scripts/audio_manager.gd")
const VehicleCatalog = preload("res://scripts/vehicle_catalog.gd")

const DEFAULT_CONTROLS := {
    "accelerate": KEY_W,
    "brake": KEY_S,
    "steer_left": KEY_A,
    "steer_right": KEY_D,
}
const CONTROL_LABELS := {
    "accelerate": "Plyn",
    "brake": "Brzda / zpátečka",
    "steer_left": "Zatáčet vlevo",
    "steer_right": "Zatáčet vpravo",
}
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
    _new_page(true)
    var panel := PanelContainer.new()
    panel.position = Vector2(38, 34)
    panel.size = Vector2(448, 650)
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color(0.045, 0.075, 0.10, 0.91)
    panel_style.border_color = Color(0.94, 0.72, 0.37, 0.90)
    panel_style.set_border_width_all(2)
    panel_style.set_corner_radius_all(20)
    panel_style.content_margin_left = 25
    panel_style.content_margin_right = 25
    panel_style.content_margin_top = 18
    panel_style.content_margin_bottom = 18
    panel.add_theme_stylebox_override("panel", panel_style)
    _screen_root.add_child(panel)

    var column := VBoxContainer.new()
    column.alignment = BoxContainer.ALIGNMENT_CENTER
    column.add_theme_constant_override("separation", 12)
    panel.add_child(column)
    var kicker := _label("ZÁVODY NA KUCHYŇSKÉM STOLE", 13, Color("#f4bd4f"))
    kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    column.add_child(kicker)
    var title_top := _label("Mini", 58, Color("#fff4db"))
    title_top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_top.add_theme_color_override("font_outline_color", Color("#17242b"))
    title_top.add_theme_constant_override("outline_size", 5)
    column.add_child(title_top)
    var title_bottom := _label("ZÁVOĎÁK", 50, Color("#ff8b38"))
    title_bottom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_bottom.add_theme_color_override("font_outline_color", Color("#402319"))
    title_bottom.add_theme_constant_override("outline_size", 4)
    column.add_child(title_bottom)
    var subtitle := _label("Malá auta. Velké domácí okruhy.", 16, Color("#e9dfcc"))
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    column.add_child(subtitle)
    _add_gap(column, 10)
    _add_menu_button(column, "Singleplayer  ›", _show_singleplayer, true)
    _add_menu_button(column, "Multiplayer  ›", _show_multiplayer)
    _add_menu_button(column, "Lobby  ›", _show_lobby)
    _add_menu_button(column, "Nastavení  ›", _show_settings)
    _add_gap(column, 2)
    var quit_button := _add_menu_button(column, "Ukončit hru", func(): get_tree().quit())
    quit_button.custom_minimum_size.y = 42
    quit_button.add_theme_font_size_override("font_size", 15)
    var footer := _label("WASD / ŠIPKY  •  ESC = PAUZA", 12, Color("#c7c9c4"))
    footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    column.add_child(footer)

    _language_button = MenuButton.new()
    _language_button.text = "CZ"
    _language_button.icon = load("res://assets/backgrounds/flag_cz.png")
    _language_button.tooltip_text = "Jazyk: Čeština"
    _language_button.position = Vector2(1084, 20)
    _language_button.custom_minimum_size = Vector2(162, 52)
    _language_button.size = Vector2(162, 52)
    _style_button(_language_button)
    var language_popup := _language_button.get_popup()
    language_popup.add_item("Čeština  ✓", 0)
    language_popup.add_item("English — připravuje se", 1)
    language_popup.set_item_disabled(1, true)
    _screen_root.add_child(_language_button)

func _show_singleplayer() -> void:
    _new_page()
    var center := _centered_column(850)
    _add_back_row(center, "GARÁŽ", "Každý vůz má vlastní jízdní profil a určuje prostředí tratě.")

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
        button.text = str(spec.name)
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
    _car_preview.scale = Vector2(2.4, 2.4)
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
    setup.add_child(_label("Režim okruh", 16, Color("#d7e0e1")))
    _laps_option = OptionButton.new()
    _laps_option.add_item("1 kolo", 1)
    _laps_option.add_item("3 kola", 3)
    _laps_option.add_item("5 kol", 5)
    _laps_option.select(1)
    _laps_option.custom_minimum_size = Vector2(150, 42)
    setup.add_child(_laps_option)
    var sprint := Button.new()
    sprint.text = "Sprint A–B  •  TODO"
    sprint.disabled = true
    sprint.custom_minimum_size = Vector2(190, 42)
    setup.add_child(sprint)

    _add_menu_button(center, "START ZÁVODU", func():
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
    _car_preview.configure(Vector2(130, 59), 0.0, _selected_car, str(spec.name), true, 1.0, spec)
    _car_preview.scale = Vector2(2.4, 2.4)
    _car_preview_label.text = str(spec.name)
    _map_label.text = "MAPA  •  " + VehicleCatalog.map_name(str(spec.map)).to_upper()
    _car_stats_label.text = "Rychlost %.0f  ·  Zrychlení %.0f\nOvladatelnost %.2f  ·  Hmotnost %.0f" % [spec.max_speed, spec.acceleration, spec.handling, spec.mass]
    for vehicle_id in _vehicle_buttons:
        var button: Button = _vehicle_buttons[vehicle_id]
        var button_spec: Dictionary = VehicleCatalog.get_spec(str(vehicle_id))
        button.text = str(button_spec.name) + ("  ✓" if str(vehicle_id) == _selected_car else "")
        _style_button(button, str(vehicle_id) == _selected_car)

func _show_multiplayer() -> void:
    _new_page()
    var center := _centered_column(620)
    _add_back_row(center, "MULTIPLAYER", "Síťový server zatím není připojen.")
    var info := _panel_label("Host rozhodne mapu podle většiny hlasů aut; při remíze ji vybere seedovaný los.\nTeď můžeš otestovat lokální hostovací lobby s doplněním NPC.")
    center.add_child(info)
    _add_gap(center, 8)
    _add_menu_button(center, "LOKÁLNÍ HOSTOVACÍ LOBBY", _show_lobby, true)
    var online := Button.new()
    online.text = "ONLINE PŘIPOJENÍ  •  TODO"
    online.disabled = true
    online.custom_minimum_size = Vector2(0, 52)
    center.add_child(online)
    _add_back_button(center)

func _show_lobby() -> void:
    _new_page()
    var center := _centered_column(720)
    _add_back_row(center, "LOBBY  /  LOKÁLNÍ HOST", "Prázdná místa vyplní NPC. Online transport není zapojen.")
    var setup := HBoxContainer.new()
    setup.alignment = BoxContainer.ALIGNMENT_CENTER
    setup.add_theme_constant_override("separation", 12)
    center.add_child(setup)
    setup.add_child(_label("Počet aut", 16, Color("#d7e0e1")))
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
        var slot := _panel_label(("01  •  MÍSTNÍ HRÁČ / ZÁVODÁK" if i == 0 else "%02d  •  NPC  /  VOLNÉ MÍSTO" % (i + 1)))
        slots.add_child(slot)

    _add_menu_button(center, "SPUSTIT HOSTOVACÍ TEST", func():
        _start_race(3, int(_field_size_option.value))
    , true)
    _add_back_button(center)

func _show_settings() -> void:
    _new_page()
    var center := _centered_column(690)
    _add_back_row(center, "NASTAVENÍ", "Ovládání se ukládá lokálně. Zvuk používá syntetické stopy.")
    var controls_title := _label("OVLÁDÁNÍ", 19, Color("#f4bd4f"))
    center.add_child(controls_title)
    for action in DEFAULT_CONTROLS.keys():
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 12)
        center.add_child(row)
        var caption := _label(CONTROL_LABELS[action], 16, Color("#e8e4de"))
        caption.custom_minimum_size = Vector2(240, 38)
        row.add_child(caption)
        var key_button := Button.new()
        key_button.text = _key_name(int(_settings.controls[action]))
        key_button.custom_minimum_size = Vector2(170, 38)
        _style_button(key_button)
        key_button.pressed.connect(func(): _arm_key_binding(action, key_button))
        row.add_child(key_button)

    center.add_child(_label("ZVUK", 19, Color("#f4bd4f")))
    _add_volume_row(center, "Hudba", "music")
    _add_volume_row(center, "Efekty / motor", "effects")
    _add_menu_button(center, "OBNOVIT VÝCHOZÍ OVLÁDÁNÍ", func():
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
    button.text = "Stiskni klávesu…"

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

func _save_settings() -> void:
    var config := ConfigFile.new()
    for action in DEFAULT_CONTROLS.keys():
        config.set_value("controls", action, int(_settings.controls[action]))
    config.set_value("audio", "music", float(_settings.music))
    config.set_value("audio", "effects", float(_settings.effects))
    config.save("user://settings.cfg")

func _on_volume_changed(key: String, value: float) -> void:
    _settings[key] = value
    _audio_manager.set_volumes(float(_settings.music), float(_settings.effects))
    _save_settings()

func _start_race(laps: int, field_size: int, vehicle_id: String = "racecar", map_votes: Array = []) -> void:
    _clear_page()
    var race = RaceScene.instantiate()
    race.configure(laps, int(Time.get_ticks_usec() % 2147483647), field_size, vehicle_id, map_votes)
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
    background.texture = load("res://assets/backgrounds/menu_table.png")
    background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    background.stretch_mode = TextureRect.STRETCH_SCALE
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _screen_root.add_child(background)
    var tint := ColorRect.new()
    tint.color = Color(0.035, 0.045, 0.055, 0.18 if menu else 0.55)
    tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _screen_root.add_child(tint)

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
    _add_menu_button(parent, "ZPĚT", _show_main_menu)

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
