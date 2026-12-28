extends Control

const Economy := preload("res://scripts/economy.gd")
const Storage := preload("res://scripts/storage.gd")
const Assets := preload("res://scripts/assets.gd")
var background: Texture2D
const MILESTONES := [0,2,4,6,8,9,10,12]
const TR := ["Ay","Merkür","Venüs","Mars","Jüpiter","Satürn","Uranüs","Neptün"]
const EN := ["Moon","Mercury","Venus","Mars","Jupiter","Saturn","Uranus","Neptune"]
var planet := 0
var slot := -1
var pending := -1
var slots := [{},{},{}]
var music := AudioStreamPlayer.new()
var music_on := true
var solar := preload("res://scripts/system.gd").new()

func unlocked_world() -> int:
	var index := 0
	for i in MILESTONES.size():
		if game.sector() >= MILESTONES[i]:
			index = i
	return index

func planet_name(index: int) -> String:
	return EN[index] if english else TR[index]

func travel(index: int) -> void:
	if index < 0 or index > unlocked_world():
		if index >= 0 and index < TR.size():
			toast(localize("Gereken tesis: ","Requires: ") + hud.translate_text(Economy.NAMES[Economy.UNITS[MILESTONES[index]-1]]))
		return
	planet = index
	space.set_planet(index)
	save_game()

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
		space.resize_frame()
	hud.position = offset
	hud.queue_redraw()
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(background, Rect2(Vector2.ZERO, size), false)
	draw_rect(Rect2(Vector2.ZERO, size), Color("05091a70"))

func fullscreen() -> bool:
	return get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]

func toggle_screen() -> void:
	get_window().mode = Window.MODE_WINDOWED if fullscreen() else Window.MODE_FULLSCREEN
	save_game()

func localize(tr_text: String, en_text: String) -> String:
	return en_text if english else tr_text

func title() -> void:
	get_window().title = "Solar System Mining"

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
	background = Assets.texture_for("res://art/cosmos.jpg")
	add_child(sound)
	add_child(solar)
	add_child(music)
	if OS.has_feature("editor"):
		music.stream = AudioStreamOggVorbis.load_from_file("res://art/orbit.ogg")
	else:
		music.stream = load("res://art/orbit.ogg")
	music.volume_db = -16
	if music.stream and DisplayServer.get_name() != "headless":
		music.stream.loop = true
		music.play()
	hud.ui = self
	add_child(hud)
	resized.connect(layout)
	layout()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	last_update = Time.get_unix_time_from_system()
	var latest := -1
	for index in slots.size():
		for data in Storage.read(index):
			if Economy.new().restore(data):
				slots[index] = data
				if latest < 0 or data.time > slots[latest].time:
					latest = index
				break
	if latest >= 0:
		var data: Dictionary = slots[latest]
		english = data.get("english",false)
		sound.enabled = data.get("audio",true)
		motion = data.get("motion",true)
		music_on = data.get("music",true)
		music.stream_paused = not music_on
		if data.get("fullscreen",false) and not OS.has_feature("web"):
			get_window().mode = Window.MODE_FULLSCREEN
		select_slot(latest,false)
	title()

func select_slot(index: int, fresh: bool) -> void:
	if loaded:
		save_game()
	var data: Dictionary = slots[index]
	var next := Economy.new()
	if not fresh and not next.restore(data):
		return
	game = next
	hud.g = next
	slot = index
	tab = 0
	mode = 1
	notice_time = 0
	last_update = Time.get_unix_time_from_system()
	planet = 0
	if not fresh:
		planet = clampi(int(data.get("planet",unlocked_world())),0,unlocked_world())
		var away := last_update - float(data.time)
		var bonus := game.offline(away)
		if away > 10 and bonus > 0:
			toast(localize("Çevrimdışı kazanç   +","Offline income   +")+Economy.fmt(bonus),5)
	if space:
		space.set_sector(0)
		space.set_sector(game.sector())
		space.set_population(game.levels)
		space.set_planet(planet)
		space.set_zoom(1)
	dialog = ""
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
	data.planet = planet
	data.music = music_on
	save_ok = Storage.write(data,slot)
	if save_ok:
		slots[slot] = data
	elapsed = 0

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		holding = false
		if walking():
			space.colony.disembark(space.zoom)
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		save_game()

func _exit_tree() -> void:
	music.stop()
	music.stream = null
	save_game()

func _process(delta: float) -> void:
	if not menu and dialog == "" and space and space.landed and get_window().has_focus():
		space.colony.navigate(delta,space.zoom)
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
		solar.update_view(menu_time)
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
	for action in hud.zones:
		if hud.zones[action].has_point(pos):
			return action
	if not menu and dialog == "" and space.contains(pos):
		return "mine"
	return ""

func walking() -> bool:
	return space != null and space.landed and space.colony.walker.person != null

