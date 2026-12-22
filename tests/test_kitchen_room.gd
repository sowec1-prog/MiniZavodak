extends SceneTree

func _initialize() -> void:
    call_deferred("_run")
func _run() -> void:
    var race = load("res://scenes/race.tscn").instantiate()
    race.configure(1, 20261222, 6, "racecar", ["kitchen"])
    root.add_child(race)
    race.set_physics_process(false)
    await process_frame
    var texture = race.get("_kitchen_room_texture")
    var ok: bool = texture is Texture2D and texture.get_width() >= 4096 and texture.get_height() >= 2400
    if not ok:
        printerr("FAIL: live kitchen must use the detailed locally rendered top-down room, not only flat rectangles")
    else:
        print("PASS: real race scene loads the high-resolution original PBR kitchen room")
    race.queue_free()
    await process_frame
    quit(0 if ok else 1)
