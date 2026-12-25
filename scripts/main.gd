extends Control

const Economy := preload("res://scripts/economy.gd")
const Storage := preload("res://scripts/storage.gd")
const BELT := preload("res://art/belt.png")
var motion := true
var menu_time := 0.0
var start_error := false
var menu := true
var english := false
var offset := Vector2.ZERO

func layout() -> void:
	offset = ((size - Vector2(1440,900)) / 2).round()
	if space:
		space.position = offset
	hud.position = offset
	hud.queue_redraw()
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(BELT, Rect2(Vector2.ZERO, size), false)
	draw_rect(Rect2(Vector2.ZERO, size), Color("05091a70"))

func fullscreen() -> bool:
	return get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]

func toggle_screen() -> void:
	get_window().mode = Window.MODE_WINDOWED if fullscreen() else Window.MODE_FULLSCREEN
	save_game()

func localize(tr_text: String, en_text: String) -> String:
	return en_text if english else tr_text

func title() -> void:
	get_window().title = localize("Derin Uzay Madenciliği", "Deep Space Mining")

var game := Economy.new()
var space
var sound := preload("res://scripts/sound.gd").new()
var hud := preload("res://scripts/hud.gd").new()
var mode := 1
var tab := 0
var dialog := ""
var elapsed := 0.0
var refresh := 0.0
var notice := ""
var notice_time := 0.0
var save_ok := true
var loaded := false
var last_update := 0.0

func _ready() -> void:
	add_child(sound)
	hud.ui = self
	add_child(hud)
	resized.connect(layout)
	layout()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	last_update = Time.get_unix_time_from_system()
	for data in Storage.read():
		if game.restore(data):
			english = data.get("english", false)
			if data.get("fullscreen", false) and not OS.has_feature("web"):
				get_window().mode = Window.MODE_FULLSCREEN
			sound.enabled = data.get("audio", true) != false
			motion = data.get("motion", true) != false
			var away := last_update - float(data.time)
			var bonus := game.offline(away)
			if away > 10 and bonus > 0:
				toast(localize("Çevrimdışı kazanç   +","Offline income   +") + Economy.fmt(bonus) + localize(" kredi", " credits"), 5)
			break
	title()
	loaded = true
	save_game()

func save_game() -> void:
	if not loaded:
		return
	var data := game.snapshot(last_update)
	data.english = english
	data.fullscreen = fullscreen()
	data.audio = sound.enabled
	data.motion = motion
	save_ok = Storage.write(data)
	elapsed = 0

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		holding = false
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		save_game()

func _exit_tree() -> void:
	save_game()

func _process(delta: float) -> void:
	var now := Time.get_unix_time_from_system()
	var gap := now - last_update
	last_update = now
	if gap > 2.0:
		var bonus := game.offline(gap)
		if bonus > 0:
			toast(localize("Çevrimdışı kazanç   +","Offline income   +") + Economy.fmt(bonus) + localize(" kredi", " credits"))
		save_game()
	else:
		# Idle earnings follow wall time even if a background tab throttles frames.
		game.gain(game.income() * maxf(0, gap))
		elapsed += maxf(0, gap)
	if elapsed >= 5:
		save_game()
	if menu and motion and dialog == "":
		menu_time += delta
		hud.queue_redraw()
	if not menu:
		notice_time -= delta
	refresh += delta
	if refresh >= .08:
		hud.queue_redraw()
		refresh = 0

func toast(message: String, seconds := 2.4) -> void:
	notice = message
	notice_time = seconds
	hud.queue_redraw()

var holding := false
var rotating := false
var origin := Vector2.ZERO
var previous_point := Vector2.ZERO

func action_at(pos: Vector2) -> String:
	if not menu and dialog == "" and pos.distance_to(space.CENTER) <= space.RADIUS:
		return "mine"
	for action in hud.zones:
		if hud.zones[action].has_point(pos):
			return action
	return ""

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var point: Vector2 = event.position - offset
		if holding and (rotating or point.distance_to(origin) >= 6):
			rotating = true
			space.drag(point-previous_point)
			previous_point = point
			mouse_default_cursor_shape = CURSOR_DRAG
			return
		var action := action_at(point)
		if hud.hover != action:
			hud.hover = action
			mouse_default_cursor_shape = CURSOR_POINTING_HAND if action != "" else CURSOR_ARROW
			hud.queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var point: Vector2 = event.position - offset
		var action := action_at(point)
		if event.pressed:
			holding = action == "mine"
			rotating = false
			origin = point
			previous_point = point
			if not holding:
				activate(action,point)
		else:
			if holding and not rotating and action == "mine" and point.distance_to(origin) < 6:
				activate("mine",point)
			holding = false
			rotating = false
			mouse_default_cursor_shape = CURSOR_POINTING_HAND if action != "" else CURSOR_ARROW
		accept_event()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		holding = false
		if event.keycode == KEY_F11:
			toggle_screen()
		elif event.keycode == KEY_ESCAPE and dialog == "":
			if menu:
				activate("start")
			else:
				menu = true
				space.visible = false
		elif event.keycode == KEY_ESCAPE:
			dialog = ""
		elif event.keycode == KEY_SPACE and dialog == "":
			if menu:
				activate("start")
			else:
				activate("mine", space.CENTER)
		hud.queue_redraw()

