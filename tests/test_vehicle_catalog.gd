extends SceneTree

const VehicleCatalog = preload("res://scripts/vehicle_catalog.gd")
const VehicleSimulation = preload("res://scripts/vehicle_simulation.gd")
const RaceRules = preload("res://scripts/race_rules.gd")
const RaceCar = preload("res://scripts/race_car.gd")

func _initialize() -> void:
    var expected_maps := {
        "racecar": "kitchen",
        "pickup": "workshop",
        "taxi": "kitchen",
        "offroader": "garden",
        "boat": "bath",
    }
    var ids: Array = VehicleCatalog.ids()
    if ids != ["racecar", "pickup", "taxi", "offroader", "boat"]:
        printerr("FAIL: only the five retained vehicles should be available; got %s" % [ids])
        quit(1)
        return
    if ids.has("sports_car") or ids.has("van"):
        printerr("FAIL: sports car and van must be removed from the roster")
        quit(1)
        return
    assert(RaceCar.SPRITE_SIZE.x >= 80.0 and RaceCar.SPRITE_SIZE.y >= 54.0, "top-down vehicle art should render at a clearly visible size")
    var speeds: Array = []
    var common_sprite_size := Vector2i.ZERO
    for vehicle_id in ids:
        var spec: Dictionary = VehicleCatalog.get_spec(vehicle_id)
        assert(spec.has("max_speed") and spec.has("acceleration") and spec.has("handling") and spec.has("mass"), "each vehicle needs independent handling stats")
        assert(float(spec.mass) > 0.0 and float(spec.max_speed) > 0.0, "vehicle stats must be positive")
        assert(VehicleCatalog.map_for_vehicle(vehicle_id) == expected_maps[vehicle_id], "vehicle should select its requested environment")
        var sprite := load("res://assets/vehicles/%s.png" % str(vehicle_id)) as Texture2D
        assert(sprite != null, "every vehicle should load its own PNG sprite")
        var sprite_size := Vector2i(sprite.get_width(), sprite.get_height())
        if common_sprite_size == Vector2i.ZERO:
            common_sprite_size = sprite_size
        assert(sprite_size.x >= 512 and sprite_size.y >= 288 and sprite_size == common_sprite_size, "vehicle sprite dimensions should be high-resolution and consistent")
        speeds.append(float(spec.max_speed))
    speeds.sort()
    for index in range(1, speeds.size()):
        assert(speeds[index] != speeds[index - 1], "vehicle top speeds should be distinct")

    assert("billiards" in RaceRules.MAP_IDS, "pool table should be a selectable race environment")
    assert(VehicleCatalog.map_name("billiards") == "Kulečníkový stůl", "the pool environment should be named in Czech")
    assert(RaceRules.choose_majority_map(["kitchen", "garden", "kitchen"], 10) == "kitchen", "map vote should select the majority")
    var tie_a: String = RaceRules.choose_majority_map(["workshop", "garden"], 55)
    var tie_b: String = RaceRules.choose_majority_map(["workshop", "garden"], 55)
    assert(tie_a == tie_b, "a seeded tie-break should be reproducible")
    assert(tie_a in ["workshop", "garden"], "tie-break should pick only a tied map")

    var boat := VehicleSimulation.new()
    boat.apply_spec(VehicleCatalog.get_spec("boat"))
    assert(is_equal_approx(boat.max_speed, VehicleCatalog.get_spec("boat").max_speed), "boat spec should configure simulation speed")
    boat.speed = 200.0
    boat.advance(0.1, 0.0, 0.0, 1.0, false, true)
    assert(boat.heading > 0.0 and boat.heading < 0.2, "boat should steer with low lateral grip on water")

    print("PASS: five vehicle specs, map assignment, seeded majority vote, and boat water handling")
    quit()
