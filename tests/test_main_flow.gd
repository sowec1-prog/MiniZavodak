extends SceneTree

const MainScene = preload("res://scenes/main.tscn")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var main = MainScene.instantiate()
    root.add_child(main)
    await process_frame
    assert(is_instance_valid(main._screen_root), "main menu should be created")

    main._show_singleplayer()
    await process_frame
    assert(is_instance_valid(main._screen_root), "single-player setup page should be created")
    assert(main._vehicle_buttons.size() == 5, "garage should expose exactly five vehicle choices")
    main._select_vehicle("pickup")
    assert(main._map_label.text.contains("DÍLENSKÝ STŮL"), "pickup should update the selected map")
    main._select_vehicle("boat")
    assert(main._map_label.text.contains("VANA S ČLUNY"), "boat should update the selected map")
    main._start_race(1, 6, main._selected_car)
    await process_frame
    assert(main._current_race.cars.size() == 6, "single-player should launch one player plus five NPCs")
    assert(main._current_race.cameras_by_player.has("local_player_1"), "started race should have a player camera")
    assert(main._current_race.map_id == "bath", "the boat selection should start on the bath map")
    for car in main._current_race.cars:
        assert(car.vehicle_id == "boat", "bath races must contain boats only")

    print("PASS: garage selection, per-car map preview, and boat-only six-car singleplayer")
    main.queue_free()
    await process_frame
    quit(0)
