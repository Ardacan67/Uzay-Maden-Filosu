extends SubViewport
const Assets := preload("res://scripts/assets.gd")

const MAPS := ["sun","mercury","venus","earth","mars","jupiter","saturn","uranus","neptune"]
const DIST := [0,141,196,252,310,397,496,577,651]
const RAD := [91,13,24,29,21,65,49,35,32]
const PHASE := [0.,2.96,.45,3.59,-1.12,2.88,.54,4.,-.36]
var bodies: Array[MeshInstance3D] = []
var eye: Camera3D

static func rings(parent: Node3D) -> void:
	for band in [[1.21,1.36,"726352"],[1.37,1.65,"c7af90"],[1.66,1.72,"ecd4ae"],[1.78,1.93,"998672"],[1.95,1.98,"cdb695"]]:
		var mesh := CylinderMesh.new()
		mesh.top_radius = band[0]
		mesh.bottom_radius = band[1]
		mesh.height = .003
		mesh.radial_segments = 128
		mesh.cap_top = false
		mesh.cap_bottom = false
		var mat := StandardMaterial3D.new()
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(band[2])
		mesh.material = mat
		var node := MeshInstance3D.new()
		node.mesh = mesh
		parent.add_child(node)

func _ready() -> void:
	size = Vector2i(1440,620)
	transparent_bg = true
	own_world_3d = true
	eye = Camera3D.new()
	add_child(eye)
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = 620
	eye.far = 5000
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("adc4ee")
	env.ambient_light_energy = .34
	eye.environment = env
	var light := OmniLight3D.new()
	light.omni_range = 1800
	light.omni_attenuation = 0
	light.light_energy = 1.42
	add_child(light)
	for i in MAPS.size():
		var node := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 1
		mesh.height = 2
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = Assets.texture_for("res://art/solar/%s.jpg"%MAPS[i])
		mat.roughness = 1
		if i == 0:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color(1.8,1.45,1.18)
		mesh.material = mat
		node.mesh = mesh
		node.scale = Vector3.ONE*RAD[i]
		add_child(node)
		bodies.append(node)
		if i == 6:
			rings(node)
	update_view(0)

func update_view(t: float) -> void:
	var angle := t*.026
	eye.position = Vector3(sin(angle),.38+.035*sin(t*.18),cos(angle))*2100
	eye.look_at(Vector3.ZERO)
	for i in bodies.size():
		var a: float = PHASE[i]+t*.046/(1+i*.7)
		bodies[i].position = Vector3(cos(a),0,sin(a))*DIST[i]
		bodies[i].rotation = Vector3(0,t*.09, -.19 if i==6 else .08)