func activate(action: String, pos := Vector2.ZERO) -> void:
	match action:
		"mine":
			var crit := randi_range(1, 100) <= game.chance()
			var value := game.mine(crit)
			space.impact(crit,pos)
			sound.cue("crit" if crit else "mine")
			popup(pos, value, crit)
		"start":
			if not space:
				var scene_script := load("res://scripts/space.gd") as GDScript
				if not scene_script or not scene_script.can_instantiate():
					start_error = true
					hud.queue_redraw()
					return
				space = scene_script.new()
				space.motion = motion
				space.position = offset
				add_child(space)
				move_child(space,0)
				space.set_sector(game.sector())
			menu = false
			space.visible = true
			sound.cue("jump")
		"language":
			english = not english
			title()
			save_game()
		"screen":
			toggle_screen()
		"fleet", "deep", "upgrades":
			tab = ["fleet", "deep", "upgrades"].find(action)
		"x1", "x10", "MAX":
			mode = int(action.trim_prefix("x")) if action != "MAX" else 0
		"audio":
			sound.enabled = not sound.enabled
			sound.cue("buy")
			save_game()
		"motion":
			motion = not motion
			if space:
				space.motion = motion
			save_game()
		"settings", "prestige":
			dialog = action
		"close":
			dialog = ""
		"save":
			save_game()
			toast("Oyun kaydedildi" if save_ok else "Kayıt yazılamadı")
			dialog = ""
		"confirm":
			if dialog == "prestige" and game.prestige():
				space.set_sector(0)
				sound.cue("jump")
				tab = 0
				mode = 1
				dialog = ""
				save_game()
				toast(localize("Galaksi devri tamamlandı  •  Kuantum ×","Galaxy reset  •  Quantum ×") + Economy.fmt(game.multiplier()))
		_:
			if action.begins_with("buy_"):
				hud.pulse(action)
				purchase(int(action.trim_prefix("buy_")))
	hud.queue_redraw()

func purchase(i: int) -> void:
	if not game.unlocked(i):
		toast(localize("Önce %s satın al", "Buy %s first") % hud.translate_text(Economy.NAMES[Economy.UNITS[Economy.UNITS.find(i)-1]]))
		return
	var old_sector := game.sector()
	var previous := Economy.milestone(game.levels[i])
	if not game.buy(i, mode):
		toast("En yüksek seviye" if game.quantity(i, mode) == 0 else "Yeterli kredi yok")
		return
	if game.sector() > old_sector:
		space.set_sector(game.sector())
		sound.cue("jump")
		toast(localize("Ay üssü   •   ","Moon base   •   ") + hud.translate_text(Economy.NAMES[i]))
	else:
		sound.cue("buy")
		if i in Economy.UNITS and Economy.milestone(game.levels[i]) > previous:
			toast(localize("%s   •   Üretim ×%s","%s   •   Output ×%s") % [hud.translate_text(Economy.NAMES[i]), Economy.fmt(Economy.milestone(game.levels[i]))])
	save_game()

func popup(pos: Vector2, value: float, critical: bool) -> void:
	var label := Label.new()
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", hud.bold)
	label.add_theme_font_size_override("font_size", 38 if critical else 31)
	label.add_theme_color_override("font_color", Color("ffdc57") if critical else Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color("100c29"))
	label.add_theme_constant_override("outline_size", 9)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text = (localize("KRİTİK ×%d!\n","CRIT ×%d!\n") % game.critical() if critical else "") + "+" + Economy.fmt(value)
	label.size = Vector2(260, 100)
	label.position = offset + pos + Vector2(randf_range(-182, -78), -90 if critical else -52)
	add_child(label)
	var tween := create_tween()
	tween.tween_property(label, "position:y", label.position.y - (120 if motion else 18), .77)
	tween.parallel().tween_property(label, "modulate:a", 0.0, .38).set_delay(.39)
	tween.tween_callback(label.queue_free)
