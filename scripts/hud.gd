extends Control
const Assets := preload("res://scripts/assets.gd")

const E := preload("res://scripts/economy.gd")
const WHITE := Color("f3f7ff")
const CYAN := Color("53e6f5")
const GOLD := Color("ffcf55")
const GREEN := Color("51ecc1")
const PURPLE := Color("c29aff")
const MUTED := Color("9caecc")
const LINE := Color("293956")
const PANEL := Color("111c34")
var ui
var g: E
var zones := {}
var hover := ""
const WEIGHT_TAG := 0x77676874 # OpenType wght
var bold := FontVariation.new()
var medium := FontVariation.new()
var icons := {}

var glow: GradientTexture2D

func _ready() -> void:
	glow = GradientTexture2D.new()
	glow.width = 256
	glow.height = 256
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(.5, .5)
	glow.fill_to = Vector2(1, .5)
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0, .24, .56, 1])
	glow.gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE * Color(1,1,1,.55),
		Color(1,1,1,.17), Color(1,1,1,0)])
	g = ui.game
	var face := Assets.font_for("res://art/Oxanium.ttf")
	for font in [bold, medium]:
		font.base_font = face
		font.variation_opentype = { WEIGHT_TAG: 750 if font == bold else 550 }
	for key in ["gear","target","next","fleet","up","audio","silent","chart","atom","bolt",
			"lock","pointer","check","close","info"]:
		icons[key] = Assets.texture_for("res://art/" + key + ".svg")
	for i in 14:
		icons["unit%d"%i] = Assets.texture_for("res://art/solar/site%d.png"%i)
	for key in ["pick","coin"]:
		icons[key] = Assets.texture_for("res://art/solar/"+key+".svg")

func box(rect: Rect2, surface: Color, edge := Color.TRANSPARENT, radius := 10) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = surface
	style.set_corner_radius_all(radius)
	if edge.a > 0:
		style.border_color = edge
		style.set_border_width_all(1)
	draw_style_box(style, rect)

func text(s: String, x: float, baseline: float, px: int, color := WHITE, width := -1.0,
		align := HORIZONTAL_ALIGNMENT_LEFT, heavy := true) -> void:
	s = translate_text(s)
	var font := bold if heavy else medium
	while width > 0 and px > 12 and font.get_string_size(s, align, -1, px).x > width:
		px -= 1
	draw_string(font, Vector2(x, baseline), s, align, width, px, color)

func centered(s: String, x: float, y: float, px: int, col: Color, w: float) -> void:
	text(s, x - w / 2, y, px, col, w, HORIZONTAL_ALIGNMENT_CENTER)

func icon(key: String, x: float, y: float, d: float, color := Color.WHITE) -> void:
	draw_texture_rect(icons[key], Rect2(x - d/2, y - d/2, d, d), false, color)

func button(key: String, rect: Rect2, bg: Color, edge: Color, radius := 8) -> void:
	zones[key] = rect
	box(rect, bg.lightened(.1) if key == hover else bg, edge.lightened(.25) if key == hover else edge, radius)

func _draw() -> void:
	zones.clear()
	if ui.menu:
		draw_menu()
		if ui.dialog != "":
			zones.clear()
			draw_dialog()
		return
	draw_set_transform(Vector2(position.x,0))
	draw_shop()
	for key in zones:
		var area: Rect2 = zones[key]
		area.position.x += position.x
		zones[key] = area
	draw_set_transform(Vector2.ZERO)
	draw_field()
	draw_header()
	if ui.notice_time > 0:
		box(Rect2(230, 230, 460, 43), Color("101f39f5"), Color("39748a"), 20)
		centered(ui.notice, 460, 258, 18, CYAN, 422)
	if not ui.save_ok:
		centered("Kayıt yazılamadı", 460, 773, 17, GOLD, 350)
	if ui.dialog != "":
		zones.clear()
		draw_dialog()

