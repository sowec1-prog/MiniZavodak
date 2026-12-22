extends SceneTree

const RaceCarScript = preload("res://scripts/race_car.gd")
const RaceRules = preload("res://scripts/race_rules.gd")

const REQUIRED_PROP_SPRITES := [
    "mug", "plate", "cutlery", "duck", "foam", "shampoo", "wrench", "hammer",
    "bolt", "flower_pot", "watering_can", "pool_ball_01", "pool_ball_08", "pool_ball_15", "ladybug",
]

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var size: Vector2 = RaceCarScript.SPRITE_SIZE
    if not _check(size.x >= 104.0 and absf(size.x / size.y - 16.0 / 9.0) < 0.06, "die-cast cars should be larger and preserve the sprite aspect ratio"):
        quit(1)
        return
    var car := load("res://assets/vehicles/racecar.png") as Texture2D
    if not _check(car != null and car.get_width() >= 512 and car.get_height() >= 288, "car source art should retain high-resolution paint and rim details"):
        quit(1)
        return
    var rendered_car := RaceCarScript.new()
    rendered_car.configure(Vector2.ZERO, 0.0, "racecar", "Racer", true)
    var rendered_sprite := rendered_car.get_node_or_null("VehicleSprite") as Sprite2D
    if not _check(rendered_sprite != null and rendered_sprite.texture == car and rendered_sprite.scale.x > 0.0, "race car art should render as an in-game Sprite2D at the requested display scale"):
        quit(1)
        return
    rendered_car.free()
    for sprite_name in REQUIRED_PROP_SPRITES:
        var path := "res://assets/props/%s.png" % sprite_name
        if not _check(FileAccess.file_exists(path), "detailed prop asset should exist: %s" % sprite_name):
            quit(1)
            return
        var prop_image := load(path) as Texture2D
        if not _check(prop_image != null and prop_image.get_width() >= 192 and prop_image.get_height() >= 192, "prop art should be supersampled: %s" % sprite_name):
            quit(1)
            return
    for map_id in RaceRules.MAP_IDS:
        var on_track_count := 0
        for prop in RaceRules.generate_layout(map_id, 73421).props:
            if bool(prop.on_track):
                on_track_count += 1
        if not _check(on_track_count >= 14, "map %s should have dense, rendered details along the playable course" % map_id):
            quit(1)
            return
    print("PASS: enlarged high-resolution die-cast car art and %d detailed prop sprites" % REQUIRED_PROP_SPRITES.size())
    quit(0)

func _check(condition: bool, message: String) -> bool:
    if condition:
        return true
    printerr("FAIL: " + message)
    return false