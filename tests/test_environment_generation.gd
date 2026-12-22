extends SceneTree

const RaceRules = preload("res://scripts/race_rules.gd")

const REPLACEABLE_ART := [
    "res://assets/ads/book_arila.png",
    "res://assets/ads/book_odkaz.png",
    "res://assets/ads/dokonalakava.png",
]

const REQUIRED_KINDS := {
    "kitchen": ["plate", "mug", "cutlery", "crumbs", "milk_spill", "book", "billboard", "coffee_cup", "coffee_bag", "coffee_billboard"],
    "bath": ["foam", "soap", "duck", "shampoo", "sponge_bridge", "whirlpool"],
    "workshop": ["wrench", "bolt", "nut", "oil_spill", "perimeter_board"],
    "garden": ["flower_pot", "watering_can", "hose", "stone", "grass", "flower"],
    "billiards": ["pool_ball", "pocket"],
}

func _initialize() -> void:
    for map_id in REQUIRED_KINDS:
        var first: Dictionary = RaceRules.generate_layout(str(map_id), 88421)
        var repeated: Dictionary = RaceRules.generate_layout(str(map_id), 88421)
        if not _check(first.has("props"), "%s layout needs generated environment props" % map_id):
            return
        if not _check(first.props.size() >= 36, "%s layout should be densely populated" % map_id):
            return
        if not _check(first.props == repeated.props, "%s props must be reproducible for a seed" % map_id):
            return
        var kinds: Array[String] = []
        for prop in first.props:
            kinds.append(str(prop.kind))
            if not _check(prop.has("position") and prop.has("radius") and prop.has("collidable"), "each generated prop needs placement and collision data"):
                return
        for required_kind in REQUIRED_KINDS[map_id]:
            if not _check(required_kind in kinds, "%s map missing required prop %s" % [map_id, required_kind]):
                return
        if map_id == "billiards":
            if not _check(first.pockets.size() == 6, "billiards map should have six pit pockets"):
                return
        if map_id == "kitchen" or map_id == "workshop":
            if not _check(first.surface_hazards.size() >= 1, "%s map needs a slippery surface" % map_id):
                return
    for seed in range(64):
        var kitchen_layout: Dictionary = RaceRules.generate_layout("kitchen", seed)
        var kitchen_slots: Array[String] = []
        for prop in kitchen_layout.props:
            if not str(prop.asset_slot).is_empty():
                kitchen_slots.append(str(prop.asset_slot))
        for required_slot in ["book_arila", "book_odkaz", "dokonalakava"]:
            if not _check(required_slot in kitchen_slots, "kitchen seed %d must include replaceable art slot %s" % [seed, required_slot]):
                return
    for path in REPLACEABLE_ART:
        if not _check(ResourceLoader.exists(path), "replaceable cover/logo image missing: %s" % path):
            return
    print("PASS: dense seeded props, replaceable ad art, slippery surfaces, water and billiards layouts")
    quit(0)

func _check(condition: bool, message: String) -> bool:
    if condition:
        return true
    printerr("FAIL: " + message)
    quit(1)
    return false