func draw_header() -> void:
	draw_rect(Rect2(-position.x, 0, 1440 + 2*position.x, 100), Color("090f21"))
	draw_rect(Rect2(-position.x, 99, 1440+2*position.x, 1), LINE)
	icon("pick", 55, 49, 62)
	text("SOLAR SYSTEM", 98, 47, 24)
	text("MINING", 98, 74, 25, CYAN)
	for x in [314, 665, 964, 1251]:
		draw_rect(Rect2(x, 24, 1, 52), LINE)
	icon("coin", 375, 50, 53)
	text("KREDİ", 419, 36, 15, GOLD)
	text(E.fmt(floor(g.credits)), 418, 77, 40, WHITE, 225)
	icon("chart", 720, 50, 34, GREEN)
	text("SANİYELİK GELİR", 758, 36, 15, MUTED)
	text("+" + E.fmt(g.income()), 757, 75, 33, GREEN, 193)
	icon("atom", 1018, 50, 39, PURPLE)
	text("KUANTUM", 1058, 36, 15, MUTED)
	text("×" + E.fmt(g.multiplier()), 1057, 75, 33, PURPLE, 185)
	button("audio", Rect2(1286, 26, 48, 48), PANEL, LINE)
	icon("audio" if ui.sound.enabled else "silent", 1310, 50, 24, WHITE)
	button("settings", Rect2(1350, 26, 48, 48), PANEL, LINE)
	icon("gear", 1374, 50, 25, WHITE)

func draw_support() -> void:
	var score := floori(g.habitability()*100)
	var tint := GREEN if score == 100 else GOLD
	box(Rect2(661,117,250,206),Color("081426f2"),Color("345068"),13)
	text(ui.localize("Yaşanabilirlik","Habitability"),674,143,17,WHITE,165)
	text("%d%%"%score,840,143,18,tint,56,HORIZONTAL_ALIGNMENT_RIGHT)
	text(ui.localize("%d kişi","%d crew")%g.levels[19],674,167,14,CYAN,80)
	text(ui.localize("Üretim / Tüketim","Supply / Demand"),749,167,14,MUTED,147,HORIZONTAL_ALIGNMENT_RIGHT)
	var labels := [ui.localize("Enerji","Power")+" kW","O₂ L/s",ui.localize("Tarım / gün","Crops / day"),ui.localize("Protein / gün","Protein / day"),ui.localize("Yatak","Beds")]
	var rows := g.resources()
	for i in rows.size():
		var y := 194+i*28
		var row: Array = rows[i]
		var color := GREEN if row[0]>=row[1] else Color("ff957a")
		text(labels[i],674,y,15,WHITE,111)
		text("%d / %d"%row,782,y,15,color,114,HORIZONTAL_ALIGNMENT_RIGHT)
		draw_rect(Rect2(674,y+5,222,2),LINE)
		draw_rect(Rect2(674,y+5,222*minf(1,float(row[0])/maxi(1,row[1])),2),color)

