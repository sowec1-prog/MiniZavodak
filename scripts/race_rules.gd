extends RefCounted
class_name RaceRules

const KitchenLayoutGenerator = preload("res://scripts/kitchen_layout.gd")

const MAP_IDS := ["kitchen", "workshop", "garden", "bath", "billiards"]

static func npcs_needed(human_count: int, field_size: int) -> int:
    return maxi(0, field_size - maxi(0, human_count))

static func kitchen_track(seed_value: int) -> PackedVector2Array:
    return track_for_map("kitchen", seed_value)

static func track_for_map(map_id: String, seed_value: int) -> PackedVector2Array:
    return generate_layout(map_id, seed_value).route

static func generate_layout(map_id: String, seed_value: int) -> Dictionary:
    if map_id == "kitchen":
        return KitchenLayoutGenerator.generate(seed_value)
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value + map_id.hash()
    var route := _generate_route(map_id, rng)
    var shortcuts := _generate_shortcuts(route, rng)
    var props := _generate_environment_props(map_id, route, rng)
    var obstacles: Array = []
    var surface_hazards: Array = []
    var pockets: Array = []
    for prop in props:
        if bool(prop.collidable):
            obstacles.append(prop)
        if bool(prop.slippery) or str(prop.kind) == "whirlpool":
            surface_hazards.append(prop)
        if str(prop.kind) == "pocket":
            pockets.append(prop)
    return {
        "route": route,
        "shortcuts": shortcuts,
        "props": props,
        "obstacles": obstacles,
        "surface_hazards": surface_hazards,
        "pockets": pockets,
    }

static func choose_majority_map(map_votes: Array, seed_value: int) -> String:
    var counts: Dictionary = {}
    for vote in map_votes:
        var map_id := str(vote)
        if map_id in MAP_IDS:
            counts[map_id] = int(counts.get(map_id, 0)) + 1
    if counts.is_empty():
        return "kitchen"
    var highest := 0
    for count in counts.values():
        highest = maxi(highest, int(count))
    var tied: Array[String] = []
    for map_id in counts.keys():
        if int(counts[map_id]) == highest:
            tied.append(str(map_id))
    tied.sort()
    if tied.size() == 1:
        return tied[0]
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value
    return tied[rng.randi_range(0, tied.size() - 1)]

static func _generate_route(map_id: String, rng: RandomNumberGenerator) -> PackedVector2Array:
    var variants: Array = [
        PackedVector2Array([
            Vector2(320, 300), Vector2(760, 210), Vector2(1180, 340), Vector2(1660, 250),
            Vector2(1760, 620), Vector2(1450, 680), Vector2(1680, 1120), Vector2(1210, 1210),
            Vector2(980, 920), Vector2(720, 1200), Vector2(330, 1080), Vector2(240, 730), Vector2(470, 620),
        ]),
        PackedVector2Array([
            Vector2(300, 360), Vector2(650, 220), Vector2(1030, 390), Vector2(1480, 220),
            Vector2(1740, 510), Vector2(1490, 780), Vector2(1770, 1080), Vector2(1310, 1190),
            Vector2(960, 1010), Vector2(690, 1230), Vector2(340, 1050), Vector2(220, 700), Vector2(500, 590),
        ]),
        PackedVector2Array([
            Vector2(360, 280), Vector2(850, 240), Vector2(1110, 460), Vector2(1500, 260),
            Vector2(1740, 560), Vector2(1420, 700), Vector2(1610, 1110), Vector2(1220, 1170),
            Vector2(920, 900), Vector2(680, 1190), Vector2(320, 1040), Vector2(260, 650), Vector2(510, 570),
        ]),
    ]
    var template: PackedVector2Array = variants[rng.randi_range(0, variants.size() - 1)]
    var result := PackedVector2Array()
    for i in range(template.size()):
        var point: Vector2 = template[i]
        if i == 0:
            point.x += 220.0
        else:
            point += Vector2(rng.randf_range(-28.0, 28.0), rng.randf_range(-24.0, 24.0))
        if map_id == "bath":
            point = Vector2(1000.0, 700.0) + (point - Vector2(1000.0, 700.0)) * 0.88
        result.append(point)
    return result

