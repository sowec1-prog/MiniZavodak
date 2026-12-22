extends SceneTree

const RaceRules = preload("res://scripts/race_rules.gd")

func _initialize() -> void:
    var first: Dictionary = RaceRules.generate_layout("kitchen", 913)
    var repeated: Dictionary = RaceRules.generate_layout("kitchen", 913)
    var route: PackedVector2Array = first.route
    assert(route.size() >= 10, "generated circuits should have enough corners/checkpoints")
    assert(route == repeated.route, "same seed must reproduce the same irregular circuit")
    assert(route != RaceRules.generate_layout("kitchen", 914).route, "different seeds should vary the circuit")
    assert(first.obstacles.size() >= 4, "each surface should place slowing obstacles along its course")
    for obstacle in first.obstacles:
        var obstacle_distance := _distance_to_route(obstacle.position, route)
        # Only the two large kitchen heroes sit beside rather than on the centerline.
        var limit: float = 86.0 if str(obstacle.asset_slot) in ["book_arila", "dokonalakava"] else 36.0
        if obstacle_distance > limit:
            printerr("FAIL: obstacle %s is %.1f px from the driving surface (limit %.1f)" % [str(obstacle.kind), obstacle_distance, limit])
            quit(1)
            return
    for map_id in RaceRules.MAP_IDS:
        for seed in range(24):
            var layout: Dictionary = RaceRules.generate_layout(str(map_id), seed)
            if not _has_clear_lane(layout):
                printerr("FAIL: %s seed %d blocks every sampled route lane" % [str(map_id), seed])
                quit(1)
                return
    var bath_layout: Dictionary = RaceRules.generate_layout("bath", 913)
    var has_whirlpool := false
    for obstacle in bath_layout.obstacles:
        if str(obstacle.kind) == "whirlpool":
            has_whirlpool = true
    assert(has_whirlpool, "bath layouts should include a whirlpool hazard")
    assert(first.shortcuts.size() <= 2, "shortcut count must stay limited")

    var turn_sign := 0
    var has_reversing_turn := false
    for i in range(route.size()):
        var a: Vector2 = route[i]
        var b: Vector2 = route[(i + 1) % route.size()]
        var c: Vector2 = route[(i + 2) % route.size()]
        var cross := (b - a).cross(c - b)
        if absf(cross) < 1.0:
            continue
        var sign := 1 if cross > 0.0 else -1
        if turn_sign != 0 and sign != turn_sign:
            has_reversing_turn = true
        turn_sign = sign
    assert(has_reversing_turn, "generated route should include an inward hook, not a plain oval")

    var seen_shortcut := false
    var seen_dead_end := false
    var seen_no_shortcut := false
    for seed in range(1, 120):
        var layout: Dictionary = RaceRules.generate_layout("workshop", seed)
        assert(layout.shortcuts.size() <= 2, "shortcut generation must remain bounded")
        if layout.shortcuts.is_empty():
            seen_no_shortcut = true
        for shortcut in layout.shortcuts:
            assert(shortcut.points.size() >= 2, "shortcut path must have drawable points")
            assert(int(shortcut.from) >= 0 and int(shortcut.to) < layout.route.size(), "shortcut must refer to valid route checkpoints")
            if bool(shortcut.dead_end):
                seen_dead_end = true
            else:
                seen_shortcut = true
    assert(seen_shortcut and seen_dead_end and seen_no_shortcut, "seeded generation should include open, dead-end, and no-shortcut layouts")
    print("PASS: irregular seeded circuits, bounded shortcuts, dead ends, and on-course obstacles")
    quit(0)

func _has_clear_lane(layout: Dictionary) -> bool:
    var route: PackedVector2Array = layout.route
    var obstacles: Array = layout.obstacles
    for segment_index in range(route.size()):
        var a: Vector2 = route[segment_index]
        var b: Vector2 = route[(segment_index + 1) % route.size()]
        var tangent := (b - a).normalized()
        var normal := Vector2(-tangent.y, tangent.x)
        var midpoint := a.lerp(b, 0.5)
        var has_open_line := false
        for lane_offset in [-82.0, -64.0, -45.0, 0.0, 45.0, 64.0, 82.0]:
            var candidate: Vector2 = midpoint + normal * lane_offset
            var blocked := false
            for obstacle in obstacles:
                if layout.has("geometry_scale"):
                    var scale: float = float(obstacle.scale)
                    if str(obstacle.get("collision_kind", "circle")) == "box":
                        var local: Vector2 = (candidate - Vector2(obstacle.position)).rotated(-float(obstacle.rotation))
                        var half: Vector2 = Vector2(obstacle.collision_size) * scale * 0.5
                        blocked = local.distance_to(local.clamp(-half, half)) <= 22.0
                    else:
                        blocked = candidate.distance_to(obstacle.position) <= float(obstacle.radius) * scale + 22.0
                else:
                    # Preserve every other map's original corridor exclusion.
                    blocked = candidate.distance_to(obstacle.position) <= float(obstacle.radius) + 22.0
                if blocked:
                    break
            if not blocked:
                has_open_line = true
                break
        if not has_open_line:
            return false
    return true

func _distance_to_route(position: Vector2, route: PackedVector2Array) -> float:
    var nearest := INF
    for i in range(route.size()):
        var closest := Geometry2D.get_closest_point_to_segment(position, route[i], route[(i + 1) % route.size()])
        nearest = minf(nearest, position.distance_to(closest))
    return nearest
