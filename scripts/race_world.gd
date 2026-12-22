extends Node2D
class_name RaceWorld

signal menu_requested
signal engine_speed_changed(ratio: float)

const RaceRules = preload("res://scripts/race_rules.gd")
const RaceProgressScript = preload("res://scripts/race_progress.gd")
const RaceCarScript = preload("res://scripts/race_car.gd")
const VehicleCatalog = preload("res://scripts/vehicle_catalog.gd")
const VehiclePalette = preload("res://scripts/vehicle_palette.gd")
const GameLocalizationScript = preload("res://scripts/game_localization.gd")

const Contacts = preload("res://scripts/race_contacts.gd")
var contact_events: Array = []
var contact_count: int = 0

const COURSE_HALF_WIDTH := 94.0
const CHECKPOINT_RADIUS := 66.0
const WORLD_SIZE := Vector2(2000.0, 1400.0)
var world_size: Vector2 = WORLD_SIZE
var kitchen_layout: Dictionary = {}
var lap_goal: int = 3
var field_size: int = 6
var seed_value: int = 0
var map_id: String = "kitchen"
var player_vehicle_id: String = "racecar"
var player_paint_color: Color = Color(0.0, 0.0, 0.0, 0.0)
var language: String = "cz"
var _localization = GameLocalizationScript.new()
var map_votes: Array = []
var track: PackedVector2Array = PackedVector2Array()
var _render_track: PackedVector2Array = PackedVector2Array()
var shortcuts: Array = []
var props: Array = []
var obstacles: Array = []
var surface_hazards: Array = []
var pockets: Array = []
var _ad_textures: Dictionary = {}
var _surface_textures: Dictionary = {}
var _kitchen_counter_texture: Texture2D
var _kitchen_floor_texture: Texture2D
var _kitchen_room_texture: Texture2D
var _prop_textures: Dictionary = {}
var cars: Array = []
var progress: Array = []
var cameras_by_player: Dictionary = {}
var _lap_label: Label
var _time_label: Label
var _pause_center: CenterContainer
var _pause_title: Label
var _paused: bool = false
var _race_finished: bool = false
var _race_time: float = 0.0
var _race_clock: float = 0.0
var _trail_marks: Array = []
var _trail_timers: Array = []
var _collision_cooldowns: Array = []
var _active_shortcut_targets: Array = []
var recovery_timers: Array = []
var fall_counts: Array = []
var fall_penalties: Array = []
const FALL_PENALTY := 3.0
const FALL_RECOVERY := 1.0

func configure(p_lap_goal: int, p_seed: int, p_field_size: int = 6, p_player_vehicle_id: String = "racecar", p_map_votes: Array = [], p_language: String = "cz", p_player_paint_color: Color = Color(0.0, 0.0, 0.0, 0.0)) -> void:
    lap_goal = p_lap_goal
    seed_value = p_seed
    field_size = clampi(p_field_size, 6, 10)
    player_vehicle_id = p_player_vehicle_id
    map_votes = p_map_votes.duplicate()
    player_paint_color = p_player_paint_color
    language = p_language.to_lower()
    if not _localization.get_supported_languages().has(language):
        language = "cz"

func _ready() -> void:
    if seed_value == 0:
        seed_value = int(Time.get_ticks_usec() % 2147483647)
    map_id = VehicleCatalog.map_for_vehicle(player_vehicle_id)
    if not map_votes.is_empty():
        map_id = RaceRules.choose_majority_map(map_votes, seed_value)
    if map_id == "bath":
        player_vehicle_id = "boat"
    var layout: Dictionary = RaceRules.generate_layout(map_id, seed_value)
    kitchen_layout = layout if map_id == "kitchen" else {}
    world_size = layout.get("world_size", WORLD_SIZE)
    track = layout.route
    shortcuts = layout.shortcuts
    props = layout.props
    obstacles = layout.obstacles
    surface_hazards = layout.surface_hazards
    pockets = layout.pockets
    _load_surface_textures()
    _load_prop_textures()
    _load_ad_textures()
    _build_render_track()
    _spawn_field()
    _build_hud()
    queue_redraw()

func _physics_process(delta: float) -> void:
    if _paused or _race_finished:
        return
    var dt := minf(delta, 0.05)
    contact_events.clear()
    var travel_speed := 0.0
    for car in cars:
        travel_speed = maxf(travel_speed, maxf(absf(car.sim.speed), car.sim.max_speed) + car.sim.acceleration * dt)
    # Four-pixel motion bound (and <=1/120s steering) prevents tunneling.
    var steps := maxi(1, maxi(ceili(dt * 120.0), ceili(travel_speed * dt / 4.0)))
    for step in range(steps):
        _physics_step(dt / float(steps))
        if _race_finished:
            break

func _physics_step(dt: float) -> void:
    _race_time += dt
    _race_clock += dt
    for i in range(cars.size()):
        var car = cars[i]
        var state = progress[i]
        if map_id == "kitchen" and float(recovery_timers[i]) > 0.0:
            recovery_timers[i] = maxf(0.0, float(recovery_timers[i]) - dt)
            car.sim.speed = 0.0
            continue
        var offroad := _is_offroad(car.sim.position)
        var slippery := _is_slippery(car.sim.position)
        var turn_before: float = car.sim.heading
        if i == 0:
            car.drive_player(dt, offroad, slippery)
        else:
            car.drive_npc(dt, _driving_target(i), offroad, slippery)
        _collision_cooldowns[i] = maxf(0.0, float(_collision_cooldowns[i]) - dt)
        _apply_whirlpool_force(i, dt)
        _resolve_pocket_trap(i)
        if _resolve_surface_fall(i):
            continue
        _resolve_obstacle_collision(i)
        var speed := absf(car.sim.speed)
        var turning := absf(wrapf(car.sim.heading - turn_before, -PI, PI))
        var trail_kind := ""
        if car.vehicle_id == "boat" and speed > 55.0:
            trail_kind = "wake"
        elif offroad and speed > 75.0:
            trail_kind = "dust"
        elif speed > 100.0 and turning > 0.008:
            trail_kind = "skid"
        _trail_timers[i] = maxf(0.0, float(_trail_timers[i]) - dt)
        if not trail_kind.is_empty() and float(_trail_timers[i]) <= 0.0:
            _add_trail_mark(trail_kind, car.sim.position, car.sim.heading)
            _trail_timers[i] = 0.085 if trail_kind == "wake" else (0.18 if trail_kind == "dust" else 0.11)
    # Alternate dynamic/static constraints: a prop correction can otherwise
    # reinsert a car into its neighbour at the very end of the frame.
    for iteration in range(64):
        var touching := _resolve_vehicle_collisions()
        for i in range(cars.size()):
            if _contact_active(i) and _resolve_obstacle_collision(i):
                touching = true
        if not touching:
            break
    for i in range(cars.size()):
        if _contact_active(i) and not _resolve_surface_fall(i):
            _check_checkpoint(i)
    _update_trail_marks(dt)
    engine_speed_changed.emit(absf(cars[0].sim.speed) / cars[0].sim.max_speed)
    if _race_clock >= 0.12:
        _race_clock = 0.0
        _update_hud()
        queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        _toggle_pause()
        get_viewport().set_input_as_handled()

func _spawn_field() -> void:
    var tangent := (track[1] - track[0]).normalized()
    var normal := Vector2(-tangent.y, tangent.x)
    var player_color := player_paint_color
    if player_color.a <= 0.5:
        player_color = VehicleCatalog.get_spec(player_vehicle_id).get("color", Color("#e34843"))
    var npc_colors := VehiclePalette.unique_npc_colors(player_color, field_size - 1, seed_value + 73)
    for i in range(field_size):
        var row := floori(float(i) / 3.0)
        var lane := (i % 3) - 1
        var start := track[0] - tangent * (55.0 + row * 118.0) + normal * lane * 70.0
        var car = RaceCarScript.new()
        var vehicle_id := player_vehicle_id if i == 0 else _npc_vehicle_id(i)
        var spec: Dictionary = VehicleCatalog.get_spec(vehicle_id)
        var skill := 0.96 + float(i % 4) * 0.025
        var paint_color: Color = player_color if i == 0 else npc_colors[i - 1]
        car.configure(start, tangent.angle(), vehicle_id, str(spec.name), i == 0, skill, spec, paint_color)
        if map_id == "kitchen":
            car.sim.max_speed = minf(car.sim.max_speed, float(kitchen_layout.get("max_driving_speed", 125.0)))
            car.sim.reverse_speed = minf(car.sim.reverse_speed, car.sim.max_speed)
        add_child(car)
        cars.append(car)
        progress.append(RaceProgressScript.new(track.size(), lap_goal))
        _trail_timers.append(0.0)
        _collision_cooldowns.append(0.0)
        _active_shortcut_targets.append(-1)
        recovery_timers.append(0.0)
        fall_counts.append(0)
        fall_penalties.append(0.0)
        if i == 0:
            var camera := Camera2D.new()
            camera.zoom = Vector2(1.45, 1.45)
            camera.limit_left = 0
            camera.limit_top = 0
            camera.limit_right = int(world_size.x)
            camera.limit_bottom = int(world_size.y)
            camera.position_smoothing_enabled = true
            camera.position_smoothing_speed = 7.0
            car.add_child(camera)
            camera.make_current()
            cameras_by_player["local_player_1"] = camera

func _npc_vehicle_id(slot: int) -> String:
    if map_id == "bath":
        return "boat"
    var choices: Array = VehicleCatalog.ids()
    choices.erase("boat")
    choices.erase(player_vehicle_id)
    if choices.is_empty():
        return player_vehicle_id
    return str(choices[(slot - 1) % choices.size()])

func _driving_target(car_index: int) -> Vector2:
    var next: int = progress[car_index].next_checkpoint
    var target: Vector2 = track[next]
    if map_id != "kitchen":
        return target
    var origin: Vector2 = track[posmod(next - 1, track.size())]
    var tangent := (target - origin).normalized()
    var normal := tangent.orthogonal()
    var point: Vector2 = cars[car_index].sim.position
    var along := (point - origin).dot(tangent)
    var nearest := INF
    var selected: Dictionary = {}
    for solid in obstacles:
        var center: Vector2 = solid.position - origin
        var ahead := center.dot(tangent)
        var half_along := float(solid.radius)
        var half_across := float(solid.radius)
        if solid.has("collision_size"):
            var half: Vector2 = solid.collision_size * float(solid.get("scale", 1.0)) * 0.5
            var axis := Vector2.RIGHT.rotated(float(solid.get("rotation", 0.0)))
            half_along = absf(axis.dot(tangent)) * half.x + absf(axis.orthogonal().dot(tangent)) * half.y
            half_across = absf(axis.dot(normal)) * half.x + absf(axis.orthogonal().dot(normal)) * half.y
        var across := center.dot(normal)
        if ahead + half_along + 65.0 < along or ahead - half_along - along > 500.0 or ahead < 0.0 or ahead > origin.distance_to(target):
            continue
        if absf(across) > half_across + 45.0 or bool(solid.get("slippery", false)):
            continue
        if ahead < nearest:
            nearest = ahead
            selected = {"along": ahead, "across": across, "half_along": half_along, "half_across": half_across}
    if selected.is_empty():
        return target
    var lane := -1.0 if float(selected.across) >= 0.0 else 1.0
    var lateral := lane * minf(72.0, maxf(52.0, float(selected.half_across) - absf(float(selected.across)) + 36.0))
    var before := float(selected.along) - float(selected.half_along) - 85.0
    var after := float(selected.along) + float(selected.half_along) + 85.0
    var waypoint := before if along < before - 25.0 else after
    var detour := origin + tangent * waypoint + normal * lateral
    return detour if _is_supported_area(detour) else target

