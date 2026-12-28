extends Node3D

signal camera_changed

const Habitat := preload("res://scripts/habitat.gd")
const Assets := preload("res://scripts/assets.gd")
const PLOTS := [Vector3(-7,0,0),Vector3(0,0,-9),Vector3(-7,0,-19),
	Vector3(9,0,0),Vector3(7,0,10),Vector3(7,0,-9),Vector3(-6,0,10),Vector3(0,0,4)]
const LIMITS := [15,4,4,3,6,4,25,48]
var districts := [[],[],[],[],[],[],[],[]]
var dome := MeshInstance3D.new()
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
	var sphere := SphereMesh.new()
	sphere.radius = 1350
	sphere.height = 2700
	sphere.flip_faces = true
	dome.mesh = sphere
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sky := StandardMaterial3D.new()
	sky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky.albedo_texture = Assets.texture_for("res://art/cosmos.jpg")
	sky.uv1_triplanar = true
	sky.uv1_scale = Vector3.ONE/1960.
	sky.uv1_offset = Vector3(.5,.5,.5)
	dome.material_override = sky
	add_child(dome)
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
		site.scale = Vector3.ONE*[2.28,2.28,2.28,5.8,4.,2.28,2.95,1.55][i]
		if i==6:
			site.rotation.y = -.785
		districts[i].append(site)
		sites.append(site)

func sync(count: int) -> void:
	for i in 6:
		sites[i].visible = i<count

func aim(zoom: float) -> void:
	eye.position = target + Vector3(0,sin(pitch),cos(pitch)).rotated(Vector3.UP,yaw)*maxf(3.85,25./zoom)
	eye.look_at(target)
	# Distant sky object with no parallax or terrain intersection.
	dome.position = eye.position
	earth.position = eye.position + Vector3(-.305,.163,-1)*600

func drag(delta: Vector2, zoom: float) -> void:
	yaw -= delta.x*.006
	pitch = clampf(pitch+delta.y*.005,.04,1.45)
	aim(zoom)

var crew: Array:
	get: return districts[7]

# Each courtyard has its own orientation and an open pedestrian centre.
const COURTS := [Vector3(-14,0,18),Vector3(-44,0,19),Vector3(-28,0,46)]

func plot(kind: int, n: int) -> Vector3:
	var origin: Vector3 = PLOTS[kind]
	match kind:
		0: return origin + Vector3(-6*(n%5),0,-6*floori(n/5.))
		1,2,5: return origin + Vector3(0,0,-6*n)
		3: return origin + Vector3(14*n,0,0)
		4: return origin + Vector3(11*(n%3),0,8*floori(n/3.))
		6:
			var court := mini(n/8,2)
			var angle := -.785+(n-8*court)*TAU/(9 if court==2 else 8)+court*.38
			return COURTS[court]+Vector3(cos(angle),0,sin(angle))*(11.25+.55*sin(n*4.))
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
			if kind == 6:
				var facing: Vector3 = COURTS[mini(group.size()/8,2)]-copy.position
				copy.rotation.y = atan2(facing.x,facing.z)+.25*sin(group.size()*13.1)
			elif kind in [1,2,5]:
				copy.rotation.y = .18*sin(group.size()+kind)
				copy.position.x += .58*cos(group.size()+kind)
			add_child(copy)
			group.append(copy)
		for i in group.size():
			group[i].visible = i < capacity

	rebuild_paths()

# Half-metre grid rebuilt only when the visible settlement changes.
var paths := AStarGrid2D.new()
var plans := []
var layout_key := []
var last_time := -1.
var tracking := false