static func _generate_shortcuts(route: PackedVector2Array, rng: RandomNumberGenerator) -> Array:
    var roll := rng.randi_range(0, 3)
    if roll == 0:
        return []
    var count := 2 if roll == 3 else 1
    var candidates: Array[int] = [0, 2, 4, 6, 8]
    var result: Array = []
    for slot in range(count):
        var candidate_index := rng.randi_range(0, candidates.size() - 1)
        var from_index: int = candidates.pop_at(candidate_index)
        var to_index := from_index + 2
        var dead_end := (roll == 2 and slot == 0) or (roll == 3 and slot == 1)
        if not dead_end:
            dead_end = rng.randf() < 0.18
        var start: Vector2 = route[from_index]
        var center := Vector2.ZERO
        for point in route:
            center += point
        center /= float(route.size())
        var toward_center := (center - start).normalized()
        var middle: Vector2 = start.lerp(route[to_index], 0.5) + toward_center * rng.randf_range(105.0, 175.0)
        if dead_end:
            var outward := (start - center).normalized()
            var spur_end := start + outward * rng.randf_range(135.0, 190.0) + Vector2(rng.randf_range(-45.0, 45.0), rng.randf_range(-45.0, 45.0))
            result.append({"from": from_index, "to": -1, "dead_end": true, "points": PackedVector2Array([start, start.lerp(spur_end, 0.55), spur_end])})
        else:
            result.append({"from": from_index, "to": to_index, "dead_end": false, "points": PackedVector2Array([start, middle, route[to_index]])})
    return result

