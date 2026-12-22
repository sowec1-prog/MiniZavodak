extends Node2D
class_name RaceCar

const VehicleSimulation = preload("res://scripts/vehicle_simulation.gd")
const VehicleCatalog = preload("res://scripts/vehicle_catalog.gd")
const VehiclePaintShader = preload("res://shaders/vehicle_paint.gdshader")
const SPRITE_SIZE := Vector2(112.0, 63.0)

var sim = VehicleSimulation.new()
var vehicle_id: String = "racecar"
var vehicle_spec: Dictionary = {}
var paint: Color = Color("#e34843")
var accent: Color = Color("#ffd78a")
var display_name: String = "Závodák"
var is_human: bool = false
var ai_skill: float = 1.0
var vehicle_texture: Texture2D
var _paint_material: ShaderMaterial

func configure(start_position: Vector2, start_heading: float, p_vehicle_id: String, label: String, human: bool = false, skill: float = 1.0, custom_spec: Dictionary = {}, custom_paint_color: Color = Color(0.0, 0.0, 0.0, 0.0)) -> void:
    vehicle_id = p_vehicle_id
    vehicle_texture = load("res://assets/vehicles/%s.png" % vehicle_id) as Texture2D
    vehicle_spec = custom_spec.duplicate(true) if not custom_spec.is_empty() else VehicleCatalog.get_spec(vehicle_id)
    paint = vehicle_spec.get("color", Color("#e34843"))
    if custom_paint_color.a > 0.5:
        paint = custom_paint_color
    accent = paint.lightened(0.42)
    if vehicle_texture != null:
        var sprite := get_node_or_null("VehicleSprite") as Sprite2D
        if sprite == null:
            sprite = Sprite2D.new()
            sprite.name = "VehicleSprite"
            add_child(sprite)
        sprite.texture = vehicle_texture
        sprite.scale = Vector2(SPRITE_SIZE.x / vehicle_texture.get_width(), SPRITE_SIZE.y / vehicle_texture.get_height())
        sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
        var paint_mask := load("res://assets/vehicles/paint_masks/%s.png" % vehicle_id) as Texture2D
        _paint_material = ShaderMaterial.new()
        _paint_material.shader = VehiclePaintShader
        _paint_material.set_shader_parameter("paint_mask", paint_mask)
        _paint_material.set_shader_parameter("paint_color", paint)
        sprite.material = _paint_material
    sim = VehicleSimulation.new()
    sim.apply_spec(vehicle_spec)
    sim.max_speed *= skill
    sim.acceleration *= skill
    sim.position = start_position
    sim.heading = start_heading
    display_name = label
    is_human = human
    ai_skill = skill
    position = start_position
    rotation = start_heading
    queue_redraw()

func set_paint_color(color: Color) -> void:
    paint = color
    accent = paint.lightened(0.42)
    if is_instance_valid(_paint_material):
        _paint_material.set_shader_parameter("paint_color", paint)
    queue_redraw()

func drive_player(delta: float, offroad: bool, slippery: bool = false) -> void:
    var throttle := Input.get_action_strength("accelerate")
    var brake := Input.get_action_strength("brake")
    var steer := Input.get_axis("steer_left", "steer_right")
    sim.advance(delta, throttle, brake, steer, offroad, vehicle_id == "boat", slippery)
    _sync_transform()

func drive_npc(delta: float, target: Vector2, offroad: bool, slippery: bool = false) -> void:
    var to_target: Vector2 = target - sim.position
    if to_target.length_squared() < 1.0:
        return
    var angle_error := wrapf(to_target.angle() - sim.heading, -PI, PI)
    var steer := clampf(angle_error * 1.9, -1.0, 1.0)
    var throttle := 1.0 if absf(angle_error) < 1.75 else 0.68
    var brake := 0.20 if absf(angle_error) > 2.35 else 0.0
    sim.advance(delta, throttle, brake, steer, offroad, vehicle_id == "boat", slippery)
    _sync_transform()

func _sync_transform() -> void:
    position = sim.position
    rotation = sim.heading
    queue_redraw()

func _draw() -> void:
    if vehicle_texture != null:
        return
    if vehicle_id == "boat":
        _draw_boat()
        return
    var body := _body_shape()
    draw_colored_polygon(_offset_points(body, Vector2(2.0, 4.0)), Color(0.03, 0.04, 0.05, 0.32))
    draw_colored_polygon(body, paint)
    var outline := body.duplicate()
    outline.append(body[0])
    draw_polyline(outline, Color("#20262b"), 1.8, true)
    _draw_windows()

func _draw_rounded_rect(rect: Rect2, radius: float, color: Color) -> void:
    var r := minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
    var centers := [
        Vector2(rect.position.x + rect.size.x - r, rect.position.y + r),
        Vector2(rect.position.x + rect.size.x - r, rect.position.y + rect.size.y - r),
        Vector2(rect.position.x + r, rect.position.y + rect.size.y - r),
        Vector2(rect.position.x + r, rect.position.y + r),
    ]
    var starts := [-PI * 0.5, 0.0, PI * 0.5, PI]
    var points := PackedVector2Array()
    for corner in range(4):
        for step in range(5):
            var angle: float = starts[corner] + PI * 0.5 * float(step) / 4.0
            points.append(centers[corner] + Vector2(cos(angle), sin(angle)) * r)
    draw_colored_polygon(points, color)

