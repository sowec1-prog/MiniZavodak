extends SceneTree

const OUTPUT_DIR := "res://assets/vehicles"
const TEXTURE_SIZE := Vector2i(768, 432)
const PAINT := {
	"racecar": Color("#d93636"),
	"pickup": Color("#317bb4"),
	"taxi": Color("#e9bd31"),
	"offroader": Color("#4e8d4b"),
	"sports_car": Color("#854ac4"),
	"van": Color("#e97832"),
}
const SHAPES := {
	"racecar": [Vector2(-5.1, 0), Vector2(-4.5, -1.95), Vector2(-2.8, -2.35), Vector2(-0.2, -2.2), Vector2(2.3, -1.72), Vector2(4.2, -1.22), Vector2(5.0, -0.62), Vector2(5.15, 0), Vector2(5.0, 0.62), Vector2(4.2, 1.22), Vector2(2.3, 1.72), Vector2(-0.2, 2.2), Vector2(-2.8, 2.35), Vector2(-4.5, 1.95)],
	"pickup": [Vector2(-5.0, 0), Vector2(-4.7, -1.8), Vector2(-3.7, -2.25), Vector2(-0.8, -2.2), Vector2(0.4, -1.8), Vector2(3.2, -1.72), Vector2(4.5, -1.35), Vector2(5.0, -0.75), Vector2(5.05, 0), Vector2(5.0, 0.75), Vector2(4.5, 1.35), Vector2(3.2, 1.72), Vector2(0.4, 1.8), Vector2(-0.8, 2.2), Vector2(-3.7, 2.25), Vector2(-4.7, 1.8)],
	"taxi": [Vector2(-4.9, 0), Vector2(-4.5, -1.6), Vector2(-3.5, -2.0), Vector2(-1.6, -2.12), Vector2(1.7, -2.0), Vector2(3.5, -1.65), Vector2(4.6, -1.2), Vector2(5.0, -0.5), Vector2(5.0, 0.5), Vector2(4.6, 1.2), Vector2(3.5, 1.65), Vector2(1.7, 2.0), Vector2(-1.6, 2.12), Vector2(-3.5, 2.0), Vector2(-4.5, 1.6)],
	"offroader": [Vector2(-4.7, 0), Vector2(-4.45, -1.8), Vector2(-3.7, -2.2), Vector2(-2.6, -2.3), Vector2(2.5, -2.3), Vector2(3.8, -2.05), Vector2(4.65, -1.35), Vector2(4.9, 0), Vector2(4.65, 1.35), Vector2(3.8, 2.05), Vector2(2.5, 2.3), Vector2(-2.6, 2.3), Vector2(-3.7, 2.2), Vector2(-4.45, 1.8)],
	"sports_car": [Vector2(-5.15, 0), Vector2(-4.45, -1.45), Vector2(-2.8, -2.0), Vector2(-0.8, -2.05), Vector2(1.4, -1.65), Vector2(3.3, -1.25), Vector2(4.6, -0.9), Vector2(5.2, -0.42), Vector2(5.2, 0.42), Vector2(4.6, 0.9), Vector2(3.3, 1.25), Vector2(1.4, 1.65), Vector2(-0.8, 2.05), Vector2(-2.8, 2.0), Vector2(-4.45, 1.45)],
	"van": [Vector2(-5.1, 0), Vector2(-4.8, -1.6), Vector2(-4.15, -2.0), Vector2(2.7, -2.0), Vector2(4.1, -1.7), Vector2(4.8, -1.1), Vector2(5.05, -0.55), Vector2(5.05, 0.55), Vector2(4.8, 1.1), Vector2(4.1, 1.7), Vector2(2.7, 2.0), Vector2(-4.15, 2.0), Vector2(-4.8, 1.6)],
}

func _initialize() -> void:
	call_deferred("_render_all")

func _render_all() -> void:
	for vehicle_id in PAINT:
		var viewport := _create_viewport()
		var scene := Node3D.new()
		viewport.add_child(scene)
		_add_lighting(scene, viewport)
		_build_car(scene, str(vehicle_id))
		await _capture(viewport, str(vehicle_id))
		viewport.queue_free()
		await process_frame
	var boat_viewport := _create_viewport()
	var boat_scene := Node3D.new()
	boat_viewport.add_child(boat_scene)
	_add_lighting(boat_scene, boat_viewport)
	_build_boat(boat_scene)
	await _capture(boat_viewport, "boat")
	boat_viewport.queue_free()
	print("RENDERED: six glossy 3D die-cast car sprites and one motorboat at 768x432")
	quit(0)

