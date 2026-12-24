extends Control

const Economy := preload("res://scripts/economy.gd")
const Storage := preload("res://scripts/storage.gd")
const Space := preload("res://scripts/space.gd")
const SECTORS := ["Orion Kuşağı", "Vega Geçidi", "Atlas Bulutsusu", "Sirius Yörüngesi",
	"Nova Çekirdeği", "Andromeda Hattı", "Dyson Sistemi"]
var game := Economy.new()
var space := Space.new()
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
	add_child(space)
	add_child(sound)
	hud.ui = self
	add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	last_update = Time.get_unix_time_from_system()
	for data in Storage.read():
		if game.restore(data):
			sound.enabled = data.get("audio", true) != false
			space.motion = data.get("motion", true) != false
			space.set_sector(game.sector())
			var away := last_update - float(data.time)
			var bonus := game.offline(away)
			if away > 10 and bonus > 0:
				toast("Çevrimdışı kazanç   +" + Economy.fmt(bonus) + " kredi", 5)
			break
	loaded = true
	save_game()

func save_game() -> void:
	if not loaded:
		return
	var data := game.snapshot(last_update)
	data.audio = sound.enabled
	data.motion = space.motion
	save_ok = Storage.write(data)
	elapsed = 0

func _notification(what: int) -> void:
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
			toast("Çevrimdışı kazanç   +" + Economy.fmt(bonus) + " kredi")
		save_game()
	else:
		# Idle earnings follow wall time even if a background tab throttles frames.
		game.gain(game.income() * maxf(0, gap))
		elapsed += maxf(0, gap)
	if elapsed >= 5:
		save_game()
	notice_time -= delta
	refresh += delta
	if refresh >= .08:
		hud.queue_redraw()
		refresh = 0

func toast(message: String, seconds := 2.4) -> void:
	notice = message
	notice_time = seconds
	hud.queue_redraw()

func _hits_ore(pos: Vector2) -> bool:
	var local := space.stone.to_local(pos)
	if local.length() < 76:
		return true
	return space.stone.is_pixel_opaque(local)

func action_at(pos: Vector2) -> String:
	if dialog == "" and _hits_ore(pos):
		return "mine"
	for action in hud.zones:
		if hud.zones[action].has_point(pos):
			return action
	return ""

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var action := action_at(event.position)
		if hud.hover != action:
			hud.hover = action
			space.hover = action == "mine"
			mouse_default_cursor_shape = CURSOR_POINTING_HAND if action != "" else CURSOR_ARROW
			hud.queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		activate(action_at(event.position), event.position)
		accept_event()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		if event.keycode == KEY_ESCAPE:
			dialog = ""
		elif event.keycode == KEY_SPACE and dialog == "":
			activate("mine", Space.CENTER)
		hud.queue_redraw()

func activate(action: String, pos := Vector2.ZERO) -> void:
	match action:
		"mine":
			var crit := randi_range(1, 100) <= game.chance()
			var value := game.mine(crit)
			space.impact(crit)
			sound.cue("crit" if crit else "mine")
			popup(pos, value, crit)
		"fleet", "upgrades":
			tab = int(action == "upgrades")
		"x1", "x10", "MAX":
			mode = int(action.trim_prefix("x")) if action != "MAX" else 0
		"audio":
			sound.enabled = not sound.enabled
			sound.cue("buy")
			save_game()
		"motion":
			space.motion = not space.motion
			save_game()
		"settings", "prestige":
			dialog = action
			space.hover = false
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
				toast("Galaksi devri tamamlandı  •  Kuantum ×" + Economy.fmt(game.multiplier()))
		_:
			if action.begins_with("buy_"):
				purchase(int(action.trim_prefix("buy_")))
	hud.queue_redraw()

func purchase(i: int) -> void:
	if not game.unlocked(i):
		toast("Önce " + Economy.NAMES[i-1] + " satın al")
		return
	var old_sector := game.sector()
	var previous := Economy.milestone(game.levels[i])
	if not game.buy(i, mode):
		toast("En yüksek seviye" if game.quantity(i, mode) == 0 else "Yeterli kredi yok")
		return
	if game.sector() > old_sector:
		space.set_sector(game.sector())
		sound.cue("jump")
		toast("Yeni sektör   •   " + SECTORS[game.sector()])
	else:
		sound.cue("buy")
		if i < 6 and Economy.milestone(game.levels[i]) > previous:
			toast("%s   •   Üretim ×%s" % [Economy.NAMES[i], Economy.fmt(Economy.milestone(game.levels[i]))])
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
	label.text = ("CRIT x5!\n" if critical else "") + "+" + Economy.fmt(value)
	label.size = Vector2(260, 100)
	label.position = pos + Vector2(randf_range(-182, -78), -90 if critical else -52)
	add_child(label)
	var tween := create_tween()
	tween.tween_property(label, "position:y", label.position.y - (120 if space.motion else 18), .77)
	tween.parallel().tween_property(label, "modulate:a", 0.0, .38).set_delay(.39)
	tween.tween_callback(label.queue_free)
