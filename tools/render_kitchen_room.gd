extends SceneTree
## Original local PBR still renderer. No external models/textures or game edits.
## godot --path . --rendering-method forward_plus --script tools/render_kitchen_room.gd
const OUT = "res://assets/backgrounds/kitchen_room.png"
const W = 4096
const H = 2458
var stage: Node3D
var vp: SubViewport
var rng = RandomNumberGenerator.new()
var oak: StandardMaterial3D
var stone: StandardMaterial3D
var steel: StandardMaterial3D
var black: StandardMaterial3D
var cream: StandardMaterial3D
var darkwood: StandardMaterial3D
var white: StandardMaterial3D

func _initialize():
	call_deferred("render_room")

func mat(c: Color, rough := 0.6, metal := 0.0) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

func texture_material(kind: String, tint: Color, scale_uv: Vector3) -> StandardMaterial3D:
	var image = Image.create(1024, 512, false, Image.FORMAT_RGB8)
	var noise = FastNoiseLite.new()
	noise.seed = 14879
	noise.frequency = 0.025
	noise.fractal_octaves = 4
	for y in range(512):
		for x in range(1024):
			var n = noise.get_noise_2d(x,y)
			var v: float
			if kind == "wood":
				var wave = y * 0.62 + sin(x * 0.008) * 2.3 + noise.get_noise_2d(x*.22,y*.6)*13.0
				v = 0.72 + n*.045 + sin(wave)*.018 + sin(wave*3.1)*.008 + sin(y*0.042 + x*.001)*.025
			else:
				v = .90 + n*.055 + noise.get_noise_2d(x*4,y*4)*.025
				var vein = abs(noise.get_noise_2d(x*.45,y*.8)+.12)
				v -= exp(-vein*90.0)*.09
			image.set_pixel(x,y,Color(v,v,v))
	var m = mat(tint)
	m.albedo_texture = ImageTexture.create_from_image(image)
	var normals=image.duplicate()
	normals.bump_map_to_normal_map(1.0)
	m.normal_enabled=true
	m.normal_texture=ImageTexture.create_from_image(normals)
	m.normal_scale=.30 if kind == "wood" else .18
	m.uv1_triplanar = true
	m.uv1_scale = scale_uv
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.roughness = .4 if kind == "wood" else .33
	return m

func mesh_node(mesh: Mesh, pos: Vector3, material: Material) -> MeshInstance3D:
	var o = MeshInstance3D.new()
	o.mesh = mesh
	o.material_override = material
	o.position = pos
	stage.add_child(o)
	return o