static func _generate_environment_props(map_id: String, route: PackedVector2Array, rng: RandomNumberGenerator) -> Array:
    var core_kinds: Array[String] = []
    var decorative_kinds: Array[String] = []
    var track_detail_kinds: Array[String] = []
    match map_id:
        "bath":
            core_kinds = ["whirlpool", "soap", "duck", "shampoo", "sponge_bridge", "foam", "soap", "shampoo", "duck", "foam"]
            decorative_kinds = ["foam", "soap", "shampoo", "towel", "sponge", "duck"]
            track_detail_kinds = ["foam", "towel", "sponge"]
        "workshop":
            core_kinds = ["wrench", "bolt", "nut", "screw", "oil_spill", "wrench", "bolt", "nut", "screw", "perimeter_board"]
            decorative_kinds = ["bolt", "nut", "screw", "hammer", "wrench", "oil_spill", "perimeter_board"]
            track_detail_kinds = ["hammer", "screwdriver", "perimeter_board", "bolt"]
        "garden":
            core_kinds = ["flower_pot", "watering_can", "hose", "stone", "grass", "flower", "flower_pot", "stone", "grass", "flower"]
            decorative_kinds = ["flower_pot", "watering_can", "hose", "stone", "grass", "flower", "leaf"]
            track_detail_kinds = ["flower", "grass", "leaf"]
        "billiards":
            core_kinds = ["pool_ball", "pool_ball", "pool_ball", "pool_ball", "pool_ball", "pool_ball", "pool_ball", "pool_ball", "pool_ball", "pool_ball", "pool_ball", "pool_ball", "pool_ball", "pool_ball"]
            decorative_kinds = ["pool_ball", "chalk", "cue", "triangle_rack"]
            track_detail_kinds = ["chalk", "cue", "triangle_rack"]
        _:
            core_kinds = ["mug", "plate", "cutlery", "crumbs", "milk_spill", "book", "billboard", "mug", "plate", "book", "coffee_cup", "coffee_bag", "coffee_billboard"]
            decorative_kinds = ["plate", "mug", "cutlery", "crumbs", "book", "billboard", "napkin", "coffee_cup", "coffee_bag", "coffee_billboard"]
            track_detail_kinds = ["crumbs", "napkin", "coffee_billboard"]

    var props: Array = []
    for i in range(core_kinds.size()):
        var kind := core_kinds[i]
        var segment_index := i if i < 10 else rng.randi_range(0, route.size() - 1)
        var a: Vector2 = route[segment_index]
        var b: Vector2 = route[(segment_index + 1) % route.size()]
        var tangent := (b - a).normalized()
        var normal := Vector2(-tangent.y, tangent.x)
        var side := -1.0 if rng.randf() < 0.5 else 1.0
        var collidable := _is_collidable_prop(kind)
        var slippery := kind == "milk_spill" or kind == "oil_spill"
        var offset := 0.0
        if collidable and kind != "whirlpool":
            offset = side * rng.randf_range(24.0, 34.0)
        elif kind == "billboard" or kind == "perimeter_board":
            offset = side * rng.randf_range(165.0, 220.0)
        elif kind not in ["whirlpool", "milk_spill", "oil_spill", "sponge_bridge"]:
            offset = side * rng.randf_range(75.0, 140.0)
        var position := a.lerp(b, rng.randf_range(0.28, 0.73)) + normal * offset
        var radius := 70.0 if slippery else (58.0 if kind == "whirlpool" else rng.randf_range(14.0, 24.0))
        var asset_slot := ""
        if kind in ["book", "billboard"]:
            asset_slot = "book_arila" if rng.randf() < 0.5 else "book_odkaz"
        elif kind in ["coffee_cup", "coffee_bag", "coffee_billboard"]:
            asset_slot = "dokonalakava"
        var core_prop := _make_prop(kind, position, radius, tangent.angle() + rng.randf_range(-0.25, 0.25), collidable, slippery, asset_slot, true, rng)
        if kind == "pool_ball":
            core_prop["number"] = (i % 15) + 1
        props.append(core_prop)

    for i in range(34):
        var kind: String = decorative_kinds[rng.randi_range(0, decorative_kinds.size() - 1)]
        var segment_index := rng.randi_range(0, 2) if i < 16 else rng.randi_range(0, route.size() - 1)
        var a: Vector2 = route[segment_index]
        var b: Vector2 = route[(segment_index + 1) % route.size()]
        var tangent := (b - a).normalized()
        var normal := Vector2(-tangent.y, tangent.x)
        var side := -1.0 if rng.randf() < 0.5 else 1.0
        var position := a.lerp(b, rng.randf_range(0.18, 0.82)) + normal * side * rng.randf_range(118.0, 240.0)
        position = position.clamp(Vector2(130.0, 125.0), Vector2(1870.0, 1275.0))
        var asset_slot := ""
        if kind in ["book", "billboard"]:
            asset_slot = "book_arila" if rng.randf() < 0.5 else "book_odkaz"
        elif kind in ["coffee_cup", "coffee_bag", "coffee_billboard"]:
            asset_slot = "dokonalakava"
        var decor_prop := _make_prop(kind, position, rng.randf_range(10.0, 20.0), tangent.angle() + rng.randf_range(-PI, PI), false, false, asset_slot, false, rng)
        if kind == "pool_ball":
            decor_prop["number"] = rng.randi_range(1, 15)
        props.append(decor_prop)

    for i in range(5):
        var kind: String = track_detail_kinds[rng.randi_range(0, track_detail_kinds.size() - 1)]
        var segment_index := rng.randi_range(0, route.size() - 1)
        var a: Vector2 = route[segment_index]
        var b: Vector2 = route[(segment_index + 1) % route.size()]
        var tangent := (b - a).normalized()
        var normal := Vector2(-tangent.y, tangent.x)
        var side := -1.0 if rng.randf() < 0.5 else 1.0
        var position := a.lerp(b, rng.randf_range(0.18, 0.82)) + normal * side * rng.randf_range(48.0, 80.0)
        var asset_slot := ""
        if kind in ["book", "billboard"]:
            asset_slot = "book_arila" if rng.randf() < 0.5 else "book_odkaz"
        elif kind in ["coffee_cup", "coffee_bag", "coffee_billboard"]:
            asset_slot = "dokonalakava"
        var detail_prop := _make_prop(kind, position, rng.randf_range(12.0, 21.0), tangent.angle() + rng.randf_range(-PI, PI), false, false, asset_slot, true, rng)
        if kind == "pool_ball":
            detail_prop["number"] = rng.randi_range(1, 15)
        props.append(detail_prop)

    if map_id == "garden" and rng.randi_range(1, 40) == 1:
        var segment_index := rng.randi_range(0, route.size() - 1)
        var a: Vector2 = route[segment_index]
        var b: Vector2 = route[(segment_index + 1) % route.size()]
        var tangent := (b - a).normalized()
        var normal := Vector2(-tangent.y, tangent.x)
        var side := -1.0 if rng.randf() < 0.5 else 1.0
        var position := a.lerp(b, rng.randf_range(0.25, 0.75)) + normal * side * rng.randf_range(122.0, 205.0)
        props.append(_make_prop("ladybug", position, 10.0, tangent.angle() + rng.randf_range(-PI, PI), false, false, "", false, rng))

    if map_id == "billiards":
        for pocket_position in [Vector2(174, 178), Vector2(1000, 166), Vector2(1826, 178), Vector2(174, 1222), Vector2(1000, 1234), Vector2(1826, 1222)]:
            props.append({"kind": "pocket", "position": pocket_position, "radius": 50.0, "scale": 1.0, "rotation": 0.0, "collidable": false, "slippery": false, "asset_slot": "", "on_track": true})
    return props

static func _is_collidable_prop(kind: String) -> bool:
    return kind in ["mug", "plate", "cutlery", "book", "coffee_cup", "coffee_bag", "soap", "duck", "shampoo", "foam", "wrench", "bolt", "nut", "screw", "flower_pot", "watering_can", "stone", "pool_ball", "whirlpool"]

static func _make_prop(kind: String, position: Vector2, radius: float, rotation: float, collidable: bool, slippery: bool, asset_slot: String, on_track: bool, rng: RandomNumberGenerator) -> Dictionary:
    return {
        "kind": kind,
        "position": position,
        "radius": radius,
        "scale": rng.randf_range(0.82, 1.18),
        "rotation": rotation,
        "collidable": collidable,
        "slippery": slippery,
        "asset_slot": asset_slot,
        "on_track": on_track,
    }
