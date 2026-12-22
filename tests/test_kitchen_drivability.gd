extends SceneTree

const RaceScene = preload("res://scenes/race.tscn")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    for action in ["accelerate", "brake", "steer_left", "steer_right"]:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
    var race = RaceScene.instantiate()
    race.configure(1, 20261222, 6, "racecar", ["kitchen"], "cz")
    root.add_child(race)
    race.set_physics_process(false)
    await process_frame
    if not race.get("kitchen_layout") is Dictionary or race.kitchen_layout.is_empty():
        printerr("FAIL: kitchen circuit needs both connected driving surfaces")
        race.queue_free()
        quit(1)
        return
    var crossings: Dictionary = {}
    for frame in range(16000):
        var car = race.cars[0]
        var target: Vector2 = race.track[race.progress[0].next_checkpoint]
        var offset: Vector2 = target - car.sim.position
        var error: float = wrapf(offset.angle() - car.sim.heading, -PI, PI)
        Input.action_press("accelerate", 1.0 if absf(error) < 1.7 else 0.62)
        Input.action_press("steer_left", clampf(-error * 1.9, 0.0, 1.0))
        Input.action_press("steer_right", clampf(error * 1.9, 0.0, 1.0))
        race._physics_process(1.0 / 60.0)
        for bridge in race.kitchen_layout.bridges:
            if bridge.rect.has_point(car.sim.position):
                crossings[str(bridge.id)] = true
        if race.progress[0].finished:
            break
    for action in ["accelerate", "brake", "steer_left", "steer_right"]:
        Input.action_release(action)
    var passed: bool = race.progress[0].finished and crossings.size() == 2
    if not passed:
        printerr("FAIL: continuous driving did not complete both crossings and one full lap; checkpoint=%s, position=%s, bridges=%s" % [race.progress[0].next_checkpoint, race.cars[0].sim.position, crossings])
    else:
        print("PASS: continuous normal player physics completed a closed kitchen lap across both planks, no teleports")
    race.queue_free()
    await process_frame
    quit(0 if passed else 1)
