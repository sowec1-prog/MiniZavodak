extends SceneTree

const Rules = preload("res://scripts/race_rules.gd")

func _initialize() -> void:
    var layout: Dictionary = Rules.generate_layout("kitchen", 913)
    if not _check(layout.get("world_size", Vector2.ZERO) == Vector2(6000, 3600), "kitchen needs a two-surface 6000x3600 world"):
        return
    if not _check(layout.surfaces == [{"id": "table", "rect": Rect2(210, 975, 2850, 2250)}, {"id": "counter", "rect": Rect2(3600, 240, 2145, 3000)}], "table and counter geometry must remain stable"):
        return
    if not _check(layout.bridges == [{"id": "outbound", "rect": Rect2(2925, 1350, 825, 330)}, {"id": "return", "rect": Rect2(2925, 2595, 825, 330)}], "exactly two narrow ramp lanes connect surfaces"):
        return
    if not _check(layout.fixtures == [{"kind": "sink", "rect": Rect2(4410, 375, 975, 390)}, {"kind": "stove", "rect": Rect2(4500, 1575, 480, 420)}], "sink and stove geometry must remain stable"):
        return
    if not _check(layout.get("geometry_scale", 0.0) == 1.5, "all kitchen geometry uses 1.5 scale; cars and chalk width do not"):
        return
    if not _test_hero_props() or not _test_lap_bound() or not _test_routes() or not _test_support() or not _test_props() or not _test_branches():
        return
    print("PASS: kitchen geometry, 128 seeded safe loops/branches, support queries, 64 seeded prop/lane checks")
    quit(0)

func _test_hero_props() -> bool:
    for seed in range(64):
        var layout: Dictionary = Rules.generate_layout("kitchen", seed)
        var found: Dictionary = {}
        var table: Rect2 = layout.surfaces[0].rect
        var tangent: Vector2 = (layout.route[1] - layout.route[0]).normalized()
        var normal := Vector2(-tangent.y, tangent.x)
        for prop in layout.props:
            if str(prop.asset_slot) not in ["book_arila", "dokonalakava"]:
                continue
            var slot: String = str(prop.asset_slot)
            if not _check(not found.has(slot), "one physical hero per cover/brand, not duplicate logo props"):
                return false
            found[slot] = prop
            if not _check(bool(prop.collidable) and bool(prop.on_track) and float(prop.scale) == 1.0 and table.has_point(prop.position), "hero props have guaranteed physical size and sit on the TABLE"):
                return false
            if slot == "book_arila":
                if not _check(str(prop.kind) == "book" and float(prop.radius) >= 65.0 and prop.get("draw_size", Vector2.ZERO) == Vector2(130, 180) and prop.get("collision_size", Vector2.ZERO) == Vector2(130, 180) and prop.get("collision_kind", "") == "box", "Arila is a readable 130x180 rectangular collision book"):
                    return false
                if not _check(Vector2(prop.position).distance_to(layout.route[0] + tangent * 300.0 + normal * 85.0) < 1.0 and absf(wrapf(float(prop.rotation) - tangent.angle(), -PI, PI)) < 0.001, "upright book sits 85px beside the first straight, preserving the opposite passing lane"):
                    return false
            else:
                if not _check(str(prop.kind) == "mug" and prop.get("draw_size", Vector2.ZERO) == Vector2(150, 140) and is_equal_approx(float(prop.radius), 55.0) and Vector2(prop.position).distance_to(layout.route[0] + tangent * 600.0 + normal * 60.0) < 1.0, "coffee brand is a 150x140 solid mug before the first bridge"):
                    return false
        if not _check(found.size() == 2, "every seed guarantees the opening Arila book and branded mug"):
            return false
    return true

