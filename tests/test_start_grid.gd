extends SceneTree

const RaceWorldScript = preload("res://scripts/race_world.gd")
const RaceCarScript = preload("res://scripts/race_car.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    for count in [6, 10]:
        var world := RaceWorldScript.new()
        world.configure(1, 73591, count, "racecar", [], "cz")
        root.add_child(world)
        world.set_physics_process(false)
        await process_frame
        var tangent: Vector2 = (world.track[1] - world.track[0]).normalized()
        var normal := Vector2(-tangent.y, tangent.x)
        if not _check(world.cars.size() == count, "all %d cars should be present on the starting grid" % count):
            quit(1)
            return
        for i in range(world.cars.size()):
            for j in range(i + 1, world.cars.size()):
                var delta: Vector2 = world.cars[i].sim.position - world.cars[j].sim.position
                var along := absf(delta.dot(tangent))
                var across := absf(delta.dot(normal))
                if not _check(along >= RaceCarScript.SPRITE_SIZE.x or across >= RaceCarScript.SPRITE_SIZE.y, "cars %d and %d overlap visually at the %d-car start" % [i + 1, j + 1, count]):
                    quit(1)
                    return
                if not _check(world.cars[i].sim.position.x >= 0.0 and world.cars[i].sim.position.x <= world.WORLD_SIZE.x, "starting cars remain inside the world"):
                    quit(1)
                    return
        world.queue_free()
        await process_frame
    print("PASS: six- and ten-car starting grids are visually separated and inside the world")
    quit(0)

func _check(condition: bool, message: String) -> bool:
    if condition:
        return true
    printerr("FAIL: " + message)
    return false