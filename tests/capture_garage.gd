extends SceneTree

const MainScene = preload("res://scenes/main.tscn")
const SHOTS_DIR := "C:/Users/David/Desktop/MiniZavodak/screenshots"
const TARGET_SIZE := Vector2i(1280, 720)

func _initialize() -> void:
    call_deferred("_capture")

func _capture() -> void:
    DirAccess.make_dir_recursive_absolute(SHOTS_DIR)
    root.size = TARGET_SIZE
    var main = MainScene.instantiate()
    root.add_child(main)
    main._settings.language = "cz"
    await process_frame
    main._show_main_menu()
    await process_frame
    await process_frame
    await _save_capture("main-menu.png")
    main._show_singleplayer()
    await process_frame
    await process_frame
    await _save_capture("garage.png")

    var map_setups := [
        {"name": "kitchen", "vehicle": "racecar"},
        {"name": "workshop", "vehicle": "pickup"},
        {"name": "garden", "vehicle": "offroader"},
        {"name": "bath", "vehicle": "boat"},
        {"name": "billiards", "vehicle": "racecar", "votes": ["billiards"]},
    ]
    for index in range(map_setups.size()):
        var setup: Dictionary = map_setups[index]
        var votes: Array = setup.get("votes", [])
        main._start_race(3, 6, str(setup.vehicle), votes, 735910 + index)
        main._current_race.set_physics_process(false)
        await create_timer(0.9).timeout
        var race = main._current_race
        var camera: Camera2D = race.cameras_by_player.values()[0]
        assert(camera.zoom.x >= 1.3, "map screenshot should use the close-follow camera")
        await _save_capture("map-%s.png" % str(setup.name))
        race.queue_free()
        main._current_race = null
        await process_frame

    main.queue_free()
    await process_frame
    print("SCREENSHOTS: main menu, garage, and kitchen, workshop, garden, bath and billiards maps at 1280x720")
    quit(0)

func _save_capture(filename: String) -> void:
    await RenderingServer.frame_post_draw
    var path := SHOTS_DIR + "/" + filename
    var image := root.get_texture().get_image()
    assert(image.get_width() == TARGET_SIZE.x and image.get_height() == TARGET_SIZE.y, "screenshot must be 1280x720: %s" % filename)
    var error := image.save_png(path)
    assert(error == OK, "could not save screenshot: %s" % path)
    print("CAPTURED %s %dx%d" % [path, image.get_width(), image.get_height()])
