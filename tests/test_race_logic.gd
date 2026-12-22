extends SceneTree

const RaceProgress = preload("res://scripts/race_progress.gd")
const RaceRules = preload("res://scripts/race_rules.gd")
const VehicleSimulation = preload("res://scripts/vehicle_simulation.gd")

func _initialize() -> void:
    var progress = RaceProgress.new(8, 3)
    assert(not progress.hit_checkpoint(0), "start line must not count before a full lap")
    assert(progress.hit_checkpoint(1), "next ordered checkpoint should advance")
    assert(progress.laps_completed == 0, "lap must not count at checkpoint one")
    for checkpoint in range(2, 8):
        assert(progress.hit_checkpoint(checkpoint), "ordered track checkpoint should advance")
    assert(progress.hit_checkpoint(0), "crossing the start line completes a lap")
    assert(progress.laps_completed == 1, "first lap should be counted exactly once")
    assert(not progress.hit_checkpoint(0), "repeated start-line contact must not double count")

    for lap in range(2):
        for checkpoint in range(1, 8):
            assert(progress.hit_checkpoint(checkpoint))
        assert(progress.hit_checkpoint(0))
    assert(progress.finished, "race must finish after configured lap count")
    assert(not progress.hit_checkpoint(1), "finished race progress must be locked")
    var shortcut_progress = RaceProgress.new(8, 2)
    assert(shortcut_progress.hit_checkpoint(1), "route entry checkpoint should advance before a shortcut")
    assert(shortcut_progress.hit_shortcut_checkpoint(3), "an open shortcut should skip exactly one checkpoint")
    assert(shortcut_progress.next_checkpoint == 4, "after a shortcut the next required checkpoint should be its exit successor")

    assert(RaceRules.npcs_needed(1, 6) == 5, "single-player field must contain five NPCs")
    assert(RaceRules.npcs_needed(4, 8) == 4, "lobby should fill remaining slots with NPCs")
    var track_a = RaceRules.kitchen_track(42)
    var track_b = RaceRules.kitchen_track(42)
    var track_c = RaceRules.kitchen_track(43)
    assert(track_a.size() >= 8, "kitchen circuit must have enough checkpoints")
    assert(track_a == track_b, "same seed must reproduce the same circuit")
    assert(track_a != track_c, "different seeds should vary the circuit")

    var car = VehicleSimulation.new()
    car.advance(1.0, 1.0, 0.0, 0.0)
    assert(car.speed > 0.0, "throttle should accelerate the car")
    var speed_before_brake: float = car.speed
    car.advance(0.25, 0.0, 1.0, 0.0)
    assert(car.speed < speed_before_brake, "brake should reduce speed")
    car.advance(0.2, 1.0, 0.0, 1.0)
    assert(car.heading > 0.0, "steering while moving should rotate the car")
    car.advance(10.0, 1.0, 0.0, 0.0)
    assert(car.speed <= car.max_speed, "speed must stay below its car-specific cap")
    var dry_turn := VehicleSimulation.new()
    dry_turn.speed = 200.0
    dry_turn.advance(0.1, 0.0, 0.0, 1.0, false, false, false)
    var slick_turn := VehicleSimulation.new()
    slick_turn.speed = 200.0
    slick_turn.advance(0.1, 0.0, 0.0, 1.0, false, false, true)
    assert(absf(slick_turn.heading) < absf(dry_turn.heading), "milk and oil should reduce steering grip on the surface")
    car.speed = 250.0
    car.apply_obstacle_hit()
    assert(car.speed > 0.0 and car.speed < 250.0, "hitting a track obstacle should slow the car without stopping it")

    print("PASS: lap progression, NPC fill, seeded track, vehicle physics, and obstacle slowdown")
    quit()
