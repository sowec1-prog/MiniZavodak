extends SceneTree

const MainScene = preload("res://scenes/main.tscn")
const RaceScene = preload("res://scenes/race.tscn")

func _initialize() -> void:
	call_deferred("_run")

func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	push_error("FAIL: " + message)
	quit(1)

func _run() -> void:
	var profile_path := "user://vehicle-color-test.cfg"
	var main = MainScene.instantiate()
	root.add_child(main)
	await process_frame
	main._profile_path = profile_path
	main._load_settings(profile_path)
	main._show_singleplayer()
	await process_frame

	var palette = main._screen_root.find_child("VehicleColorPalette", true, false)
	_expect(palette is GridContainer, "garage should show a 16x16 color palette")
	if not palette is GridContainer:
		return
	_expect(palette.columns == 16, "palette should have 16 columns")
	_expect(palette.get_child_count() == 256, "palette should expose 256 colors")
	var first = palette.get_node_or_null("PaletteColor_000")
	var selected = palette.get_node_or_null("PaletteColor_137")
	_expect(first is Button and selected is Button, "palette buttons should have stable names")
	if not selected is Button:
		return
	var chosen: Color = selected.get_meta("paint_color")
	selected.emit_signal("pressed")
	await process_frame
	_expect(main._car_preview.paint.is_equal_approx(chosen), "garage preview should recolor immediately")
	_expect(main._settings.vehicle_colors.get("racecar", Color.BLACK).is_equal_approx(chosen), "selected color should be stored in player profile")
	var preview_sprite: Sprite2D = main._car_preview.get_node("VehicleSprite")
	_expect(preview_sprite.material is ShaderMaterial, "vehicle sprite should use a body-only paint shader")
	_expect(preview_sprite.material.get_shader_parameter("paint_color").is_equal_approx(chosen), "paint shader should receive selected color")

	var reload_main = MainScene.instantiate()
	root.add_child(reload_main)
	await process_frame
	reload_main._profile_path = profile_path
	reload_main._load_settings(profile_path)
	_expect(reload_main._settings.vehicle_colors.get("racecar", Color.BLACK).is_equal_approx(chosen), "profile should reload selected color")

	var race = RaceScene.instantiate()
	race.configure(1, 20261222, 6, "racecar", [], "cz", chosen)
	root.add_child(race)
	await process_frame
	_expect(race.cars[0].paint.is_equal_approx(chosen), "race player should use the saved paint color")
	for i in range(1, race.cars.size()):
		_expect(not race.cars[i].paint.is_equal_approx(chosen), "NPC paint must differ from the player's color")

	print("PASS: 256-color garage palette, instant body-only preview, profile persistence, race color, and distinct NPC paints")
	race.queue_free()
	main.queue_free()
	reload_main.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(profile_path))
	quit(0)
