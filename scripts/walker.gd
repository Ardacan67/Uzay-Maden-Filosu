extends "res://scripts/station.gd"

var person: Node3D
var view := Camera3D.new()
var hands: Array[Node3D] = []
var stride := 0.
var pace := 0.
var running := false
var heading := 0.
var tilt := 0.

func _ready() -> void:
	add_child(rotor)
	add_child(view)
	view.fov = 70
	view.near = .025
	for side in [-1,1]:
		var hand := Node3D.new()
		view.add_child(hand)
		hands.append(hand)
		# Sleeve, wrist lock, pressure glove and curled fingers.
		cylinder(hand,Vector3.DOWN*.18,.071,.31,WHITE)
		for i in 5:
			cylinder(hand,Vector3.DOWN*(.088+.022*i),.074,.009,STEEL)
		cylinder(hand,Vector3.DOWN*.045,.077,.04,DARK)
		cylinder(hand,Vector3.DOWN*.041,.079,.014,ORANGE)
		block(hand,Vector3(-side*.048,-.049,.046),Vector3(.046,.043,.03),STEEL)
		block(hand,Vector3(-side*.048,-.049,.062),Vector3(.033,.02,.004),Color("55deff"),true)
		pad(hand,Vector3.UP*.036,Vector3(.13,.144,.13),WHITE)
		for i in 4:
			var p := Vector3((i-1.5)*.027,.089-.005*absf(i-1.5),.008)
			pad(hand,p,Vector3(.035,.065,.082),WHITE)
			pad(hand,p+Vector3(0,-.007,-.039),Vector3(.033,.046,.038),DARK)
		pad(hand,Vector3(-side*.049,.059,.04),Vector3(.055,.099,.057),WHITE).rotation.z = -.53*side
	for mesh in find_children("*","MeshInstance3D",true,false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false

func pad(parent: Node3D, at: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var ball := SphereMesh.new()
	ball.radial_segments = 16
	ball.rings = 8
	var node := part(parent,ball,at,color)
	node.scale = dimensions
	return node

func enter(actor: Node3D) -> void:
	person = actor
	position = actor.position
	heading = actor.rotation.y + PI
	tilt = 0
	pace = 0
	running = false
	actor.hide()
	show()
	pose()
	view.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func leave() -> void:
	person.show()
	person = null
	hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func look(relative: Vector2) -> void:
	heading -= relative.x*.0025
	tilt = clampf(tilt-relative.y*.0025,-1.25,1.32)
	pose()

func clear_path(point: Vector3, districts: Array) -> bool:
	if point.length_squared() > 88*88:
		return false
	for i in 7:
		var half := Vector2(4.27,2.3) if i in [3,4] else Vector2(2.57,2.1)
		for site in districts[i]:
			var d: Vector3 = point-site.position
			if site.visible and absf(d.x)<half.x and absf(d.z)<half.y:
				return false
	return true

func advance(delta: float, direction: Vector3, sprint: bool, districts: Array) -> void:
	var step := direction.normalized().rotated(Vector3.UP,heading)*minf(delta,.12)*(6.4 if sprint else 2.6)
	var start := position
	for axis in [Vector3.RIGHT,Vector3.BACK]:
		if clear_path(position+step*axis,districts):
			position += step*axis
	var distance := position.distance_to(start)
	running = sprint and distance>0
	pace = move_toward(pace,(1. if running else .55) if distance>0 else 0.,delta*4)
	stride += distance*(2.25 if running else 3.15)
	pose()

func pose() -> void:
	rotation.y = heading
	view.rotation.x = tilt
	view.position = Vector3(.026*sin(stride),0.034*sin(2*stride),0)*pace+Vector3.UP*1.49
	for i in 2:
		var side := i*2-1
		var swing := side*sin(stride)*pace
		hands[i].position = Vector3(side*(.218-.035*swing),-.224+.057*swing+.046*pace,-.376-.058*swing)
		hands[i].rotation = Vector3(-.59-.19*swing,-side*.29,side*(.41+.16*swing))
