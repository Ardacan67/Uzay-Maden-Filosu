extends Node3D

const STEEL := Color("536882")
const WHITE := Color("e5edf8")
const DARK := Color("1a273c")
const ORANGE := Color("ff9034")
const COLORS := ["4efbff","53ffc2","ffbc40","ff6c29","c595ff","ffe681",
	"569eff","ff8345","61ffff","ffcc55","ad87ff","ff61a4"]
var rotor := Node3D.new()
var beacon: MeshInstance3D
var beam: MeshInstance3D
var accent: Color
var kind: int
var tier: int
var materials := {}

func part(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, color: Color, lit := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var key := color.to_html() + str(lit)
	if not materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = .56
		if lit:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		materials[key] = mat
	mesh.material = materials[key]
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node

func block(parent: Node3D, at: Vector3, size: Vector3, color: Color, lit := false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return part(parent,mesh,at,color,lit)

func cylinder(parent: Node3D, at: Vector3, radius: float, height: float, color: Color, lit := false) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 12
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	return part(parent,mesh,at,color,lit)

func ring(parent: Node3D, at: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.outer_radius = radius
	mesh.inner_radius = radius-.11
	mesh.rings = 32
	mesh.ring_segments = 6
	return part(parent,mesh,at,color,true)

func build(index: int) -> void:
	tier = index
	kind = index % 6
	accent = Color(COLORS[index])
	scale = Vector3.ONE * .093
	cylinder(self,Vector3.ZERO,1.02,.19,DARK)
	cylinder(self,Vector3.UP*.115,.92,.1,STEEL)
	ring(self,Vector3.UP*.18,.93,accent)
	for side in [-1,1]:
		block(self,Vector3(side*.68,.26,0),Vector3(.26,.25,1.1),WHITE)
		for j in 3:
			block(self,Vector3(side*.68,.4,j*.33-.33),Vector3(.21,.05,.23),DARK)
	add_child(rotor)
	rotor.position.y = .48
	match kind:
		0, 3:
			for side in [-1,1]:
				cylinder(self, Vector3(side*.42,.68,0),.14,1.12,WHITE)
				cylinder(self, Vector3(side*.42,1.2,0),.16,.18,ORANGE)
			block(self,Vector3(0,1.36,0),Vector3(1.15,.2,.34),STEEL)
			beam = cylinder(self,Vector3(0,.77,0),.077,1.1,accent,true)
			cylinder(rotor,Vector3.ZERO,.34,.29,DARK)
			block(rotor,Vector3.ZERO,Vector3(.9,.14,.18),ORANGE)
			if kind == 3:
				for side in [-1,1]:
					cylinder(self,Vector3(.2,.72,side*.53),.23,1.1,STEEL)
					cylinder(self,Vector3(.2,1.3,side*.53),.19,.12,accent,true)
		1, 2:
			block(rotor,Vector3.ZERO,Vector3(.63,.49,1.24),WHITE)
			block(rotor,Vector3(0,.23,.29),Vector3(.51,.17,.42),DARK)
			for side in [-1,1]:
				block(rotor,Vector3(side*.56,0,0),Vector3(.56,.15,.55),STEEL)
				cylinder(rotor,Vector3(side*.74,0,0),.24,.34,ORANGE)
				cylinder(rotor,Vector3(side*.74,-.22,0),.15,.16,accent,true)
				if kind == 1:
					ring(rotor,Vector3(side*.74,.18,0),.33,accent)
		4, 5:
			cylinder(self,Vector3.UP*.58,.2,.96,WHITE)
			rotor.position.y = 1.12
			ring(rotor,Vector3.ZERO,.83,accent).rotation.x = 1.15
			ring(rotor,Vector3.ZERO,.66,WHITE).rotation.z = 1.3
			if kind == 5:
				ring(rotor,Vector3.ZERO,1.02,ORANGE)
			cylinder(rotor,Vector3.ZERO,.27,.48,accent,true)
	if tier >= 6:
		for side in [-1,1]:
			block(self,Vector3(side*1.05,.44,0),Vector3(.68,.09,1.18),Color("214989"))
			for j in 4:
				block(self,Vector3(side*1.05,.5,j*.36-.54),Vector3(.65,.035,.04),accent,true)
	beacon = cylinder(self,Vector3(0,.44,.73),.11,.25,accent,true)

func animate(time: float) -> void:
	var phase := time*3 + tier
	beacon.scale.y = 1.1 + .7*sin(phase*2)
	if beam:
		beam.scale.x = 1.2 + .75*sin(phase*5)
		beam.scale.z = beam.scale.x
	if kind in [1,2]:
		rotor.position.y = 1.05 + .37*sin(phase)
		rotor.rotation.y = phase*.4
	else:
		rotor.rotation.y = phase * (.62 if kind >= 4 else 1.7)
