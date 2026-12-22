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
    var bridge: Rect2 = race.kitchen_layout.bridges[0].rect
    var stove: Rect2 = race.kitchen_layout.fixtures[1].rect
    var sink: Rect2 = race.kitchen_layout.fixtures[0].rect
    var states := [
        {"file": "kitchen-crossing.png", "position": bridge.get_center(), "heading": 0.0},
        {"file": "kitchen-counter.png", "position": Vector2(sink.get_center().x, sink.end.y + 55), "heading": 0.4},
        {"file": "kitchen-stove.png", "position": Vector2(stove.end.x + 95, stove.get_center().y), "heading": PI * 0.5},
    ]
    for state in states:
        player.sim.position = state.position
        player.sim.heading = state.heading
        player.sim.speed = 0.0
        player._sync_transform()
        await create_timer(1.2).timeout
        await _save(state.file)
    var book: Dictionary = {}
    for prop in race.props:
        if str(prop.get("asset_slot", "")) == "book_arila":
            book = prop
            break
    if book.is_empty() or not race.has_method("_resolve_vehicle_collisions"):
        printerr("FAIL: physical Arila and vehicle collision solver required for capture")
        race.queue_free()
        quit(1)
        return
    # Stage a real head-on contact near the book/cup; the actual solver determines the bounce.
    var contact_point: Vector2 = book.position + Vector2(50, -120)
    player.sim.position = contact_point
    player.sim.heading = 0.0
    player.sim.speed = 80.0
    player._sync_transform()
    var opponent = race.cars[1]
    opponent.sim.position = contact_point + Vector2(68, 0)
    opponent.sim.heading = PI
    opponent.sim.speed = 80.0
    opponent._sync_transform()
    race._resolve_vehicle_collisions()
    if absf(player.sim.speed) >= 80.0 or player.sim.position.distance_to(opponent.sim.position) <= 68.0:
        printerr("FAIL: screenshot collision must actually slow and separate both cars")
        race.queue_free()
        quit(1)
        return
    await create_timer(1.2).timeout
    race.queue_redraw()
    await _save("kitchen-collision.png")
    race.queue_free()
    await process_frame
    print("PASS: five kitchen gameplay-state captures at 1280x720; normal player-follow camera, including real contact response")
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
