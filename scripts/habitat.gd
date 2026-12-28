extends "res://scripts/station.gd"

const COW_PATH := "res://art/sapi.glb"
static var models := {}
var phase := 0.
var players: Array[AnimationPlayer] = []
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
	if index in [3,4]:
		greenhouse(index == 4)
		return
	if index == 7:
		astronaut()
		return
	block(self,Vector3.UP*.06,Vector3(2,.16,1.55),STEEL)
	block(self,Vector3.UP*.15,Vector3(1.96,.05,1.51),DARK)
	for side in [-1,1]:
		block(self,Vector3(0,.13,side*.78),Vector3(1.78,.032,.02),Color(COLORS[index]),true)
	match index:
		6:
			quarters()
		0:
			for z in [-.4,.4]:
				block(self,Vector3(0,.38,z),Vector3(.13,.48,.12),WHITE)
				var panel := module("Mat_1",Vector3(0,.63,z),Vector3(.00445,.00445,.0037))
				panel.rotation.x = .46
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

	for side in [-1,1]:
		for n in 7:
			block(self,Vector3((n-3)*.28,.063,side*.78),Vector3(.21,.05,.025),DARK)
	finish_surfaces()

# Source meshes baked in model space, grouped by material.
func module(key: String, point: Vector3, dimensions: Vector3) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	obj.mesh = load("res://art/modules/"+key+".res")
	obj.position = point
	obj.scale = dimensions
	add_child(obj)
	return obj

func greenhouse(farm: bool) -> void:
	var parts := ["WhiteMetal","WetConcrete"]
	if not farm:
		parts.append_array(["Plants","Tables"])
	for key in parts:
		var obj := module(key,Vector3(.96,.01,0),Vector3(.08,.097,.06))
		obj.rotation.y = PI/2
		if key=="WhiteMetal" and not farm:
			var frame := ShaderMaterial.new()
			frame.shader = preload("res://scripts/door.gdshader")
			obj.material_override = frame
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://scripts/pane.gdshader")
	for side in [-1,1]:
		pane(glass,Vector3(0,.195,.63*side),Vector3(1.92,.38,.003))
		pane(glass,Vector3(0,.526,.316*side),Vector3(1.93,.003,.69)).rotation.x = side*.41
		if farm:
			pane(glass,Vector3(.96*side,.195,0),Vector3(.003,.38,1.26))
		else:
			for edge in [-1,1]:
				pane(glass,Vector3(.96*side,.195,edge*.4),Vector3(.003,.38,.46))
				block(self,Vector3(.96*side,.215,edge*.17),Vector3(.025,.43,.021),STEEL)
			block(self,Vector3(.96*side,.43,0),Vector3(.025,.025,.36),ORANGE)
	if not farm:
		return
	block(self,Vector3(0,.023,0),Vector3(1.87,.024,1.21),Color("a68450"))
	for z in [-.54,.54]:
		block(self,Vector3(0,.125,z),Vector3(1.84,.025,.025),WHITE)
	block(self,Vector3(0,.065,0),Vector3(1.81,.065,.165),STEEL)
	for z in [-.084,.084]:
		block(self,Vector3(0,.109,z),Vector3(1.83,.053,.014),WHITE)
	for n in 32:
		oval(self,Vector3(-.846+n*.054,.106,0),Vector3(.09,.052,.147),Color("aea349") if n%2 else Color("dac17a"))
	for i in 4:
		var cow := model(COW_PATH)
		add_child(cow)
		livestock.append(cow)
		cow.scale = Vector3.ONE*.192
		cow.position = Vector3(-.38+i%2*.76,.035,-.329 if i<2 else .329)
		cow.rotation.y = 0. if i<2 else PI
		var player := cow.find_child("AnimationPlayer",true,false) as AnimationPlayer
		if player:
			player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			# Eat animates head and tail without rescaling the torso.
			player.play("Eat")
			players.append(player)

func animate(time: float) -> void:
	for i in players.size():
		var player := players[i]
		player.seek(fmod(time+phase+i*.7,player.current_animation_length),true)

static var finishes := {}