func _test_lap_bound() -> bool:
    var smallest_bound: float = INF
    for seed in range(512):
        var layout: Dictionary = Rules.generate_layout("kitchen", seed)
        if not _check(layout.get("max_driving_speed", 0.0) == 125.0 and layout.get("minimum_lap_seconds", 0.0) == 60.0, "minimum lap is geometry plus physical 125px/s speed cap, not a finish timer"):
            return false
        var route: PackedVector2Array = layout.route
        # Independent backward shortest-path DP. Each legal checkpoint disk can
        # save its radius at both ends; a useful branch skips intermediate disks.
        var remaining: Array[float] = []
        remaining.resize(route.size() + 1)
        remaining[route.size()] = 0.0
        for i in range(route.size() - 1, -1, -1):
            remaining[i] = maxf(0.0, route[i].distance_to(route[(i + 1) % route.size()]) - 132.0) + remaining[i + 1]
            for branch in layout.shortcuts:
                if not bool(branch.dead_end) and int(branch.from) == i:
                    var destination: int = int(branch.to)
                    remaining[i] = minf(remaining[i], maxf(0.0, route[i].distance_to(route[destination]) - 132.0) + remaining[destination])
        var bound: float = remaining[0] / 125.0
        if not _check(is_equal_approx(float(layout.get("conservative_lap_seconds", 0.0)), bound) and bound >= 60.0, "every seed's shortest legal checkpoint graph must require at least 60 seconds at maximum speed"):
            return false
        smallest_bound = minf(smallest_bound, bound)
    print("PASS: 512 seeds minimum conservative lap bound %.3fs" % smallest_bound)
    return true

func _test_routes() -> bool:
    for seed in range(128):
        var layout: Dictionary = Rules.generate_layout("kitchen", seed)
        var route: PackedVector2Array = layout.route
        if not _check(route.size() == 18, "kitchen needs the full 18-checkpoint loop"):
            return false
        if not _check(layout == Rules.generate_layout("kitchen", seed), "entire layout must be deterministic"):
            return false
        if not _check(route != Rules.generate_layout("kitchen", seed + 1).route, "seed must vary safe route geometry"):
            return false
        if not _check(route[0] == Vector2(1200, 1560), "start grid anchor stays stable"):
            return false
        for pair in [[2, Vector2(1770, 1010)], [3, Vector2(2230, 1010)], [4, Vector2(2660, 1010)], [10, Vector2(2680, 1840)], [11, Vector2(2230, 1840)], [12, Vector2(1770, 1840)]]:
            if not _check(route[int(pair[0])] == pair[1] * 1.5, "bridge entry and exit alignment cannot jitter"):
                return false
        var perimeter: float = 0.0
        var bridge_hits: Array[int] = [0, 0]
        for i in range(route.size()):
            var a: Vector2 = route[i]
            var b: Vector2 = route[(i + 1) % route.size()]
            perimeter += a.distance_to(b)
            var steps: int = ceili(a.distance_to(b) / 8.0)
            var normal: Vector2 = (b - a).normalized().orthogonal()
            for step in range(steps + 1):
                var point: Vector2 = a.lerp(b, float(step) / float(steps))
                for offset in [-94.0, 0.0, 94.0]:
                    if not _check(_supported(point + normal * offset, layout), "whole 188px chalk corridor must remain supported, including closing edge"):
                        return false
                for bridge_index in range(2):
                    if Rect2(layout.bridges[bridge_index].rect).has_point(point) and point.x > 3060.0 and point.x < 3600.0:
                        bridge_hits[bridge_index] += 1
        if not _check(perimeter > 11250.0, "loop must extend well beyond one screen"):
            return false
        if not _check(bridge_hits[0] > 0 and bridge_hits[1] > 0, "loop traverses outbound and return ramps"):
            return false
        for behind in range(0, 301, 10):
            for lateral in [-45.0, 0.0, 45.0]:
                if not _check(_supported(route[0] + Vector2(-behind, lateral), layout), "starting racers behind the line need solid table"):
                    return false
    return true

