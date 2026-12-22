extends SceneTree

class HeroPreview extends RaceWorld:
    var branded: bool = true
    func _ready() -> void:
        map_id = "kitchen"
        _load_prop_textures()
        _load_ad_textures()
        set_physics_process(false)
    func _draw() -> void:
        draw_set_transform(Vector2(140, 180))
        _draw_generated_prop({"kind": "book", "radius": 65.0, "draw_size": Vector2(130, 180), "asset_slot": "book_arila"})
        draw_set_transform(Vector2(365, 180))
        _draw_generated_prop({"kind": "mug", "radius": 55.0, "draw_size": Vector2(150, 140), "asset_slot": "dokonalakava" if branded else ""})
        draw_set_transform(Vector2.ZERO)

func _initialize() -> void:
    call_deferred("_run")
func _run() -> void:
    root.content_scale_size = Vector2i(512, 360)
    root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
    root.size = Vector2i(512, 360)
    var preview := HeroPreview.new()
    root.add_child(preview)
    await process_frame
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    var expected: Image = preview._ad_textures["book_arila"].get_image()
    expected.resize(130, 180, Image.INTERPOLATE_LANCZOS)
    var difference: float = 0.0
    var samples: int = 0
    for y in range(8, 172, 4):
        for x in range(8, 122, 4):
            var a := image.get_pixel(75 + x, 90 + y)
            var b := expected.get_pixel(x, y)
            difference += (absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b))/3.0
            samples += 1
    var cover_ok: bool = difference / samples < 0.10
    preview.branded = false
    preview.queue_redraw()
    await process_frame
    await RenderingServer.frame_post_draw
    var plain := root.get_texture().get_image()
    var changed: int = 0
    var ink: int = 0
    for y in range(207, 240):
        for x in range(305, 425):
            var a := image.get_pixel(x,y)
            var b := plain.get_pixel(x,y)
            if absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b) > 0.25:
                changed += 1
            if a.r < 0.4 and a.g < 0.35 and a.b < 0.3:
                ink += 1
    var mug_ok: bool = changed > 120 and ink > 60
    if not cover_ok:
        printerr("FAIL: physical Arila must render full readable 130x180 cover; mean error=",difference/samples)
    if not mug_ok:
        printerr("FAIL: brand lettering must appear on the ceramic mug itself; changed=",changed," ink=",ink)
    image.save_png(OS.get_environment("LOCALAPPDATA").path_join("hermes/cache/scratch/kitchen-hero-props.png"))
    if cover_ok and mug_ok:
        print("PASS: full readable Arila book cover and lettering directly on physical mug, native pixels")
    preview.queue_free()
    await process_frame
    quit(0 if cover_ok and mug_ok else 1)
