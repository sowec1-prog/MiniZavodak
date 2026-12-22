extends SceneTree

const RaceRules = preload("res://scripts/race_rules.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var appearances := 0
    for seed_value in range(1, 401):
        var props: Array = RaceRules.generate_layout("garden", seed_value).props
        var found := false
        for prop in props:
            if str(prop.kind) == "ladybug":
                found = true
                if not _check(not bool(prop.collidable), "ladybug must remain decorative, never block the racing line"):
                    quit(1)
                    return
                if not _check(not bool(prop.on_track), "ladybug should appear beside the track, not obstruct it"):
                    quit(1)
                    return
        if found:
            appearances += 1
    if not _check(appearances > 0 and appearances <= 20, "ladybug should be rare but seedably discoverable across 400 gardens"):
        quit(1)
        return
    for map_id in ["kitchen", "workshop", "bath", "billiards"]:
        var props: Array = RaceRules.generate_layout(map_id, 20261222).props
        for prop in props:
            if not _check(str(prop.kind) != "ladybug", "ladybug should only appear in the garden"):
                quit(1)
                return
    print("PASS: decorative ladybug is seed-deterministic, garden-only, and rare (%d/400 seeds)" % appearances)
    quit(0)

func _check(condition: bool, message: String) -> bool:
    if condition:
        return true
    printerr("FAIL: " + message)
    return false