extends SceneTree

const MainScene = preload("res://scenes/main.tscn")
const EXPECTED_BUTTONS := ["Singleplayer", "Multiplayer", "Lobby", "Nastavení"]
const EXPECTED_SURFACES := ["kitchen", "workshop", "garden", "bath", "billiards"]

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var main = MainScene.instantiate()
    root.add_child(main)
    await process_frame
    var menu_text := _collect_text(main._screen_root)
    for required in EXPECTED_BUTTONS:
        if not _check(menu_text.contains(required), "main menu must show %s" % required):
            quit(1)
            return
    if not _check(is_instance_valid(main._language_button), "main menu must show a language selector in the corner"):
        quit(1)
        return
    if not _check(str(main._language_button.text).contains("CZ"), "language selector should identify Czech"):
        quit(1)
        return
    if not _check(_has_texture_rect(main._screen_root), "menu should use the tabletop art background"):
        quit(1)
        return

    main._start_race(1, 6, "racecar")
    await process_frame
    if not _check(main._current_race._surface_textures.size() == EXPECTED_SURFACES.size(), "all five themed surface textures should load"):
        quit(1)
        return
    for surface in EXPECTED_SURFACES:
        if not _check(main._current_race._surface_textures.has(surface), "missing surface texture: %s" % surface):
            quit(1)
            return
        if not _check(main._current_race._surface_textures[surface] != null, "surface texture failed to load: %s" % surface):
            quit(1)
            return

    print("PASS: tabletop menu hierarchy, corner language selector, and five themed surface textures")
    main.queue_free()
    await process_frame
    quit(0)

func _collect_text(node: Node) -> String:
    var result := ""
    if node is Label or node is Button:
        result += str(node.text) + "\n"
    for child in node.get_children():
        result += _collect_text(child)
    return result

func _has_texture_rect(node: Node) -> bool:
    if node is TextureRect and node.texture != null:
        return true
    for child in node.get_children():
        if _has_texture_rect(child):
            return true
    return false

func _check(condition: bool, message: String) -> bool:
    if condition:
        return true
    printerr("FAIL: " + message)
    return false