func _create_viewport() -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = TEXTURE_SIZE
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.world_3d = World3D.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0, 0, 0, 0)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#9eacbd")
	environment.ambient_light_energy = 0.55
	viewport.world_3d.environment = environment
	root.add_child(viewport)
	return viewport

func _add_lighting(scene: Node3D, viewport: SubViewport) -> void:
	var camera := Camera3D.new()
	camera.name = "SpriteRenderCamera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 7.25
	scene.add_child(camera)
	camera.position = Vector3(0, 13.5, 6.0)
	camera.look_at(Vector3(0, 0.65, 0), Vector3.UP)
	camera.current = true
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-42, -24, -12)
	key.light_color = Color("#fff1d4")
	key.light_energy = 1.0
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	scene.add_child(key)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-2, 7, -4)
	fill.light_color = Color("#b9dcff")
	fill.light_energy = 0.25
	fill.omni_range = 20.0
	scene.add_child(fill)

func _material(color: Color, metallic: float = 0.0, roughness: float = 0.4, alpha: float = 1.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color.r, color.g, color.b, alpha)
	material.metallic = metallic
	material.roughness = roughness
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if alpha < 0.99:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material

func _add_mesh(parent: Node3D, mesh: Mesh, position: Vector3, material: Material, node_name: String = "Detail") -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = position
	instance.material_override = material
	parent.add_child(instance)
	return instance

