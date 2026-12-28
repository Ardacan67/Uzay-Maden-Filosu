extends "res://scripts/station.gd"

var livestock: Array[Node3D] = []

func oval(parent: Node3D, p: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radial_segments = 12
	sphere.rings = 6
	var obj := part(parent,sphere,p,color)
	obj.scale = dimensions
	return obj

func build(index: int) -> void:
	tier = index
	add_child(rotor)
	scale = Vector3.ONE * .085
	block(self,Vector3.UP*.06,Vector3(2,.16,1.55),STEEL)
	block(self,Vector3.UP*.15,Vector3(1.96,.05,1.51),DARK)
	for side in [-1,1]:
		block(self,Vector3(0,.13,side*.78),Vector3(1.78,.032,.02),Color(COLORS[index]),true)
	match index:
		0:
			for z in [-.4,.4]:
				block(self,Vector3(0,.38,z),Vector3(.13,.48,.12),WHITE)
				var panel := block(self,Vector3(0,.63,z),Vector3(1.94,.055,.75),WHITE)
				panel.rotation.x = .46
				for i in 8:
					for j in 3:
						block(panel,Vector3((i-3.5)*.235,.032,(j-1)*.235),Vector3(.224,.015,.225),Color("244da2"))
		3,4:
			greenhouse(index == 4)
		_:
			var tint := Color(COLORS[index])
			for i in 3:
				var x := (i-1)*.59
				var h := .55+.24*((index+i)%3)
				cylinder(self,Vector3(x,.18+h/2,0),.246,h,WHITE)
				oval(self,Vector3(x,h+.17,0),Vector3(.49,.29,.49),STEEL)
				for y in [.28,h+.08]:
					cylinder(self,Vector3(x,y,0),.255,.075,tint,true)
				block(self,Vector3(x,.34,.38),Vector3(.06,.32,.35),STEEL)
			block(self,Vector3(0,.28,.55),Vector3(1.63,.15,.12),ORANGE)
			if index == 2:
				for x in [-.78,.78]:
					cylinder(self,Vector3(x,.87,-.49),.12,1.44,STEEL)
					cylinder(self,Vector3(x,1.55,-.49),.127,.09,ORANGE)
			if index == 5:
				block(self,Vector3(0,.66,.43),Vector3(1.52,.59,.28),Color("228850"))
				for j in 8:
					block(self,Vector3((j-3.5)*.18,.66,.58),Vector3(.06,.48,.03),tint,true)

func greenhouse(farm: bool) -> void:
	var glass := block(self,Vector3(0,.58,0),Vector3(1.94,.82,1.48),Color("72e6ff25"))
	glass.mesh.material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [-.96,-.48,0,.48,.96]:
		block(self,Vector3(x,1,0),Vector3(.026,.035,1.51),WHITE)
		for z in [-.74,.74]:
			block(self,Vector3(x,.58,z),Vector3(.025,.83,.025),WHITE)
	for z in [-.74,.74]:
		block(self,Vector3(0,1,z),Vector3(1.96,.03,.03),Color("bafaff"),true)
	if farm:
		block(self,Vector3(0,.19,0),Vector3(1.88,.06,1.41),Color("aa8244"))
		for z in [-.6,0,.6]:
			block(self,Vector3(0,.37,z),Vector3(1.85,.04,.04),WHITE)
		for i in 4:
			var cow := Node3D.new()
			add_child(cow)
			livestock.append(cow)
			cow.position = Vector3(-.5+i%2,.22,-.31 if i<2 else .31)
			cow.rotation.y = PI if i%2 else 0.
			oval(cow,Vector3(0,.23,0),Vector3(.45,.25,.21),WHITE)
			oval(cow,Vector3(-.06,.25,0),Vector3(.18,.24,.22),DARK)
			oval(cow,Vector3(.22,.31,0),Vector3(.17,.19,.17),DARK)
			oval(cow,Vector3(.29,.276,0),Vector3(.1,.09,.14),Color("ecab91"))
			for side in [-1,1]:
				oval(cow,Vector3(.2,.37,.09*side),Vector3(.05,.05,.1),WHITE)
				for x in [-.13,.13]:
					block(cow,Vector3(x,.095,side*.06),Vector3(.046,.19,.046),DARK)
	else:
		for j in 4:
			var z := (j-1.5)*.34
			block(self,Vector3(0,.24,z),Vector3(1.84,.13,.28),Color("784329"))
			for i in 8:
				for side in [-1,1]:
					oval(self,Vector3((i-3.5)*.218,.423,z+side*.04),Vector3(.15,.32,.088),Color("89d647") if j%2 else Color("38b755")).rotation.x = side*.54

func animate(time: float) -> void:
	for i in livestock.size():
		livestock[i].position.x = -.5+i%2+.095*sin(time+i)