func draw_field() -> void:
	if ui.walking():
		box(Rect2(96,805,728,52),Color("091327df"),LINE,14)
		var state := str(ui.localize("KOŞU","RUN")) if ui.space.colony.walker.running else str(ui.localize("ASTRONOT","ASTRONAUT"))
		centered(state+"    •    "+ui.localize("WASD: yürü    Shift: koş    Fare: bak    F: dön    Esc: ayarlar","WASD: walk    Shift: run    Mouse: look    F: exit    Esc: settings"),460,837,18,CYAN,706)
		return
	var n: int = ui.planet
	if ui.space.zoom > 1 or ui.space.landed:
		box(Rect2(258,122,404,88),Color("091327df"),LINE,16)
		box(Rect2(23,732,877,51),Color("091327df"),LINE,14)
	if n == 0:
		button("land",Rect2(30,136,202,52),Color("104359"),CYAN,12)
		var caption = ui.localize("Yörüngeye dön","Return to orbit") if ui.space.landed else ui.localize("Ay’a iniş yap","Land on Moon")
		centered(caption,131,169,19,WHITE,192)
	draw_support()
	centered(ui.localize("S E V İ Y E   %02d","L E V E L   %02d") % (n+1), 460, 154, 16, CYAN, 170)
	for side in [-1, 1]:
		draw_line(Vector2(460 + side * 88, 148), Vector2(460 + side * 159, 148), Color("41738d"), 1)
		draw_circle(Vector2(460 + side * 88, 148), 3, CYAN)
	centered(ui.planet_name(n),460,197,36,WHITE,280)
	for side in [-1,1]:
		var x: int = 460+side*171
		if n+side >= 0 and n+side < 8:
			button("next" if side==1 else "prev",Rect2(x-21,151,42,42),PANEL,LINE)
			draw_set_transform(Vector2(x,172),PI if side < 0 else 0.)
			icon("lock" if n+side>ui.unlocked_world() else "next",0,0,22,CYAN)
			draw_set_transform(Vector2.ZERO)
		var zx: int = 800+side*62
		button("in" if side>0 else "out",Rect2(zx-19,737,38,38),PANEL,LINE)
		centered("+" if side>0 else "−",zx,764,25,WHITE,37)
	centered(("%.2f×" if ui.space.zoom < 1 else "%.1f×")%ui.space.zoom,800,763,18,WHITE,70)
	centered(ui.localize("WASD • Q/E: yükseklik • Sürükle: döndür • Astronota tıkla","WASD • Q/E: height • Drag: rotate • Click an astronaut") if ui.space.landed else ui.localize("Sürükle: döndür   •   Tekerlek: yakınlaştır   •   Tesis simgesi: incele","Drag to rotate   •   Scroll to zoom   •   Select facility icon to inspect"),365,761,17,CYAN,674)
	draw_set_transform(Vector2(129,244),0,Vector2(.72,.72))
	box(Rect2(41, 779, 838, 90), Color("0b142bea"), Color("304368"), 16)
	for x in [326, 595]:
		draw_rect(Rect2(x, 802, 1, 44), LINE)
	for i in 3:
		var x := [96, 379, 650][i] as int
		var col := [CYAN, GOLD, Color("fa8b6e")][i] as Color
		icon(["pointer","target","bolt"][i], x, 824, 32, col)
		text(["TIKLAMA GÜCÜ","KRİTİK ŞANSI","KRİTİK HASAR"][i], x + 35, 817, 15, MUTED)
		text(["+" + E.fmt(g.power()), ui.localize("%%%d","%d%%") % g.chance(), "×%d" % g.critical()][i], x + 35, 849, 27, WHITE, 165)

	draw_set_transform(Vector2.ZERO)

func draw_shop() -> void:
	draw_rect(Rect2(920, 100, 520, 800 + position.y), Color("0b1225"))
	draw_rect(Rect2(920, 100, 1, 800), LINE)
	for i in 3:
		var key: String = ["fleet","deep","upgrades"][i]
		var x := 942 + i * 159
		zones[key] = Rect2(x,106,159,66)
		var c := CYAN if i == ui.tab else (WHITE if key == hover else MUTED)
		centered(["Koloni","Derin Uzay","Geliştirmeler"][i],x+79,146,19,c,154)
		draw_rect(Rect2(x,171,158,3 if i == ui.tab else 1),c if i == ui.tab else LINE)
	text("Alım miktarı", 946, 218, 18, MUTED)
	for j in 3:
		var active: bool = ui.mode == [1, 10, 0][j]
		var key: String = ["x1", "x10", "MAX"][j]
		var x := 1163 + j * 86
		button(key, Rect2(x, 192, 78, 38), Color("153a50") if active else PANEL, CYAN if active else LINE)
		centered(key, x + 39, 218, 18, CYAN if active else MUTED, 76)
	var items: Array = [E.COLONY,E.UNITS.slice(6),E.UPGRADES][ui.tab]
	for j in items.size():
		var id: int = items[j]
		var shift := float(presses.get("buy_%d" % id,0))
		var y := 246+j*(65 if ui.tab==0 else 86)
		var h := 61 if ui.tab==0 else 78
		draw_set_transform(Vector2(position.x,0)+Vector2(1180,y+h/2.)*(.04*shift)+Vector2(0,4*shift),0,Vector2.ONE*(1-.04*shift))
		draw_item(id,y,h)
	draw_set_transform(Vector2(position.x,0))
	draw_prestige()