func _supported(point: Vector2, layout: Dictionary) -> bool:
    for fixture in layout.fixtures:
        if str(fixture.kind) == "sink" and Rect2(fixture.rect).has_point(point):
            return false
    for region in layout.surfaces + layout.bridges:
        if Rect2(region.rect).has_point(point):
            return true
    return false

func _test_support() -> bool:
    var generator: Script = load("res://scripts/kitchen_layout.gd")
    if not _check(generator.has_method("is_supported"), "KitchenLayout must expose static is_supported(point, layout)"):
        return false
    var layout: Dictionary = Rules.generate_layout("kitchen", 913)
    for x in range(-10, 6011, 25):
        for y in range(-10, 3611, 25):
            var point := Vector2(x, y)
            if not _check(bool(generator.call("is_supported", point, layout)) == _supported(point, layout), "support query excludes gaps, world exterior and sink, not the solid stove"):
                return false
    for point in [Vector2(140, 650), Vector2(2039, 2149), Vector2(2040, 2150), Vector2(2940, 250), Vector2(3590, 510), Vector2(3000, 1100), Vector2(2200, 1010), Vector2(2200, 1840), Vector2(2200, 1400)]:
        if not _check(bool(generator.call("is_supported", point, layout)) == _supported(point, layout), "support rectangle boundaries follow Rect2 semantics"):
            return false
    return true

func _test_props() -> bool:
    for seed in range(64):
        var layout: Dictionary = Rules.generate_layout("kitchen", seed)
        var route: PackedVector2Array = layout.route
        if not _check(layout.props.size() >= 36, "breakfast and counter need at least 36 seeded props"):
            return false
        var on_track: int = 0
        var breakfast_plate: bool = false
        var opening_obstacle: bool = false
        for prop in layout.props:
            if str(prop.kind) == "plate" and float(prop.radius) >= 40.0 and Vector2(prop.position).distance_to(route[0]) < 400.0:
                breakfast_plate = true
            if bool(prop.collidable) and Vector2(prop.position).x > route[0].x + 100.0 and Vector2(prop.position).x < route[0].x + 350.0 and Vector2(prop.position).distance_to(route[0]) < 400.0:
                opening_obstacle = true
        if not _check(breakfast_plate and opening_obstacle, "starting view must read as breakfast, with a large place setting off the chalk and a real obstacle ahead"):
            return false
        var slots: Array[String] = []
        var expected_obstacles: Array = []
        var expected_hazards: Array = []
        for prop in layout.props:
            if not _check(str(prop.kind) not in ["billboard", "coffee_billboard"], "books and coffee must be subtle props, not billboards"):
                return false
            if bool(prop.on_track):
                on_track += 1
            if bool(prop.collidable):
                expected_obstacles.append(prop)
                if not str(prop.asset_slot).is_empty():
                    slots.append(str(prop.asset_slot))
                var nearest: float = INF
                for i in range(route.size()):
                    nearest = minf(nearest, Vector2(prop.position).distance_to(Geometry2D.get_closest_point_to_segment(prop.position, route[i], route[(i + 1) % route.size()])))
                var hero: bool = str(prop.asset_slot) in ["book_arila", "dokonalakava"]
                if not _check(bool(prop.on_track) and ((hero and nearest <= 86.0) or (not hero and float(prop.radius) >= 14.0 and float(prop.radius) <= 30.0 and nearest <= 36.0)), "small clutter keeps compact collisions; hero footprints stay beside an open lane"):
                    return false
            if bool(prop.slippery):
                expected_hazards.append(prop)
            if not _check(_supported(prop.position, layout), "all props must sit on supported surfaces"):
                return false
        if not _check(on_track >= 14 and layout.obstacles == expected_obstacles, "at least 14 track props; obstacles index exactly solid props, not fixtures"):
            return false
        if not _check(layout.surface_hazards == expected_hazards and expected_hazards.size() >= 1 and str(expected_hazards[0].kind) == "milk_spill", "milk needs a real slippery hazard"):
            return false
        if not _check(layout.pockets.is_empty(), "kitchen must not inherit billiards pockets"):
            return false
        for slot in ["book_arila", "book_odkaz", "dokonalakava"]:
            if not _check(slot in slots, "every kitchen must guarantee solid book and coffee art: " + slot):
                return false
        for i in range(route.size()):
            var a: Vector2 = route[i]
            var b: Vector2 = route[(i + 1) % route.size()]
            var tangent: Vector2 = (b - a).normalized()
            var normal := Vector2(-tangent.y, tangent.x)
            for step in range(21):
                var open_lane: bool = false
                for offset in [-64.0, 0.0, 64.0]:
                    var point: Vector2 = a.lerp(b, float(step) / 20.0) + normal * offset
                    var blocked: bool = not _supported(point, layout)
                    for obstacle in layout.obstacles:
                        if _blocks_car(point, obstacle):
                            blocked = true
                    if not blocked:
                        open_lane = true
                if not _check(open_lane, "collision props cannot fully block the driving corridor"):
                    return false
    return true

