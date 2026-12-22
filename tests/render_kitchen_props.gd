extends SceneTree

class PropPreview extends RaceWorld:
    var coffee: bool = false
    func _ready() -> void:
        map_id = "kitchen"
        _load_prop_textures()
        _load_ad_textures()
        set_physics_process(false)
    func _draw() -> void:
        if coffee:
            _draw_generated_prop({"kind": "coffee_bag", "radius": 70.0, "asset_slot": "dokonalakava"})
        else:
            _draw_generated_prop({"kind": "plate", "radius": 70.0})

func _initialize() -> void:
    call_deferred("_run")
func _run() -> void:
    root.content_scale_size = Vector2i(256, 256)
    root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
    root.size = Vector2i(256, 256)
    var preview := PropPreview.new()
    preview.position = Vector2(128, 128)
    root.add_child(preview)
    await process_frame
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    image.save_png(OS.get_environment("LOCALAPPDATA").path_join("hermes/cache/scratch/kitchen-prop-check.png"))
    print("image-size ", image.get_size())
    var valid := true
    for delta in [Vector2i(-40, -40), Vector2i(40, -40), Vector2i(-40, 40), Vector2i(40, 40)]:
        var c := image.get_pixelv(Vector2i(128, 128) + delta)
        if c.r < 0.55 or c.g < 0.5 or c.b < 0.4:
            valid = false
    if valid:
        print("PASS: entire breakfast plate renders in all four quadrants, not a cropped texture tile")
    else:
        printerr("FAIL: kitchen prop texture is cropped instead of fitted to its drawing rectangle")
    preview.coffee = true
    preview.queue_redraw()
    await process_frame
    await RenderingServer.frame_post_draw
    image = root.get_texture().get_image()
    var logo: Image = preview._ad_textures["dokonalakava"].get_image()
    logo.resize(112, 64, Image.INTERPOLATE_LANCZOS)
    var difference: float = 0.0
    var samples: int = 0
    for y in range(4, 60, 4):
        for x in range(4, 108, 4):
            var actual := image.get_pixel(72 + x, 96 + y)
            var expected := logo.get_pixel(x, y)
            difference += (absf(actual.r - expected.r) + absf(actual.g - expected.g) + absf(actual.b - expected.b)) / 3.0
            samples += 1
    if difference / samples > 0.12:
        printerr("FAIL: physical coffee bag must display the supplied Dokonalá káva logo, not generic KÁVA; mean difference=", difference / samples)
        valid = false
    if valid:
        print("PASS: supplied Dokonalá káva logo appears on the physical coffee bag")
    preview.queue_free()
    await process_frame
    quit(0 if valid else 1)