func _check_checkpoint(car_index: int) -> void:
    if map_id == "kitchen" and float(recovery_timers[car_index]) > 0.0:
        return
    var state = progress[car_index]
    if state.finished:
        return
    var car_position: Vector2 = cars[car_index].sim.position
    var next_index: int = state.next_checkpoint
    var target_index: int = int(_active_shortcut_targets[car_index])
    if target_index < 0 and car_index == 0:
        for shortcut in shortcuts:
            if bool(shortcut.dead_end) or int(shortcut.from) + 1 != next_index:
                continue
            if car_position.distance_to(track[next_index]) <= CHECKPOINT_RADIUS:
                break
            if _is_near_polyline(car_position, shortcut.points, 38.0):
                target_index = int(shortcut.to)
                _active_shortcut_targets[car_index] = target_index
                break
    if target_index >= 0:
        if car_position.distance_to(track[target_index]) <= CHECKPOINT_RADIUS and state.hit_shortcut_checkpoint(target_index):
            _active_shortcut_targets[car_index] = -1
            if car_index == 0 and state.finished:
                _finish_race()
            return
        if car_position.distance_to(track[state.next_checkpoint]) <= CHECKPOINT_RADIUS:
            _active_shortcut_targets[car_index] = -1
            if state.hit_checkpoint(state.next_checkpoint) and car_index == 0 and state.finished:
                _finish_race()
        return
    if car_position.distance_to(track[next_index]) <= CHECKPOINT_RADIUS:
        state.hit_checkpoint(next_index)
        if car_index == 0 and state.finished:
            _finish_race()

func _load_ad_textures() -> void:
    _ad_textures = {
        "book_arila": load("res://assets/ads/book_arila.png"),
        "book_odkaz": load("res://assets/ads/book_odkaz.png"),
        "dokonalakava": load("res://assets/ads/dokonalakava.png"),
    }

func _load_surface_textures() -> void:
    _surface_textures = {}
    for surface in ["kitchen", "workshop", "garden", "bath", "billiards"]:
        _surface_textures[surface] = load("res://assets/backgrounds/surface_%s.png" % surface) as Texture2D
    if map_id == "kitchen":
        if ResourceLoader.exists("res://assets/backgrounds/kitchen_counter.png"):
            _kitchen_counter_texture = load("res://assets/backgrounds/kitchen_counter.png") as Texture2D
        if ResourceLoader.exists("res://assets/backgrounds/kitchen_floor.png"):
            _kitchen_floor_texture = load("res://assets/backgrounds/kitchen_floor.png") as Texture2D
        if ResourceLoader.exists("res://assets/backgrounds/kitchen_room.png"):
            _kitchen_room_texture = load("res://assets/backgrounds/kitchen_room.png") as Texture2D

func _load_prop_textures() -> void:
    _prop_textures = {}
    for kind in ["mug", "coffee_cup", "plate", "cutlery", "duck", "foam", "shampoo", "soap", "sponge_bridge", "sponge", "towel", "napkin", "wrench", "hammer", "screwdriver", "bolt", "nut", "screw", "flower_pot", "watering_can", "hose", "stone", "grass", "flower", "leaf", "cue", "triangle_rack", "chalk", "coffee_bag", "milk_spill", "oil_spill", "perimeter_board", "crumbs", "ladybug"]:
        _prop_textures[kind] = load("res://assets/props/%s.png" % kind) as Texture2D
    for number in range(1, 16):
        var key := "pool_ball_%02d" % number
        _prop_textures[key] = load("res://assets/props/%s.png" % key) as Texture2D

func _is_supported_area(point: Vector2) -> bool:
    if map_id != "kitchen":
        return true
    for fixture in kitchen_layout.get("fixtures", []):
        if str(fixture.kind) == "sink" and fixture.rect.has_point(point):
            return false
    for area in kitchen_layout.get("surfaces", []) + kitchen_layout.get("bridges", []):
        if area.rect.has_point(point):
            return true
    return false

func _resolve_surface_fall(car_index: int) -> bool:
    if map_id != "kitchen" or car_index < 0 or car_index >= cars.size():
        return false
    if float(recovery_timers[car_index]) > 0.0:
        return false
    var car = cars[car_index]
    if _is_supported_area(car.sim.position):
        return false
    var state = progress[car_index]
    var safe_index: int = posmod(state.next_checkpoint - 1, track.size())
    var tangent := (track[(safe_index + 1) % track.size()] - track[safe_index]).normalized()
    var safe_position: Vector2 = track[safe_index]
    # CP0 is the implicit initial safe point, not permission to award the start.
    if safe_index == 0 and state.laps_completed == 0:
        safe_position -= tangent * (CHECKPOINT_RADIUS + 35.0)
    car.sim.position = safe_position
    car.sim.heading = tangent.angle()
    car.sim.speed = 0.0
    car._sync_transform()
    recovery_timers[car_index] = FALL_RECOVERY
    fall_counts[car_index] = int(fall_counts[car_index]) + 1
    fall_penalties[car_index] = float(fall_penalties[car_index]) + FALL_PENALTY
    _active_shortcut_targets[car_index] = -1
    if car_index == 0:
        _race_time += FALL_PENALTY
        _update_hud()
    queue_redraw()
    return true

func _is_offroad(point: Vector2) -> bool:
    var nearest := _distance_to_closed_route(point, track)
    for shortcut in shortcuts:
        var shortcut_distance := _distance_to_open_path(point, shortcut.points)
        nearest = minf(nearest, shortcut_distance)
    return nearest > COURSE_HALF_WIDTH

func _is_slippery(point: Vector2) -> bool:
    for hazard in surface_hazards:
        if not bool(hazard.get("slippery", false)):
            continue
        if point.distance_to(hazard.position) <= float(hazard.radius):
            return true
    return false

func _distance_to_closed_route(point: Vector2, path: PackedVector2Array) -> float:
    var nearest := INF
    for i in range(path.size()):
        var closest := Geometry2D.get_closest_point_to_segment(point, path[i], path[(i + 1) % path.size()])
        nearest = minf(nearest, point.distance_to(closest))
    return nearest

func _distance_to_open_path(point: Vector2, path: PackedVector2Array) -> float:
    var nearest := INF
    for i in range(path.size() - 1):
        var closest := Geometry2D.get_closest_point_to_segment(point, path[i], path[i + 1])
        nearest = minf(nearest, point.distance_to(closest))
    return nearest

func _is_near_polyline(point: Vector2, path: PackedVector2Array, radius: float) -> bool:
    return _distance_to_open_path(point, path) <= radius

func _apply_whirlpool_force(car_index: int, delta: float) -> void:
    if car_index < 0 or car_index >= cars.size() or map_id != "bath":
        return
    var car = cars[car_index]
    for hazard in surface_hazards:
        if str(hazard.get("kind", "")) != "whirlpool":
            continue
        var offset: Vector2 = hazard.position - car.sim.position
        var distance := offset.length()
        var radius := float(hazard.radius)
        if distance <= radius + 110.0 and distance > 0.01:
            var strength := clampf((radius + 110.0 - distance) / 110.0, 0.0, 1.0)
            car.sim.position += offset / distance * minf(105.0, 210.0 * strength) * maxf(delta, 0.0)
            car.position = car.sim.position
            car.queue_redraw()
        return

func _resolve_pocket_trap(car_index: int) -> bool:
    if car_index < 0 or car_index >= cars.size() or pockets.is_empty() or float(_collision_cooldowns[car_index]) > 0.0:
        return false
    var car = cars[car_index]
    for pocket in pockets:
        if car.sim.position.distance_to(pocket.position) <= float(pocket.radius):
            car.sim.apply_obstacle_hit(0.12)
            var checkpoint_index: int = progress[car_index].next_checkpoint
            car.sim.position = track[checkpoint_index]
            car.position = car.sim.position
            _collision_cooldowns[car_index] = 0.75
            return true
    return false

func _contact_active(index: int) -> bool:
    return not progress[index].finished and (index >= recovery_timers.size() or float(recovery_timers[index]) <= 0.0)

func _record_contact(contact: Dictionary, a: int, b: int = -1) -> void:
    contact_count += 1
    contact_events.append({"position": contact.position, "normal": contact.normal, "car_a": a, "car_b": b})
    if contact_events.size() > 64:
        contact_events.pop_front()

func _resolve_vehicle_collisions() -> bool:
    # Position correction is never gated by the sound/decal cooldown.
    var had_contacts := false
    for iteration in range(24):
        var touching := false
        for i in range(cars.size()):
            if not _contact_active(i):
                continue
            for j in range(i + 1, cars.size()):
                if not _contact_active(j):
                    continue
                var a = cars[i].sim
                var b = cars[j].sim
                var contact := Contacts.box_contact(a.position, a.heading, Contacts.CAR_HALF, b.position, b.heading, Contacts.CAR_HALF)
                if contact.is_empty():
                    continue
                touching = true
                had_contacts = true
                var normal: Vector2 = contact.normal
                var inverse_a := 1.0 / maxf(a.mass, 1.0)
                var inverse_b := 1.0 / maxf(b.mass, 1.0)
                var inverse_sum := inverse_a + inverse_b
                var velocity_a := Contacts.velocity(a)
                var velocity_b := Contacts.velocity(b)
                var closing := (velocity_a - velocity_b).dot(normal)
                if closing < -0.001:
                    var impulse := -(1.0 + Contacts.RESTITUTION) * closing / inverse_sum
                    Contacts.set_velocity(a, velocity_a + normal * impulse * inverse_a)
                    Contacts.set_velocity(b, velocity_b - normal * impulse * inverse_b)
                    if map_id == "kitchen":
                        a.speed = minf(a.speed, a.max_speed)
                        b.speed = minf(b.speed, b.max_speed)
                    _record_contact(contact, i, j)
                a.position += normal * (float(contact.depth) + Contacts.SKIN) * inverse_a / inverse_sum
                b.position -= normal * (float(contact.depth) + Contacts.SKIN) * inverse_b / inverse_sum
                cars[i]._sync_transform()
                cars[j]._sync_transform()
        if not touching:
            break
    return had_contacts

