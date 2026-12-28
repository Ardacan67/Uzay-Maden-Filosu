extends Node3D

const Habitat := preload("res://scripts/habitat.gd")
const Assets := preload("res://scripts/assets.gd")
const PLOTS := [Vector3(-5,0,2),Vector3(-5,0,-2),Vector3(0,0,-2),
	Vector3(0,0,2),Vector3(5,0,2),Vector3(5,0,-2)]
var sites: Array[Node3D] = []
var target := Vector3(0,1,0)
var yaw := 0.
var pitch := .18
var eye := Camera3D.new()

func _ready() -> void:
	add_child(eye)
	eye.fov = 49
	var ground := PlaneMesh.new()
	ground.size = Vector2(130,130)
	ground.subdivide_width = 220
	ground.subdivide_depth = 220
	var arrays := ground.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var noise := FastNoiseLite.new()
	noise.frequency = .075
	for i in vertices.size():
		var p := vertices[i]
		var hills := smoothstep(11.,35.,p.length())
		vertices[i].y = -.06 + hills*(3+noise.get_noise_2d(p.x,p.z)*6)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var tool := SurfaceTool.new()
	tool.create_from_arrays(arrays,Mesh.PRIMITIVE_TRIANGLES)
	tool.generate_normals()
	var land := MeshInstance3D.new()
	land.mesh = tool.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = Assets.texture_for("res://art/lroc_color_2k.jpg")
	mat.uv1_scale = Vector3(3,6,1)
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
		rock.position = Vector3.BACK.rotated(Vector3.UP,rng.randf()*TAU)*rng.randf_range(8.8,18.)
		rock.scale = Vector3(1,.61,.81)*rng.randf_range(.19,1.6)
		rock.rotation.y = rng.randf()*TAU
		add_child(rock)
	for i in PLOTS.size():
		var site := Habitat.new()
		add_child(site)
		site.build(i)
		site.position = PLOTS[i]
		site.scale = Vector3.ONE*2.28
		sites.append(site)

func sync(count: int) -> void:
	for i in sites.size():
		sites[i].visible = i<count

func aim(zoom: float) -> void:
	eye.position = target + Vector3(0,sin(pitch),cos(pitch)).rotated(Vector3.UP,yaw)*maxf(3.85,21./zoom)
	eye.look_at(target)

func drag(delta: Vector2, zoom: float) -> void:
	yaw -= delta.x*.006
	pitch = clampf(pitch+delta.y*.005,.09,1.45)
	aim(zoom)
