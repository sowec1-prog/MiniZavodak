extends SceneTree

const RaceScene = preload("res://scenes/race.tscn")
const SIZE := Vector2i(1280, 720)

func _initialize() -> void:
    call_deferred("_capture")

func _capture() -> void:
    root.size = SIZE
    for action in ["accelerate", "brake", "steer_left", "steer_right"]:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
    var race = RaceScene.instantiate()
    race.configure(3, 20261222, 6, "racecar", ["kitchen"], "cz")
    root.add_child(race)
    race.set_physics_process(false)
    await process_frame
    var camera: Camera2D = race.cameras_by_player["local_player_1"]
    if camera.zoom != Vector2(1.45, 1.45):
        printerr("FAIL: captures must use the unchanged close-follow camera")
        quit(1)
        return
    await create_timer(1.0).timeout
    await _save("kitchen-start.png")
    var player = race.cars[0]
    # Authored gameplay states: move only the player, never camera framing or zoom.
    var states := [
        {"file": "kitchen-crossing.png", "position": Vector2(2230, 1010), "heading": 0.0},
        {"file": "kitchen-counter.png", "position": Vector2(3330, 610), "heading": 0.4},
        {"file": "kitchen-stove.png", "position": Vector2(3430, 1180), "heading": PI * 0.5},
    ]
    for state in states:
        player.sim.position = state.position
        player.sim.heading = state.heading
        player.sim.speed = 0.0
        player._sync_transform()
        await create_timer(1.2).timeout
        await _save(state.file)
    race.queue_free()
    await process_frame
    print("PASS: four kitchen gameplay-state captures at 1280x720; normal player-follow camera, no overview")
    quit(0)

func _save(filename: String) -> void:
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    var dir := ProjectSettings.globalize_path("res://screenshots")
    DirAccess.make_dir_recursive_absolute(dir)
    if image.get_size() != SIZE or image.save_png(dir.path_join(filename)) != OK:
        printerr("FAIL: kitchen capture " + filename)
        quit(1)
        return
    print("CAPTURED " + filename + " 1280x720")
