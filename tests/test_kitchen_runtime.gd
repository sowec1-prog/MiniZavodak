extends SceneTree

const World = preload("res://scripts/race_world.gd")
var world
var checks := 0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, message: String) -> bool:
    checks += 1
    if not ok:
        printerr("FAIL kitchen runtime: " + message)
        if is_instance_valid(world):
            world.free()
        quit(1)
    return ok

func _run() -> void:
    for action in ["accelerate", "brake", "steer_left", "steer_right"]:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
    world = World.new()
    world.configure(3, 812, 6, "racecar", ["kitchen"])
    root.add_child(world)
    world.set_physics_process(false)
    if not check(world.get("kitchen_layout") is Dictionary, "runtime retains whole kitchen layout"):
        return
    if not check(world.get("world_size") == Vector2(6000, 3600), "kitchen camera uses expanded world"):
        return
    var camera: Camera2D = world.cameras_by_player.local_player_1
    if not check(camera.limit_right == 6000 and camera.limit_bottom == 3600 and camera.zoom == Vector2(1.45, 1.45) and camera.get_parent() == world.cars[0], "actual follow camera limits and zoom"):
        return
    if not check(world.has_method("_is_supported_area"), "kitchen supports table, counter and bridges, excluding sink"):
        return
    for point in [Vector2(800, 1040) * 1.5, Vector2(2600, 1000) * 1.5, Vector2(2200, 1010) * 1.5, Vector2(2200, 1840) * 1.5]:
        if not check(world._is_supported_area(point), "supported surface at %s" % point):
            return
    for point in [Vector2(2200, 1400) * 1.5, Vector2(100, 100), Vector2(3200, 380) * 1.5]:
        if not check(not world._is_supported_area(point), "floor and sink are void at %s" % point):
            return
    var car = world.cars[0]
    var state = world.progress[0]
    var before_time: float = world._race_time
    world._active_shortcut_targets[0] = 3
    car.sim.position = Vector2(2200, 1400) * 1.5
    car.sim.speed = 250.0
    world._physics_process(0.016)
    if not check(world.fall_counts[0] == 1 and world.recovery_timers[0] > 0.9 and car.sim.speed == 0.0, "actual simulation detects falling and freezes car"):
        return
    if not check(car.sim.position.distance_to(world.track[0]) > world.CHECKPOINT_RADIUS and world._is_supported_area(car.sim.position), "initial recovery remains safely before start"):
        return
    if not check(state.next_checkpoint == 1 and state.laps_completed == 0 and world._active_shortcut_targets[0] == -1, "fall preserves race progress and clears shortcut latch"):
        return
    if not check(world.fall_penalties[0] == 3.0 and world._race_time >= before_time + 3.0, "visible player race clock includes fall penalty"):
        return
    if not check(world._time_label.text.contains("+3"), "HUD explicitly shows accumulated fall time penalty"):
        return
    var recovered: Vector2 = car.sim.position
    Input.action_press("accelerate")
    for i in range(10):
        world._physics_process(0.05)
    Input.action_release("accelerate")
    if not check(car.sim.position == recovered and car.sim.speed == 0.0 and world.fall_counts[0] == 1, "recovery hold skips driving without repeat penalties"):
        return
    for attempt in range(3):
        world.recovery_timers[0] = 0.0
        state.next_checkpoint = 0
        var last_index: int = world.track.size() - 1
        car.sim.position = Vector2(3200, 380) * 1.5
        world._physics_process(0.016)
        world._check_checkpoint(0)
        if not check(state.next_checkpoint == 0 and state.laps_completed == 0 and car.sim.position == world.track[last_index], "repeated sink falls cannot award finish or lap"):
            return
    world.recovery_timers[0] = 0.0
    state.next_checkpoint = 4
    car.sim.position = Vector2(2200, 1010) * 1.5
    car.sim.heading = 0.0
    car.sim.speed = 100.0
    var fall_count: int = world.fall_counts[0]
    world._physics_process(0.016)
    if not check(world.fall_counts[0] == fall_count and car.sim.position.x > 3300, "actual simulation crosses supported plank"):
        return
    world.recovery_timers[0] = 0.0
    car.sim.position = Vector2(2985, 1160) * 1.5
    car.sim.heading = 0.0
    car.sim.speed = 250.0
    world._collision_cooldowns[0] = 0.0
    world._physics_process(0.016)
    if not check(car.sim.speed < 160.0 and world.fall_counts[0] == fall_count, "solid stove edge slows actual car without falling"):
        return
    car.sim.position = Vector2(3002, 1160) * 1.5
    car.sim.speed = 90.0
    world._physics_process(0.016)
    if not check(car.sim.position.x < 4467.0, "stove remains solid during impact cooldown"):
        return
    if not check(world._render_track.size() == world.track.size() + 1 and world._render_track[0] == world._render_track[-1], "kitchen render route is exact closed physics polyline, never unsafe spline"):
        return
    for i in range(world.track.size()):
        if not check(world._render_track[i] == world.track[i], "render and checkpoint geometry match at corner %d" % i):
            return
    if not check(world.has_method("_kitchen_chalk_edges"), "continuous double chalk edges are available for drawing"):
        return
    var edges: Array = world._kitchen_chalk_edges()
    if not check(edges.size() == 2, "two chalk edges"):
        return
    for edge in edges:
        if not check(edge.size() == world.track.size() + 1 and edge[0] == edge[-1], "chalk edge stays connected through every corner"):
            return
        for point in edge:
            if not check(world._is_supported_area(point), "chalk stays on raised surfaces including crossings"):
                return
    if not check(world.get("_kitchen_counter_texture") is Texture2D and world.get("_kitchen_floor_texture") is Texture2D and world._surface_textures.size() == 5, "dedicated kitchen materials loaded without changing other map texture catalog"):
        return
    var milk: Dictionary = {}
    for hazard in world.surface_hazards:
        if str(hazard.kind) == "milk_spill":
            milk = hazard
            break
    if not check(not milk.is_empty() and world._is_slippery(milk.position), "generated milk remains wired to slippery runtime surface"):
        return
    var hazards: Array = world.surface_hazards
    world.surface_hazards = []
    car.sim.position = milk.position
    car.sim.heading = 0.0
    car.sim.speed = 200.0
    world.recovery_timers[0] = 0.0
    Input.action_press("steer_right")
    world._physics_process(0.016)
    var dry_turn: float = car.sim.heading
    car.sim.position = milk.position
    car.sim.heading = 0.0
    car.sim.speed = 200.0
    world.surface_hazards = hazards
    world._physics_process(0.016)
    Input.action_release("steer_right")
    if not check(car.sim.heading > 0.0 and car.sim.heading < dry_turn * 0.5, "actual kitchen milk reduces steering grip"):
        return
    var obstacle: Dictionary = world.obstacles[0]
    var impact_heading: float = obstacle.get("rotation", 0.0)
    var impact_half: float = obstacle.get("collision_size", Vector2.ONE * float(obstacle.radius) * 2.0).x * float(obstacle.get("scale", 1.0)) * 0.5
    car.sim.position = obstacle.position - Vector2.RIGHT.rotated(impact_heading) * (impact_half + 35.0)
    car.sim.heading = impact_heading
    car.sim.speed = 240.0
    world._collision_cooldowns[0] = 0.0
    world._physics_process(0.016)
    if not check(car.sim.speed < 150.0, "existing generated obstacle still slows actual car"):
        return
    var player_time: float = world._race_time
    world.cars[1].sim.position = Vector2(2200, 1400) * 1.5
    world.recovery_timers[1] = 0.0
    world._physics_process(0.016)
    if not check(world.fall_counts[1] > 0 and world.fall_penalties[1] >= 3.0 and world._race_time < player_time + 0.1, "NPC fall recovery is per-car and never charges player"):
        return
    # Exercise drawing as well as deterministic manual physics; parent owns captures.
    world.queue_redraw()
    await process_frame
    await process_frame
    world.free()
    print("PASS kitchen runtime: %d checks" % checks)
    quit(0)