func _input(event: InputEvent) -> void:
	if not walking() or dialog != "":
		return
	if event is InputEventMouseMotion:
		space.colony.walker.look(event.screen_relative)
	elif event is InputEventKey and event.keycode in [KEY_ESCAPE,KEY_F11]:
		return
	elif event is InputEventKey and event.keycode == KEY_SPACE and event.pressed and not event.echo:
		space.colony.walker.jump()
	elif event is InputEventKey and event.keycode == KEY_F and event.pressed and not event.echo:
		space.colony.disembark(space.zoom)
		hud.queue_redraw()
	get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and not menu and dialog == "" and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if Rect2(-offset.x,100,920+2*offset.x,680).has_point(event.position-offset):
			space.set_zoom(space.zoom*(1.22 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1/1.22))
			accept_event()
		return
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
				var uv: Vector2 = (point-space.CENTER)/space.frame_size+Vector2(.5,.5)
				if space.landed and space.colony.board(uv*Vector2(space.world.size)):
					hud.queue_redraw()
				else:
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
		elif event.keycode == KEY_ESCAPE:
			if dialog != "":
				activate("close")
			elif not menu:
				activate("settings")
		elif event.keycode == KEY_SPACE and dialog == "":
			if menu:
				activate("start")
			else:
				activate("mine", space.CENTER)
		hud.queue_redraw()

func activate(action: String, pos := Vector2.ZERO) -> void:
	match action:
		"quit":
			save_game()
			get_tree().quit()
		"land":
			space.land(not space.landed)
		"mine":
			var crit := randi_range(1, 100) <= game.chance()
			var value := game.mine(crit)
			space.impact(crit,pos)
			sound.cue("crit" if crit else "mine")
			popup(pos, value, crit)
		"start":
			dialog = ""
			if slot < 0:
				dialog = "new"
				hud.queue_redraw()
				return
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
				space.set_population(game.levels)
				space.set_planet(planet)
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
		"new","load":
			dialog = action
		"replace":
			if dialog != "overwrite" or pending < 0:
				return
			select_slot(pending,true)
			activate("start")
		"prev","next":
			travel(planet + (1 if action == "next" else -1))
		"in","out":
			space.set_zoom(space.zoom*(1.35 if action=="in" else 1/1.35))
		"music":
			music_on = not music_on
			music.stream_paused = not music_on
			save_game()
		"audio":
			sound.enabled = not sound.enabled
			sound.cue("buy")
			save_game()
		"motion":
			motion = not motion
			if space:
				space.motion = motion
			save_game()
		"main_menu":
			if walking():
				space.colony.disembark(space.zoom)
			save_game()
			dialog = ""
			menu = true
			space.visible = false
		"settings", "prestige":
			if walking():
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			dialog = action
		"close", "back":
			dialog = ""
			if walking():
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		"save":
			save_game()
			toast("Oyun kaydedildi" if save_ok else "Kayıt yazılamadı")
			activate("close")
		"confirm":
			if dialog == "prestige" and game.prestige():
				space.set_sector(0)
				planet = 0
				space.set_planet(0)
				space.set_zoom(1)
				sound.cue("jump")
				tab = 0
				mode = 1
				dialog = ""
				save_game()
				toast(localize("Galaksi devri tamamlandı  •  Kuantum ×","Galaxy reset  •  Quantum ×") + Economy.fmt(game.multiplier()))
		_:
			if action.begins_with("slot_"):
				pending = int(action.trim_prefix("slot_"))
				if dialog == "new" and not slots[pending].is_empty():
					dialog = "overwrite"
				elif dialog == "new" or not slots[pending].is_empty():
					select_slot(pending,dialog == "new")
					activate("start")
			elif action.begins_with("buy_"):
				var item := int(action.trim_prefix("buy_"))
				hud.pulse(action)
				if item >= 18 and game.levels[item] > 0 and pos.x > 0 and pos.x-offset.x < 1030:
					travel(0)
					if not space.landed:
						space.land(true)
					space.inspect_site(item-12)
				elif item in Economy.UNITS and game.levels[item] > 0 and pos.x > 0 and pos.x-offset.x < 1030:
					if item >= 9 and space.landed:
						space.land(false)
					space.inspect_site(Economy.UNITS.find(item))
				else:
					purchase(item)
	hud.queue_redraw()

func purchase(i: int) -> void:
	if not game.unlocked(i):
		toast(localize("Önce %s satın al", "Buy %s first") % hud.translate_text(Economy.NAMES[Economy.COLONY[Economy.COLONY.find(i)-1] if i>=18 else Economy.UNITS[Economy.UNITS.find(i)-1]]))
		return
	var old_sector := game.sector()
	var previous_level: int = game.levels[i]
	var previous := Economy.milestone(game.levels[i])
	if not game.buy(i, mode):
		toast("En yüksek seviye" if game.quantity(i, mode) == 0 else "Yeterli kredi yok")
		return
	if i in Economy.COLONY:
		space.set_population(game.levels)
	if i >= 18:
		if space.landed and previous_level == 0:
			space.inspect_site(i-12)
		sound.cue("buy")
	elif game.sector() > old_sector:
		space.set_sector(game.sector())
		if space.landed and game.sector() <= 6:
			space.inspect_site(game.sector()-1)
		elif game.sector() in MILESTONES and not space.landed:
			travel(unlocked_world())
		sound.cue("jump")
		toast(planet_name(planet)+"   •   " + hud.translate_text(Economy.NAMES[i]))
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