func _resolve_obstacle_collision(car_index: int) -> bool:
    if car_index < 0 or car_index >= cars.size():
        return false
    var car = cars[car_index]
    if map_id == "kitchen":
        if not _contact_active(car_index):
            return false
        var solids: Array = obstacles.duplicate()
        for fixture in kitchen_layout.get("fixtures", []):
            if str(fixture.kind) == "stove":
                var rect: Rect2 = fixture.rect
                solids.append({"position": rect.get_center(), "collision_size": rect.size, "kind": "stove"})
        var hit := false
        for iteration in range(24):
            var touching := false
            for solid in solids:
                # Slippery liquids are never hard bodies, even if supplied twice.
                if bool(solid.get("slippery", false)) or str(solid.get("kind", "")) in ["milk_spill", "oil_spill"]:
                    continue
                var contact: Dictionary
                if solid.has("collision_size"):
                    contact = Contacts.box_contact(car.sim.position, car.sim.heading, Contacts.CAR_HALF, solid.position, float(solid.get("rotation", 0.0)), solid.collision_size * float(solid.get("scale", 1.0)) * 0.5)
                else:
                    contact = Contacts.circle_contact(car.sim.position, car.sim.heading, Contacts.CAR_HALF, solid.position, float(solid.radius))
                if contact.is_empty():
                    continue
                hit = true
                touching = true
                var normal: Vector2 = contact.normal
                var velocity := Contacts.velocity(car.sim)
                var closing := velocity.dot(normal)
                if closing < -0.001:
                    Contacts.set_velocity(car.sim, velocity - normal * (1.0 + Contacts.RESTITUTION) * closing)
                    _record_contact(contact, car_index)
                car.sim.position += normal * (float(contact.depth) + Contacts.SKIN)
                car._sync_transform()
                if float(_collision_cooldowns[car_index]) <= 0.0:
                    _collision_cooldowns[car_index] = 0.75
                    _add_trail_mark("dust", car.sim.position, car.sim.heading)
            if not touching:
                break
        return hit
    if float(_collision_cooldowns[car_index]) > 0.0:
        return false
    for obstacle in obstacles:
        var radius := float(obstacle.radius) + 22.0
        if car.sim.position.distance_to(obstacle.position) <= radius:
            car.sim.apply_obstacle_hit(0.48 if str(obstacle.kind) == "whirlpool" else 0.56)
            _collision_cooldowns[car_index] = 0.75
            var trail_kind := "wake" if car.vehicle_id == "boat" else "dust"
            _add_trail_mark(trail_kind, car.sim.position, car.sim.heading)
            queue_redraw()
            return true
    return false

func _add_trail_mark(kind: String, car_position: Vector2, heading: float) -> void:
    var direction := Vector2.RIGHT.rotated(heading)
    var rear := car_position - direction * (20.0 if kind == "wake" else 15.0)
    var lifetime := 1.15 if kind == "wake" else (0.72 if kind == "dust" else 2.8)
    _trail_marks.append({"kind": kind, "position": rear, "heading": heading, "age": 0.0, "life": lifetime})
    if _trail_marks.size() > 420:
        _trail_marks.pop_front()

func _update_trail_marks(delta: float) -> void:
    for i in range(_trail_marks.size() - 1, -1, -1):
        var mark: Dictionary = _trail_marks[i]
        mark["age"] = float(mark["age"]) + delta
        if float(mark["age"]) >= float(mark["life"]):
            _trail_marks.remove_at(i)
        else:
            _trail_marks[i] = mark

func _draw_trail_marks() -> void:
    for mark in _trail_marks:
        var age: float = float(mark["age"])
        var fade := clampf(1.0 - age / float(mark["life"]), 0.0, 1.0)
        var point: Vector2 = mark["position"]
        var heading: float = float(mark["heading"])
        var direction := Vector2.RIGHT.rotated(heading)
        var side := Vector2.UP.rotated(heading)
        match str(mark["kind"]):
            "skid":
                var ink := Color(0.10, 0.12, 0.14, 0.36 * fade)
                for offset in [-7.0, 7.0]:
                    draw_line(point + side * offset - direction * 7.0, point + side * offset + direction * 9.0, ink, 2.5, true)
            "dust":
                var haze := Color(0.68, 0.43, 0.24, 0.24 * fade)
                draw_circle(point + side * 4.0, 5.0 + age * 5.0, haze)
                draw_circle(point - side * 5.0 - direction * 4.0, 3.5 + age * 4.0, Color(0.88, 0.69, 0.42, 0.20 * fade))
            "wake":
                var tail := point - direction * (20.0 + age * 16.0)
                draw_line(point + side * 8.0, tail + side * 13.0, Color(0.90, 0.98, 1.0, 0.46 * fade), 2.2, true)
                draw_line(point - side * 8.0, tail - side * 13.0, Color(0.90, 0.98, 1.0, 0.46 * fade), 2.2, true)
                draw_line(point, tail, Color(0.69, 0.92, 0.98, 0.20 * fade), 5.0, true)

func _build_render_track() -> void:
    if map_id == "kitchen":
        _render_track = track.duplicate()
        if not track.is_empty():
            _render_track.append(track[0])
        return
    var curve := Curve2D.new()
    for i in range(track.size()):
        var previous: Vector2 = track[(i - 1 + track.size()) % track.size()]
        var following: Vector2 = track[(i + 1) % track.size()]
        var handle := (following - previous) * 0.16
        curve.add_point(track[i], -handle, handle)
    var close_handle := (track[1] - track[track.size() - 1]) * 0.16
    curve.add_point(track[0], -close_handle, close_handle)
    _render_track = curve.get_baked_points()

func _build_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var hud := Control.new()
    hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(hud)

    var top_panel := PanelContainer.new()
    top_panel.position = Vector2(24, 20)
    top_panel.custom_minimum_size = Vector2(560, 62)
    top_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.04, 0.07, 0.10, 0.86)))
    hud.add_child(top_panel)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 22)
    top_panel.add_child(row)
    _lap_label = Label.new()
    _lap_label.add_theme_font_size_override("font_size", 19)
    _lap_label.add_theme_color_override("font_color", Color("#f4bd4f"))
    row.add_child(_lap_label)
    _time_label = Label.new()
    _time_label.add_theme_font_size_override("font_size", 17)
    _time_label.add_theme_color_override("font_color", Color("#e9edf0"))
    row.add_child(_time_label)

    var pause_button := Button.new()
    pause_button.text = _localization.get_text("race.pause_button", language)
    pause_button.position = Vector2(1100, 22)
    pause_button.custom_minimum_size = Vector2(150, 48)
    pause_button.pressed.connect(_toggle_pause)
    hud.add_child(pause_button)

    _pause_center = CenterContainer.new()
    _pause_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _pause_center.visible = false
    hud.add_child(_pause_center)
    var pause_panel := PanelContainer.new()
    pause_panel.custom_minimum_size = Vector2(430, 250)
    pause_panel.add_theme_stylebox_override("panel", _panel_style(Color("#18222b")))
    _pause_center.add_child(pause_panel)
    var column := VBoxContainer.new()
    column.alignment = BoxContainer.ALIGNMENT_CENTER
    column.add_theme_constant_override("separation", 14)
    pause_panel.add_child(column)
    _pause_title = Label.new()
    _pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _pause_title.add_theme_font_size_override("font_size", 30)
    column.add_child(_pause_title)
    var resume_button := Button.new()
    resume_button.text = _localization.get_text("race.resume", language)
    resume_button.pressed.connect(_toggle_pause)
    column.add_child(resume_button)
    var menu_button := Button.new()
    menu_button.text = _localization.get_text("race.return_menu", language)
    menu_button.pressed.connect(func(): menu_requested.emit())
    column.add_child(menu_button)
    _update_hud()

