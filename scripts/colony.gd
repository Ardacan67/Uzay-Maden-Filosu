extends Node3D

const Habitat := preload("res://scripts/habitat.gd")
const Assets := preload("res://scripts/assets.gd")
const PLOTS := [Vector3(-5,0,2),Vector3(-5,0,-2),Vector3(0,0,-2),
	Vector3(0,0,2),Vector3(5,0,2),Vector3(5,0,-2),Vector3(-3,0,6.4),Vector3(1,0,6.4)]
var sites: Array[Node3D] = []
var target := Vector3(0,1,0)
var yaw := 0.
var pitch := .18
var eye := Camera3D.new()

func _ready() -> void:
	add_child(eye)
	eye.fov = 49
	var ground := PlaneMesh.new()
	ground.size = Vector2(230,230)
	ground.subdivide_width = 220
	ground.subdivide_depth = 220
	var arrays := ground.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var noise := FastNoiseLite.new()
	noise.frequency = .075
	for i in vertices.size():
		var p := vertices[i]
		var hills := smoothstep(42.,74.,p.length())
		vertices[i].y = -.06 + hills*(5+noise.get_noise_2d(p.x,p.z)*10)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var tool := SurfaceTool.new()
	tool.create_from_arrays(arrays,Mesh.PRIMITIVE_TRIANGLES)
	tool.generate_normals()
	var land := MeshInstance3D.new()
	land.mesh = tool.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = Assets.texture_for("res://art/lroc_color_2k.jpg")
	mat.uv1_scale = Vector3(6,12,1)
	mat.albedo_color = Color("a5a5ac")
	land.material_override = mat
	add_child(land)
	var earth := MeshInstance3D.new()
	earth.mesh = SphereMesh.new()
	earth.scale = Vector3.ONE*7
	earth.position = Vector3(18,9,-45)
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
		rock.position = Vector3.BACK.rotated(Vector3.UP,rng.randf()*TAU)*rng.randf_range(38.,53.)
		rock.scale = Vector3(1,.61,.81)*rng.randf_range(.19,1.6)
		rock.rotation.y = rng.randf()*TAU
		add_child(rock)
	for i in PLOTS.size():
		var site := Habitat.new()
		add_child(site)
		site.build(i)
		site.position = PLOTS[i]
		site.scale = Vector3.ONE*(1.55 if i==7 else 2.28)
		sites.append(site)

func sync(count: int) -> void:
	for i in 6:
		sites[i].visible = i<count

func aim(zoom: float) -> void:
	eye.position = target + Vector3(0,sin(pitch),cos(pitch)).rotated(Vector3.UP,yaw)*maxf(3.85,25./zoom)
	eye.look_at(target)

func drag(delta: Vector2, zoom: float) -> void:
	yaw -= delta.x*.006
	pitch = clampf(pitch+delta.y*.005,.09,1.45)
	aim(zoom)

var crew: Array[Node3D] = []
var quarters: Array[Node3D] = []

func populate(homes: int, population: int) -> void:
	# Instance a representative group to bound draw calls on large saves.
	for kind in [6,7]:
		var group := quarters if kind == 6 else crew
		var capacity := mini(4,homes) if kind == 6 else mini(12,population)
		var prototype := sites[kind]
		prototype.visible = capacity > 0
		if group.is_empty():
			group.append(prototype)
		while group.size() < capacity:
			var copy := Habitat.new()
			copy.build(kind)
			copy.scale = prototype.scale
			copy.phase = group.size()*.47
			copy.rotation.y = sin(group.size()*2.1)*.45
			add_child(copy)
			var n := group.size()
			copy.position = PLOTS[kind] + (Vector3(-5*n,0,0) if kind == 6 else Vector3(n%4*1.55,0,floori(n/4.)*1.65))
			group.append(copy)
		for i in group.size():
			group[i].visible = i < capacity

func navigate(delta: float, zoom: float) -> void:
	var direction := Vector3(
		int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),
		int(Input.is_key_pressed(KEY_E))-int(Input.is_key_pressed(KEY_Q)),
		int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	if direction == Vector3.ZERO:
		return
	target += direction.normalized().rotated(Vector3.UP,yaw)*delta*12/sqrt(zoom)
	target.y = clampf(target.y,.15,16)
	var flat := Vector2(target.x,target.z).limit_length(28)
	target.x = flat.x
	target.z = flat.y
	aim(zoom)