func draw_item(i: int, y: int, h: int) -> void:
	var key := "buy_%d" % i
	var locked := not g.unlocked(i)
	var count := g.quantity(i, ui.mode)
	var price := g.cost(i, count)
	var ready := not locked and price <= g.credits and count > 0
	var line := Color("317582") if ready else LINE
	var surface := Color("10283d") if ready else PANEL
	button(key, Rect2(942, y, 476, h), surface, line, 11)
	y -= int((78-h)/2.)
	if i in E.UNITS or i>=18:
		icon("unit%d" % (i-6 if i>=18 else E.UNITS.find(i)), 987, y + 39, h, Color(.83,.86,1) if locked else Color.WHITE)
	else:
		icon(["pointer","target","chart","bolt","pick","fleet"][E.UPGRADES.find(i)], 987, y + 39, 36, [CYAN,GOLD,GREEN][i%3])
	text(E.NAMES[i], 1032, y + 33, 20, Color("bfcae1") if locked else WHITE, 233)
	var level: int = g.levels[i]
	var info := ""
	if i == 18:
		info = ui.localize("+%d yatak","+%d beds")%(4*count)
	elif i == 19:
		info = ui.localize("+%d kişi","+%d crew")%count
	elif i in E.UNITS:
		info = ui.localize("+%s/sn","+%s/s") % E.fmt((g.production(i, level + count) - g.production(i, level))*g.crew_bonus())
	elif i == 6:
		info = "×" + ("1.65" if count == 1 else E.fmt(pow(1.65, count))) + ui.localize(" güç"," power")
	elif i == 7:
		info = ui.localize("+%%%d şans","+%d%% chance") % (3 * count)
	elif i == 8:
		info = ui.localize("+%%%d hız","+%d%% speed") % (25 * count)
	elif i == 15:
		info = ui.localize("+%d kritik katı","+%d crit multiplier") % count
	elif i == 16:
		info = ui.localize("+%%%.1f gelir/tık","+%.1f%% CPS/click") % (.3*count)
	else:
		info = ui.localize("+%%%d derin üretim","+%d%% deep yield") % (15*count)
	if count == 0:
		info = "Tamamlandı"
	text(ui.localize("Sv. %d","Lv. %d") % level, 1032, y + 59, 16, MUTED, 75)
	text(info, 1106, y + 59, 16, MUTED if locked else GREEN, 156)
	var bg := Color("187870") if ready else Color("1b2944")
	box(Rect2(1272, y + 15, 132, 48), bg, Color("30b8a4") if ready else Color("32445f"), 8)
	if count == 0:
		centered("TAM", 1338, y + 46, 17, MUTED, 120)
		return
	if locked:
		icon("lock", 1294, y + 39, 18, MUTED)
	else:
		icon("coin", 1294, y + 39, 25)
	centered(E.fmt(price), 1353, y + (39 if count > 1 else 46), 19, MUTED if locked else WHITE, 91)
	if count > 1:
		centered("×%d" % count, 1353, y + 56, 14, WHITE, 86)

