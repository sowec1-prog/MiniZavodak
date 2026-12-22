extends SceneTree

const MainScene = preload("res://scenes/main.tscn")
const SHOTS_DIR := "C:/Users/David/Desktop/MiniZavodak/screenshots"
const TARGET_SIZE := Vector2i(1280, 720)

func _initialize() -> void:
    call_deferred("_capture")

func _capture() -> void:
    DirAccess.make_dir_recursive_absolute(SHOTS_DIR)
    root.size = TARGET_SIZE
    var main = MainScene.instantiate()
    root.add_child(main)
    main._settings.language = "cz"
    await process_frame
    main._show_main_menu()
    await process_frame
    await process_frame
    var singleplayer: Button = main._screen_root.find_child("menu_singleplayer", true, false)
    assert(singleplayer != null, "singleplayer button should exist")

    root.gui_release_focus()
    await process_frame
    await _save_capture("main-menu.png")

    singleplayer.grab_focus()
    await process_frame
    assert(singleplayer.has_focus(), "singleplayer should have keyboard focus")
    await _save_capture("main-menu-focus-singleplayer.png")

    main._language_button.grab_focus()
    main._language_button.show_popup()
    await process_frame
    await process_frame
    var popup: PopupMenu = main._language_button.get_popup()
    assert(popup.visible, "language dropdown should be visible")
    assert(popup.get_item_count() == 5, "language dropdown should contain five languages")
    await _save_capture("main-menu-language-open.png")
    popup.hide()

    main.queue_free()
    await process_frame
    print("SCREENSHOTS: main-menu.png, main-menu-focus-singleplayer.png, main-menu-language-open.png (1280x720)")
    quit(0)

func _save_capture(filename: String) -> void:
    await RenderingServer.frame_post_draw
    var path := SHOTS_DIR + "/" + filename
    var image := root.get_texture().get_image()
    assert(image.get_width() == TARGET_SIZE.x and image.get_height() == TARGET_SIZE.y, "screenshot must be 1280x720: %s" % filename)
    var error := image.save_png(path)
    assert(error == OK, "could not save screenshot: %s" % path)
    print("CAPTURED %s %dx%d" % [path, image.get_width(), image.get_height()])
