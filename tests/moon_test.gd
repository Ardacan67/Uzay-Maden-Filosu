extends SceneTree

const Main := preload("res://scripts/main.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func mouse(ui: Main, point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point + ui.offset
	event.pressed = pressed
	ui._gui_input(event)

func _initialize() -> void:
	# Keep the main controller outside the tree so it never loads or saves a player slot.
	var ui := Main.new()
	var stage := Node.new()
	root.add_child.call_deferred(stage)
	run.call_deferred(ui,stage)

func run(ui: Main, stage: Node) -> void:
	check(ui.space == null,"menu initialization should not require a 3D scene")
	ui.space = load("res://scripts/space.gd").new()
	stage.add_child(ui.space)
	stage.add_child(ui.sound)
	ui.sound.enabled = false
	ui.hud.ui = ui
	stage.add_child(ui.hud)
	ui.menu = false
	ui.offset = Vector2(80,0)
	var center: Vector2 = ui.space.CENTER
	mouse(ui,center,true)
	var move := InputEventMouseMotion.new()
	move.position = center + ui.offset + Vector2(130,40)
	ui._gui_input(move)
	mouse(ui,center,false)
	check(ui.game.credits == 30 and not ui.space.globe.basis.is_equal_approx(Basis.IDENTITY),"drag must rotate without mining")
	ui.space.set_sector(0)
	ui.game.gain(1e18)
	for id in ui.game.UNITS:
		ui.purchase(id)
		check(ui.space.stations.size() == ui.game.sector(),"station count")
		var station: Node3D = ui.space.stations.back()
		check(station.get_parent() == ui.space.globe and is_equal_approx(station.position.length(),1.0),"surface anchor")
	ui.purchase(0)
	check(ui.space.stations.size()==12,"upgrading should reuse the site")
	ui.activate("prestige")
	ui.activate("confirm")
	check(ui.space.stations.is_empty(),"reset removes stations")
	stage.free()
	ui.free()
	await process_frame
	print("Lunar checks: %d failures" % failures)
	quit(failures)