func _add_box(parent: Node3D, size: Vector3, position: Vector3, material: Material, node_name: String = "Panel", rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := _add_mesh(parent, mesh, position, material, node_name)
	instance.rotation = rotation
	return instance

func _add_sphere(parent: Node3D, scale_value: Vector3, position: Vector3, material: Material, node_name: String = "Gloss") -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 24
	mesh.rings = 12
	var instance := _add_mesh(parent, mesh, position, material, node_name)
	instance.scale = scale_value
	return instance

func _add_cylinder(parent: Node3D, radius: float, height: float, position: Vector3, material: Material, node_name: String = "Wheel") -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 24
	var instance := _add_mesh(parent, mesh, position, material, node_name)
	instance.rotation_degrees.x = 90.0
	return instance

func _add_poly_surface(parent: Node3D, polygon: Array[Vector2], y: float, material: Material, node_name: String) -> void:
	if polygon.size() < 3:
		return
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var center := Vector3.ZERO
	for point in polygon:
		center.x += point.x
		center.z += point.y
	center /= float(polygon.size())
	center.y = y
	vertices.append(center)
	normals.append(Vector3.UP)
	uvs.append(Vector2(0.5, 0.5))
	for point in polygon:
		vertices.append(Vector3(point.x, y, point.y))
		normals.append(Vector3.UP)
		uvs.append(Vector2((point.x + 6.0) / 12.0, (point.y + 3.0) / 6.0))
	for i in range(polygon.size()):
		indices.append(0)
		indices.append(i + 1)
		indices.append((i + 1) % polygon.size() + 1)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	_add_mesh(parent, mesh, Vector3.ZERO, material, node_name)

func _add_extruded_body(parent: Node3D, polygon: Array[Vector2], color: Color, dome_height: float = 0.24) -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var center := Vector3.ZERO
	for point in polygon:
		center.x += point.x
		center.z += point.y
	center /= float(polygon.size())
	center.y = 1.02 + dome_height
	vertices.append(center)
	normals.append(Vector3.UP)
	uvs.append(Vector2(0.5, 0.5))
	var rings: Array[float] = [1.02, 1.02 + dome_height * 0.52, 1.02 + dome_height * 0.88]
	var scales: Array[float] = [1.0, 0.72, 0.36]
	for ring_index in range(rings.size()):
		for point in polygon:
			var xz := Vector2(center.x, center.z).lerp(point, scales[ring_index])
			vertices.append(Vector3(xz.x, rings[ring_index], xz.y))
			var bevel := 0.06 + 0.16 * scales[ring_index]
			normals.append(Vector3(-xz.x * bevel, 1.0, -xz.y * bevel).normalized())
			uvs.append(Vector2((xz.x + 6.0) / 12.0, (xz.y + 3.0) / 6.0))
	var count := polygon.size()
	for i in range(count):
		var next := (i + 1) % count
		var outer_a := 1 + i
		var outer_b := 1 + next
		var mid_a := 1 + count + i
		var mid_b := 1 + count + next
		var inner_a := 1 + count * 2 + i
		var inner_b := 1 + count * 2 + next
		indices.append_array(PackedInt32Array([outer_a, outer_b, mid_b, outer_a, mid_b, mid_a]))
		indices.append_array(PackedInt32Array([mid_a, mid_b, inner_b, mid_a, inner_b, inner_a]))
		indices.append_array(PackedInt32Array([0, inner_a, inner_b]))
	var top_arrays := []
	top_arrays.resize(Mesh.ARRAY_MAX)
	top_arrays[Mesh.ARRAY_VERTEX] = vertices
	top_arrays[Mesh.ARRAY_NORMAL] = normals
	top_arrays[Mesh.ARRAY_TEX_UV] = uvs
	top_arrays[Mesh.ARRAY_INDEX] = indices
	var body := ArrayMesh.new()
	body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, top_arrays)
	body.surface_set_material(0, _material(color, 0.28, 0.2))
	var side_vertices := PackedVector3Array()
	var side_normals := PackedVector3Array()
	var side_uvs := PackedVector2Array()
	var side_indices := PackedInt32Array()
	for i in range(polygon.size()):
		var a := polygon[i]
		var b := polygon[(i + 1) % polygon.size()]
		var edge := b - a
		var normal := Vector3(edge.y, 0, -edge.x).normalized()
		var base := side_vertices.size()
		var quad := [Vector3(a.x, 0.28, a.y), Vector3(b.x, 0.28, b.y), Vector3(b.x, 1.02, b.y), Vector3(a.x, 1.02, a.y)]
		for vertex in quad:
			side_vertices.append(vertex)
			side_normals.append(normal)
			side_uvs.append(Vector2(vertex.x, vertex.z))
		side_indices.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
	var side_arrays := []
	side_arrays.resize(Mesh.ARRAY_MAX)
	side_arrays[Mesh.ARRAY_VERTEX] = side_vertices
	side_arrays[Mesh.ARRAY_NORMAL] = side_normals
	side_arrays[Mesh.ARRAY_TEX_UV] = side_uvs
	side_arrays[Mesh.ARRAY_INDEX] = side_indices
	body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, side_arrays)
	body.surface_set_material(1, _material(color.darkened(0.34), 0.12, 0.32))
	_add_mesh(parent, body, Vector3.ZERO, null, "PaintedDieCastBody")

func _add_shadow(parent: Node3D, length: float, width: float) -> void:
	var shadow_material := _material(Color(0.04, 0.055, 0.065, 0.34), 0.0, 1.0, 0.34)
	var shadow := _add_sphere(parent, Vector3(length * 0.53, 0.045, width * 0.60), Vector3(-0.1, 0.08, 0), shadow_material, "SoftContactShadow")
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _add_wheels(parent: Node3D, offroad: bool, long_van: bool = false) -> void:
	var rubber := _material(Color("#171b1e"), 0.0, 0.52)
	var rim := _material(Color("#b9c3c4"), 0.82, 0.2)
	var spoke := _material(Color("#edf2ea"), 0.7, 0.19)
	var radius := 0.66 if offroad else 0.5
	var width := 0.48 if offroad else 0.40
	var rear_x := -3.45 if not long_van else -3.75
	var front_x := 3.28
	var side_z := 2.35 if offroad else 2.06
	for x in [rear_x, front_x]:
		for side in [-1.0, 1.0]:
			var z: float = float(side) * side_z
			# Sidewall cylinders sit under the fenders; shallow top-view tires keep every wheel readable.
			_add_cylinder(parent, radius, width, Vector3(x, 0.68, z), rubber, "RubberTire")
			var tread_mesh := CylinderMesh.new()
			tread_mesh.top_radius = radius * 0.82
			tread_mesh.bottom_radius = radius * 0.82
			tread_mesh.height = 0.08
			tread_mesh.radial_segments = 24
			_add_mesh(parent, tread_mesh, Vector3(x, 1.055, z), rubber, "VisibleTopTread")
			var rim_mesh := CylinderMesh.new()
			rim_mesh.top_radius = radius * 0.54
			rim_mesh.bottom_radius = radius * 0.54
			rim_mesh.height = 0.09
			rim_mesh.radial_segments = 24
			_add_mesh(parent, rim_mesh, Vector3(x, 1.12, z), rim, "MachinedAlloyRim")
			var hub_mesh := CylinderMesh.new()
			hub_mesh.top_radius = radius * 0.18
			hub_mesh.bottom_radius = radius * 0.18
			hub_mesh.height = 0.11
			hub_mesh.radial_segments = 16
			_add_mesh(parent, hub_mesh, Vector3(x, 1.18, z), spoke, "RimHub")
			for spoke_index in range(5):
				var spoke_box := BoxMesh.new()
				spoke_box.size = Vector3(radius * 0.82, 0.035, 0.07)
				var spoke_node := _add_mesh(parent, spoke_box, Vector3(x, 1.19, z), spoke, "RimSpoke")
				spoke_node.rotation.y = float(spoke_index) * PI / 5.0