func _blocks_car(point: Vector2, obstacle: Dictionary) -> bool:
    var scale: float = float(obstacle.scale)
    if str(obstacle.get("collision_kind", "circle")) == "box":
        var local: Vector2 = (point - Vector2(obstacle.position)).rotated(-float(obstacle.rotation))
        var half: Vector2 = Vector2(obstacle.collision_size) * scale * 0.5
        return local.distance_to(local.clamp(-half, half)) <= 22.0
    return point.distance_to(obstacle.position) <= float(obstacle.radius) * scale + 22.0

func _test_branches() -> bool:
    var seen_counts: Array[int] = []
    var seen_dead: bool = false
    var seen_useful: bool = false
    for seed in range(128):
        var layout: Dictionary = Rules.generate_layout("kitchen", seed)
        var route: PackedVector2Array = layout.route
        if not _check(layout.shortcuts.size() <= 2, "kitchen must have at most two branches"):
            return false
        if layout.shortcuts.size() not in seen_counts:
            seen_counts.append(layout.shortcuts.size())
        for branch in layout.shortcuts:
            var from_index: int = int(branch.from)
            var points: PackedVector2Array = branch.points
            if not _check(from_index >= 0 and from_index < route.size() and points.size() >= 2 and points[0] == route[from_index], "branch starts at a valid checkpoint"):
                return false
            var length: float = 0.0
            for i in range(points.size() - 1):
                var a: Vector2 = points[i]
                var b: Vector2 = points[i + 1]
                length += a.distance_to(b)
                for step in range(101):
                    var point: Vector2 = a.lerp(b, float(step) / 100.0)
                    if not _check(_supported(point, layout), "branches cannot cross unsupported gap or sink"):
                        return false
                    for fixture in layout.fixtures:
                        if not _check(not Rect2(fixture.rect).has_point(point), "branches must not cut through fixtures"):
                            return false
            if bool(branch.dead_end):
                seen_dead = true
                if not _check(int(branch.to) == -1 and points[-1].distance_to(points[0]) > 120.0, "dead end terminates distinctly on a supported surface"):
                    return false
            else:
                seen_useful = true
                var to_index: int = int(branch.to)
                if not _check(to_index == from_index + 2 and to_index < route.size() and points[-1] == route[to_index], "useful branch rejoins exactly two checkpoints later"):
                    return false
                var original_length: float = route[from_index].distance_to(route[from_index + 1]) + route[from_index + 1].distance_to(route[to_index])
                if not _check(length < original_length - 10.0, "useful branch actually shortens the route"):
                    return false
    return _check(seen_dead and seen_useful and 0 in seen_counts and 1 in seen_counts and 2 in seen_counts, "seed sweep needs zero, one, two, useful and dead-end branches")

func _check(condition: bool, message: String) -> bool:
    if condition:
        return true
    printerr("FAIL: " + message)
    quit(1)
    return false