func _panel_style(color: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.corner_radius_top_left = 14
    style.corner_radius_top_right = 14
    style.corner_radius_bottom_left = 14
    style.corner_radius_bottom_right = 14
    style.content_margin_left = 18
    style.content_margin_right = 18
    style.content_margin_top = 10
    style.content_margin_bottom = 10
    return style

func _toggle_pause() -> void:
    if _race_finished:
        return
    _paused = not _paused
    _pause_center.visible = _paused
    _pause_title.text = _localization.get_text("race.pause_title", language)

func _finish_race() -> void:
    _race_finished = true
    _pause_center.visible = true
    _pause_title.text = _localization.get_text("race.finish_message", language) % lap_goal
    engine_speed_changed.emit(0.0)

func _update_hud() -> void:
    if _lap_label == null:
        return
    var player_state = progress[0]
    var displayed_lap: int = mini(player_state.laps_completed + 1, lap_goal)
    var place := _player_place()
    var lap_text := _localization.get_text("race.finish_short", language) if player_state.finished else _localization.get_text("race.lap", language) % [displayed_lap, lap_goal]
    _lap_label.text = _localization.get_text("race.position", language) % [lap_text, place, field_size]
    var minutes := int(_race_time / 60.0)
    var seconds := int(_race_time) % 60
    _time_label.text = "%02d:%02d   •   " % [minutes, seconds] + (_localization.get_text("race.seed", language) % (seed_value % 10000))
    if map_id == "kitchen" and not fall_penalties.is_empty() and float(fall_penalties[0]) > 0.0:
        _time_label.text += "   +%ds" % int(fall_penalties[0])

func _player_place() -> int:
    var player_score := _race_score(progress[0])
    var place := 1
    for i in range(1, progress.size()):
        if _race_score(progress[i]) > player_score:
            place += 1
    return place

func _race_score(state) -> int:
    var checkpoint_score: int = track.size() - 1 if state.next_checkpoint == 0 else int(state.next_checkpoint) - 1
    return state.laps_completed * track.size() + checkpoint_score

func _draw() -> void:
    match map_id:
        "workshop":
            _draw_workshop_background()
        "garden":
            _draw_garden_background()
        "bath":
            _draw_bath_background()
        "billiards":
            _draw_billiards_background()
        _:
            _draw_kitchen_background()
    if map_id == "kitchen":
        _draw_route_guides()
        _draw_kitchen_fixtures()
        _draw_generated_props()
    else:
        _draw_generated_props()
        _draw_route_guides()
    _draw_shortcuts()
    _draw_trail_marks()
    var title_color := Color("#dff6fb") if map_id == "bath" else Color("#3d2920")
    var title := _localization.get_text("map." + map_id, language).to_upper()
    draw_string(ThemeDB.fallback_font, Vector2(175, 195), title + "  /  " + (_localization.get_text("race.seed", language) % (seed_value % 10000)), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, title_color)

func _draw_route_guides() -> void:
    if track.size() < 3 or _render_track.size() < 3:
        return
    if map_id == "kitchen":
        _draw_kitchen_chalk()
        return
    var edge_color := Color("#e8c575")
    var arrow_color := Color(0.98, 0.92, 0.70, 0.62)
    if map_id == "bath":
        edge_color = Color("#b7eef4")
        arrow_color = Color(0.88, 0.98, 1.0, 0.66)
    elif map_id == "garden":
        edge_color = Color("#e7d68a")
        arrow_color = Color(0.93, 1.0, 0.74, 0.63)
    for i in range(6, _render_track.size() - 1, 10):
        var tangent := (_render_track[i + 1] - _render_track[i - 1]).normalized()
        var normal := Vector2(-tangent.y, tangent.x)
        for side in [-1.0, 1.0]:
            var marker: Vector2 = _render_track[i] + normal * side * COURSE_HALF_WIDTH * 0.88
            draw_circle(marker + Vector2(2.0, 3.0), 7.0, Color(0.04, 0.08, 0.10, 0.18))
            draw_circle(marker, 5.2, edge_color)
            draw_circle(marker - Vector2(1.0, 1.0), 1.7, Color("#fffdf2"))
    var distance_to_arrow := 138.0
    for i in range(1, _render_track.size()):
        var a: Vector2 = _render_track[i - 1]
        var b: Vector2 = _render_track[i]
        distance_to_arrow -= a.distance_to(b)
        if distance_to_arrow <= 0.0:
            _draw_surface_arrow(b, (b - a).normalized(), arrow_color)
            distance_to_arrow = 138.0
    var start_tangent := (track[1] - track[track.size() - 1]).normalized()
    var start_normal := Vector2(-start_tangent.y, start_tangent.x)
    for tile in range(10):
        var offset := -COURSE_HALF_WIDTH + 8.0 + float(tile) * (COURSE_HALF_WIDTH * 2.0 - 16.0) / 9.0
        var center: Vector2 = track[0] + start_normal * offset
        _draw_aligned_tile(center, start_tangent, start_normal, 5.0, 4.0, Color("#f4eddd") if tile % 2 == 0 else Color("#2e3539"))
    _draw_start_flag(track[0] - start_normal * COURSE_HALF_WIDTH * 0.93, start_tangent, Color("#f4c04e"))
    _draw_start_flag(track[0] + start_normal * COURSE_HALF_WIDTH * 0.93, start_tangent, Color("#f4c04e"))
    for checkpoint_index in range(1, track.size()):
        var checkpoint: Vector2 = track[checkpoint_index]
        var marker_color := Color("#b9efff") if map_id == "bath" else Color("#ffe08a")
        draw_circle(checkpoint + Vector2(2.0, 3.0), 15.0, Color(0.03, 0.06, 0.08, 0.25))
        draw_arc(checkpoint, 13.0, 0.0, TAU, 28, marker_color, 3.2, true)
        draw_circle(checkpoint, 3.0, Color("#ffffff"))
        draw_string(ThemeDB.fallback_font, checkpoint + Vector2(0.0, -18.0), str(checkpoint_index), HORIZONTAL_ALIGNMENT_CENTER, 20.0, 11, marker_color)

func _draw_surface_arrow(point: Vector2, direction: Vector2, color: Color) -> void:
    if direction.length_squared() < 0.01:
        return
    var side := Vector2(-direction.y, direction.x)
    var arrow := PackedVector2Array([
        point + direction * 11.0,
        point - direction * 5.0 + side * 7.0,
        point - direction * 2.0,
        point - direction * 5.0 - side * 7.0,
    ])
    draw_colored_polygon(arrow, color)

func _draw_aligned_tile(center: Vector2, tangent: Vector2, normal: Vector2, half_length: float, half_width: float, color: Color) -> void:
    draw_colored_polygon(PackedVector2Array([
        center - tangent * half_length - normal * half_width,
        center + tangent * half_length - normal * half_width,
        center + tangent * half_length + normal * half_width,
        center - tangent * half_length + normal * half_width,
    ]), color)

func _draw_start_flag(position_on_surface: Vector2, tangent: Vector2, flag_color: Color) -> void:
    draw_circle(position_on_surface + Vector2(2.0, 4.0), 6.0, Color(0.03, 0.05, 0.06, 0.22))
    draw_line(position_on_surface + Vector2(0.0, 2.0), position_on_surface + Vector2(0.0, -24.0), Color("#594536"), 2.2, true)
    var pennant := PackedVector2Array([
        position_on_surface + Vector2(0.0, -23.0),
        position_on_surface + Vector2(18.0, -19.0),
        position_on_surface + Vector2(0.0, -14.0),
    ])
    draw_colored_polygon(pennant, flag_color)

func _draw_shortcuts() -> void:
    for shortcut in shortcuts:
        var points: PackedVector2Array = shortcut.points
        var dead_end := bool(shortcut.dead_end)
        var color := Color("#ec8e62", 0.74) if dead_end else Color("#64dfc1", 0.82)
        for segment in range(points.size() - 1):
            var start: Vector2 = points[segment]
            var finish: Vector2 = points[segment + 1]
            for dash in range(0, 8, 2):
                draw_line(start.lerp(finish, float(dash) / 8.0), start.lerp(finish, float(dash + 1) / 8.0), color, 3.0, true)
        var end: Vector2 = points[points.size() - 1]
        if dead_end:
            draw_line(end + Vector2(-10.0, -10.0), end + Vector2(10.0, 10.0), Color("#d8584e"), 4.0, true)
            draw_line(end + Vector2(-10.0, 10.0), end + Vector2(10.0, -10.0), Color("#d8584e"), 4.0, true)
            draw_string(ThemeDB.fallback_font, end + Vector2(-23.0, -18.0), _localization.get_text("shortcut.deadend", language), HORIZONTAL_ALIGNMENT_CENTER, 70.0, 10, Color("#ffe8d6"))
        else:
            var tangent := (points[points.size() - 1] - points[points.size() - 2]).normalized()
            _draw_surface_arrow(end, tangent, color)
            draw_string(ThemeDB.fallback_font, points[1] + Vector2(0.0, -15.0), _localization.get_text("shortcut.label", language), HORIZONTAL_ALIGNMENT_CENTER, 90.0, 10, Color("#eafff8"))

func _draw_generated_props() -> void:
    for prop in props:
        draw_set_transform(prop.position, float(prop.get("rotation", 0.0)), Vector2.ONE * float(prop.get("scale", 1.0)))
        var sprite_key := _prop_sprite_key(prop)
        if not _prop_textures.has(sprite_key):
            draw_circle(Vector2(3.0, 5.0), maxf(8.0, float(prop.get("radius", 16.0)) * 0.78), Color(0.03, 0.04, 0.05, 0.20))
        _draw_generated_prop(prop)
        draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _prop_sprite_key(prop: Dictionary) -> String:
    var kind := str(prop.get("kind", ""))
    if kind == "pool_ball":
        return "pool_ball_%02d" % clampi(int(prop.get("number", 1)), 1, 15)
    return kind

func _prop_draw_size(kind: String, radius: float) -> Vector2:
    match kind:
        "cutlery", "wrench", "hammer", "screwdriver", "cue", "hose", "perimeter_board", "sponge_bridge":
            return Vector2(radius * 3.2, radius * 2.25)
        "triangle_rack":
            return Vector2(radius * 3.0, radius * 2.7)
        "milk_spill", "oil_spill":
            return Vector2(radius * 2.8, radius * 2.1)
        "foam":
            return Vector2(radius * 2.8, radius * 2.45)
        "ladybug":
            return Vector2(radius * 3.2, radius * 2.8)
        "watering_can", "flower_pot":
            return Vector2(radius * 2.6, radius * 2.6)
        _:
            return Vector2.ONE * radius * 2.55

func _draw_kitchen_book(prop: Dictionary) -> void:
    var size: Vector2 = prop.get("draw_size", Vector2(38, 50))
    var rect := Rect2(-size * 0.5, size)
    draw_rect(Rect2(rect.position + Vector2(7, 11), size + Vector2(4, 4)), Color(0.06, 0.035, 0.02, 0.28))
    # Actual page block and spine beneath a full, unmodified cover image.
    draw_rect(Rect2(rect.position + Vector2(3, 5), size), Color("#d8ceb6"))
    for page in range(3):
        draw_line(rect.position + Vector2(6, size.y + 3 + page * 2), rect.end + Vector2(2, 3 + page * 2), Color("#aaa18c"), 1.0, true)
    var cover: Texture2D = _ad_textures.get(str(prop.get("asset_slot", "book_arila")))
    if cover != null:
        draw_texture_rect(cover, rect, false)
    draw_line(rect.position, rect.position + Vector2(0, size.y), Color("#141e2b"), 5.0, true)
    draw_line(rect.position + Vector2(3, 1), Vector2(rect.end.x - 2, rect.position.y + 1), Color(1.0, 0.96, 0.84, 0.6), 1.0, true)

func _draw_kitchen_branded_mug(prop: Dictionary) -> void:
    var radius: float = float(prop.get("radius", 55.0))
    var ratio: float = radius / 55.0
    # Coffee is recessed inside a glazed ceramic body; lettering is on its front rim.
    _draw_ellipse(Vector2(5, 12) * ratio, Vector2(66, 64) * ratio, Color(0.055, 0.035, 0.02, 0.27))
    _draw_ellipse(Vector2(57, -3) * ratio, Vector2(24, 28) * ratio, Color("#c8c0ac"))
    _draw_ellipse(Vector2(58, -5) * ratio, Vector2(14, 17) * ratio, Color("#655445"))
    _draw_ellipse(Vector2(0, 5) * ratio, Vector2(58, 61) * ratio, Color("#d4cbb6"))
    _draw_ellipse(Vector2(0, 0), Vector2(58, 58) * ratio, Color("#f5edda"))
    _draw_ellipse(Vector2(0, -13) * ratio, Vector2(43, 36) * ratio, Color("#bdb29c"))
    _draw_ellipse(Vector2(0, -15) * ratio, Vector2(39, 32) * ratio, Color("#482b1b"))
    draw_arc(Vector2(0, -15) * ratio, 34.0 * ratio, PI * 1.07, PI * 1.85, 32, Color("#ba8951"), 2.0 * ratio, true)
    draw_arc(Vector2(-4, -18) * ratio, 28.0 * ratio, PI * 1.1, PI * 1.7, 28, Color(0.97, 0.83, 0.57, 0.36), 1.5 * ratio, true)
    var font := ThemeDB.fallback_font
    var font_size: int = maxi(10, int(13 * ratio))
    for line in [{"text": "DOKONALÁ", "y": 35.0}, {"text": "KÁVA", "y": 51.0}]:
        var width: float = font.get_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
        draw_string(font, Vector2(-width * 0.5, float(line.y) * ratio), line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("#51331f"))

func _draw_generated_prop(prop: Dictionary) -> void:
    var kind := str(prop.get("kind", ""))
    if map_id == "kitchen" and kind == "book":
        _draw_kitchen_book(prop)
        return
    if map_id == "kitchen" and kind == "mug" and str(prop.get("asset_slot", "")) == "dokonalakava":
        _draw_kitchen_branded_mug(prop)
        return
    var radius := float(prop.get("radius", 16.0))
    var prop_texture: Texture2D = _prop_textures.get(_prop_sprite_key(prop)) as Texture2D
    if prop_texture != null:
        var sprite_size := _prop_draw_size(kind, radius)
        draw_texture_rect(prop_texture, Rect2(-sprite_size * 0.5, sprite_size), map_id != "kitchen")
        if map_id == "kitchen" and kind == "coffee_bag" and str(prop.get("asset_slot", "")) == "dokonalakava":
            var label_texture: Texture2D = _ad_textures.get("dokonalakava")
            if label_texture != null:
                draw_texture_rect(label_texture, Rect2(-radius * 0.8, -radius * (32.0 / 70.0), radius * 1.6, radius * (64.0 / 70.0)), false)
        return
    var texture: Texture2D = _ad_textures.get(str(prop.get("asset_slot", "")))
    match kind:
        "book", "billboard", "coffee_billboard":
            var billboard := kind in ["billboard", "coffee_billboard"]
            var size := Vector2(76.0, 48.0) if billboard else Vector2(38.0, 50.0)
            if texture != null:
                draw_texture_rect(texture, Rect2(-size * 0.5, size), false)
            else:
                draw_rect(Rect2(-size * 0.5, size), Color("#d5a35b"), true)
            draw_rect(Rect2(-size * 0.5, size), Color("#423832"), false, 2.0)
            draw_line(Vector2(-size.x * 0.43, -size.y * 0.43), Vector2(size.x * 0.35, -size.y * 0.43), Color(1.0, 0.91, 0.70, 0.55), 1.8, true)
            draw_line(Vector2(-size.x * 0.43, -size.y * 0.43), Vector2(-size.x * 0.43, size.y * 0.40), Color(1.0, 0.91, 0.70, 0.34), 1.2, true)
        "coffee_cup":
            draw_circle(Vector2.ZERO, radius, Color("#f5eee0"))
            draw_circle(Vector2.ZERO, radius * 0.72, Color("#70452f"))
            draw_arc(Vector2(radius * 0.86, 0.0), radius * 0.48, -PI * 0.55, PI * 0.55, 16, Color("#f5eee0"), 4.0, true)
            draw_arc(Vector2.ZERO, radius * 0.83, PI * 1.12, PI * 1.80, 18, Color(1.0, 0.98, 0.89, 0.75), 2.0, true)
            draw_arc(Vector2.ZERO, radius * 0.60, PI * 1.08, PI * 1.62, 16, Color(0.98, 0.76, 0.48, 0.68), 1.5, true)
            if texture != null:
                draw_texture_rect(texture, Rect2(Vector2(-radius * 0.48, -5.0), Vector2(radius * 0.96, 10.0)), false)
        "coffee_bag":
            draw_colored_polygon(PackedVector2Array([Vector2(-radius * 0.72, -radius), Vector2(radius * 0.72, -radius), Vector2(radius, radius), Vector2(-radius, radius)]), Color("#9b633c"))
            if texture != null:
                draw_texture_rect(texture, Rect2(Vector2(-radius * 0.68, -radius * 0.32), Vector2(radius * 1.36, radius * 0.68)), false)
        "milk_spill":
            _draw_ellipse(Vector2.ZERO, Vector2(radius * 1.25, radius * 0.68), Color(0.91, 0.96, 0.93, 0.77))
            draw_arc(Vector2(-5.0, -2.0), radius * 0.56, 0.15, 2.85, 24, Color(1.0, 1.0, 0.98, 0.75), 2.0, true)
        "oil_spill":
            _draw_ellipse(Vector2.ZERO, Vector2(radius * 1.22, radius * 0.70), Color(0.08, 0.12, 0.13, 0.76))
            draw_arc(Vector2.ZERO, radius * 0.58, 0.3, 5.2, 24, Color(0.76, 0.83, 0.58, 0.54), 2.2, true)
        "whirlpool":
            _draw_whirlpool(Vector2.ZERO, radius)
        "pocket":
            draw_circle(Vector2.ZERO, radius, Color("#17191b"))
            draw_arc(Vector2.ZERO, radius * 0.82, 0.0, TAU, 28, Color("#b8a26e"), 4.0, true)
        "pool_ball":
            draw_circle(Vector2.ZERO, radius, Color("#f4f0e2"))
            draw_circle(Vector2.ZERO, radius * 0.70, [Color("#e8c841"), Color("#d84d43"), Color("#3d75ba"), Color("#358b62")][int(absf(prop.position.x + prop.position.y)) % 4])
            draw_circle(Vector2(-radius * 0.18, -radius * 0.2), radius * 0.28, Color("#fffdf4"))
        "mug":
            draw_circle(Vector2.ZERO, radius + 3.0, Color("#efe7d8"))
            draw_circle(Vector2.ZERO, radius - 4.0, Color("#bd7950"))
            draw_circle(Vector2.ZERO, radius - 9.0, Color("#53382d"))
            draw_arc(Vector2(radius - 1.0, 0.0), 9.0, -PI * 0.55, PI * 0.55, 16, Color("#efe7d8"), 3.0, true)
            draw_arc(Vector2.ZERO, radius - 1.0, PI * 1.15, PI * 1.72, 18, Color(1.0, 0.98, 0.89, 0.82), 2.2, true)
            draw_arc(Vector2(-3.0, -3.0), radius - 12.0, PI * 1.1, PI * 1.65, 16, Color(0.98, 0.75, 0.48, 0.72), 1.5, true)
        "plate":
            draw_circle(Vector2.ZERO, radius + 4.0, Color("#f1ecdf"))
            draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color("#d7cdb9"), 2.0, true)
            draw_circle(Vector2.ZERO, radius - 8.0, Color("#e7e0d1"))
            draw_arc(Vector2.ZERO, radius + 1.0, PI * 1.1, PI * 1.75, 24, Color(1.0, 0.99, 0.92, 0.85), 2.0, true)
            draw_circle(Vector2(-radius * 0.18, -radius * 0.20), maxf(2.0, radius * 0.08), Color(1.0, 1.0, 1.0, 0.40))
        "cutlery", "wrench", "screwdriver", "cue":
            draw_line(Vector2(-radius, radius * 0.6), Vector2(radius, -radius * 0.6), Color("#42494b"), 9.0, true)
            draw_line(Vector2(-radius, radius * 0.6), Vector2(radius, -radius * 0.6), Color("#c7cecb"), 4.0, true)
            draw_line(Vector2(-radius * 0.72, radius * 0.42), Vector2(radius * 0.68, -radius * 0.43), Color(1.0, 1.0, 0.96, 0.75), 1.1, true)
        "bolt", "nut", "screw":
            _draw_regular_polygon(Vector2.ZERO, radius, 6, Color("#bbc4c5"), Color("#536067"))
        "flower_pot":
            _draw_flower_pot(Vector2.ZERO, Color("#bf6849"), Color("#f1bf62"))
        "watering_can":
            draw_rect(Rect2(Vector2(-radius, -radius * 0.55), Vector2(radius * 1.5, radius * 1.1)), Color("#72a78c"), true)
            draw_line(Vector2(radius * 0.3, 0.0), Vector2(radius * 1.6, -radius * 0.7), Color("#d7e7d3"), 4.0, true)
        "stone":
            _draw_regular_polygon(Vector2.ZERO, radius, 7, Color("#877f6a"), Color("#514e47"))
        "soap":
            draw_rect(Rect2(Vector2(-radius, -radius * 0.5), Vector2(radius * 2.0, radius)), Color("#e7b5b4"), true)
        "foam":
            for bubble in range(5):
                var point := Vector2(cos(float(bubble) * 1.25), sin(float(bubble) * 1.4)) * radius * 0.42
                draw_circle(point, radius * 0.42, Color("#efffff", 0.84))
        "duck":
            _draw_bath_duck(Vector2.ZERO)
        "shampoo":
            draw_rect(Rect2(Vector2(-radius * 0.55, -radius), Vector2(radius * 1.1, radius * 2.0)), Color("#79b9cd"), true)
            draw_rect(Rect2(Vector2(-radius * 0.34, -radius * 0.5), Vector2(radius * 0.68, radius * 0.55)), Color("#d6edf0"), true)
        "sponge_bridge":
            draw_rect(Rect2(Vector2(-radius * 1.8, -radius * 0.6), Vector2(radius * 3.6, radius * 1.2)), Color("#e0c455"), true)
            draw_line(Vector2(-radius * 1.4, -radius * 0.25), Vector2(radius * 1.4, -radius * 0.25), Color("#f8e98e"), 3.0, true)
        "perimeter_board":
            draw_rect(Rect2(Vector2(-radius * 1.7, -radius * 0.45), Vector2(radius * 3.4, radius * 0.9)), Color("#596c73"), true)
            draw_rect(Rect2(Vector2(-radius * 1.5, -radius * 0.3), Vector2(radius * 3.0, radius * 0.6)), Color("#bf986b"), false, 2.0)
        "hose":
            draw_arc(Vector2.ZERO, radius, -0.5, 5.4, 30, Color("#3479ae"), 7.0, true)
        "grass", "flower", "seedling":
            draw_line(Vector2.ZERO, Vector2(-4.0, -radius), Color("#4d914d"), 3.0, true)
            draw_circle(Vector2(-4.0, -radius), 5.0, Color("#f2cd56"))
        "crumbs", "crumb_cluster":
            for bit in range(7):
                draw_circle(Vector2(cos(float(bit) * 0.9), sin(float(bit) * 1.7)) * radius * 0.55, 3.5, Color("#8b5a35"))
        "ladybug":
            _draw_ladybug(radius)
        _:
            draw_circle(Vector2.ZERO, radius, Color("#d5d9d4"))

