extends SceneTree

const World = preload("res://scripts/race_world.gd")
const Car = preload("res://scripts/race_car.gd")
const Progress = preload("res://scripts/race_progress.gd")
var world
var checks := 0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, message: String) -> bool:
    checks += 1
    if not ok:
        printerr("FAIL contacts: " + message)
        world.free()
        quit(1)
    return ok

func car_at(point: Vector2, heading: float, speed: float):
    var car = Car.new()
    car.sim.position = point
    car.sim.heading = heading
    car.sim.speed = speed
    car.vehicle_spec = {"mass": 1.0}
    world.add_child(car)
    world.cars.append(car)
    world.progress.append(Progress.new(4, 3))
    world.recovery_timers.append(0.0)
    world._collision_cooldowns.append(0.0)
    world._trail_timers.append(0.0)
    world._active_shortcut_targets.append(-1)
    world.fall_counts.append(0)
    world.fall_penalties.append(0.0)
    return car

func velocity(car) -> Vector2:
    return Vector2.RIGHT.rotated(car.sim.heading) * car.sim.speed

func _run() -> void:
    world = World.new()
    world.map_id = "workshop"
    var a = car_at(Vector2(100, 100), 0.0, 120.0)
    var b = car_at(Vector2(170, 100), PI, 120.0)
    if not check(world.has_method("_resolve_vehicle_collisions"), "world exposes real vehicle contact solver"):
        return
    world._resolve_vehicle_collisions()
    if not check(velocity(a).x < -1.0 and velocity(b).x > 1.0 and a.sim.speed < 120.0 and b.sim.speed < 120.0, "head-on collision bounces both cars slower"):
        return
    if not check(a.sim.position.distance_to(b.sim.position) >= 79.9, "head-on boxes no longer penetrate"):
        return
    if not check(a.position == a.sim.position and b.position == b.sim.position, "render transforms synchronized after contact"):
        return
    # Side, rear and glancing impacts use rotated visible-body boxes.
    for scenario in [
        [Vector2(100, 100), 0.0, 120.0, Vector2(150, 100), 0.0, 0.0],
        [Vector2(100, 100), PI / 2.0, 120.0, Vector2(100, 150), 0.0, 0.0],
        [Vector2(100, 100), 0.45, 120.0, Vector2(155, 125), -0.3, 0.0]]:
        a.sim.position = scenario[0]
        a.sim.heading = scenario[1]
        a.sim.speed = scenario[2]
        b.sim.position = scenario[3]
        b.sim.heading = scenario[4]
        b.sim.speed = scenario[5]
        world._resolve_vehicle_collisions()
        if not check(a.sim.speed < 120.0 and b.sim.speed > 0.0 and world.Contacts.box_contact(a.sim.position, a.sim.heading, world.Contacts.CAR_HALF, b.sim.position, b.sim.heading, world.Contacts.CAR_HALF).is_empty(), "rear/side/glancing collision transfers velocity and separates rotated bodies"):
            return
    a.sim.position = Vector2(100, 100)
    b.sim.position = Vector2(170, 100)
    a.sim.heading = PI
    b.sim.heading = 0.0
    a.sim.speed = 40.0
    b.sim.speed = 40.0
    world._resolve_vehicle_collisions()
    if not check(is_equal_approx(a.sim.speed, 40.0) and is_equal_approx(b.sim.speed, 40.0), "separating cars never receive another collision impulse"):
        return
    a.sim.position = Vector2(100, 100)
    b.sim.position = a.sim.position
    a.sim.speed = 0.0
    b.sim.speed = 0.0
    world._resolve_vehicle_collisions()
    if not check(a.sim.position.distance_to(b.sim.position) >= 39.9 and a.sim.speed == 0.0 and b.sim.speed == 0.0, "stationary coincident cars separate without invented velocity"):
        return
    var c = car_at(Vector2(160, 100), 0.0, 0.0)
    a.sim.position = Vector2(100, 100)
    b.sim.position = Vector2(130, 100)
    a.sim.heading = 0.0
    b.sim.heading = 0.0
    world._resolve_vehicle_collisions()
    for pair in [[a, b], [a, c], [b, c]]:
        if not check(world.Contacts.box_contact(pair[0].sim.position, pair[0].sim.heading, world.Contacts.CAR_HALF, pair[1].sim.position, pair[1].sim.heading, world.Contacts.CAR_HALF).is_empty(), "pileup solver separates every pair"):
            return
    world.recovery_timers[2] = 1.0
    c.sim.position = a.sim.position
    var held: Vector2 = c.sim.position
    world._resolve_vehicle_collisions()
    if not check(c.sim.position == held, "recovering cars are excluded from contacts"):
        return
    world.progress[2].finished = true
    world.recovery_timers[2] = 0.0
    world._resolve_vehicle_collisions()
    if not check(c.sim.position == held, "finished cars are excluded from contacts"):
        return
    # The normal world loop must resolve contacts after both cars move.
    for action in ["accelerate", "brake", "steer_left", "steer_right"]:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
    world.track = PackedVector2Array([Vector2(100, 100), Vector2(1000, 100), Vector2(1000, 1000), Vector2(100, 1000)])
    a.sim.position = Vector2(100, 100)
    b.sim.position = Vector2(185, 100)
    a.sim.heading = 0.0
    b.sim.heading = PI
    a.sim.speed = 10000.0
    b.sim.speed = 0.0
    var events_before: int = world.contact_count
    world._physics_process(0.05)
    if not check(world.contact_count > events_before and a.sim.position.x < b.sim.position.x, "actual physics prevents fast car tunneling through stationary car"):
        return
    world.map_id = "kitchen"
    world.kitchen_layout = {"fixtures": [], "surfaces": [{"rect": Rect2(-2000, -2000, 10000, 10000)}], "bridges": []}
    world.progress[1].finished = true
    for kind in ["plate", "mug", "book"]:
        var prop := {"kind": kind, "position": Vector2(500, 300), "radius": 55.0}
        if kind == "book":
            prop["collision_size"] = Vector2(130, 180)
            prop["rotation"] = 0.3
        world.obstacles = [prop]
        a.sim.position = Vector2(420, 300)
        a.sim.heading = 0.0
        a.sim.speed = 120.0
        world._collision_cooldowns[0] = 0.6
        world._resolve_obstacle_collision(0)
        if not check(velocity(a).x < 0.0 and a.sim.speed < 120.0 and a.sim.position.x < 420.0, kind + " bounces and separates even during cooldown"):
            return
    a.sim.position = Vector2(100, 100)
    b.sim.position = Vector2(170, 100)
    a.sim.heading = 0.0
    b.sim.heading = 0.0
    a.sim.speed = 125.0
    b.sim.speed = 0.0
    a.sim.max_speed = 125.0
    b.sim.max_speed = 125.0
    a.sim.mass = 2000.0
    b.sim.mass = 500.0
    world.progress[1].finished = false
    world._resolve_vehicle_collisions()
    if not check(b.sim.speed <= 125.0 and b.sim.speed > a.sim.speed, "mass-weighted kitchen impact respects actual speed cap"):
        return
    world.progress[1].finished = true
    # Swept/substepped normal physics must not cross a whole plate in one frame.
    world.obstacles = [{"kind": "plate", "position": Vector2(500, 300), "radius": 55.0}]
    a.sim.position = Vector2(200, 300)
    a.sim.heading = 0.0
    a.sim.speed = 10000.0
    world._collision_cooldowns[0] = 0.7
    world._physics_process(0.05)
    if not check(a.sim.position.x < 405.1 and velocity(a).x <= 0.0, "fast physics cannot tunnel through plate during cooldown"):
        return
    a.sim.position = Vector2(410, 300)
    b.sim.position = Vector2(350, 300)
    a.sim.heading = 0.0
    b.sim.heading = 0.0
    a.sim.speed = 0.0
    b.sim.speed = 0.0
    world.progress[1].finished = false
    world.obstacles = [{"kind": "plate", "position": Vector2(500, 300), "radius": 55.0}]
    world._physics_process(0.0)
    if not check(world.Contacts.box_contact(a.sim.position, a.sim.heading, world.Contacts.CAR_HALF, b.sim.position, b.sim.heading, world.Contacts.CAR_HALF).is_empty() and world.Contacts.circle_contact(a.sim.position, a.sim.heading, world.Contacts.CAR_HALF, Vector2(500, 300), 55.0).is_empty(), "car pileup against a prop leaves neither car nor prop penetration at frame end"):
        return
    if not check(world.has_method("_driving_target"), "NPC driving has a physical-obstacle avoidance target"):
        return
    world.progress[0].finished = true
    world.progress[1].finished = false
    world.track = PackedVector2Array([Vector2(100, 300), Vector2(1000, 300), Vector2(1000, 1200), Vector2(100, 1200)])
    world.obstacles = [{"kind": "book", "position": Vector2(400, 335), "radius": 65.0, "collision_size": Vector2(130, 180), "rotation": -PI / 2.0}]
    b.sim.position = Vector2(100, 300)
    b.sim.heading = 0.0
    b.sim.speed = 0.0
    b.sim.max_speed = 125.0
    b.sim.mass = 1000.0
    world.progress[1].next_checkpoint = 1
    var avoidance_target: Vector2 = world._driving_target(1)
    if not check(avoidance_target.y < 260.0 and avoidance_target.x < 400.0, "NPC prepares a free opposite lane before reaching the solid hero book"):
        return
    for frame in range(900):
        world._physics_process(1.0 / 60.0)
        if world.progress[1].next_checkpoint > 1:
            break
    if not check(world.progress[1].next_checkpoint > 1 and b.sim.position.x > 900.0, "normal NPC physics drives around book without teleporting or disabling contacts"):
        return
    world.free()
    world = World.new()
    world.configure(3, 812, 6, "racecar", ["kitchen"])
    root.add_child(world)
    world.set_physics_process(false)
    for car in world.cars:
        if not check(car.sim.max_speed <= 125.0 and car.sim.reverse_speed <= 125.0, "all kitchen vehicles have actual forward/reverse speed cap"):
            return
    world.progress[0].finished = true
    for state in world.progress:
        state.total_laps = 1
    var all_finished := false
    var npc_elapsed := 0.0
    for frame in range(24000):
        world._physics_process(1.0 / 60.0)
        npc_elapsed += 1.0 / 60.0
        all_finished = true
        for index in range(1, world.progress.size()):
            all_finished = all_finished and world.progress[index].finished
        if all_finished:
            break
    if not all_finished:
        for index in range(1, world.progress.size()):
            printerr("NPC %d cp=%d position=%s falls=%d" % [index, world.progress[index].next_checkpoint, world.cars[index].sim.position, world.fall_counts[index]])
    if not check(all_finished, "all five NPCs finish a real kitchen lap with solid props and car contacts enabled"):
        return
    print("NPC field completed in %.3fs" % npc_elapsed)
    world.free()
    print("PASS contacts: %d checks" % checks)
    quit(0)