func draw_prestige() -> void:
	button("prestige", Rect2(942, 779, 476, 90), Color("221d41"), Color("604994"), 12)
	var center := Vector2(987, 824)
	for side in [-1, 1]:
		var points := PackedVector2Array()
		for i in 60:
			var a := i * .084
			points.append(center + Vector2(cos(a), .61 * sin(a)).rotated(-.54) * (.43 * i * side))
		draw_polyline(points, PURPLE, 3.4, true)
	draw_circle(center, 6, WHITE)
	text("Galaksi Devri", 1031, 813, 21, PURPLE)
	var meter := "%s / %s" % [E.fmt(floor(g.earned)), E.fmt(g.target())]
	if g.reward() > 0:
		meter = ui.localize("Hazır   +%d Q","Ready   +%d Q") % g.reward()
	text(meter, 1190, 813, 16, WHITE, 164, HORIZONTAL_ALIGNMENT_RIGHT)
	box(Rect2(1032, 831, 321, 9), Color("443562"), Color.TRANSPARENT, 4)
	var width := minf(1, g.earned / g.target()) * 321
	if width > 0:
		box(Rect2(1032, 831, maxf(3, width), 9), PURPLE, Color.TRANSPARENT, 4)
	icon("next", 1384, 824, 23, PURPLE)

func draw_dialog() -> void:
	draw_rect(Rect2(-position, ui.size), Color("040714ce"))
	box(Rect2(420, 258, 600, 384), Color("101a32"), Color("395077"), 16)
	button("close", Rect2(952, 282, 42, 42), PANEL, LINE)
	icon("close", 973, 303, 24)
	if ui.dialog in ["new","load","overwrite"]:
		draw_slots()
		return
	var settings: bool = ui.dialog == "settings"
	text("Ayarlar" if settings else "Galaksi Devri", 456, 319, 32, CYAN if settings else PURPLE)
	if settings:
		for i in 5:
			var y := 334 + i*45
			var on: bool = [ui.sound.enabled,ui.motion,ui.fullscreen(),ui.english,ui.music_on][i]
			button(["audio","motion","screen","language","music"][i],Rect2(455,y,530,40),Color("182744"),LINE)
			text(["Ses efektleri","Hareket ve sarsıntı","Tam ekran  •  F11","Dil / Language",ui.localize("Müzik","Music")][i],471,y+30,19)
			var value := "Açık" if on else "Kapalı"
			if i == 3:
				value = "English" if on else "Türkçe"
			text(value,810,y+30,19,GREEN if on or i==3 else MUTED,155,HORIZONTAL_ALIGNMENT_RIGHT)
		if not ui.menu:
			button("main_menu",Rect2(455,563,254,53),PANEL,LINE)
			centered(ui.localize("Ana Menü","Main Menu"),582,598,20,WHITE,240)
			button("save",Rect2(721,563,264,53),Color("15796f"),GREEN)
			centered("Şimdi kaydet",853,598,20,WHITE,250)
		else:
			button("back",Rect2(455,563,530,53),PANEL,LINE)
			centered(ui.localize("Geri","Back"),720,598,20,WHITE,500)
	else:
		text("Bu turda kazanılan kredi", 456, 368, 19, MUTED)
		text(E.fmt(g.earned), 765, 368, 21, GOLD, 215, HORIZONTAL_ALIGNMENT_RIGHT)
		text("Kalıcı Kuantum Çarpanı", 456, 409, 19, MUTED)
		var future := 1.0 + .3 * log(1.0 + g.quantum + g.reward()) / log(2.0)
		text("×%s  →  ×%s" % [E.fmt(g.multiplier()), E.fmt(future)], 720, 409, 21, PURPLE, 260, HORIZONTAL_ALIGNMENT_RIGHT)
		text(ui.localize("Hedef: %s kredi + %s","Goal: %s credits + %s") % [E.fmt(g.target()), translate_text(E.NAMES[E.UNITS[g.required_sector()-1]])], 456, 460, 18, WHITE, 528)
		text("Devirde filo ve geliştirmeler sıfırlanır.", 456, 498, 18, MUTED)
		text("Yeni galaksiye 30 krediyle başlarsın.", 456, 529, 18, MUTED)
		if g.reward() > 0:
			button("confirm", Rect2(455, 563, 530, 53), Color("63449f"), PURPLE)
			centered("Sıfırla ve yeni galaksiye geç", 720, 598, 20, WHITE, 500)
		else:
			box(Rect2(455, 563, 530, 53), Color("1b2944"), LINE)
			centered("Devir hedeflerini tamamla", 720, 598, 20, MUTED, 500)