func rebuild_paths() -> void:
	var counts := []
	for group in districts:
		counts.append(group.filter(func(site): return site.visible).size())
	if counts == layout_key:
		return
	layout_key = counts
	paths.region = Rect2i(-132,-92,250,232)
	paths.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	paths.update()
	paths.fill_solid_region(paths.region,false)
	for i in 7:
		var clearance := walker.footprint(i)+Vector2(.24,.24)
		for site in districts[i]:
			if not site.visible:
				continue
			var center := Vector2(site.position.x,site.position.z)
			var start := Vector2i(((center-clearance)*2).ceil())
			var end := Vector2i(((center+clearance)*2).floor())
			paths.fill_solid_region(Rect2i(start,end-start+Vector2i.ONE),true)
	for i in crew.size():
		var rng := RandomNumberGenerator.new()
		rng.seed = 7381+i*1831
		if i>=plans.size():
			plans.append({"rng":rng,"go_home":false,"wait":0.,"speed":rng.randf_range(.94,1.67),"route":[],"focus":Vector3.ZERO})
			crew[i].position = Vector3(i%2,-.055,5.)
			if i>0:
				var spawn := Vector2i(rng.randi_range(-74,74),rng.randi_range(-12,52))
				crew[i].position = ground_point(nearest_free(Vector2(spawn)))
		plans[i].route.clear()

func ground_point(cell: Vector2i) -> Vector3:
	return Vector3(cell.x*.5,-.055,cell.y*.5)

func departure(i: int, plan: Dictionary) -> void:
	var rng: RandomNumberGenerator = plan.rng
	var kind: int = 6 if plan.go_home else [4,3,0,5,1,2][rng.randi_range(0,5)]
	if i==0 and plan.focus==Vector3.ZERO:
		kind = 4
	if layout_key[kind] == 0:
		return
	var n := i%int(layout_key[kind]) if kind==6 else rng.randi_range(0,layout_key[kind]-1)
	var building: Node3D = districts[kind][n]
	plan.focus = building.position
	var half := walker.footprint(kind)
	var approach := Vector3(rng.randf_range(-half.x*.72,half.x*.72),0,half.y+.75)
	if kind==4:
		approach.z *= -1
	if kind==6:
		approach = building.basis.z.normalized()*4.
	var dest: Vector3 = plan.focus+approach
	var pos: Vector3 = crew[i].position
	var start := nearest_free(Vector2(pos.x,pos.z)*2)
	var goal := nearest_free(Vector2(dest.x,dest.z)*2)
	var cells := paths.get_id_path(start,goal)
	for j in range(cells.size()-1,0,-1):
		if j==cells.size()-1 or cells[j]-cells[j-1] != cells[j+1]-cells[j]:
			plan.route.append(ground_point(cells[j]))
	plan.go_home = not plan.go_home

func update_view(time: float, zoom: float) -> void:
	var dt := clampf(time-last_time,0.,1.) if last_time>=0 else 0.
	last_time = time
	for farm in districts[4]:
		if farm.visible:
			farm.animate(time)
	for i in crew.size():
		var person: Node3D = crew[i]
		if not person.visible or i>=plans.size():
			continue
		var plan: Dictionary = plans[i]
		if plan.wait<=0 and plan.route.is_empty():
			departure(i,plan)
		var moving: bool = not plan.route.is_empty()
		var goal: Vector3 = plan.route.back() if moving else plan.focus
		var heading := goal-person.position
		person.rotation.y = lerp_angle(person.rotation.y,atan2(heading.x,heading.z),minf(1,dt*8))
		if moving:
			person.position = person.position.move_toward(goal,dt*plan.speed)
			person.walk(time)
			if person.position.is_equal_approx(goal):
				plan.route.pop_back()
				if plan.route.is_empty():
					plan.wait = plan.rng.randf_range(1.,2.) if plan.go_home else plan.rng.randf_range(2.,6.)
		else:
			plan.wait -= dt
			person.rest(time)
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
	camera_changed.emit()
	return true

func disembark(zoom: float) -> void:
	var index := crew.find(walker.person)
	if index>=0 and index<plans.size():
		walker.person.position = ground_point(nearest_free(Vector2(walker.position.x,walker.position.z)*2))
		plans[index].route.clear()
		plans[index].wait = 0.
	walker.leave()
	camera_changed.emit()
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
		dome.position = walker.view.global_position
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

func nearest_free(point: Vector2) -> Vector2i:
	var center := Vector2i(point.round())
	for radius in 24:
		for x in range(-radius,radius+1):
			for y in range(-radius,radius+1):
				var cell := center+Vector2i(x,y)
				if paths.is_in_boundsv(cell) and not paths.is_point_solid(cell):
					return cell
	return Vector2i(0,10)