func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
    var points := PackedVector2Array()
    for i in range(24):
        var angle := TAU * float(i) / 24.0
        points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
    draw_colored_polygon(points, color)

func _draw_surface_obstacles() -> void:
    for obstacle in obstacles:
        var center: Vector2 = obstacle.position
        var radius := float(obstacle.radius)
        draw_circle(center + Vector2(4.0, 6.0), radius + 5.0, Color(0.03, 0.05, 0.06, 0.23))
        match str(obstacle.kind):
            "mug":
                draw_circle(center, radius + 3.0, Color("#efe7d8"))
                draw_circle(center, radius - 4.0, Color("#bd7950"))
                draw_circle(center, radius - 9.0, Color("#53382d"))
                draw_arc(center + Vector2(radius - 1.0, 0.0), 9.0, -PI * 0.55, PI * 0.55, 16, Color("#efe7d8"), 3.0, true)
                draw_arc(center + Vector2(-4.0, -4.0), radius - 11.0, PI * 1.1, PI * 1.65, 12, Color(1.0, 0.93, 0.78, 0.7), 2.0, true)
            "plate":
                draw_circle(center, radius + 4.0, Color("#f1ecdf"))
                draw_arc(center, radius, 0.0, TAU, 24, Color("#d7cdb9"), 2.0, true)
                draw_circle(center, radius - 8.0, Color("#e7e0d1"))
                draw_circle(center + Vector2(-4.0, 0.0), 4.0, Color("#c5854b"))
                draw_circle(center + Vector2(5.0, 3.0), 3.0, Color("#6e995a"))
            "crumb_cluster":
                for bit in range(7):
                    var crumb := center + Vector2(cos(float(bit) * 0.9) * radius * 0.55, sin(float(bit) * 1.7) * radius * 0.55)
                    draw_circle(crumb, 3.5 + float(bit % 2), Color("#8b5a35"))
            "wrench", "screwdriver":
                var tool_color := Color("#9fa9aa") if str(obstacle.kind) == "wrench" else Color("#d27a3c")
                draw_line(center + Vector2(-radius, radius * 0.65), center + Vector2(radius, -radius * 0.65), Color("#343b3e"), 10.0, true)
                draw_line(center + Vector2(-radius, radius * 0.65), center + Vector2(radius, -radius * 0.65), tool_color, 6.0, true)
                draw_circle(center + Vector2(-radius, radius * 0.65), 6.0, Color("#d6dddb"))
                draw_circle(center + Vector2(-radius, radius * 0.65), 2.4, Color("#67747a"))
            "bolt", "nut":
                _draw_regular_polygon(center, radius, 6, Color("#bbc4c5"), Color("#536067"))
                draw_circle(center, 5.0, Color("#56636a"))
                draw_circle(center + Vector2(-2.0, -2.0), 1.5, Color("#edf3f1"))
            "flower_pot":
                _draw_flower_pot(center, Color("#bf6849"), Color("#f1bf62"))
            "watering_can":
                draw_rect(Rect2(center + Vector2(-16.0, -10.0), Vector2(30.0, 22.0)), Color("#72a78c"), true)
                draw_arc(center + Vector2(-1.0, 0.0), 17.0, PI, TAU, 18, Color("#d7e7d3"), 3.0, true)
                draw_line(center + Vector2(12.0, 0.0), center + Vector2(27.0, -13.0), Color("#72a78c"), 5.0, true)
            "seedling":
                draw_line(center + Vector2(0.0, 10.0), center + Vector2(0.0, -9.0), Color("#386d3c"), 3.0, true)
                draw_colored_polygon(PackedVector2Array([center, center + Vector2(-17.0, -11.0), center + Vector2(-9.0, -18.0), center + Vector2(1.0, -5.0)]), Color("#72b85f"))
                draw_colored_polygon(PackedVector2Array([center, center + Vector2(17.0, -14.0), center + Vector2(9.0, -21.0), center + Vector2(-1.0, -5.0)]), Color("#91ca6b"))
            "stone":
                _draw_regular_polygon(center, radius, 7, Color("#877f6a"), Color("#514e47"))
                draw_line(center + Vector2(-radius * 0.4, -radius * 0.2), center + Vector2(radius * 0.25, -radius * 0.35), Color("#b5aa91"), 2.0, true)
            "soap":
                draw_rect(Rect2(center + Vector2(-radius, -radius * 0.55), Vector2(radius * 2.0, radius * 1.1)), Color("#e7b5b4"), true)
                draw_rect(Rect2(center + Vector2(-radius + 4.0, -radius * 0.55 + 3.0), Vector2(radius * 2.0 - 8.0, radius * 1.1 - 6.0)), Color("#f5d2cd"), false, 2.0)
                draw_line(center + Vector2(-radius * 0.45, -radius * 0.35), center + Vector2(-radius * 0.45, radius * 0.35), Color("#fff5ed"), 2.0, true)
            "foam":
                for bubble in range(5):
                    var bubble_center := center + Vector2(cos(float(bubble) * 1.25) * radius * 0.45, sin(float(bubble) * 1.4) * radius * 0.35)
                    draw_circle(bubble_center, radius * 0.48, Color("#efffff", 0.86))
                    draw_arc(bubble_center, radius * 0.4, PI, TAU, 12, Color("#b9e8ef"), 1.5, true)
            "duck":
                _draw_bath_duck(center)
            "whirlpool":
                _draw_whirlpool(center, radius)
            _:
                draw_circle(center, radius, Color("#d5d9d4"))

