extends SceneTree

const MainScene = preload("res://scenes/main.tscn")
const TARGET_SIZE := Vector2i(1280, 720)
const GARAGE_STATES := [
	{"id": "racecar", "file": "garage-racecar.png"},
	{"id": "pickup", "file": "garage-pickup.png"},
	{"id": "taxi", "file": "garage-taxi.png"},
	{"id": "offroader", "file": "garage-offroad.png"},
	{"id": "sports_car", "file": "garage-sports.png"},
	{"id": "van", "file": "garage-van.png"},
	{"id": "boat", "file": "garage-boat.png"},
]

func _initialize() -> void:
	call_deferred("_capture_all")

func _capture_all() -> void:
	root.size = TARGET_SIZE
	var main := MainScene.instantiate()
	root.add_child(main)
	await process_frame
	main._settings.language = "cz"
	main._show_singleplayer()
	await process_frame
	await process_frame
	for state in GARAGE_STATES:
		main._select_vehicle(str(state.id))
		await process_frame
		await process_frame
		await _save_capture(main, str(state.file))

	await _capture_race(main, "racecar", "race-kitchen.png", 735910)
	await _capture_race(main, "boat", "race-bath-boat.png", 735911)
	main.queue_free()
	await process_frame
	print("PASS: seven vehicle garages and two six-entry race captures saved at 1280x720")
	quit(0)

func _capture_race(main: Node, vehicle_id: String, filename: String, seed_value: int) -> void:
	main._start_race(3, 6, vehicle_id, [], seed_value)
	await create_timer(0.35).timeout
	var race = main._current_race
	assert(race != null and race.cars.size() == 6, "race capture must contain six vehicles")
	for car in race.cars:
		car.set_physics_process(false)
	race.set_physics_process(false)
	await process_frame
	await process_frame
	await _save_capture(main, filename)
	race.queue_free()
	main._current_race = null
	await process_frame
	main._show_singleplayer()
	await process_frame

func _save_capture(_main: Node, filename: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	assert(image.get_width() == TARGET_SIZE.x and image.get_height() == TARGET_SIZE.y, "screenshot must be 1280x720: %s" % filename)
	var path := ProjectSettings.globalize_path("res://screenshots/%s" % filename)
	var error := image.save_png(path)
	assert(error == OK, "could not save screenshot: %s" % path)
	print("CAPTURED %s %dx%d" % [path, image.get_width(), image.get_height()])
