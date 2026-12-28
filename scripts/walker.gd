extends Node3D

const GROUND := -.055
var rise := 0.

var person: Node3D
var view := Camera3D.new()
var hands: Array[Node3D] = []
var stride := 0.
var pace := 0.
var running := false
var heading := 0.
var tilt := 0.

func _ready() -> void:
	add_child(view)
	view.fov = 70
	view.near = .025
	for side in [1,-1]:
		var hand := MeshInstance3D.new()
		hand.mesh = load("res://art/modules/glove%d.res"%side)
		hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		view.add_child(hand)
		hands.append(hand)
	hide()

func jump() -> void:
	if position.y <= GROUND+.001 and rise == 0:
		rise = 2.35

func enter(actor: Node3D) -> void:
	person = actor
	position = actor.position
	rise = 0.
	var suit := actor.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	for glove in hands:
		glove.material_override = suit.get_active_material(0)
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

static func footprint(i: int) -> Vector2:
	match i:
		3: return Vector2(5.95,4.12)
		4: return Vector2(4.27,2.9)
		6: return Vector2(3.2,3.2)
	return Vector2(2.57,2.1)

func clear_path(point: Vector3, districts: Array) -> bool:
	if point.length_squared() > 88*88:
		return false
	for i in 7:
		var half := footprint(i)
		for site in districts[i]:
			var d: Vector3 = point-site.position
			if i == 3 and absf(d.z)<.82:
				continue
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
	var dt := minf(delta,.12)
	position.y = maxf(GROUND,position.y+rise*dt-.81*dt*dt)
	rise = rise-1.62*dt if position.y>GROUND+.00001 else 0.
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
		hands[i].position = Vector3(side*(.26-.035*swing),-.286+.062*swing+.035*pace,-.363-.055*swing)
		hands[i].rotation = Vector3(-.92-.16*swing,side*.25,side*(.32+.16*swing))