func box(pos: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh = BoxMesh.new()
	mesh.size = size
	return mesh_node(mesh,pos,material)

func cylinder(pos: Vector3, radius: float, height: float, material: Material, top := -1.0) -> MeshInstance3D:
	var mesh = CylinderMesh.new()
	mesh.top_radius = radius if top < 0 else top
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 48
	return mesh_node(mesh,pos,material)

func ball(pos: Vector3, size: Vector3, material: Material):
	var m = SphereMesh.new()
	m.height = 2.0
	m.radius = 1.0
	var node = mesh_node(m,pos,material)
	node.scale = size
	return node

func tube(points: Array, radius: float, material: Material):
	for i in range(points.size()-1):
		var a: Vector3 = points[i]
		var b: Vector3 = points[i+1]
		var node = cylinder((a+b)*.5,radius,a.distance_to(b),material)
		node.quaternion = Quaternion(Vector3.UP,(b-a).normalized())

func ring(pos: Vector3, outer: float, inner: float, material: Material):
	var mesh = TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 48
	mesh.ring_segments = 16
	return mesh_node(mesh,pos,material)

func slab(rect: Rect2, top: float, thick: float, material: Material, radius := .13):
	# Rounded rectangular prism, cap and smooth vertical bevel-like corner wall.
	var pts: Array[Vector2] = []
	for c in range(4):
		var center = rect.position + Vector2(radius if c==0 or c==3 else rect.size.x-radius, radius if c<2 else rect.size.y-radius)
		for j in range(9):
			var angle = -PI + c*PI/2 + j*PI/16
			pts.append(center+Vector2(cos(angle),sin(angle))*radius)
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center = rect.get_center()
	for i in range(pts.size()):
		var a = pts[i]
		var b = pts[(i+1)%pts.size()]
		for p in [Vector3(center.x,top,center.y),Vector3(a.x,top,a.y),Vector3(b.x,top,b.y)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
		var normal = Vector3(b.y-a.y,0,a.x-b.x).normalized()
		for p in [Vector3(a.x,top,a.y),Vector3(b.x,top,b.y),Vector3(a.x,top-thick,a.y),Vector3(b.x,top,b.y),Vector3(b.x,top-thick,b.y),Vector3(a.x,top-thick,a.y)]:
			st.set_normal(normal)
			st.add_vertex(p)
	mesh_node(st.commit(),Vector3.ZERO,material)

func chair(x: float,z: float,angle: float):
	var pivot = Node3D.new()
	stage.add_child(pivot)
	# Build in place then reparent with transform preserved as local coordinates.
	var before = stage.get_child_count()
	slab(Rect2(-1.05,-1.0,2.1,2.0),1.25,.25,oak,.22)
	for dx in [-.8,.8]:
		for dz in [-.75,.75]:
			box(Vector3(dx,.6,dz),Vector3(.16,1.2,.16),darkwood)
	box(Vector3(0,1.7,-.9),Vector3(2.05,.8,.18),oak)
	for i in range(stage.get_child_count()-1,before-1,-1):
		var child=stage.get_child(i)
		child.reparent(pivot,false)
	pivot.position=Vector3(x,0,z)
	pivot.rotation.y=angle

func plate(x: float,z: float,radius: float):
	cylinder(Vector3(x,2.86,z),radius,.08,white)
	ring(Vector3(x,2.92,z),radius,radius-.16,white)
	cylinder(Vector3(x,2.92,z),radius*.72,.025,mat(Color(.81,.8,.73),.32))

func cup(x: float,z: float):
	cylinder(Vector3(x,2.86,z),.58,.08,white)
	cylinder(Vector3(x,3.10,z),.35,.46,white,.40)
	cylinder(Vector3(x,3.335,z),.34,.014,mat(Color(.055,.024,.01),.15))
	ring(Vector3(x,3.35,z),.405,.345,white)
	var handle=ring(Vector3(x+.42,3.13,z),.25,.13,white)
	handle.rotation.x=PI/2

func breakfast():
	# Decorative zone above the start road, never on y=14.19..17.01.
	plate(15.1,11.9,.90)
	var bread=mat(Color(.68,.32,.085),.85)
	var crust=mat(Color(.88,.55,.18),.75)
	for i in range(8):
		var t = -.9+i*.25
		var b=ball(Vector3(15.1+t*.67,3.04,11.9+cos(t)*.32),Vector3(.21,.17,.33-sin(abs(t))*.10),bread if i%2==0 else crust)
		b.rotation.y=-t
	cup(18.5,11.8)
	var linen=texture_material("stone",Color(.48,.53,.42),Vector3(4,4,4))
	box(Vector3(20.3,2.84,21.1),Vector3(1.7,.035,1.1),linen).rotation.y=.22
	plate(19.8,21.0,.62)
	# Polished teaspoon beside coffee.
	tube([Vector3(19.2,2.89,11.3),Vector3(19.2,2.89,12.25)],.037,steel)
	ball(Vector3(19.2,2.90,11.2),Vector3(.12,.025,.21),steel)

func sink():
	# Exact outer rectangle: x44.10..53.85, z3.75..7.65.
	var lip=mat(Color(.65,.69,.70),.21,.88)
	var interior=mat(Color(.60,.64,.65),.25,.85)
	var dark=mat(Color(.12,.15,.16),.32,.82)
	# Genuine open basin: polished rolled perimeter, sloped steel walls, low floor.
	interior.cull_mode=BaseMaterial3D.CULL_DISABLED
	var outer=[Vector2(44.40,4.0),Vector2(51.05,4.0),Vector2(51.05,7.40),Vector2(44.40,7.40)]
	var inner=[Vector2(44.93,4.53),Vector2(50.52,4.53),Vector2(50.52,6.87),Vector2(44.93,6.87)]
	var shell=SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(4):
		var j=(i+1)%4
		for p in [Vector3(outer[i].x,3.18,outer[i].y),Vector3(inner[i].x,2.25,inner[i].y),Vector3(outer[j].x,3.18,outer[j].y),Vector3(outer[j].x,3.18,outer[j].y),Vector3(inner[i].x,2.25,inner[i].y),Vector3(inner[j].x,2.25,inner[j].y)]:
			shell.add_vertex(p)
		tube([Vector3(outer[i].x,3.21,outer[i].y),Vector3(outer[j].x,3.21,outer[j].y)],.075,lip)
	shell.generate_normals()
	mesh_node(shell.commit(),Vector3.ZERO,interior)
	slab(Rect2(44.93,4.53,5.59,2.34),2.25,.04,interior,.18)
	# Rolled outside flange and ribbed draining board.
	for r in [Rect2(44.10,3.75,9.75,.25),Rect2(44.10,7.40,9.75,.25),Rect2(44.10,4.0,.30,3.40),Rect2(51.05,4.0,2.80,3.40)]:
		slab(r,3.16,.11,lip,.05)
	for i in range(11):
		box(Vector3(52.4,3.23,4.2+i*.285),Vector3(2.15,.025,.038),interior)
	cylinder(Vector3(47.7,2.27,5.75),.26,.025,lip)
	for j in range(8):
		var a=j*TAU/8
		cylinder(Vector3(47.7+cos(a)*.15,2.29,5.75+sin(a)*.15),.035,.015,black)
	cylinder(Vector3(47.7,2.29,5.75),.045,.02,black)
	# Swept arched chrome mixer, with visible cast shadow on bowl.
	cylinder(Vector3(48.4,3.27,4.0),.19,.14,steel)
	var points=[]
	for j in range(17):
		var a=PI*j/16
		points.append(Vector3(48.4,3.3+sin(a)*1.5,4.0+(1-cos(a))*.5))
	tube(points,.095,steel)
	tube([Vector3(48.9,3.25,4.0),Vector3(49.2,3.55,4.0)],.065,steel)

func stove():
	# Exact collision rectangle x45..49.8, z15.75..19.95.
	slab(Rect2(45,15.75,4.8,4.2),3.19,.12,steel,.14)
	slab(Rect2(45.08,15.83,4.64,4.04),3.22,.07,black,.12)
	var castiron=mat(Color(.095,.105,.11),.65,.6)
	for x in [46.2,48.55]:
		for z in [16.95,18.75]:
			cylinder(Vector3(x,3.26,z),.64,.045,steel)
			cylinder(Vector3(x,3.30,z),.47,.05,black)
			ring(Vector3(x,3.35,z),.49,.43,steel)
			for j in range(4):
				var a=j*PI/2
				var o=box(Vector3(x+cos(a)*.40,3.39,z+sin(a)*.40),Vector3(.65,.10,.085),castiron)
				o.rotation.y=-a
	for i in range(4):
		cylinder(Vector3(45.7+i*.95,3.34,19.65),.14,.14,steel)
		box(Vector3(45.7+i*.95,3.42,19.65),Vector3(.035,.015,.15),black)

func render_room():
	rng.seed=123456
	vp=SubViewport.new()
	vp.size=Vector2i(W,H)
	vp.transparent_bg=false
	vp.msaa_3d=Viewport.MSAA_4X
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	stage=Node3D.new()
	vp.add_child(stage)
	var world=World3D.new()
	vp.world_3d=world
	var env=WorldEnvironment.new()
	var environment=Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color(.42,.42,.38)
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color(.88,.91,1.0)
	environment.ambient_light_energy=.55
	environment.reflected_light_source=2 # ReflectionSource.SKY
	var sky=Sky.new()
	var sky_mat=ProceduralSkyMaterial.new()
	sky_mat.sky_top_color=Color(.58,.68,.78)
	sky_mat.sky_horizon_color=Color(.92,.9,.81)
	sky_mat.ground_bottom_color=Color(.28,.22,.15)
	sky_mat.ground_horizon_color=Color(.65,.62,.55)
	sky.sky_material=sky_mat
	environment.sky=sky
	environment.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	environment.tonemap_exposure=1.05
	environment.ssao_enabled=true
	environment.ssao_radius=1.2
	environment.ssao_intensity=1.4
	environment.ssao_detail=1.0
	env.environment=environment
	stage.add_child(env)
	var light=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-58,-32,0)
	light.light_color=Color(1.0,.91,.77)
	light.light_energy=.75
	light.light_angular_distance=4.0
	light.shadow_enabled=true
	light.directional_shadow_max_distance=110
	light.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	light.shadow_bias=.015
	light.shadow_normal_bias=.5
	stage.add_child(light)
	var camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect=Camera3D.KEEP_WIDTH
	camera.size=60.0
	camera.position=Vector3(30,60,18)
	camera.rotation.x=-PI/2
	camera.far=150
	stage.add_child(camera)
	camera.make_current()
	oak=texture_material("wood",Color(.77,.57,.34),Vector3(.12,.12,.95))
	stone=texture_material("stone",Color(.92,.86,.72),Vector3(.20,.20,.20))
	steel=mat(Color(.65,.69,.71),.20,.9)
	black=mat(Color(.028,.033,.036),.20,.45)
	cream=mat(Color(.72,.72,.61),.46)
	darkwood=mat(Color(.21,.13,.075),.5)
	white=mat(Color(.92,.90,.82),.24)
	# Large stoneware floor with actual bevel gaps, not a flat drawn checkerboard.
	box(Vector3(30,-.18,18),Vector3(60,.30,36),mat(Color(.29,.29,.26)))
	var floor_materials=[]
	for i in range(8):
		floor_materials.append(texture_material("stone",Color(.62+i*.011,.59+i*.010,.52+i*.009),Vector3(.5,.5,.5)))
	for row in range(12):
		for col in range(20):
			box(Vector3(col*3+1.5,-.005,row*3+1.5),Vector3(2.965,.11,2.965),floor_materials[rng.randi_range(0,7)])
	# Perimeter wall, baseboards and believable cabinet run at outer room edge.
	var wall=mat(Color(.80,.79,.69),.9)
	box(Vector3(30,1.8,.18),Vector3(60,3.6,.36),wall)
	box(Vector3(59.82,1.8,18),Vector3(.36,3.6,36),wall)
	box(Vector3(.18,.30,18),Vector3(.30,.60,36),white)
	box(Vector3(30,.30,35.8),Vector3(60,.6,.30),white)
	# Table is exactly Rect2(2.10,9.75,28.50,22.50).
	slab(Rect2(2.1,9.75,28.5,22.5),2.72,.38,darkwood,.26)
	for i in range(25):
		var plank_mat=oak.duplicate()
		plank_mat.albedo_color=Color(.75+rng.randf_range(-.035,.035),.55+rng.randf_range(-.025,.025),.33+rng.randf_range(-.02,.02))
		plank_mat.uv1_offset=Vector3(rng.randf()*3,0,rng.randf()*3)
		slab(Rect2(2.11,9.76+i*.8992,28.48,.8912),2.80,.14,plank_mat,.04)
	# Tiny joinery pegs, edge band and legs ground the timber volume.
	for x in [2.4,30.3]:
		for z in [10.2,31.8]:
			box(Vector3(x,1.20,z),Vector3(.6,2.4,.6),darkwood)
	for z in [10.1,31.9]:
		for x in [2.6,30.1]:
			cylinder(Vector3(x,2.805,z),.055,.012,darkwood)
	# Counter carcass and doors are all inside its exact support footprint.
	box(Vector3(46.725,1.05,17.4),Vector3(21.3,2.1,29.9),cream)
	box(Vector3(46.725,.23,17.4),Vector3(20.8,.46,29.5),black)
	for i in range(10):
		var z=3.85+i*2.83
		box(Vector3(57.34,2.88,z),Vector3(.36,.20,2.69),mat(Color(.52,.56,.48),.55))
		box(Vector3(57.34,3.01,z),Vector3(.12,.09,.75),steel)
	# Cut the worktop around the actual sink opening, rather than painting a bowl.
	for r in [Rect2(36,2.4,21.45,1.35),Rect2(36,7.65,21.45,24.75),Rect2(36,3.75,8.10,3.90),Rect2(53.85,3.75,3.60,3.90)]:
		slab(r,3.10,.26,stone,.015)
	# Back splash, shallow outer trim and cabinet handles, outside landing lines.
	box(Vector3(56.95,3.28,17.4),Vector3(.16,.3,29.9),stone)
	box(Vector3(46.725,3.28,2.63),Vector3(20.9,.3,.16),stone)
	for z in range(4,32,3):
		box(Vector3(56.3,3.15,z),Vector3(.12,.08,.8),steel)
	# Two full wooden crossings, precise agreed rectangles.
	for rect in [Rect2(29.25,13.50,8.25,3.30),Rect2(29.25,25.95,8.25,3.30)]:
		slab(rect,2.83,.18,darkwood,.08)
		for j in range(4):
			slab(Rect2(rect.position+Vector2(.01,j*.825+.015),Vector2(8.23,.795)),2.91,.13,oak,.035)
		for dx in [.22,8.03]:
			for dz in [.20,3.10]:
				cylinder(Vector3(rect.position.x+dx,2.92,rect.position.y+dz),.045,.015,steel)
	# Chairs only in floor voids, not over the playable tabletop.
	for x in [7.0,16.0,25.0]:
		chair(x,7.9,0)
		chair(x,34.0,PI)
	sink()
	stove()
	breakfast()
	# Small herb pot in far right worktop corner; never in route lanes.
	var terracotta=mat(Color(.43,.21,.115),.9)
	cylinder(Vector3(55.8,3.45,30.7),.55,.65,terracotta,.70)
	cylinder(Vector3(55.8,3.79,30.7),.61,.03,darkwood)
	var leaves=mat(Color(.16,.27,.09),.82)
	for i in range(18):
		var a=rng.randf()*TAU
		var r=rng.randf()*.55
		var leaf=ball(Vector3(55.8+cos(a)*r,3.95+rng.randf()*.6,30.7+sin(a)*r),Vector3(.11,.20,.30),leaves)
		leaf.rotation.y=a
	for i in range(32):
		await process_frame
	await RenderingServer.frame_post_draw
	var image=vp.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/backgrounds"))
	var error=image.save_png(OUT)
	if error != OK or image.get_width()!=W or image.get_height()!=H:
		push_error("Kitchen render failed: %s"%error)
		quit(1)
	else:
		print("KITCHEN_RENDER_OK ",ProjectSettings.globalize_path(OUT)," ",image.get_width(),"x",image.get_height())
		quit(0)
