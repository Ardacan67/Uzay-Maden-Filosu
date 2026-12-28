extends Node2D
const Assets := preload("res://scripts/assets.gd")

const CENTER := Vector2(460,458)
const RADIUS := 212.0
var glow: GradientTexture2D
const SystemView := preload("res://scripts/system.gd")
const WORLDS := ["moon","mercury","venus","mars","jupiter","saturn","uranus","neptune"]
var camera := Camera3D.new()
var surface := ShaderMaterial.new()
var band := Node3D.new()
var colony
var population := [0,0,0,0,0,0,0,0]

func set_population(levels: Array) -> void:
	population = levels.slice(0,6)+levels.slice(18,20)
	if colony and landed:
		colony.populate(population)

var landed := false
var sun := DirectionalLight3D.new()
var frame_size := Vector2(920,884)

func first_person() -> bool:
	return landed and colony != null and colony.walker.person != null

func resize_frame() -> void:
	frame_size = Vector2(1440 if first_person() else 920,884)+position*2
	world.size = Vector2i(frame_size*1.25)
	camera.size = frame_size.y/(RADIUS*zoom)

func land(value: bool) -> void:
	landed = value
	globe.visible = not value
	sun.shadow_enabled = value
	if value:
		if not colony:
			colony = preload("res://scripts/colony.gd").new()
			world.add_child(colony)
			colony.camera_changed.connect(resize_frame)
			colony.eye.environment = camera.environment
		colony.visible = true
		colony.sync(stations.size())
		colony.populate(population)
		colony.target = Vector3.UP*1.35
		colony.pitch = .047
		colony.tracking = false
		colony.yaw = 0.
		colony.eye.make_current()
	elif colony:
		colony.visible = false
		camera.make_current()
	set_zoom(1)

var zoom := 1.0
var planet := -1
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
	sky = Assets.texture_for("res://art/cosmos.jpg")
	resize_frame()
	world.transparent_bg = true
	world.own_world_3d = true
	world.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(world)

	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = frame_size.y/RADIUS
	camera.position.z = 4
	world.add_child(camera)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.TRANSPARENT
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a6caff")
	env.ambient_light_energy = .64
	camera.environment = env
	sun.directional_shadow_max_distance = 40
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

	surface.shader = preload("res://scripts/lunar.gdshader")

	surface.set_shader_parameter("relief",Assets.texture_for("res://art/elevation.png"))
	sphere.material = surface
	moon.mesh = sphere
	moon.rotation.y = PI
	globe.add_child(moon)
	globe.add_child(band)
	band.rotation.x = .34
	SystemView.rings(band)
	set_planet(0)

func set_planet(index: int) -> void:
	if planet == index:
		return
	if landed:
		land(false)
	planet = index
	band.visible = index == 5
	var path := "res://art/lroc_color_2k.jpg" if index == 0 else "res://art/solar/%s.jpg"%WORLDS[index]
	surface.set_shader_parameter("moon_map",Assets.texture_for(path))
	surface.set_shader_parameter("lunar",index == 0)
	set_zoom(1.0)

func set_zoom(value: float) -> void:
	zoom = clampf(value,.25 if landed else 1.,5)
	if zoom < 5:
		camera.position = Vector3(0,0,4)
	camera.size = frame_size.y/(RADIUS*zoom)
	if landed:
		colony.aim(zoom)
	queue_redraw()

func inspect_site(index: int) -> void:
	if landed:
		if index < 8:
			colony.tracking = index == 7
			colony.target = colony.PLOTS[index]+Vector3.UP
			if index == 7:
				colony.target = colony.crew[0].position+Vector3.UP
			colony.yaw = .28
			colony.pitch = .48
			set_zoom(1.55 if index == 3 else (2.1 if index==4 else 3.5))
			return
		land(false)
	if index >= stations.size():
		return
	focusing = false
	var normal := Vector3(-.34,.65,.68).normalized()
	var node := stations[index]
	var facing: Vector3 = globe.basis*node.position
	globe.basis = (Basis(Quaternion(facing,normal))*globe.basis).orthonormalized()
	camera.position = Vector3(normal.x*1.075,normal.y*1.075,4)
	set_zoom(5)

func contains(point: Vector2) -> bool:
	return Rect2(-position.x,100,920+2*position.x,675).has_point(point) and (landed or point.distance_to(CENTER-Vector2(camera.position.x,-camera.position.y)*RADIUS*zoom) <= RADIUS*zoom)

func set_sector(count: int) -> void:
	if landed:
		colony.sync(count)
		if count == 0:
			land(false)
	while stations.size() > count:
		stations.pop_back().queue_free()
	if count == 0:
		population.fill(0)
		globe.basis = Basis.IDENTITY
		focusing = false
	while stations.size() < count:
		var index := stations.size()
		var station := preload("res://scripts/habitat.gd").new() if index < 6 else Station.new()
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
		if zoom > 1.5:
			camera.position = Vector3(0,0,4)
		if facing.z < .38 or zoom > 1.5:
			focus = Basis(Quaternion(facing,Vector3.BACK if zoom > 1.5 else Vector3(-.36,.31,.88).normalized()))*globe.basis
			focusing = motion
			if not motion:
				globe.basis = focus

func drag(delta: Vector2) -> void:
	focusing = false
	if landed:
		colony.drag(delta,zoom)
		return
	var turn := Basis(Vector3.UP,delta.x/(RADIUS*zoom))*Basis(Vector3.RIGHT,delta.y/(RADIUS*zoom))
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
	if landed:
		colony.update_view(t,zoom)
	else:
		for station in stations:
			station.animate(t)
	flash = maxf(0,flash-delta*5)
	var shake := Vector2.from_angle(t*94)*flash*.012/zoom if motion else Vector2.ZERO
	camera.h_offset = shake.x
	camera.v_offset = shake.y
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

	var center := Vector2(720,458) if first_person() else CENTER
	draw_texture_rect(world.get_texture(),Rect2(center-frame_size/2,frame_size),false)
	if flash > 0:
		halo(hit,58,Color(1,.73,.32,flash))
	for s in sparks:
		draw_line(s[0],s[0]+s[1]*.04,Color(1,.72,.24,s[2]/.38),2.4)