var presses := {}

func pulse(key: String) -> void:
	presses[key] = 1.0
	queue_redraw()

func _process(delta: float) -> void:
	for key in presses.keys():
		presses[key] -= delta * 5
		if presses[key] <= 0:
			presses.erase(key)
		queue_redraw()

func draw_slots() -> void:
	if ui.dialog == "overwrite":
		text(ui.localize("Kayıt değiştirilsin mi?","Replace save?"),455,316,28)
		centered(ui.localize("%d. yuvadaki ilerlemen silinecek.","Progress in slot %d will be replaced.")%(ui.pending+1),720,414,22,GOLD,535)
		button("replace",Rect2(458,501,524,60),Color("813949"),Color("cd6d72"))
		centered(ui.localize("Onayla ve yeni oyuna başla","Confirm and start over"),720,539,21,WHITE,490)
		return
	var fresh: bool = ui.dialog == "new"
	var heading: String = ui.localize("Yeni oyun","New game") if fresh else ui.localize("Kayıtlar","Saved games")
	text(heading,456,318,30,CYAN)
	for i in 3:
		var data: Dictionary = ui.slots[i]
		var y := 345+90*i
		var rect := Rect2(456,y,528,78)
		if fresh or not data.is_empty():
			button("slot_%d"%i,rect,PANEL,Color("3c5b80"))
		else:
			box(rect,PANEL,LINE)
		centered("0%d"%(i+1),504,y+49,26,CYAN,70)
		if data.is_empty():
			text(ui.localize("Boş yuva","Empty slot"),555,y+47,20,MUTED)
		else:
			var day := Time.get_datetime_string_from_unix_time(int(data.time),true).left(16)
			text(ui.planet_name(data.get("planet",0))+"   •   "+E.fmt(data.credits),555,y+32,21,WHITE,400)
			text(day+" UTC",555,y+58,16,MUTED)

func draw_menu() -> void:
	var tilt: float = .38+.035*sin(ui.menu_time*.18)
	draw_set_transform(Vector2(720,428),0,Vector2(1,tilt/sqrt(1+tilt*tilt)))
	for radius in ui.solar.DIST:
		if radius>0:
			draw_arc(Vector2.ZERO,radius,0,TAU,240,Color("4a709a99"),1.55,true)
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(glow,Rect2(448,156,544,544),false,Color(1,.44,.08,.79))
	draw_texture_rect(ui.solar.get_texture(),Rect2(0,118,1440,620),false)
	centered("S O L A R   S Y S T E M",720,93,54,WHITE,960)
	centered("M  I  N  I  N  G",720,146,33,GOLD,640)
	var actions := ["new","load","settings","quit"]
	var captions := [ui.localize("Yeni Oyun","New Game"),ui.localize("Kayıtlar","Saved Games"),ui.localize("Ayarlar","Settings"),ui.localize("Oyundan Çık","Quit Game")]
	if ui.slot >= 0:
		actions.push_front("start")
		captions.push_front(ui.localize("Devam Et","Continue"))
	for i in actions.size():
		var x := 720+int((i-(actions.size()-1)*.5)*255)
		button(actions[i],Rect2(x-118,750,236,66),Color("146674") if i==0 else PANEL,CYAN if i==0 else LINE,11)
		centered(captions[i],x,791,22,WHITE,222)
	centered("Planet textures: Solar System Scope, CC BY 4.0",720,870,14,MUTED,700)
	if ui.start_error:
		centered(ui.localize("Sahne yüklenemedi.","Scene failed to load."),720,710,18,GOLD,580)

