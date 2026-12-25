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
		mat.roughness = .39
		mat.metallic = .37 if not lit else 0.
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
	mesh.radial_segments = 24
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	return part(parent,mesh,at,color,lit)

func ring(parent: Node3D, at: Vector3, radius: float, color: Color) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.outer_radius = radius
	mesh.inner_radius = radius-.043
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
	cylinder(self,Vector3.UP*.18,.91,.04,DARK)
	for j in 12:
		var a := j*TAU/12
		var rim := block(self,Vector3(cos(a),.13,sin(a))*.96,Vector3(.11,.12,.43),STEEL)
		rim.rotation.y = -a
		if j%3 == 0:
			block(self,rim.position+Vector3.UP*.07,Vector3(.075,.04,.075),accent,true)
	for k in 3:
		block(self,Vector3(.33*k-.33,.21,.66),Vector3(.31,.1,.21),STEEL)
		block(self,Vector3(.33*k-.33,.26,.72),Vector3(.23,.028,.025),accent,true)
	for side in [-1,1]:
		block(self,Vector3(side*.68,.26,0),Vector3(.26,.25,1.1),WHITE)
		for j in 3:
			block(self,Vector3(side*.68,.4,j*.33-.33),Vector3(.21,.05,.23),DARK)
	add_child(rotor)
	rotor.position.y = .48
	match kind:
		3:
			refinery()
		0:
			for side in [-1,1]:
				cylinder(self, Vector3(side*.42,.68,0),.14,1.12,WHITE)
				cylinder(self, Vector3(side*.42,1.2,0),.16,.18,ORANGE)
			block(self,Vector3(0,1.36,0),Vector3(1.15,.2,.34),STEEL)
			beam = cylinder(self,Vector3(0,.77,0),.077,1.1,accent,true)
			cylinder(rotor,Vector3.ZERO,.34,.29,DARK)
			block(rotor,Vector3.ZERO,Vector3(.9,.14,.18),ORANGE)
			for j in 5:
				for sign_x in [-1,1]:
					block(self,Vector3(sign_x*.42,.34+j*.19,.0),Vector3(.18,.035,.32),DARK)
				block(self,Vector3(0,.37+j*.19,-.1),Vector3(.92,.035,.04),STEEL).rotation.z = .2 if j%2 else -.2
		1, 2:
			if kind == 2:
				for j in 4:
					block(rotor,Vector3(0,.22,j*.23-.5),Vector3(.71,.18,.2),ORANGE)
				for sign_x in [-1,1]:
					block(rotor,Vector3(sign_x*.4,.28,-.43),Vector3(.07,.5,.35),WHITE).rotation.z = -.35*sign_x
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
			for j in 8:
				var a := j*PI/4
				var arm := block(rotor,Vector3(cos(a)*.54,0,sin(a)*.54),Vector3(.92,.055,.066),STEEL)
				arm.rotation.y = -a
				if kind == 5:
					block(rotor,arm.position*1.57,Vector3(.29,.12,.44),DARK).rotation.y = -a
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


func pipe(a: Vector3,b: Vector3,r: float,c: Color) -> void:
	var tube := cylinder(self,(a+b)/2,r,a.distance_to(b),c)
	tube.basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))

func refinery() -> void:
	# Fractionation columns, catwalks, feed pipes and an air-cooled furnace.
	var alloy := Color("c7c4b6")
	var brass := Color("dc9047")
	for i in 3:
		var h: float = [1.76,1.32,1.07][i]
		var base := Vector3(-.47+i*.45,.2,-.28)
		cylinder(self,base+Vector3.UP*h*.5,.162,h,alloy)
		for j in 5:
			var pos := base+Vector3.UP*(.14+j*(h-.25)/4)
			cylinder(self,pos,.177,.044,DARK)
			if j%2==0:
				cylinder(self,pos+Vector3.UP*.02,.216,.028,STEEL)
				ring(self,pos+Vector3.UP*.103,.215,brass)
		cylinder(self,base+Vector3.UP*(h+.04),.095,.12,DARK)
		cylinder(self,base+Vector3.UP*(h+.11),.061,.042,accent,true)
		var tip := base + Vector3.UP*(h+.22)
		pipe(base+Vector3.UP*h,tip,.042,alloy)
		pipe(tip,tip+Vector3.BACK*.3,.042,alloy)
		pipe(tip+Vector3.BACK*.3,base+Vector3.BACK*.3,.042,brass)
	for i in 2:
		var root := Vector3(-.38+i*.73,.2,.31)
		cylinder(self,root+Vector3.UP*.24,.26,.48,STEEL)
		cylinder(self,root+Vector3.UP*.47,.247,.075,alloy)
		for j in 3:
			cylinder(self,root+Vector3.UP*(.1+j*.12),.266,.024,brass)
		pipe(root+Vector3.UP*.57,Vector3(root.x,.77,-.14),.046,ORANGE)
	block(self,Vector3(0,.45,.37),Vector3(.3,.48,.36),DARK)
	for j in 4:
		block(self,Vector3(0,.3+j*.088,.563),Vector3(.234,.039,.035),accent,true)
	rotor.position = Vector3(.35,.75,.31)
	for i in 4:
		block(rotor,Vector3.ZERO,Vector3(.43,.029,.053),DARK).rotation.y = i*PI/4
