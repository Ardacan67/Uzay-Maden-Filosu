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
	var wheel := InputEventMouseButton.new()
	wheel.position = center + ui.offset
	wheel.pressed = true
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	ui._gui_input(wheel)
	check(ui.space.zoom > 1.0,"wheel up zooms in")
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	ui._gui_input(wheel)
	check(is_equal_approx(ui.space.zoom,1.0),"wheel down zooms out")
	mouse(ui,center,true)
	var move := InputEventMouseMotion.new()
	move.position = center + ui.offset + Vector2(130,40)
	ui._gui_input(move)
	mouse(ui,center,false)
	check(ui.game.credits == 30 and not ui.space.globe.basis.is_equal_approx(Basis.IDENTITY),"drag must rotate without mining")
	ui.space.set_sector(0)
	ui.activate("land")
	check(ui.space.landed and not ui.space.colony.sites[0].visible,"empty landing")
	ui.game.gain(1e18)
	for i in 6:
		ui.purchase(i)
		check(ui.planet==0 and ui.space.colony.sites[i].visible,"build without leaving Moon")
	ui.space.inspect_site(4)
	check(ui.space.colony.sites[4].livestock.size()==4 and ui.space.zoom>1,"inspect animals")
	check(ui.space.colony.sites[4].players.size()==4,"animated sapi models")
	ui.purchase(18)
	ui.purchase(19)
	check(ui.space.colony.sites[6].visible and ui.space.colony.sites[7].visible,"housing and crew")
	check(ui.space.colony.crew[0].players.size()==1,"animated astronaut")
	var settlement = ui.space.colony
	ui.space.set_zoom(.2)
	check(ui.space.zoom < .5,"wide view")
	var sky_offset: Vector3 = settlement.earth.position-settlement.eye.position
	ui.space.drag(Vector2(44,28))
	check(sky_offset.is_equal_approx(settlement.earth.position-settlement.eye.position),"Earth has no terrain parallax")
	settlement.update_view(1.,ui.space.zoom)
	var start: Vector3 = settlement.crew[0].position
	settlement.update_view(2.,ui.space.zoom)
	check(start.distance_to(settlement.crew[0].position) > .5,"crew patrol")
	var walker = settlement.walker
	walker.enter(settlement.crew[0])
	walker.heading = 0
	var origin: Vector3 = walker.position
	walker.advance(.1,Vector3.FORWARD,false,settlement.districts)
	var step: Vector3 = walker.position
	walker.advance(.1,Vector3.FORWARD,true,settlement.districts)
	check(step.distance_to(walker.position)>origin.distance_to(step) and walker.running,"sprint faster than walk")
	check(walker.hands[0].position.y!=walker.hands[1].position.y,"arm swing")
	walker.jump()
	for i in 14:
		walker.advance(.1,Vector3.ZERO,false,settlement.districts)
	check(walker.position.y>1.5,"lunar jump airtime")
	var rise: float = walker.rise
	walker.jump()
	check(walker.rise==rise,"no midair jumps")
	for i in 18:
		walker.advance(.1,Vector3.ZERO,false,settlement.districts)
	check(is_equal_approx(walker.position.y,walker.GROUND),"land on surface")
	walker.position = Vector3(2,walker.GROUND,0)
	for i in 24:
		walker.advance(.1,Vector3.RIGHT,true,settlement.districts)
	check(walker.position.x>15.,"cross crop greenhouse through both doors")
	check(not walker.clear_path(Vector3(9,0,2),settlement.districts),"crop beds block movement")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	ui._unhandled_key_input(esc)
	check(ui.dialog=="settings" and ui.walking() and not ui.menu,"settings while walking")
	ui._unhandled_key_input(esc)
	check(ui.dialog=="" and ui.walking(),"resume walking")
	settlement.disembark(ui.space.zoom)
	ui._unhandled_key_input(esc)
	check(ui.dialog=="settings" and not ui.menu,"settings on surface")
	ui.activate("close")
	settlement.populate([15,4,4,3,6,4,25,48])
	check(settlement.districts[6].size()==25 and settlement.crew.size()==48,"expanded settlement")
	var paused := false
	var returning := false
	for tick in 400:
		settlement.update_view(3.+tick*.25,ui.space.zoom)
		var plan: Dictionary = settlement.plans[1]
		paused = paused or (plan.go_home and plan.wait>0.)
		returning = returning or (paused and not plan.go_home)
	check(returning,"visit, pause, then head home")
	settlement.populate(ui.space.population)
	check(not settlement.crew[1].visible,"hide surplus after reload")
	ui.activate("land")
	check(ui.space.camera.current and ui.space.globe.visible,"return to orbit")
	ui.activate("land")
	check(ui.space.colony.sites[3].visible,"greenhouse persists on re-entry")
	ui.activate("land")
	for id in ui.game.UNITS:
		ui.purchase(id)
		check(ui.space.stations.size() == ui.game.sector(),"station count")
		var station: Node3D = ui.space.stations.back()
		check(station.get_parent() == ui.space.globe and is_equal_approx(station.position.length(),1.0),"surface anchor")
	check(ui.planet == 7 and ui.space.planet == 7,"all destinations unlocked")
	ui.travel(0)
	ui.space.set_zoom(9)
	check(ui.space.zoom == 5 and ui.planet == 0,"return to Moon and clamp zoom")
	ui.space.inspect_site(3)
	check(ui.space.camera.position.x != 0,"facility inspection")
	ui.purchase(0)
	check(ui.space.stations.size()==12,"upgrading should reuse the site")
	ui.activate("prestige")
	ui.activate("confirm")
	check(ui.space.stations.is_empty(),"reset removes stations")
	stage.free()
	ui.music.free()
	ui.solar.free()
	ui.free()
	await process_frame
	print("Lunar checks: %d failures" % failures)
	quit(failures)