func translate_text(s: String) -> String:
	if not ui.english:
		return s
	return EN.get(s,s)

const EN := {
	"Cam Yaşam Alanı":"Glass Habitat","Astronot":"Astronaut",
	"DERİN UZAY":"DEEP SPACE","MADENCİLİĞİ":"MINING","Devam et":"Continue","Oyuna başla":"Play",
	"Ayarlar":"Settings","Tam ekran  •  F11":"Fullscreen  •  F11","Ses efektleri":"Sound effects",
	"Hareket ve sarsıntı":"Motion and shake","Açık":"On","Kapalı":"Off","Şimdi kaydet":"Save now",
	"Kayıt yazılamadı":"Save failed","Oyun kaydedildi":"Game saved","KREDİ":"CREDITS",
	"SANİYELİK GELİR":"CREDITS PER SECOND","KUANTUM":"QUANTUM","Kazmak için tıkla":"Click to mine",
	"Madencilik aktif":"Mining active","TIKLAMA GÜCÜ":"CLICK POWER","KRİTİK ŞANSI":"CRIT CHANCE",
	"KRİTİK HASAR":"CRIT DAMAGE","Koloni":"Colony","Derin Uzay":"Deep Space",
	"Geliştirmeler":"Upgrades","Alım miktarı":"Buy amount","Tamamlandı":"Complete","TAM":"MAX",
	"Galaksi Devri":"Galaxy Reset","Bu turda kazanılan kredi":"Credits earned this run",
	"Kalıcı Kuantum Çarpanı":"Quantum multiplier","Devirde filo ve geliştirmeler sıfırlanır.":"Your fleet and upgrades will reset.",
	"Yeni galaksiye 30 krediyle başlarsın.":"You start the new galaxy with 30 credits.",
	"Sıfırla ve yeni galaksiye geç":"Reset and enter a new galaxy","Devir hedeflerini tamamla":"Complete both goals to reset",
	"En yüksek seviye":"Max level","Yeterli kredi yok":"Not enough credits",
	"Güneş Paneli":"Solar Array","Oksijen Tesisi":"Oxygen Plant","Sera Gazı Üretici":"Greenhouse Gas Unit",
	"Toprak Tarımı Serası":"Soil Greenhouse","Hayvancılık Serası":"Livestock Dome","Alg Biyoreaktörü":"Algae Bioreactor",
	"Tıklama Gücü":"Click Power","Kritik Şansı":"Critical Chance","Otomasyon Hızı":"Automation Speed",
	"Kobalt Kruvazörü":"Cobalt Cruiser","Plazma Ocağı":"Plasma Furnace","İyon Filosu":"Ion Fleet",
	"Yıldız Dövümhanesi":"Star Forge","Nötron Sondası":"Neutron Probe","Tekillik İstasyonu":"Singularity Station",
	"Kritik Hasar":"Critical Damage","Cevher Aktarımı":"Ore Transfer","Derin Uzay Lojistiği":"Deep Space Logistics",
	"Orion Kuşağı":"Orion Belt","Vega Geçidi":"Vega Passage","Atlas Bulutsusu":"Atlas Nebula",
	"Sirius Yörüngesi":"Sirius Orbit","Nova Çekirdeği":"Nova Core","Andromeda Hattı":"Andromeda Line",
	"Dyson Sistemi":"Dyson System","Kobalt Denizi":"Cobalt Sea","Vela Yarığı":"Vela Rift",
	"İyon Fırtınası":"Ion Storm","Titan Ocağı":"Titan Forge","Pulsar Sınırı":"Pulsar Frontier","Olay Ufku":"Event Horizon"
}