func _draw_whirlpool(center: Vector2, radius: float) -> void:
    draw_circle(center, radius + 6.0, Color(0.62, 0.90, 0.97, 0.35))
    draw_circle(center, radius, Color(0.10, 0.44, 0.61, 0.48))
    for ring in range(4):
        var ring_radius := radius * (0.78 - float(ring) * 0.16)
        var start_angle := float(ring) * 0.92
        draw_arc(center, ring_radius, start_angle, start_angle + PI * 1.48, 30, Color(0.87, 0.98, 1.0, 0.86 - float(ring) * 0.12), 3.0, true)
    draw_circle(center, radius * 0.16, Color("#245d76"))
    draw_circle(center - Vector2(3.0, 3.0), radius * 0.07, Color("#dffaff"))

func _draw_regular_polygon(center: Vector2, radius: float, sides: int, fill: Color, outline: Color) -> void:
    var polygon := PackedVector2Array()
    for side in range(sides):
        var angle := TAU * float(side) / float(sides) - PI * 0.5
        polygon.append(center + Vector2(cos(angle), sin(angle)) * radius)
    draw_colored_polygon(polygon, fill)
    polygon.append(polygon[0])
    draw_polyline(polygon, outline, 2.0, true)

func _kitchen_chalk_edges() -> Array:
    var edges: Array = []
    for side in [-1.0, 1.0]:
        var edge := PackedVector2Array()
        for i in range(track.size()):
            var incoming := (track[i] - track[posmod(i - 1, track.size())]).normalized()
            var outgoing := (track[(i + 1) % track.size()] - track[i]).normalized()
            var n1 := Vector2(-incoming.y, incoming.x)
            var n2 := Vector2(-outgoing.y, outgoing.x)
            var bisector := (n1 + n2).normalized()
            var miter := COURSE_HALF_WIDTH * 0.88 / maxf(0.45, bisector.dot(n2))
            edge.append(track[i] + bisector * miter * side)
        if not edge.is_empty():
            edge.append(edge[0])
        edges.append(edge)
    return edges

func _draw_kitchen_chalk() -> void:
    # Connected mitered edges, with granular overlapping strokes, not a road fill.
    for edge in _kitchen_chalk_edges():
        draw_polyline(edge, Color(1.0, 0.98, 0.89, 0.19), 7.0, true)
        draw_polyline(edge, Color(1.0, 0.99, 0.93, 0.88), 3.2, true)
        for i in range(edge.size() - 1):
            var a: Vector2 = edge[i]
            var b: Vector2 = edge[i + 1]
            var count := maxi(1, int(a.distance_to(b) / 8.0))
            for grain in range(count):
                var t := float(grain) / float(count)
                var jitter := Vector2(sin(float(grain * 17 + i)), cos(float(grain * 13 + i))) * 1.6
                draw_circle(a.lerp(b, t) + jitter, 0.7, Color(1.0, 0.99, 0.92, 0.52))
    for i in range(track.size()):
        var a: Vector2 = track[i]
        var b: Vector2 = track[(i + 1) % track.size()]
        var direction := (b - a).normalized()
        var count := maxi(1, int(a.distance_to(b) / 190.0))
        for arrow in range(count):
            _draw_surface_arrow(a.lerp(b, (float(arrow) + 0.5) / float(count)), direction, Color(1.0, 0.99, 0.93, 0.73))
    var tangent := (track[1] - track[0]).normalized()
    var normal := Vector2(-tangent.y, tangent.x)
    for row in range(2):
        for tile in range(12):
            var center := track[0] + normal * (-77.0 + float(tile) * 14.0) + tangent * (float(row) * 13.0 - 6.5)
            _draw_aligned_tile(center, tangent, normal, 6.0, 6.2, Color(1.0, 0.99, 0.93, 0.94 if (tile + row) % 2 == 0 else 0.18))
    draw_string(ThemeDB.fallback_font, track[0] + Vector2(-42, -112), "START / CÍL", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, Color("#fff9e8"))

func _draw_kitchen_background() -> void:
    if _kitchen_room_texture != null:
        draw_texture_rect(_kitchen_room_texture, Rect2(Vector2.ZERO, world_size), false)
        return
    draw_rect(Rect2(Vector2.ZERO, world_size), Color("#b9a78b"))
    if _kitchen_floor_texture != null:
        draw_texture_rect(_kitchen_floor_texture, Rect2(Vector2.ZERO, world_size), true)
    else:
        for x in range(0, int(world_size.x), 240):
            for y in range(0, int(world_size.y), 240):
                draw_rect(Rect2(x + 2, y + 2, 236, 236), Color("#cbbb9d") if (x + y) % 480 == 0 else Color("#bbae94"))
    for surface in kitchen_layout.get("surfaces", []):
        var rect: Rect2 = surface.rect
        var table := str(surface.id) == "table"
        for shadow in range(5, 0, -1):
            draw_rect(Rect2(rect.position + Vector2(9, 15) * float(shadow) / 2.0, rect.size + Vector2(8, 12)), Color(0.08, 0.05, 0.03, 0.055))
        draw_rect(Rect2(rect.position + Vector2(0, 22), rect.size), Color("#633b23") if table else Color("#403b33"))
        draw_rect(rect.grow(6), Color("#775036") if table else Color("#d7c6a9"))
        draw_rect(rect, Color("#ca9d65") if table else Color("#82725d"))
        if table:
            _draw_surface_texture("kitchen", rect)
            for plank in range(1, 10):
                var y := rect.position.y + rect.size.y * float(plank) / 10.0
                draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), Color(0.20, 0.10, 0.04, 0.17), 2.0)
                draw_line(Vector2(rect.position.x, y + 2), Vector2(rect.end.x, y + 2), Color(1.0, 0.88, 0.61, 0.16), 1.0)
        elif _kitchen_counter_texture != null:
            draw_texture_rect(_kitchen_counter_texture, rect, true)
        else:
            for speck in range(650):
                var point := rect.position + Vector2(float((speck * 139) % int(rect.size.x)), float((speck * 281) % int(rect.size.y)))
                draw_circle(point, 1.7, Color(0.94, 0.87, 0.72, 0.20))
        draw_rect(rect, Color(1.0, 0.93, 0.78, 0.40), false, 3.0)
    for bridge in kitchen_layout.get("bridges", []):
        var rect: Rect2 = bridge.rect
        draw_rect(Rect2(rect.position + Vector2(14, 28), rect.size + Vector2(0, 8)), Color(0.08, 0.05, 0.03, 0.38))
        draw_rect(Rect2(rect.position + Vector2(0, 12), rect.size), Color("#674127"))
        draw_rect(rect, Color("#be9157"))
        for plank in range(4):
            var y := rect.position.y + float(plank) * rect.size.y / 4.0
            draw_rect(Rect2(rect.position.x + 1, y + 1, rect.size.x - 2, rect.size.y / 4.0 - 3), Color("#cba46b") if plank % 2 == 0 else Color("#b98b51"))
            draw_line(Vector2(rect.position.x + 6, y + 5), Vector2(rect.end.x - 6, y + 5), Color("#ead09a"), 2.0)
            for x in [rect.position.x + 18, rect.end.x - 18]:
                draw_circle(Vector2(x, y + 25), 3.0, Color("#5b5140"))
                draw_circle(Vector2(x - 0.8, y + 24), 1.1, Color("#d1c5a5"))
        for x in [rect.position.x + 38, rect.end.x - 38]:
            draw_rect(Rect2(x - 20, rect.position.y, 40, rect.size.y), Color(0.91, 0.77, 0.51, 0.36))
            for rib in range(5):
                draw_line(Vector2(x - 16 + rib * 8, rect.position.y + 3), Vector2(x - 16 + rib * 8, rect.end.y - 3), Color(0.35, 0.24, 0.14, 0.34), 2.0)