func _add_roof(parent: Node3D, color: Color, center_x: float, length: float, width: float) -> void:
	var roof_color := color.lightened(0.2)
	var roof_material := _material(roof_color, 0.3, 0.19)
	var half_length := length * 0.5
	var half_width := width * 0.5
	var corner := minf(0.45, minf(half_length, half_width) * 0.4)
	var roof_shape: Array[Vector2] = [
		Vector2(center_x - half_length + corner, -half_width),
		Vector2(center_x + half_length - corner, -half_width),
		Vector2(center_x + half_length, -half_width + corner),
		Vector2(center_x + half_length, half_width - corner),
		Vector2(center_x + half_length - corner, half_width),
		Vector2(center_x - half_length + corner, half_width),
		Vector2(center_x - half_length, half_width - corner),
		Vector2(center_x - half_length, -half_width + corner),
	]
	_add_poly_surface(parent, roof_shape, 1.31, roof_material, "SolidPaintedRoof")
	var edge := _material(color.darkened(0.22), 0.45, 0.24)
	for side in [-1.0, 1.0]:
		_add_box(parent, Vector3(length * 0.78, 0.04, 0.055), Vector3(center_x, 1.33, side * half_width * 0.92), edge, "RoofPanelSeam")
	var glint := _material(Color(1.0, 0.96, 0.82, 0.45), 0.12, 0.1, 0.45)
	_add_box(parent, Vector3(length * 0.5, 0.025, 0.12), Vector3(center_x - 0.1, 1.34, -width * 0.18), glint, "RoofClearcoatReflection")

func _add_windshield(parent: Node3D, center_x: float, width: float, length: float = 1.65) -> void:
	var glass := _material(Color("#15384c"), 0.36, 0.11)
	var x_rear := center_x - length * 0.58
	var x_front := center_x + length * 0.42
	var pane: Array[Vector2] = [
		Vector2(x_rear, -width * 0.48),
		Vector2(x_front, -width * 0.40),
		Vector2(x_front, width * 0.40),
		Vector2(x_rear, width * 0.48),
	]
	_add_poly_surface(parent, pane, 1.205, glass, "SingleFrontWindshield")
	var frame := _material(Color("#18252c"), 0.32, 0.25)
	_add_box(parent, Vector3(0.07, 0.035, width * 0.88), Vector3(x_rear, 1.22, 0), frame, "WindshieldFrame")
	_add_box(parent, Vector3(0.07, 0.035, width * 0.78), Vector3(x_front, 1.22, 0), frame, "WindshieldFrame")
	var glint := _material(Color(0.72, 0.89, 0.95, 0.7), 0.08, 0.08, 0.7)
	_add_box(parent, Vector3(length * 0.46, 0.025, 0.12), Vector3(center_x + 0.12, 1.23, -width * 0.21), glint, "WindshieldReflection")

