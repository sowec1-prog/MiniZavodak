extends RefCounted
class_name KitchenLayout

# Sink is a hole; stove stays supported and is handled as a solid fixture by the world.
static func is_supported(point: Vector2, layout: Dictionary) -> bool:
    for fixture in layout.fixtures:
        if str(fixture.kind) == "sink" and Rect2(fixture.rect).has_point(point):
            return false
    for region in layout.surfaces + layout.bridges:
        if Rect2(region.rect).has_point(point):
            return true
    return false

static func generate(seed_value: int) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value
    var route := PackedVector2Array([
        Vector2(800, 1040), Vector2(1400, 1040), Vector2(1770, 1010),
        Vector2(2230, 1010), Vector2(2660, 1010), Vector2(2760, 650),
        Vector2(3250, 650), Vector2(3500, 1000), Vector2(3500, 1450),
        Vector2(3100, 1600), Vector2(2680, 1840), Vector2(2230, 1840),
        Vector2(1770, 1840), Vector2(1450, 1770), Vector2(1150, 1900),
        Vector2(650, 1810), Vector2(420, 1500), Vector2(500, 1200),
    ])
    # Keep both narrow ramps and their approach/exit points perfectly aligned.
    for i in [1, 5, 6, 7, 8, 9, 13, 14, 15, 16, 17]:
        route[i] += Vector2(rng.randf_range(-18.0, 18.0), rng.randf_range(-18.0, 18.0))
    var layout: Dictionary = {
        "world_size": Vector2(4000, 2400),
        "surfaces": [{"id": "table", "rect": Rect2(140, 650, 1900, 1500)}, {"id": "counter", "rect": Rect2(2400, 160, 1430, 2000)}],
        "bridges": [{"id": "outbound", "rect": Rect2(1950, 900, 550, 220)}, {"id": "return", "rect": Rect2(1950, 1730, 550, 220)}],
        "fixtures": [{"kind": "sink", "rect": Rect2(2940, 250, 650, 260)}, {"kind": "stove", "rect": Rect2(3000, 1050, 320, 280)}],
        "route": route, "shortcuts": [], "props": [],
        "obstacles": [], "surface_hazards": [], "pockets": [],
    }
    layout.shortcuts = _generate_shortcuts(route, rng)
    layout.props = _generate_props(route, rng)
    for prop in layout.props:
        if bool(prop.collidable):
            layout.obstacles.append(prop)
        if bool(prop.slippery):
            layout.surface_hazards.append(prop)
    return layout

static func _generate_shortcuts(route: PackedVector2Array, rng: RandomNumberGenerator) -> Array:
    var roll: int = rng.randi_range(0, 3)
    var branches: Array = []
    # Both branches live entirely on the table; neither can skip the two ramps.
    if roll == 1 or roll == 3:
        var start: Vector2 = route[13]
        var finish: Vector2 = route[15]
        branches.append({"from": 13, "to": 15, "dead_end": false,
            "points": PackedVector2Array([start, start.lerp(finish, 0.5), finish])})
    if roll == 2 or roll == 3:
        var start: Vector2 = route[16]
        var finish: Vector2 = start + Vector2(rng.randf_range(190.0, 230.0), rng.randf_range(-35.0, 35.0))
        branches.append({"from": 16, "to": -1, "dead_end": true,
            "points": PackedVector2Array([start, start.lerp(finish, 0.55), finish])})
    return branches

static func _generate_props(route: PackedVector2Array, rng: RandomNumberGenerator) -> Array:
    var props: Array = []
    var segments: Array[int] = [1, 4, 5, 6, 7, 8, 9, 12, 13, 14, 15, 16, 5, 8, 13, 15]
    var kinds: Array[String] = ["mug", "plate", "book", "book", "coffee_cup", "coffee_bag", "cutlery", "mug", "plate", "mug", "cutlery", "plate", "mug", "plate", "cutlery", "mug"]
    for i in range(segments.size()):
        var segment: int = segments[i]
        var a: Vector2 = route[segment]
        var b: Vector2 = route[segment + 1]
        var tangent: Vector2 = (b - a).normalized()
        var normal := Vector2(-tangent.y, tangent.x)
        # Repeated segments receive separated objects; never place solids on ramps/start grid.
        var fraction: float = 0.72 if i >= 12 else 0.32
        fraction += rng.randf_range(-0.035, 0.035)
        var side: float = -1.0 if rng.randf() < 0.5 else 1.0
        var position: Vector2 = a.lerp(b, fraction) + normal * side * rng.randf_range(28.0, 34.0)
        var slot: String = ""
        if i == 2:
            slot = "book_arila"
        elif i == 3:
            slot = "book_odkaz"
        elif i in [4, 5]:
            slot = "dokonalakava"
        props.append(_prop(kinds[i], position, rng.randf_range(14.0, 24.0), tangent.angle() + rng.randf_range(-0.2, 0.2), true, false, slot, true, rng))
    props.append(_prop("milk_spill", route[14].lerp(route[15], 0.62), 68.0, rng.randf_range(-0.2, 0.2), false, true, "", true, rng))
    # Breakfast clutter stays inside the broad table interior, not floating in the gap.
    var decor_kinds: Array[String] = ["crumbs", "napkin", "plate", "mug", "cutlery"]
    for i in range(20):
        var position := Vector2(850.0 + float(i % 5) * 145.0, 1300.0 + float(i / 5) * 80.0)
        position += Vector2(rng.randf_range(-15.0, 15.0), rng.randf_range(-15.0, 15.0))
        props.append(_prop(decor_kinds[i % decor_kinds.size()], position, rng.randf_range(10.0, 18.0), rng.randf_range(-PI, PI), false, false, "", false, rng))
    # Readable breakfast place setting in the ordinary start-camera view.
    props.append(_prop("plate", Vector2(905, 818), 57.0, 0.06, false, false, "", false, rng))
    props.append(_prop("coffee_cup", Vector2(745, 840), 31.0, -0.15, false, false, "dokonalakava", false, rng))
    props.append(_prop("cutlery", Vector2(1020, 820), 30.0, 1.4, false, false, "", false, rng))
    props.append(_prop("napkin", Vector2(575, 828), 44.0, -0.12, false, false, "", false, rng))
    props.append(_prop("crumbs", Vector2(1055, 895), 20.0, 0.0, false, false, "", false, rng))
    var opening: Vector2 = route[0].lerp(route[1], 0.45)
    var opening_normal: Vector2 = (route[1] - route[0]).normalized().orthogonal()
    props.append(_prop("mug", opening + opening_normal * 31.0, 22.0, 0.2, true, false, "", true, rng))
    return props

static func _prop(kind: String, position: Vector2, radius: float, rotation: float, collidable: bool, slippery: bool, asset_slot: String, on_track: bool, rng: RandomNumberGenerator) -> Dictionary:
    return {"kind": kind, "position": position, "radius": radius, "rotation": rotation,
        "scale": rng.randf_range(0.82, 1.18), "collidable": collidable, "slippery": slippery,
        "asset_slot": asset_slot, "on_track": on_track}