func _body_shape() -> PackedVector2Array:
    match vehicle_id:
        "pickup":
            return PackedVector2Array([Vector2(17, 0), Vector2(14, -8), Vector2(7, -11), Vector2(-15, -11), Vector2(-19, -7), Vector2(-19, 7), Vector2(-15, 11), Vector2(7, 11), Vector2(14, 8)])
        "taxi":
            return PackedVector2Array([Vector2(17, 0), Vector2(13, -9), Vector2(7, -11), Vector2(-9, -11), Vector2(-16, -8), Vector2(-18, -4), Vector2(-18, 4), Vector2(-16, 8), Vector2(-9, 11), Vector2(7, 11), Vector2(13, 9)])
        "offroader":
            return PackedVector2Array([Vector2(16, 0), Vector2(14, -9), Vector2(9, -12), Vector2(-11, -12), Vector2(-17, -8), Vector2(-18, 8), Vector2(-11, 12), Vector2(9, 12), Vector2(14, 9)])
        _:
            return PackedVector2Array([Vector2(20, 0), Vector2(14, -8), Vector2(6, -11), Vector2(-10, -10), Vector2(-17, -6), Vector2(-18, 0), Vector2(-17, 6), Vector2(-10, 10), Vector2(6, 11), Vector2(14, 8)])

func _draw_windows() -> void:
    var glass := Color("#aec8d2")
    draw_colored_polygon(PackedVector2Array([Vector2(8, -7), Vector2(12, -4), Vector2(12, 4), Vector2(8, 7), Vector2(2, 6), Vector2(2, -6)]), glass)
    draw_colored_polygon(PackedVector2Array([Vector2(0, -7), Vector2(-6, -7), Vector2(-10, -4), Vector2(-10, 4), Vector2(-6, 7), Vector2(0, 7)]), glass.darkened(0.12))
    draw_line(Vector2(1, -7), Vector2(1, 7), Color("#26313a"), 1.0, true)
    draw_line(Vector2(11, -4), Vector2(11, 4), Color("#26313a"), 1.0, true)
    draw_line(Vector2(-5.0, -6.0), Vector2(-5.0, 6.0), Color("#26313a"), 1.0, true)
    draw_line(Vector2(3.0, -5.0), Vector2(8.0, -5.0), Color(0.94, 0.99, 1.0, 0.82), 1.1, true)
    draw_line(Vector2(-7.0, 5.0), Vector2(-3.0, 5.0), Color(0.94, 0.99, 1.0, 0.62), 0.9, true)

func _draw_boat() -> void:
    var hull := PackedVector2Array([
        Vector2(21, 0), Vector2(14, -7), Vector2(5, -11), Vector2(-9, -11),
        Vector2(-17, -7), Vector2(-20, 0), Vector2(-17, 7), Vector2(-9, 11),
        Vector2(5, 11), Vector2(14, 7),
    ])
    draw_line(Vector2(-23, -8), Vector2(-30, -12), Color(0.82, 0.94, 1.0, 0.55), 1.4, true)
    draw_line(Vector2(-24, 0), Vector2(-34, 0), Color(0.82, 0.94, 1.0, 0.55), 1.4, true)
    draw_line(Vector2(-23, 8), Vector2(-30, 12), Color(0.82, 0.94, 1.0, 0.55), 1.4, true)
    draw_colored_polygon(_offset_points(hull, Vector2(2.0, 4.0)), Color(0.02, 0.08, 0.12, 0.28))
    draw_colored_polygon(hull, paint.darkened(0.18))
    var inner := PackedVector2Array([Vector2(15, 0), Vector2(9, -6), Vector2(-8, -7), Vector2(-15, 0), Vector2(-8, 7), Vector2(9, 6)])
    draw_colored_polygon(inner, paint.lightened(0.10))
    draw_colored_polygon(PackedVector2Array([Vector2(6, -5), Vector2(12, -3), Vector2(12, 3), Vector2(6, 5), Vector2(2, 4), Vector2(2, -4)]), Color("#9fd6e2"))
    draw_circle(Vector2(-4, 0), 4.5, Color("#e9edf0"))
    draw_circle(Vector2(-4, 0), 2.6, Color("#2b5366"))
    var outline := hull.duplicate()
    outline.append(hull[0])
    draw_polyline(outline, Color("#1b3039"), 1.8, true)
    draw_line(Vector2(15, 0), Vector2(19, 0), accent, 2.0, true)

func _offset_points(points: PackedVector2Array, offset: Vector2) -> PackedVector2Array:
    var result := PackedVector2Array()
    for point in points:
        result.append(point + offset)
    return result