func _build_car(parent: Node3D, vehicle_id: String) -> void:
	var color: Color = PAINT[vehicle_id]
	var shape: Array[Vector2] = []
	for point in SHAPES[vehicle_id]:
		shape.append(point)
	var offroad := vehicle_id == "offroader"
	var long_van := vehicle_id == "van"
	_add_shadow(parent, 10.8 if long_van else 10.2, 5.2)
	_add_box(parent, Vector3(9.2, 0.45, 3.5), Vector3(-0.1, 0.45, 0), _material(Color("#242a2e"), 0.12, 0.38), "DarkUndercarriage")
	_add_extruded_body(parent, shape, color)
	_add_wheels(parent, offroad, long_van)
	# Model-specific structures are separate raised meshes with their own reflections.
	var roof_center := 0.2
	var roof_length := 4.0
	var roof_width := 3.25
	var windshield_x := 3.35
	if vehicle_id == "pickup":
		# Open, recessed bed and visible rails occupy the whole rear half.
		var bed_dark := _material(Color("#1a2a31"), 0.16, 0.48)
		var bed_floor := _material(Color("#43525a"), 0.25, 0.38)
		_add_box(parent, Vector3(3.45, 0.10, 3.15), Vector3(-2.65, 1.06, 0), bed_dark, "OpenPickupBed")
		_add_box(parent, Vector3(2.95, 0.08, 2.62), Vector3(-2.66, 1.14, 0), bed_floor, "BedFloor")
		for z in [-1.42, 1.42]:
			_add_box(parent, Vector3(3.65, 0.28, 0.20), Vector3(-2.65, 1.19, z), _material(color.lightened(0.12), 0.25, 0.22), "PickupBedRail")
		for rib in range(6):
			_add_box(parent, Vector3(0.055, 0.035, 2.42), Vector3(-3.95 + rib * 0.51, 1.19, 0), _material(Color("#a6b0ad"), 0.62, 0.26), "BedFloorRib")
		roof_center = 2.25
		roof_length = 2.45
		roof_width = 3.0
		windshield_x = 3.65
	elif vehicle_id == "taxi":
		roof_center = 0.3
		roof_length = 3.95
		roof_width = 3.4
	elif vehicle_id == "offroader":
		roof_center = 0.0
		roof_length = 4.25
		roof_width = 3.55
	elif vehicle_id == "sports_car":
		roof_center = 0.25
		roof_length = 3.25
		roof_width = 2.9
		windshield_x = 3.4
	elif vehicle_id == "van":
		roof_center = -0.35
		roof_length = 5.45
		roof_width = 3.45
		windshield_x = 3.65
	_add_roof(parent, color, roof_center, roof_length, roof_width)
	_add_windshield(parent, windshield_x, 2.75 if offroad else 2.65, 1.65 if vehicle_id != "sports_car" else 1.45)
	var hood_shape: Array[Vector2] = [Vector2(4.05, -1.05), Vector2(4.25, -1.28), Vector2(4.78, -0.82), Vector2(4.9, -0.42), Vector2(4.9, 0.42), Vector2(4.78, 0.82), Vector2(4.25, 1.28), Vector2(4.05, 1.05)]
	_add_poly_surface(parent, hood_shape, 1.065, _material(color.lightened(0.08), 0.32, 0.17), "RaisedGlossHood")
	_add_box(parent, Vector3(0.68, 0.03, 0.055), Vector3(4.45, 1.09, 0), _material(color.lightened(0.31), 0.22, 0.14), "HoodCenterHighlight")
	var rear_deck: Array[Vector2] = [Vector2(-4.65, -0.78), Vector2(-4.18, -1.15), Vector2(-3.55, -1.22), Vector2(-3.55, 1.22), Vector2(-4.18, 1.15), Vector2(-4.65, 0.78)]
	_add_poly_surface(parent, rear_deck, 1.065, _material(color.lightened(0.05), 0.3, 0.2), "RearPaintedDeck")
	_add_box(parent, Vector3(0.62, 0.20, 3.75), Vector3(4.72, 0.78, 0), _material(Color("#2a3033"), 0.35, 0.22), "FrontBumperChrome")
	_add_box(parent, Vector3(0.48, 0.17, 3.35), Vector3(-4.82, 0.72, 0), _material(Color("#5b6468"), 0.68, 0.2), "RearBumperChrome")
	var headlamp := _material(Color("#fff0bb"), 0.15, 0.18)
	var tail_lamp := _material(Color("#dd3234"), 0.12, 0.2)
	for side in [-1.0, 1.0]:
		_add_sphere(parent, Vector3(0.12, 0.10, 0.24), Vector3(4.72, 1.0, side * 1.44), headlamp, "ClearHeadlamp")
		_add_sphere(parent, Vector3(0.10, 0.10, 0.24), Vector3(-4.55, 0.99, side * 1.42), tail_lamp, "RedTailLamp")
	# Fine metallic shoulder line and a long clearcoat reflection.
	var trim := _material(Color("#f0dfc1", 0.72), 0.62, 0.19)
	for side in [-1.0, 1.0]:
		_add_box(parent, Vector3(6.7, 0.035, 0.035), Vector3(0, 1.08, side * 1.96), trim, "ChromeShoulderLine")
	var clearcoat := _material(Color(1, 0.96, 0.78, 0.36), 0.12, 0.1, 0.36)
	_add_box(parent, Vector3(2.65, 0.02, 0.13), Vector3(3.0, 1.105, -0.75), clearcoat, "HoodClearcoatReflection")
	if vehicle_id == "racecar":
		_add_box(parent, Vector3(0.36, 0.30, 5.2), Vector3(-4.65, 1.28, 0), _material(Color("#171c20"), 0.32, 0.19), "RearRacingWing")
		for z in [-2.25, 2.25]:
			_add_box(parent, Vector3(0.55, 0.48, 0.18), Vector3(-4.64, 1.18, z), _material(Color("#f2d13d"), 0.32, 0.2), "RearWingEndPlate")
		_add_box(parent, Vector3(0.12, 0.16, 3.55), Vector3(-3.85, 1.1, 0), _material(Color("#f2d13d"), 0.22, 0.23), "RacingStripe")
		_add_box(parent, Vector3(1.2, 0.12, 2.0), Vector3(0.1, 1.14, 0), _material(Color("#f4e3bf"), 0.18, 0.3), "NumberPanel")
	elif vehicle_id == "taxi":
		_add_box(parent, Vector3(1.25, 0.42, 0.86), Vector3(0.4, 1.83, 0), _material(Color("#f5e9c9"), 0.22, 0.22), "TaxiRoofSign")
		var taxi_label := Label3D.new()
		taxi_label.name = "TaxiText"
		taxi_label.text = "TAXI"
		taxi_label.font_size = 72
		taxi_label.pixel_size = 0.0045
		taxi_label.modulate = Color("#211d15")
		taxi_label.outline_size = 0
		taxi_label.rotation_degrees = Vector3(-90, 0, 0)
		taxi_label.position = Vector3(0.4, 2.11, 0)
		parent.add_child(taxi_label)
		for row in [-1.0, 1.0]:
			for col in range(6):
				var checker := BoxMesh.new()
				checker.size = Vector3(0.28, 0.035, 0.12)
				var checker_color := Color("#242729") if col % 2 == 0 else Color("#fff0c8")
				_add_mesh(parent, checker, Vector3(-2.4 + col * 0.85, 1.08, row * 1.91), _material(checker_color, 0.15, 0.3), "TaxiChecker")
	elif vehicle_id == "offroader":
		for side in [-1.0, 1.0]:
			_add_box(parent, Vector3(4.8, 0.23, 0.13), Vector3(-0.1, 1.62, side * 1.48), _material(Color("#d9d4b8"), 0.42, 0.24), "OffroadRoofRail")
		_add_cylinder(parent, 0.74, 0.36, Vector3(-4.0, 1.54, 0), _material(Color("#171b1e"), 0.05, 0.45), "RearMountedSpareTire")
		_add_cylinder(parent, 0.39, 0.08, Vector3(-4.0, 1.77, 0), _material(Color("#9fa9a9"), 0.72, 0.2), "SpareWheelRim")
		_add_box(parent, Vector3(0.38, 0.28, 4.45), Vector3(4.95, 0.78, 0), _material(Color("#66716e"), 0.55, 0.2), "OffroadBullBar")
	elif vehicle_id == "sports_car":
		for side in [-1.0, 1.0]:
			_add_box(parent, Vector3(1.6, 0.10, 0.20), Vector3(0.95, 1.08, side * 1.73), _material(Color("#322d3b"), 0.35, 0.2), "SportsCarSideIntake")
		_add_box(parent, Vector3(0.36, 0.24, 4.15), Vector3(-4.65, 1.18, 0), _material(Color("#24272e"), 0.55, 0.18), "SportsRearDiffuser")
	elif vehicle_id == "van":
		# Long painted cargo roof with raised ribs and a sliding-door track.
		for z in [-1.3, 1.3]:
			_add_box(parent, Vector3(5.1, 0.10, 0.075), Vector3(-0.45, 1.36, z), _material(color.lightened(0.2), 0.25, 0.25), "VanRoofRib")
		_add_box(parent, Vector3(4.1, 0.07, 0.06), Vector3(-0.75, 1.09, 1.99), trim, "VanSlidingDoorTrack")

