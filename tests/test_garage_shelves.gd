extends SceneTree

const MainScene = preload("res://scenes/main.tscn")
const IDS := ["racecar", "pickup", "taxi", "offroader", "boat"]
# Conservative interiors traced from the supplied photo: never cross the wooden dividers.
const CUBBY_INTERIORS := [Rect2(394, 171, 120, 83), Rect2(531, 159, 119, 93), Rect2(666, 148, 147, 100), Rect2(394, 278, 120, 74), Rect2(532, 280, 119, 78)]

func _initialize() -> void:
    call_deferred("_run")

func _check(condition: bool, message: String) -> bool:
    if condition:
        return true
    printerr("FAIL: " + message)
    quit(1)
    return false

func _run() -> void:
    root.size = Vector2i(1280, 720)
    var main = MainScene.instantiate()
    main._profile_path = "user://garage-shelves-test.cfg"
    root.add_child(main)
    await process_frame
    main._show_singleplayer()
    await process_frame
    await process_frame
    if not _check(main._vehicle_buttons.size() == 5, "retain exactly five vehicle choices"):
        return
    for index in range(IDS.size()):
        var id: String = IDS[index]
        var button: Button = main._vehicle_buttons[id]
        if not _check(CUBBY_INTERIORS[index].encloses(button.get_global_rect()), id + " must stay inside one photographed cubby without crossing wood dividers"):
            return
        var car = button.get_node_or_null("ShelfVehicle")
        if not _check(car is RaceCar and car.vehicle_id == id, id + " should render its actual RaceCar sprite on the shelf"):
            return
        if not _check(car.get_node_or_null("VehicleSprite") is Sprite2D, id + " should show a textured vehicle"):
            return
        if not _check(button.get_rect().size.x >= RaceCar.SPRITE_SIZE.x * car.scale.x, id + " sprite should fit its slot"):
            return
        button.pressed.emit()
        if not _check(main._selected_car == id and main._car_preview.vehicle_id == id, "shelf selection should update detail preview"):
            return
        var style: StyleBoxFlat = button.get_theme_stylebox("normal")
        if not _check(style.bg_color.a < 0.4 and style.border_color.is_equal_approx(Color("#f4bd4f")), "selected shelf should have subtle plate and gold ring"):
            return
    var detail = main._screen_root.find_child("GarageDetail", true, false)
    if not _check(detail is Control and detail.get_global_rect() == Rect2(400, 390, 600, 180), "detail should fit lower worktop"):
        return
    if not _check(main._car_preview_label.text == main._text("car.boat") and not main._car_stats_label.text.is_empty(), "detail should show chosen name and stats"):
        return
    if not _check(main._laps_option.get_selected_id() == 3, "keep three-lap race configuration"):
        return
    var panel: PanelContainer = main._screen_root.find_child("VehicleColorPanel", true, false)
    if not _check(panel.get_global_rect() == Rect2(1042, 160, 225, 350), "palette panel should fit the narrow right margin"):
        return
    var palette: GridContainer = panel.find_child("VehicleColorPalette", true, false)
    if not _check(palette.columns == 16 and main._vehicle_color_buttons.size() == 256, "retain all 256 paint colors"):
        return
    var chosen: Color = main._vehicle_color_buttons[137].get_meta("paint_color")
    main._vehicle_color_buttons[137].pressed.emit()
    for id in IDS:
        var shelf: RaceCar = main._vehicle_buttons[id].get_node("ShelfVehicle")
        if not _check(shelf.paint.is_equal_approx(main._current_vehicle_color(id)), "refresh should keep every shelf paint in sync"):
            return
    if not _check(main._car_preview.paint.is_equal_approx(chosen), "palette should repaint selected detail immediately"):
        return
    for button in main._vehicle_color_buttons:
        if not _check(button.size.x >= 12 and button.size.y >= 12 and panel.get_global_rect().encloses(button.get_global_rect()), "paint cells should be usable and fit inside panel"):
            return
    var background: TextureRect = main._screen_root.get_node("MenuBackground")
    if not _check(background.texture != null and background.texture.resource_path == "res://assets/backgrounds/garage_shelves.png", "only garage should use supplied shelves background"):
        return
    for child in main._screen_root.get_children():
        if not _check(not child is ColorRect, "garage should not have a full-screen dark tint"):
            return
    var setup: Control = main._screen_root.get_node("GarageRaceSetup")
    if not _check(Rect2(0, 0, 1280, 720).encloses(setup.get_global_rect()), "race controls should fit inside screen"):
        return
    if OS.get_cmdline_user_args().has("--garage-capture"):
        await RenderingServer.frame_post_draw
        var capture_path := OS.get_environment("LOCALAPPDATA").path_join("hermes/cache/scratch/garage-shelves-ui.png")
        var capture_error := root.get_texture().get_image().save_png(capture_path)
        if not _check(capture_error == OK, "native garage screenshot should save"):
            return
        print("CAPTURE: " + capture_path)
    main._show_settings()
    background = main._screen_root.get_node("MenuBackground")
    if not _check(background.texture.resource_path == "res://assets/backgrounds/menu_table_shared.png", "settings should retain shared background"):
        return
    main._show_main_menu()
    background = main._screen_root.get_node("MenuBackground")
    if not _check(background.texture.resource_path == "res://assets/backgrounds/menu_table.png", "main menu should retain its own background"):
        return
    print("PASS: five shelf sprites, selection, detail, race setup, 256 live paints, palette bounds, and page-specific backgrounds")
    main.queue_free()
    await process_frame
    DirAccess.remove_absolute(ProjectSettings.globalize_path("user://garage-shelves-test.cfg"))
    quit(0)