func _draw_kitchen_fixtures() -> void:
    if _kitchen_room_texture != null:
        return
    for fixture in kitchen_layout.get("fixtures", []):
        var rect: Rect2 = fixture.rect
        if str(fixture.kind) == "sink":
            draw_rect(rect.grow(12), Color("#333b3d"))
            draw_rect(rect.grow(8), Color("#d3d9d5"))
            draw_rect(rect, Color("#7f9093"))
            draw_rect(rect.grow(-13), Color("#46585d"))
            draw_rect(rect.grow(-28), Color("#253a41"))
            draw_rect(rect.grow(-36), Color("#364e55"))
            draw_line(rect.position + Vector2(20, 18), Vector2(rect.end.x - 20, rect.position.y + 18), Color("#e8eeea"), 5.0, true)
            draw_line(rect.position + Vector2(22, 20), Vector2(rect.position.x + 22, rect.end.y - 20), Color("#b9cacb"), 4.0, true)
            var drain := rect.get_center() + Vector2(85, 30)
            draw_circle(drain, 23.0, Color("#9faca9"))
            draw_circle(drain, 17.0, Color("#27343a"))
            for hole in range(7):
                draw_circle(drain + Vector2.RIGHT.rotated(float(hole) * TAU / 7.0) * 10.0, 2.0, Color("#9eaaa5"))
            var faucet := Vector2(rect.get_center().x, rect.position.y - 16)
            draw_circle(faucet + Vector2(4, 5), 22.0, Color(0.02, 0.04, 0.04, 0.35))
            draw_circle(faucet, 20.0, Color("#aebdbb"))
            draw_line(faucet, faucet + Vector2(0, 75), Color("#4a5b60"), 19.0, true)
            draw_line(faucet - Vector2(3, 0), faucet + Vector2(-3, 75), Color("#dce4df"), 12.0, true)
            draw_line(faucet + Vector2(-6, 2), faucet + Vector2(-6, 68), Color("#ffffff"), 3.0, true)
            draw_circle(faucet + Vector2(-3, 75), 8.0, Color("#526a70"))
        elif str(fixture.kind) == "stove":
            draw_rect(Rect2(rect.position + Vector2(7, 11), rect.size), Color(0.03, 0.04, 0.04, 0.34))
            draw_rect(rect.grow(5), Color("#b1b8b2"))
            draw_rect(rect, Color("#263033"))
            draw_rect(rect.grow(-7), Color("#182124"))
            for burner in range(4):
                var center := rect.position + Vector2(85 + (burner % 2) * 150, 73 + (burner / 2) * 125)
                draw_circle(center, 46, Color("#090e10"))
                for ring in range(3):
                    draw_arc(center, 22.0 + ring * 9.0, 0, TAU, 48, Color("#576467"), 2.3, true)
                draw_line(center + Vector2(-47, 0), center + Vector2(47, 0), Color("#939c97"), 5.0, true)
                draw_line(center + Vector2(0, -47), center + Vector2(0, 47), Color("#939c97"), 5.0, true)
                draw_circle(center, 18, Color("#303b3e"))

func _draw_workshop_background() -> void:
    draw_rect(Rect2(Vector2.ZERO, WORLD_SIZE), Color("#49545a"), true)
    draw_rect(Rect2(112, 98, 1715, 1238), Color("#50372a"), true)
    draw_rect(Rect2(125, 111, 1690, 1210), Color("#d5c7aa"), true)
    _draw_surface_texture("workshop", Rect2(136, 122, 1668, 1190))
    for i in range(13):
        draw_line(Vector2(155, 165 + i * 87), Vector2(1780, 145 + i * 87), Color(0.18, 0.10, 0.07, 0.13), 2.0, true)
    draw_circle(Vector2(990, 670), 84.0, Color("#46525a"))
    draw_circle(Vector2(990, 670), 62.0, Color("#c5c6bd"))
    draw_line(Vector2(930, 670), Vector2(1050, 670), Color("#71818a"), 5.0, true)
    draw_line(Vector2(988, 610), Vector2(988, 730), Color("#71818a"), 5.0, true)
    draw_rect(Rect2(720, 780, 210, 80), Color("#30485a"), true)
    draw_circle(Vector2(750, 820), 20.0, Color("#899aa1"))
    draw_circle(Vector2(1236, 596), 18.0, Color("#d5d9d5"))
    # Wrench, hammer, screwdrivers, bolts and a used parts tray.
    draw_rect(Rect2(1115, 800, 230, 92), Color("#39464c"), true)
    draw_rect(Rect2(1124, 809, 212, 74), Color("#738086"), false, 3.0)
    for i in range(6):
        var bolt := Vector2(1148.0 + float(i % 3) * 62.0, 829.0 + floorf(float(i) / 3.0) * 31.0)
        draw_circle(bolt, 9.0, Color("#c4c9c6"))
        draw_circle(bolt, 5.0, Color("#55636a"))
        draw_line(bolt + Vector2(-4.0, 0.0), bolt + Vector2(4.0, 0.0), Color("#d9dfdd"), 1.4, true)
    draw_line(Vector2(585, 845), Vector2(700, 930), Color("#2f393e"), 14.0, true)
    draw_line(Vector2(585, 845), Vector2(700, 930), Color("#9da6a7"), 8.0, true)
    draw_arc(Vector2(570, 832), 24.0, -0.3, PI * 1.35, 18, Color("#bec4c2"), 7.0, true)
    draw_line(Vector2(1410, 510), Vector2(1510, 610), Color("#343b40"), 15.0, true)
    draw_line(Vector2(1410, 510), Vector2(1510, 610), Color("#d17a3d"), 8.0, true)
    draw_rect(Rect2(1387, 485, 48, 34), Color("#b9c1c1"), true)
    draw_rect(Rect2(1390, 488, 42, 28), Color("#66747a"), false, 2.0)
    draw_line(Vector2(700, 1030), Vector2(790, 1040), Color("#27343b"), 12.0, true)
    draw_line(Vector2(700, 1030), Vector2(790, 1040), Color("#ea9a45"), 6.0, true)
    draw_circle(Vector2(686, 1028), 11.0, Color("#d2d7d4"))
    draw_circle(Vector2(804, 1041), 11.0, Color("#d2d7d4"))
    for i in range(9):
        var speck := Vector2(535.0 + float((i * 43) % 190), 568.0 + float((i * 61) % 150))
        draw_circle(speck, 3.0, Color("#454137"))

func _draw_garden_background() -> void:
    _draw_surface_texture("garden", Rect2(Vector2.ZERO, WORLD_SIZE))
    for i in range(90):
        var x := float((i * 197 + 31) % int(WORLD_SIZE.x))
        var y := float((i * 113 + 59) % int(WORLD_SIZE.y))
        var shade := Color(0.74, 0.87, 0.56, 0.15) if i % 2 == 0 else Color(0.17, 0.37, 0.20, 0.15)
        draw_line(Vector2(x, y), Vector2(x + 13.0, y - 5.0), shade, 2.0, true)
    _draw_ellipse(Vector2(1000, 675), Vector2(360, 232), Color("#79573b"))
    _draw_ellipse(Vector2(1000, 668), Vector2(342, 216), Color("#425e39"))
    draw_arc(Vector2(1000, 668), 338.0, 0.0, TAU, 96, Color("#b68b5c"), 13.0, true)
    for row in range(4):
        for column in range(11):
            var x := 715.0 + float(column) * 57.0 + float(row % 2) * 24.0
            var y := 540.0 + float(row) * 88.0
            if Vector2(x - 1000.0, y - 668.0).length() > 310.0:
                continue
            var leaf_color := Color("#72a85a") if (row + column) % 2 == 0 else Color("#4d884b")
            draw_line(Vector2(x, y + 22.0), Vector2(x - 9.0, y - 12.0), Color("#315c38"), 3.0, true)
            _draw_ellipse_leaf(Vector2(x - 9.0, y + 3.0), leaf_color)
            _draw_ellipse_leaf(Vector2(x + 9.0, y - 7.0), leaf_color.lightened(0.10))
            if (row * 11 + column) % 3 == 0:
                var bloom := Color("#fff1c6") if column % 2 == 0 else Color("#f0a3ae")
                draw_circle(Vector2(x, y - 15.0), 5.0, bloom)
                draw_circle(Vector2(x + 5.0, y - 12.0), 4.0, bloom.lightened(0.12))
                draw_circle(Vector2(x + 1.0, y - 11.0), 2.0, Color("#e8c64e"))
    _draw_flower_pot(Vector2(400, 390), Color("#bf6849"), Color("#ffd66f"))
    _draw_flower_pot(Vector2(1550, 410), Color("#d28a54"), Color("#f5a8bf"))
    _draw_flower_pot(Vector2(430, 1080), Color("#c5714e"), Color("#eee7c2"))
    _draw_flower_pot(Vector2(1530, 1080), Color("#a95542"), Color("#c99ce8"))
    for i in range(18):
        var tuft := Vector2(525.0 + float((i * 67) % 950), 440.0 + float((i * 91) % 520))
        draw_line(tuft, tuft + Vector2(-4.0, -11.0), Color(0.13, 0.34, 0.16, 0.7), 2.0, true)
        draw_line(tuft + Vector2(1.0, 0.0), tuft + Vector2(6.0, -8.0), Color(0.79, 0.92, 0.52, 0.7), 1.8, true)

func _draw_flower_pot(center: Vector2, pot_color: Color, bloom_color: Color) -> void:
    draw_circle(center + Vector2(4.0, 16.0), 40.0, Color(0.10, 0.18, 0.09, 0.28))
    draw_colored_polygon(PackedVector2Array([center + Vector2(-32, -4), center + Vector2(32, -4), center + Vector2(23, 35), center + Vector2(-23, 35)]), pot_color.darkened(0.16))
    draw_rect(Rect2(center + Vector2(-35, -11), Vector2(70, 15)), pot_color.lightened(0.10), true)
    draw_rect(Rect2(center + Vector2(-30, -8), Vector2(60, 9)), Color("#402b1d"), true)
    for i in range(5):
        var stem_x := center.x - 20.0 + i * 10.0
        var stem_top := center.y - 27.0 - float(i % 2) * 7.0
        draw_line(Vector2(stem_x, center.y - 6.0), Vector2(stem_x + float(i % 2) * 5.0 - 2.0, stem_top), Color("#356c3d"), 3.0, true)
        _draw_ellipse_leaf(Vector2(stem_x - 8.0, center.y - 16.0), Color("#4d914d"))
        _draw_ellipse_leaf(Vector2(stem_x + 7.0, center.y - 24.0), Color("#73a958"))
        draw_circle(Vector2(stem_x - 2.0, stem_top), 5.5, bloom_color)
        draw_circle(Vector2(stem_x + 3.0, stem_top - 2.0), 4.5, bloom_color.lightened(0.12))
        draw_circle(Vector2(stem_x, stem_top), 2.0, Color("#f2cd56"))

func _draw_ellipse_leaf(center: Vector2, leaf_color: Color) -> void:
    draw_colored_polygon(PackedVector2Array([center + Vector2(-7, 0), center + Vector2(-3, -4), center + Vector2(5, -4), center + Vector2(8, 0), center + Vector2(3, 4), center + Vector2(-4, 4)]), leaf_color)