func _build_boat(parent: Node3D) -> void:
	_add_shadow(parent, 10.9, 5.8)
	var hull: Array[Vector2] = [Vector2(-4.9, -1.65), Vector2(-4.1, -2.3), Vector2(-2.7, -2.65), Vector2(-0.2, -2.7), Vector2(2.2, -2.3), Vector2(4.0, -1.55), Vector2(5.55, 0), Vector2(4.0, 1.55), Vector2(2.2, 2.3), Vector2(-0.2, 2.7), Vector2(-2.7, 2.65), Vector2(-4.1, 2.3), Vector2(-4.9, 1.65)]
	_add_box(parent, Vector3(9.3, 0.32, 4.0), Vector3(0, 0.36, 0), _material(Color("#143947"), 0.18, 0.36), "BoatKeel")
	_add_extruded_body(parent, hull, Color("#268fb0"), 0.025)
	var deck: Array[Vector2] = [Vector2(-4.2, -1.15), Vector2(-3.4, -1.72), Vector2(-2.2, -2.02), Vector2(0.1, -2.08), Vector2(2.2, -1.65), Vector2(4.35, 0), Vector2(2.2, 1.65), Vector2(0.1, 2.08), Vector2(-2.2, 2.02), Vector2(-3.4, 1.72), Vector2(-4.2, 1.15)]
	_add_poly_surface(parent, deck, 1.08, _material(Color("#c9ab7f"), 0.06, 0.56), "NonSlipBoatDeck")
	var deck_seam := _material(Color("#9f815b"), 0.05, 0.62)
	for seam_x in [-3.15, -2.72, 2.45, 2.92]:
		_add_box(parent, Vector3(0.035, 0.025, 2.7), Vector3(seam_x, 1.10, 0), deck_seam, "BoatDeckPlankSeam")
	var rail := _material(Color("#f4f0de"), 0.65, 0.2)
	for side in [-1.0, 1.0]:
		_add_box(parent, Vector3(7.7, 0.14, 0.14), Vector3(-0.15, 1.17, side * 1.98), rail, "BoatRubRail")
	# Two upholstered seats and a separate helm/console, not a car cabin.
	var seat_material := _material(Color("#415e65"), 0.12, 0.44)
	for x in [-1.55, -0.45]:
		_add_box(parent, Vector3(0.9, 0.38, 1.32), Vector3(x, 1.32, 0), seat_material, "BoatSeat")
		_add_box(parent, Vector3(0.55, 0.48, 0.16), Vector3(x - 0.38, 1.55, 0), seat_material, "BoatSeatBack")
	_add_box(parent, Vector3(1.25, 0.85, 1.55), Vector3(1.42, 1.43, 0), _material(Color("#28647a"), 0.35, 0.25), "BoatHelmConsole")
	_add_sphere(parent, Vector3(0.28, 0.13, 0.45), Vector3(1.3, 1.9, 0), _material(Color("#a8d7dc"), 0.25, 0.13), "BoatConsoleGlazing")
	_add_cylinder(parent, 0.22, 0.09, Vector3(1.65, 1.9, 0), _material(Color("#f0c84b"), 0.55, 0.2), "BoatHelm")
	# Outboard engine is mounted at the stern; its lower leg and three-blade propeller extend behind the hull.
	_add_box(parent, Vector3(0.95, 1.35, 1.0), Vector3(-5.35, 1.25, 0), _material(Color("#20282c"), 0.24, 0.25), "OutboardMotorCowl")
	_add_box(parent, Vector3(0.38, 1.15, 0.42), Vector3(-4.85, 0.78, 0), _material(Color("#5b6b70"), 0.62, 0.22), "MotorShaft")
	var prop := _material(Color("#b7c3c4"), 0.82, 0.18)
	for angle in [0.0, PI * 2.0 / 3.0, PI * 4.0 / 3.0]:
		var blade := _add_box(parent, Vector3(0.72, 0.14, 0.10), Vector3(-5.2, 0.35, 0), prop, "ThreeBladePropeller")
		blade.rotation.y = angle
	# Wake ribbons sit outside the hull, with a bright foam edge around the stern and bow.
	var wake_blue := Color(0.27, 0.72, 0.86, 0.78)
	var wake_foam := Color(0.78, 0.94, 0.98, 0.88)
	for side in [-1.0, 1.0]:
		var stern_arc: Array[Vector3] = [Vector3(-5.35, 0.18, side * 0.9), Vector3(-5.7, 0.18, side * 1.45), Vector3(-5.2, 0.18, side * 2.0)]
		var side_arc: Array[Vector3] = [Vector3(-3.9, 0.18, side * 2.58), Vector3(-2.8, 0.18, side * 3.0), Vector3(-1.5, 0.18, side * 3.08), Vector3(-0.2, 0.18, side * 2.92)]
		var bow_arc: Array[Vector3] = [Vector3(3.8, 0.18, side * 1.6), Vector3(5.25, 0.18, side * 1.0), Vector3(5.82, 0.18, side * 0.2)]
		_add_wake_ribbon(parent, stern_arc, 0.19, wake_blue)
		_add_wake_ribbon(parent, stern_arc, 0.065, wake_foam)
		_add_wake_ribbon(parent, side_arc, 0.16, wake_blue)
		_add_wake_ribbon(parent, side_arc, 0.055, wake_foam)
		_add_wake_ribbon(parent, bow_arc, 0.17, wake_blue)
		_add_wake_ribbon(parent, bow_arc, 0.06, wake_foam)
	# Water nav lights and bow eye.
	_add_sphere(parent, Vector3(0.13, 0.1, 0.13), Vector3(4.75, 1.27, -1.25), _material(Color("#e83a37"), 0.2, 0.18), "PortNavigationLamp")
	_add_sphere(parent, Vector3(0.13, 0.1, 0.13), Vector3(4.75, 1.27, 1.25), _material(Color("#45d16a"), 0.2, 0.18), "StarboardNavigationLamp")

