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
        assert(_distance_to_route(obstacle.position, route) <= 36.0, "obstacles should be placed on the driving surface")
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

func _distance_to_route(position: Vector2, route: PackedVector2Array) -> float:
    var nearest := INF
    for i in range(route.size()):
        var closest := Geometry2D.get_closest_point_to_segment(position, route[i], route[(i + 1) % route.size()])
        nearest = minf(nearest, position.distance_to(closest))
    return nearest