func _draw_bath_background() -> void:
    draw_rect(Rect2(Vector2.ZERO, WORLD_SIZE), Color("#d9d5cc"), true)
    draw_rect(Rect2(102, 80, 1740, 1260), Color("#788895"), true)
    draw_rect(Rect2(124, 102, 1696, 1216), Color("#f1f0e9"), true)
    _draw_surface_texture("bath", Rect2(155, 133, 1634, 1152))
    for i in range(34):
        var x := float((i * 173 + 65) % 1600) + 175.0
        var y := float((i * 257 + 125) % 1120) + 145.0
        draw_arc(Vector2(x, y), 8.0 + float(i % 4) * 3.0, 0.2, 2.8, 16, Color(0.83, 0.96, 1.0, 0.22), 1.4, true)
    draw_rect(Rect2(230, 215, 210, 110), Color("#f5f2e9"), true)
    draw_rect(Rect2(248, 231, 176, 76), Color("#d9e8ed"), true)
    draw_circle(Vector2(315, 269), 20.0, Color("#75bbd1"))
    draw_rect(Rect2(163, 141, 1618, 1137), Color(0.90, 0.97, 0.96, 0.54), false, 4.0)
    # Floating foam clusters and small translucent bubbles along the tub rim.
    for center in [Vector2(560, 250), Vector2(585, 267), Vector2(612, 248), Vector2(1505, 277), Vector2(1534, 296), Vector2(1564, 278), Vector2(520, 1160), Vector2(550, 1178), Vector2(580, 1158)]:
        draw_circle(center, 20.0, Color("#eefbfa", 0.90))
        draw_circle(center + Vector2(-4.0, -5.0), 8.0, Color("#ffffff", 0.72))
        draw_arc(center, 17.0, PI, TAU, 18, Color("#b9dbe3", 0.70), 2.0, true)
    for i in range(24):
        var bubble := Vector2(650.0 + float((i * 131) % 810), 250.0 + float((i * 173) % 850))
        draw_circle(bubble, 4.0 + float(i % 4) * 1.5, Color(0.88, 0.98, 1.0, 0.30))
        draw_arc(bubble, 6.0 + float(i % 4), 3.5, 5.7, 12, Color(0.98, 1.0, 1.0, 0.70), 1.0, true)
    _draw_bath_duck(Vector2(760, 465))
    _draw_bath_duck(Vector2(875, 520))
    # A striped soap bar and a pump bottle on the dry ledge.
    draw_rect(Rect2(1470, 1020, 116, 52), Color("#e9b5b2"), true)
    draw_rect(Rect2(1477, 1026, 102, 39), Color("#f4d0c8"), true)
    draw_line(Vector2(1490, 1030), Vector2(1490, 1061), Color("#fff1e9"), 4.0, true)
    draw_line(Vector2(1504, 1030), Vector2(1504, 1061), Color("#fff1e9"), 4.0, true)
    draw_rect(Rect2(310, 990, 58, 112), Color("#b9d8db"), true)
    draw_rect(Rect2(317, 1000, 44, 58), Color("#7cb3c3"), true)
    draw_rect(Rect2(326, 978, 27, 16), Color("#e8efea"), true)
    draw_rect(Rect2(345, 968, 26, 8), Color("#e8efea"), true)
    draw_circle(Vector2(333, 1028), 7.0, Color("#f5f2e7"))

func _draw_billiards_background() -> void:
    draw_rect(Rect2(Vector2.ZERO, WORLD_SIZE), Color("#d8c6a9"), true)
    draw_rect(Rect2(92, 75, 1815, 1285), Color("#49301f"), true)
    draw_rect(Rect2(108, 91, 1783, 1253), Color("#875832"), true)
    draw_rect(Rect2(142, 125, 1715, 1185), Color("#d2a16a"), true)
    _draw_surface_texture("billiards", Rect2(177, 160, 1645, 1115))
    draw_rect(Rect2(177, 160, 1645, 1115), Color(0.04, 0.08, 0.05, 0.0), false, 5.0)
    for pocket_point in [Vector2(185, 168), Vector2(1000, 168), Vector2(1814, 168), Vector2(185, 1268), Vector2(1000, 1268), Vector2(1814, 1268)]:
        draw_circle(pocket_point + Vector2(4, 6), 28.0, Color(0.08, 0.05, 0.03, 0.34))
        draw_circle(pocket_point, 25.0, Color("#38271d"))
        draw_arc(pocket_point - Vector2(2, 3), 20.0, PI, TAU, 24, Color("#d8b27d"), 3.0, true)
    draw_line(Vector2(350, 160), Vector2(350, 1275), Color(0.92, 0.87, 0.70, 0.17), 2.0, true)
    draw_arc(Vector2(350, 715), 145.0, -PI * 0.5, PI * 0.5, 32, Color(0.92, 0.87, 0.70, 0.17), 2.0, true)

func _draw_surface_texture(surface_id: String, destination: Rect2) -> void:
    var texture: Texture2D = _surface_textures.get(surface_id)
    if texture != null:
        draw_texture_rect(texture, destination, false)

func _draw_bath_duck(center: Vector2) -> void:
    draw_circle(center + Vector2(4.0, 9.0), 45.0, Color(0.08, 0.22, 0.29, 0.24))
    draw_colored_polygon(PackedVector2Array([center + Vector2(-39, 3), center + Vector2(-28, -20), center + Vector2(5, -25), center + Vector2(20, -12), center + Vector2(30, -29), center + Vector2(44, -30), center + Vector2(51, -18), center + Vector2(42, -8), center + Vector2(45, 10), center + Vector2(26, 28), center + Vector2(-12, 27)]), Color("#f6d54d"))
    draw_circle(center + Vector2(30.0, -24.0), 4.0, Color("#22282b"))
    draw_colored_polygon(PackedVector2Array([center + Vector2(39, -18), center + Vector2(56, -13), center + Vector2(40, -8)]), Color("#ec9637"))
    draw_colored_polygon(PackedVector2Array([center + Vector2(-9, -4), center + Vector2(10, -13), center + Vector2(17, 0), center + Vector2(7, 12), center + Vector2(-5, 9)]), Color("#ffe77b"))
    draw_arc(center + Vector2(-5.0, 2.0), 33.0, PI * 0.95, PI * 1.72, 18, Color("#d0a833"), 2.0, true)
    draw_line(center + Vector2(-21.0, -18.0), center + Vector2(11.0, -22.0), Color("#fff2a1"), 3.0, true)

func _draw_ladybug(radius: float) -> void:
    var body_radius := radius * 0.82
    var body := Color("#d9323d")
    draw_line(Vector2(-5.0, -4.0), Vector2(-10.0, -9.0), Color("#17191b"), 1.2, true)
    draw_line(Vector2(1.0, -5.0), Vector2(3.0, -10.0), Color("#17191b"), 1.2, true)
    draw_line(Vector2(-5.0, 4.0), Vector2(-10.0, 9.0), Color("#17191b"), 1.2, true)
    draw_line(Vector2(1.0, 5.0), Vector2(3.0, 10.0), Color("#17191b"), 1.2, true)
    _draw_ellipse(Vector2.ZERO, Vector2(body_radius, body_radius * 0.72), body)
    draw_arc(Vector2.ZERO, body_radius, PI * 0.9, PI * 1.9, 20, Color("#7f1f28"), 1.6, true)
    draw_line(Vector2.ZERO, Vector2.ZERO + Vector2(0.0, body_radius * 0.7), Color("#2a181a"), 1.5, true)
    for spot in [Vector2(-4.0, -2.0), Vector2(4.0, -2.0), Vector2(-4.0, 3.0), Vector2(4.0, 3.0)]:
        draw_circle(spot, maxf(1.2, radius * 0.11), Color("#25191a"))
    draw_circle(Vector2(body_radius * 0.78, 0.0), radius * 0.32, Color("#1a1b1b"))
    draw_circle(Vector2(body_radius * 0.91, -1.0), radius * 0.09, Color("#fff5df"))
    draw_circle(Vector2(body_radius * 0.91, 1.0), radius * 0.09, Color("#fff5df"))
    draw_arc(Vector2(-2.0, -2.0), body_radius * 0.82, PI * 1.1, PI * 1.58, 14, Color(1.0, 0.76, 0.72, 0.85), 1.2, true)

func _draw_kitchen_props() -> void:
    # Original tabletop dressing drawn from simple shapes.
    draw_rect(Rect2(690, 552, 210, 135), Color("#70826c"), true)
    draw_rect(Rect2(706, 565, 178, 110), Color("#99a986"), true)
    draw_circle(Vector2(972, 656), 102.0, Color("#d5c8ae"))
    draw_circle(Vector2(972, 656), 83.0, Color("#f0e9dc"))
    draw_circle(Vector2(972, 656), 59.0, Color("#d4dfd4"))
    draw_circle(Vector2(972, 656), 39.0, Color("#f7f0dc"))
    draw_circle(Vector2(1214, 623), 53.0, Color("#f5eee0"))
    draw_circle(Vector2(1214, 623), 39.0, Color("#d89055"))
    draw_circle(Vector2(1214, 623), 31.0, Color("#5b3325"))
    draw_arc(Vector2(1268, 623), 24.0, -PI * 0.55, PI * 0.55, 24, Color("#f5eee0"), 8.0, true)
    draw_line(Vector2(550, 630), Vector2(610, 700), Color("#dfe5df"), 7.0, true)
    draw_line(Vector2(548, 630), Vector2(608, 700), Color("#b9c9c4"), 2.0, true)
    for i in range(7):
        draw_circle(Vector2(850 + i * 23, 778 + sin(i) * 12.0), 5.0 + (i % 2), Color("#6b472f"))
    draw_rect(Rect2(1400, 700, 120, 78), Color("#e4d8c2"), true)
    draw_line(Vector2(1410, 713), Vector2(1510, 763), Color("#c9b99c"), 2.0, true)
    draw_line(Vector2(1420, 700), Vector2(1500, 776), Color("#c9b99c"), 2.0, true)
    # Second place setting, cutlery and scattered crumbs make the tabletop read at game scale.
    draw_circle(Vector2(1175, 875), 70.0, Color("#d0c3ad"))
    draw_circle(Vector2(1175, 875), 61.0, Color("#f4efe4"))
    draw_circle(Vector2(1175, 875), 42.0, Color("#dfe5dc"))
    draw_circle(Vector2(1175, 875), 24.0, Color("#f7f0dc"))
    draw_circle(Vector2(1175, 875), 11.0, Color("#c77d45"))
    draw_circle(Vector2(1195, 861), 8.0, Color("#d7954c"))
    draw_circle(Vector2(1157, 889), 7.0, Color("#b96b3d"))
    draw_arc(Vector2(1068, 866), 19.0, -PI * 0.55, PI * 0.55, 20, Color("#dce4e1"), 5.0, true)
    draw_line(Vector2(1037, 852), Vector2(1037, 886), Color("#d6d9d4"), 4.0, true)
    for tooth in range(4):
        draw_line(Vector2(1032 + tooth * 3, 850), Vector2(1032 + tooth * 3, 858), Color("#d6d9d4"), 1.4, true)
    draw_circle(Vector2(1390, 913), 35.0, Color("#f4eee2"))
    draw_circle(Vector2(1390, 913), 25.0, Color("#d4e5e3"))
    draw_circle(Vector2(1390, 913), 17.0, Color("#70452f"))
    draw_arc(Vector2(1426, 913), 15.0, -PI * 0.55, PI * 0.55, 20, Color("#f4eee2"), 5.0, true)
    for i in range(12):
        var crumb_x := 820.0 + float((i * 37) % 190)
        var crumb_y := 866.0 + float((i * 53) % 74)
        draw_circle(Vector2(crumb_x, crumb_y), 2.5 + float(i % 3), Color("#8e5a36"))