func _add_wake_ribbon(parent: Node3D, points: Array[Vector3], thickness: float, color: Color) -> void:
	if points.size() < 2:
		return
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in range(points.size() - 1):
		var a := points[i]
		var b := points[i + 1]
		var direction := Vector2(b.x - a.x, b.z - a.z)
		if direction.length_squared() < 0.0001:
			continue
		var perpendicular := direction.normalized().orthogonal() * thickness * 0.5
		var offset := Vector3(perpendicular.x, 0, perpendicular.y)
		var base := vertices.size()
		for vertex in [a + offset, a - offset, b - offset, b + offset]:
			vertices.append(vertex)
			normals.append(Vector3.UP)
		indices.append(base)
		indices.append(base + 1)
		indices.append(base + 2)
		indices.append(base)
		indices.append(base + 2)
		indices.append(base + 3)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _material(color, 0.0, 0.8, color.a))
	var instance := MeshInstance3D.new()
	instance.name = "FoamyBoatWake"
	instance.mesh = mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)

func _capture(viewport: SubViewport, vehicle_id: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	assert(image.get_width() == TEXTURE_SIZE.x and image.get_height() == TEXTURE_SIZE.y, "sprite must keep 768x432 size")
	var used := image.get_used_rect()
	assert(used.size.x > 300 and used.size.y > 150, "rendered sprite must contain visible 3D model pixels")
	var path := ProjectSettings.globalize_path("%s/%s.png" % [OUTPUT_DIR, vehicle_id])
	var error := image.save_png(path)
	assert(error == OK, "failed to save rendered sprite: %s" % path)
	print("SPRITE %s %dx%d visible_rect=%s" % [vehicle_id, image.get_width(), image.get_height(), used])
