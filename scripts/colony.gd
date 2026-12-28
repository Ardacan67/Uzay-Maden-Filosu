extends Node3D

const Habitat := preload("res://scripts/habitat.gd")
const Assets := preload("res://scripts/assets.gd")
const PLOTS := [Vector3(-7,0,0),Vector3(0,0,-9),Vector3(-7,0,-19),
	Vector3(7,0,0),Vector3(7,0,9),Vector3(7,0,-9),Vector3(-6,0,9),Vector3(0,0,4)]
const LIMITS := [15,4,4,3,6,4,25,48]
var districts := [[],[],[],[],[],[],[],[]]
var earth := MeshInstance3D.new()
var sites: Array[Node3D] = []
var target := Vector3(0,1,0)
var yaw := 0.
var pitch := .18
var walker := preload("res://scripts/walker.gd").new()
var eye := Camera3D.new()

func _ready() -> void:
	add_child(eye)
	add_child(walker)
	eye.make_current()
	eye.fov = 49
	var ground := PlaneMesh.new()
	ground.size = Vector2(520,520)
	ground.subdivide_width = 220
	ground.subdivide_depth = 220
	var arrays := ground.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var noise := FastNoiseLite.new()
	noise.frequency = .075
	for i in vertices.size():
		var p := vertices[i]
		var hills := smoothstep(102.,158.,p.length())
		vertices[i].y = -.06 + hills*(4+noise.get_noise_2d(p.x,p.z)*7)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var tool := SurfaceTool.new()
	tool.create_from_arrays(arrays,Mesh.PRIMITIVE_TRIANGLES)
	tool.generate_normals()
	var land := MeshInstance3D.new()
	land.mesh = tool.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = Assets.texture_for("res://art/lroc_color_2k.jpg")
	mat.uv1_scale = Vector3(12,24,1)
	mat.albedo_color = Color("a5a5ac")
	land.material_override = mat
	add_child(land)
	earth.mesh = SphereMesh.new()
	earth.scale = Vector3.ONE*52
	earth.rotation.y = 1.55
	earth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var blue := StandardMaterial3D.new()
	blue.albedo_texture = Assets.texture_for("res://art/solar/earth.jpg")
	earth.material_override = blue
	add_child(earth)
	var rng := RandomNumberGenerator.new()
	rng.seed = 87
	for i in 150:
		var rock := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radial_segments = 6
		mesh.rings = 3
		rock.mesh = mesh
		rock.material_override = mat
		rock.position = Vector3.BACK.rotated(Vector3.UP,rng.randf()*TAU)*rng.randf_range(96.,124.)
		rock.scale = Vector3(1,.61,.81)*rng.randf_range(.19,1.6)
		rock.rotation.y = rng.randf()*TAU
		add_child(rock)
	for i in PLOTS.size():
		var site := Habitat.new()
		add_child(site)
		site.build(i)
		site.position = PLOTS[i]
		site.scale = Vector3.ONE*[2.28,2.28,2.28,4.,4.,2.28,2.28,1.55][i]
		districts[i].append(site)
		sites.append(site)

func sync(count: int) -> void:
	for i in 6:
		sites[i].visible = i<count

func aim(zoom: float) -> void:
	eye.position = target + Vector3(0,sin(pitch),cos(pitch)).rotated(Vector3.UP,yaw)*maxf(3.85,25./zoom)
	eye.look_at(target)
	# Distant sky object with no parallax or terrain intersection.
	earth.position = eye.position + Vector3(-.305,.163,-1)*600

func drag(delta: Vector2, zoom: float) -> void:
	yaw -= delta.x*.006
	pitch = clampf(pitch+delta.y*.005,.04,1.45)
	aim(zoom)

var crew: Array:
	get: return districts[7]

func plot(kind: int, n: int) -> Vector3:
	var origin: Vector3 = PLOTS[kind]
	match kind:
		0: return origin + Vector3(-6*(n%5),0,-6*floori(n/5.))
		1,2,5: return origin + Vector3(0,0,-6*n)
		3,4: return origin + Vector3(11*(n%3),0,8*floori(n/3.))
		6: return origin + Vector3(-6*(n%5),0,6*floori(n/5.))
	return origin

func populate(levels: Array) -> void:
	for kind in 8:
		var group: Array = districts[kind]
		var capacity := mini(LIMITS[kind],levels[kind])
		while group.size() < capacity:
			var copy := Habitat.new()
			copy.build(kind)
			copy.scale = sites[kind].scale
			copy.phase = group.size()*.47
			copy.position = plot(kind,group.size())
			add_child(copy)
			group.append(copy)
		for i in group.size():
			group[i].visible = i < capacity

# Pedestrians use the open lanes along the farms, homes and power rows.
func route(i: int, distance: float) -> Vector3:
	var side := 1 if i%2==0 else -1
	var lane := .42 if i%4<2 else -.42
	var z := 4.25+lane
	var end := 38. if side<0 else 22.
	var width := 36.
	var depth := end-z
	var d := fposmod(distance,2*(width+depth))
	var x := clampf(d,0,width)-clampf(d-width-depth,0,width)
	var offset := clampf(d-width,0,depth)-clampf(d-2*width-depth,0,depth)
	return Vector3(side*(x+.72),-.055,z+offset)

var tracking := false

func update_view(time: float, zoom: float) -> void:
	for farm in districts[4]:
		if farm.visible:
			farm.animate(time)
	for i in crew.size():
		var person: Node3D = crew[i]
		if not person.visible:
			continue
		var d := time*1.12+i*9.41
		person.position = route(i,d)
		var heading := route(i,d+.36)-route(i,d-.36)
		person.rotation.y = atan2(heading.x,heading.z)
		person.walk(time)
	if tracking:
		target = crew[0].position+Vector3.UP
		aim(zoom)

func board(pixel: Vector2) -> bool:
	var best := INF
	var selected: Node3D
	for actor in crew:
		if not actor.visible or eye.is_position_behind(actor.position):
			continue
		var foot := eye.unproject_position(actor.position)
		var helmet := eye.unproject_position(actor.position+Vector3.UP*1.68)
		var nearest := Geometry2D.get_closest_point_to_segment(pixel,foot,helmet)
		var radius := maxf(10.,foot.distance_to(helmet)*.2)
		var distance := eye.position.distance_to(actor.position)
		if nearest.distance_to(pixel) <= radius and distance < best:
			best = distance
			selected = actor
	if not selected:
		return false
	tracking = false
	walker.enter(selected)
	return true

func disembark(zoom: float) -> void:
	walker.leave()
	eye.make_current()
	aim(zoom)

func navigate(delta: float, zoom: float) -> void:
	var direction := Vector3(
		int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),
		int(Input.is_key_pressed(KEY_E))-int(Input.is_key_pressed(KEY_Q)),
		int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	if walker.person:
		direction.y = 0.
		walker.advance(delta,direction,Input.is_key_pressed(KEY_SHIFT),districts)
		earth.position = walker.view.global_position + Vector3(-.305,.163,-1)*600
		return
	if direction == Vector3.ZERO:
		return
	tracking = false
	target += direction.normalized().rotated(Vector3.UP,yaw)*delta*12/sqrt(zoom)
	target.y = clampf(target.y,.15,16)
	var flat := Vector2(target.x,target.z).limit_length(76)
	target.x = flat.x
	target.z = flat.y
	aim(zoom)