# Shared, seamless grain and seams. Triplanar mapping keeps scale across parts.
func surface_map(style: String) -> Texture2D:
	if finishes.has(style):
		return finishes[style]
	var rng := RandomNumberGenerator.new()
	rng.seed = 183
	var img := Image.create(128,128,false,Image.FORMAT_RGB8)
	for y in 128:
		var grain := rng.randf_range(.85,1.)
		for x in 128:
			var v := grain*rng.randf_range(.86,1.)
			match style:
				"cell":
					v = 1. if x%16==0 or y%32==0 else .52+v*.25
				"organic":
					v = rng.randf_range(.46,1.)
				"suit":
					v = .95 if (x+y)%4 else .7
				_:
					if x%64<2 or y%64<2:
						v *= .58
					elif x%64==3 or y%64==3:
						v = 1.
			img.set_pixel(x,y,Color(v,v,v))
	img.generate_mipmaps()
	finishes[style] = ImageTexture.create_from_image(img)
	return finishes[style]

func finish_surfaces() -> void:
	for mat in materials.values():
		if mat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or mat.albedo_color.a < 1:
			continue
		var style := "metal"
		if mat.albedo_color == Color("244da2"):
			style = "cell"
		elif tier == 7:
			style = "suit"
		elif mat.albedo_color in [Color("784329"),Color("89d647"),Color("38b755"),Color("aa8244")]:
			style = "organic"
		mat.albedo_texture = surface_map(style)
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3.ONE*2.5
		mat.roughness = .76 if style in ["organic","suit"] else .38
		mat.metallic = .0 if style in ["organic","suit"] else .35

func quarters() -> void:
	var glass := cylinder(self,Vector3(0,.7,0),.74,1.06,Color("4dbdff56"))
	glass.mesh.material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.mesh.material.roughness = .12
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for y in [.22,.72,1.2]:
		cylinder(self,Vector3(0,y,0),.76,.055,WHITE)
		ring(self,Vector3(0,y+.032,0),.75,Color("93edff"))
	for i in 12:
		var a := i*TAU/12
		cylinder(self,Vector3(sin(a)*.74,.71,cos(a)*.74),.022,1.,STEEL)
	for y in [.25,.75]:
		for x in [-.315,.315]:
			for key in ["material_0","material_1"]:
				module(key,Vector3(x,y,0),Vector3.ONE*.8)
		block(self,Vector3(0,y+.18,-.54),Vector3(.75,.1,.055),Color("ffdb93"),true)
	oval(self,Vector3(0,1.21,0),Vector3(1.51,.33,1.51),WHITE)
	cylinder(self,Vector3(0,1.39,0),.28,.065,STEEL)
	block(self,Vector3(0,.46,.71),Vector3(.39,.59,.23),STEEL)
	block(self,Vector3(0,.46,.835),Vector3(.29,.49,.03),DARK)
	block(self,Vector3(0,.57,.856),Vector3(.2,.13,.02),Color("72dfff"),true)

static func model(path: String) -> Node3D:
	if not models.has(path):
		if preload("res://scripts/assets.gd").needs_source(path):
			var doc := GLTFDocument.new()
			var state := GLTFState.new()
			if doc.append_from_file(path,state) != OK:
				push_error("Cannot open "+path)
				return Node3D.new()
			var source := doc.generate_scene(state)
			var scene := PackedScene.new()
			scene.pack(source)
			source.free()
			models[path] = scene
		else:
			models[path] = load(path)
	return models[path].instantiate() as Node3D

func astronaut() -> void:
	var suit := model("res://art/astronaut.glb")
	add_child(suit)
	suit.scale = Vector3.ONE*.095
	var player := suit.find_child("AnimationPlayer",true,false) as AnimationPlayer
	if player:
		player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		player.play("astro_bones|idle_1")
		players.append(player)
		player.seek(0,true)

var rig: Skeleton3D
var joints := []

func walk(time: float) -> void:
	animate(time)
	if not rig:
		rig = find_children("*","Skeleton3D",true,false)[0]
		for i in rig.get_bone_count():
			var label := rig.get_bone_name(i)
			if label.begins_with("leg_"):
				joints.append([i,rig.get_bone_pose_rotation(i),label.contains(".L"),label.begins_with("leg_2")])
	var stride := (time+phase)*5.4
	for joint in joints:
		var angle := stride+(PI if joint[2] else 0.)
		var swing := -.46*maxf(0,sin(angle)) if joint[3] else .35*cos(angle)
		rig.set_bone_pose_rotation(joint[0],joint[1]*Quaternion(Vector3.RIGHT,swing))

func pane(material: Material, point: Vector3, size: Vector3) -> MeshInstance3D:
	var panel := block(self,point,size,WHITE)
	panel.material_override = material
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return panel

func rest(time: float) -> void:
	animate(time)
	for joint in joints:
		rig.set_bone_pose_rotation(joint[0],joint[1])
