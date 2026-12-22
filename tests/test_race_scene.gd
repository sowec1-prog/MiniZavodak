extends SceneTree

const RaceScene = preload("res://scenes/race.tscn")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    for action in ["accelerate", "brake", "steer_left", "steer_right"]:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
    var race = RaceScene.instantiate()
    race.configure(1, 20261221, 10, "taxi")
    root.add_child(race)
    await process_frame

    assert(race.cars.size() == 10, "host field should contain 10 cars")
    assert(race.progress.size() == 10, "each car should have independent race progress")
    assert(race.cameras_by_player.has("local_player_1"), "local player should own a follow camera")
    var follow_camera: Camera2D = race.cameras_by_player["local_player_1"]
    assert(follow_camera.zoom.x >= 1.3, "gameplay camera should stay close to the player")
    assert(race.track.size() >= 8, "the seeded kitchen route should be generated")
    assert(race.obstacles.size() >= 4, "race should contain visible obstacles on the driving surface")
    assert(race.map_id == "kitchen", "taxi should choose the kitchen map")
    assert(race.cars[0].vehicle_id == "taxi", "selected vehicle spec should reach the player car")
    assert(race.cars[1].vehicle_id != "taxi", "NPCs should use a different vehicle type")

    var npc_start: Vector2 = race.cars[1].sim.position
    await create_timer(0.8).timeout
    assert(race.cars[1].sim.position.distance_to(npc_start) > 2.0, "NPC should drive after the race starts")

    var player_state = race.progress[0]
    race.cars[0].sim.position = race.track[player_state.next_checkpoint]
    race._check_checkpoint(0)
    assert(player_state.next_checkpoint == 2, "crossing the next checkpoint should advance lap progress")

    var obstacle: Dictionary = race.obstacles[0]
    var impact_heading: float = obstacle.get("rotation", 0.0)
    var impact_half: float = obstacle.get("collision_size", Vector2.ONE * float(obstacle.radius) * 2.0).x * float(obstacle.get("scale", 1.0)) * 0.5
    race.cars[0].sim.heading = impact_heading
    race.cars[0].sim.position = obstacle.position - Vector2.RIGHT.rotated(impact_heading) * (impact_half + 35.0)
    race.cars[0].sim.speed = 200.0
    assert(race._resolve_obstacle_collision(0), "touching an obstacle should register a collision")
    var hit_speed: float = race.cars[0].sim.speed
    assert(hit_speed > 0.0 and hit_speed < 200.0, "obstacle impact should reduce vehicle speed")
    assert(not race._resolve_obstacle_collision(0), "collision cooldown should prevent repeated impact every frame")

    race.queue_free()
    await process_frame
    var water_race = RaceScene.instantiate()
    water_race.configure(1, 20261222, 6, "boat")
    root.add_child(water_race)
    await process_frame
    assert(water_race.map_id == "bath", "boat should select the bath map")
    for car in water_race.cars:
        assert(car.vehicle_id == "boat", "bath races must contain boats, never cars")

    print("PASS: map-specific cars, 10-car field, player camera, moving NPC, checkpoints, and boat-only bath")
    quit(0)
