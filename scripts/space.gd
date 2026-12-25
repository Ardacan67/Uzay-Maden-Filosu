extends Node2D

const CENTER := Vector2(460,458)
const RADIUS := 212.0
var glow: GradientTexture2D
var sky: Texture2D
const Station := preload("res://scripts/station.gd")
var t := 0.0
var motion := true
var world := SubViewport.new()
var globe := Node3D.new()
var stations: Array[Node3D] = []
var sparks := []
var hit := Vector2.ZERO
var flash := 0.0
var focus := Basis.IDENTITY
var focusing := false

# A Git pull can add source textures before the editor builds the import cache.
func texture_for(path: String) -> Texture2D:
	if OS.has_feature("editor") and FileAccess.file_exists(path):
		var config := ConfigFile.new()
		var cached := ""
		if config.load(path + ".import") == OK:
			cached = config.get_value("remap","path","")
		if cached.is_empty() or not FileAccess.file_exists(cached):
			var image := Image.new()
			var bytes := FileAccess.get_file_as_bytes(path)
			var result := image.load_png_from_buffer(bytes) if path.ends_with(".png") else image.load_jpg_from_buffer(bytes)
			if result == OK:
				return ImageTexture.create_from_image(image)
	return load(path) as Texture2D

func _ready() -> void:
	glow = GradientTexture2D.new()
	glow.width = 256
	glow.height = 256
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(.5, .5)
	glow.fill_to = Vector2(1, .5)
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0, .24, .56, 1])
	glow.gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE * Color(1,1,1,.55),
		Color(1,1,1,.17), Color(1,1,1,0)])
	sky = texture_for("res://art/cosmos.jpg")
	world.size = Vector2i(840,840)
	world.transparent_bg = true
	world.own_world_3d = true
	world.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(world)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 560.0/RADIUS
	camera.position.z = 4
	world.add_child(camera)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.TRANSPARENT
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a6caff")
	env.ambient_light_energy = .64
	camera.environment = env
	var sun := DirectionalLight3D.new()
	world.add_child(sun)
	sun.look_at(Vector3(.77,-.52,-.54))
	sun.light_energy = 1.8
	world.add_child(globe)
	var moon := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1
	sphere.height = 2
	sphere.radial_segments = 128
	sphere.rings = 64
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://scripts/lunar.gdshader")
	surface.set_shader_parameter("moon_map",texture_for("res://art/lroc_color_2k.jpg"))
	surface.set_shader_parameter("relief",texture_for("res://art/elevation.png"))
	sphere.material = surface
	moon.mesh = sphere
	moon.rotation.y = PI
	globe.add_child(moon)

func set_sector(count: int) -> void:
	while stations.size() > count:
		stations.pop_back().queue_free()
	if count == 0:
		globe.basis = Basis.IDENTITY
		focusing = false
	while stations.size() < count:
		var index := stations.size()
		var station := Station.new()
		globe.add_child(station)
		# Stagger latitude and longitude so bases remain readable from orbit.
		var longitude := deg_to_rad(float([-31,26,2,63,-64,38,105,-110,145,-151,175,93][index]))
		var latitude := deg_to_rad(float([19,28,-23,-9,-20,-48,26,8,47,-41,-5,-55][index]))
		var normal := Vector3(sin(longitude)*cos(latitude),sin(latitude),cos(longitude)*cos(latitude))
		station.position = normal
		station.basis = Basis(Quaternion(Vector3.UP,normal))
		station.build(index)
		stations.append(station)
		var facing := globe.basis*normal
		if facing.z < .38:
			focus = Basis(Quaternion(facing,Vector3(-.36,.31,.88).normalized()))*globe.basis
			focusing = motion
			if not motion:
				globe.basis = focus

func drag(delta: Vector2) -> void:
	focusing = false
	var turn := Basis(Vector3.UP,delta.x/RADIUS)*Basis(Vector3.RIGHT,delta.y/RADIUS)
	globe.basis = (turn*globe.basis).orthonormalized()
	queue_redraw()

func impact(critical: bool, point: Vector2) -> void:
	hit = point
	flash = 1
	if motion:
		for i in (24 if critical else 10):
			sparks.append([point,Vector2.from_angle(randf()*TAU)*randf_range(50,210),.38])

func _process(delta: float) -> void:
	if motion:
		t += delta
	if not visible:
		return
	if focusing:
		globe.basis = globe.basis.slerp(focus,1.0-exp(-delta*6)).orthonormalized()
		if globe.basis.is_equal_approx(focus) or not motion:
			globe.basis = focus
			focusing = false
	for station in stations:
		station.animate(t)
	flash = maxf(0,flash-delta*5)
	for i in range(sparks.size()-1,-1,-1):
		sparks[i][2] -= delta
		sparks[i][0] += sparks[i][1]*delta
		if sparks[i][2] <= 0:
			sparks.remove_at(i)
	queue_redraw()

func halo(point: Vector2, radius: float, color: Color) -> void:
	draw_texture_rect(glow,Rect2(point-Vector2.ONE*radius,Vector2.ONE*radius*2),false,color)

func _draw() -> void:
	var pad := position
	var area := Rect2(-pad.x, 100-pad.y, 920+2*pad.x,800+2*pad.y)
	var k := maxf(area.size.x/sky.get_width(),area.size.y/sky.get_height())
	var src := area.size/k
	draw_texture_rect_region(sky,area,Rect2((sky.get_size()-src)/2,src))
	halo(CENTER,365,Color(.24,.46,.86,.45))
	var shake := Vector2.from_angle(t*94)*flash*3 if motion else Vector2.ZERO
	draw_texture_rect(world.get_texture(),Rect2(CENTER+shake-Vector2(280,280),Vector2(560,560)),false)
	if flash > 0:
		halo(hit,58,Color(1,.73,.32,flash))
	for s in sparks:
		draw_line(s[0],s[0]+s[1]*.04,Color(1,.72,.24,s[2]/.38),2.4)
