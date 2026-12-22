extends SceneTree

const RaceScene = preload("res://scenes/race.tscn")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    for action in ["accelerate", "brake", "steer_left", "steer_right"]:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
    var kitchen = RaceScene.instantiate()
    kitchen.configure(1, 20261225, 6, "racecar")
    root.add_child(kitchen)
    await process_frame
    if not _has_property(kitchen, "props"):
        _fail("RaceWorld must render generated props, not keep them only in the rules data")
        return
    if not _check(kitchen.props.size() >= 36, "kitchen props should reach the live world"):
        return
    var book: Dictionary = {}
    for obstacle in kitchen.obstacles:
        if str(obstacle.kind) == "book":
            book = obstacle
            break
    if not _check(not book.is_empty(), "a book should be a collidable kitchen obstacle"):
        return
    kitchen.cars[0].sim.speed = 200.0
    var impact_heading: float = book.get("rotation", 0.0)
    var impact_half: float = book.get("collision_size", Vector2.ONE * float(book.radius) * 2.0).x * float(book.get("scale", 1.0)) * 0.5
    kitchen.cars[0].sim.heading = impact_heading
    kitchen.cars[0].sim.position = book.position - Vector2.RIGHT.rotated(impact_heading) * (impact_half + 35.0)
    if not _check(kitchen._resolve_obstacle_collision(0), "book collision should be detected in the scene"):
        return
    if not _check(kitchen.cars[0].sim.speed < 200.0, "book impact should slow the player's car"):
        return
    if not _check(not kitchen.surface_hazards.is_empty(), "milk should create a slippery patch"):
        return
    var slick: Dictionary = kitchen.surface_hazards[0]
    if not _check(kitchen._is_slippery(slick.position), "the generated spill should change surface traction"):
        return
    kitchen.queue_free()
    await process_frame

    var bath = RaceScene.instantiate()
    bath.configure(1, 20261226, 6, "boat")
    root.add_child(bath)
    await process_frame
    var whirlpool: Dictionary = {}
    for hazard in bath.surface_hazards:
        if str(hazard.kind) == "whirlpool":
            whirlpool = hazard
            break
    if not _check(not whirlpool.is_empty(), "bath should have a whirlpool hazard"):
        return
    bath.cars[0].sim.position = whirlpool.position + Vector2(135.0, 0.0)
    var before_distance: float = bath.cars[0].sim.position.distance_to(whirlpool.position)
    bath._apply_whirlpool_force(0, 0.15)
    var after_distance: float = bath.cars[0].sim.position.distance_to(whirlpool.position)
    if not _check(after_distance < before_distance, "whirlpool should draw a boat inward"):
        return
    bath.queue_free()
    await process_frame

    var pool = RaceScene.instantiate()
    pool.configure(1, 20261227, 6, "racecar", ["billiards"])
    root.add_child(pool)
    await process_frame
    if not _check(pool.map_id == "billiards" and pool.pockets.size() == 6, "the voted billiards map should work with a retained vehicle"):
        return
    pool.cars[0].sim.speed = 220.0
    pool.cars[0].sim.position = pool.pockets[0].position
    var pocketed_speed: float = pool.cars[0].sim.speed
    if not _check(pool._resolve_pocket_trap(0), "entering a billiard pocket should trigger the fall trap"):
        return
    if not _check(pool.cars[0].sim.speed < pocketed_speed, "falling into a pocket should slow and reset the car"):
        return
    pool.cars[0].sim.position = pool.pockets[0].position
    if not _check(not pool._resolve_pocket_trap(0), "pocket cooldown should prevent an immediate repeated reset"):
        return
    print("PASS: live prop collisions, milk traction, whirlpool pull and billiards pocket traps")
    quit(0)

func _has_property(object: Object, property_name: String) -> bool:
    for entry in object.get_property_list():
        if str(entry.name) == property_name:
            return true
    return false

func _check(condition: bool, message: String) -> bool:
    if condition:
        return true
    _fail(message)
    return false

func _fail(message: String) -> void:
    printerr("FAIL: " + message)
    quit(1)
