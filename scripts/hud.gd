extends Control

const E := preload("res://scripts/economy.gd")
const WHITE := Color("f3f7ff")
const CYAN := Color("53e6f5")
const GOLD := Color("ffcf55")
const GREEN := Color("51ecc1")
const PURPLE := Color("c29aff")
const MUTED := Color("9caecc")
const LINE := Color("293956")
const PANEL := Color("111c34")
const FACE := preload("res://art/Oxanium.ttf")
var ui
var g: E
var zones := {}
var hover := ""
const WEIGHT_TAG := 0x77676874 # OpenType wght
var bold := FontVariation.new()
var medium := FontVariation.new()
var icons := {}

func _ready() -> void:
	g = ui.game
	for font in [bold, medium]:
		font.base_font = FACE
		font.variation_opentype = { WEIGHT_TAG: 750 if font == bold else 550 }
	for key in ["gear","target","next","fleet","up","audio","silent","chart","atom","bolt",
			"lock","pointer","check","close","info"]:
		icons[key] = load("res://art/" + key + ".svg")
	for key in ["pick","coin","unit0","unit1","unit2","unit3","unit4","unit5"]:
		icons[key] = load("res://art/" + key + ".png")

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
	draw_field()
	draw_shop()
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
	draw_rect(Rect2(0, 0, 1440, 100), Color("090f21"))
	draw_rect(Rect2(0, 99, 1440, 1), LINE)
	icon("pick", 55, 49, 62)
	text("UZAY MADEN", 98, 47, 26)
	text("FİLOSU", 98, 74, 25, CYAN)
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

func draw_field() -> void:
	var n := g.sector()
	centered("S E K T Ö R   %02d" % (n+1), 460, 154, 16, CYAN, 170)
	for side in [-1, 1]:
		draw_line(Vector2(460 + side * 88, 148), Vector2(460 + side * 159, 148), Color("41738d"), 1)
		draw_circle(Vector2(460 + side * 88, 148), 3, CYAN)
	centered(ui.SECTORS[n], 460, 197, 36, WHITE, 590)
	if g.income() == 0 or hover == "mine":
		icon("pointer", 348, 727, 23, CYAN)
		text("Kazmak için tıkla", 371, 734, 21, WHITE)
	else:
		centered("Madencilik aktif", 460, 734, 19, CYAN, 300)
	box(Rect2(41, 779, 838, 90), Color("0b142bea"), Color("304368"), 16)
	for x in [326, 595]:
		draw_rect(Rect2(x, 802, 1, 44), LINE)
	for i in 3:
		var x := [96, 379, 650][i] as int
		var col := [CYAN, GOLD, Color("fa8b6e")][i] as Color
		icon(["pointer","target","bolt"][i], x, 824, 32, col)
		text(["TIKLAMA GÜCÜ","KRİTİK ŞANSI","KRİTİK HASAR"][i], x + 35, 817, 15, MUTED)
		text(["+" + E.fmt(g.power()), "%%%d" % g.chance(), "×5"][i], x + 35, 849, 27, WHITE, 165)

func draw_shop() -> void:
	draw_rect(Rect2(920, 100, 520, 800), Color("0b1225"))
	draw_rect(Rect2(920, 100, 1, 800), LINE)
	for i in 2:
		var key := "fleet" if i == 0 else "upgrades"
		var x := 942 + i * 239
		zones[key] = Rect2(x, 106, 238, 66)
		var c := CYAN if i == ui.tab else (WHITE if key == hover else MUTED)
		icon("fleet" if i == 0 else "up", x + 32, 139, 25, c)
		text("Filo & Tesisler" if i == 0 else "Geliştirmeler", x + 56, 146, 22, c)
		draw_rect(Rect2(x, 171, 238, 3 if i == ui.tab else 1), c if i == ui.tab else LINE)
	text("Alım miktarı", 946, 218, 18, MUTED)
	for j in 3:
		var active: bool = ui.mode == [1, 10, 0][j]
		var key: String = ["x1", "x10", "MAX"][j]
		var x := 1163 + j * 86
		button(key, Rect2(x, 192, 78, 38), Color("153a50") if active else PANEL, CYAN if active else LINE)
		centered(key, x + 39, 218, 18, CYAN if active else MUTED, 76)
	for j in (6 if ui.tab == 0 else 3):
		draw_item(j + ui.tab * 6, 246 + 86 * j)
	if ui.tab == 1:
		draw_guide()
	draw_prestige()

func draw_item(i: int, y: int) -> void:
	var key := "buy_%d" % i
	var locked := not g.unlocked(i)
	var count := g.quantity(i, ui.mode)
	var price := g.cost(i, count)
	var ready := not locked and price <= g.credits and count > 0
	var line := Color("317582") if ready else LINE
	var surface := Color("10283d") if ready else PANEL
	button(key, Rect2(942, y, 476, 78), surface, line, 11)
	if i < 6:
		icon("unit%d" % i, 987, y + 39, 62, Color(.83,.86,1) if locked else Color.WHITE)
	else:
		icon(["pointer","target","chart"][i-6], 987, y + 39, 36, [CYAN,GOLD,GREEN][i-6])
	text(E.NAMES[i], 1032, y + 33, 20, Color("bfcae1") if locked else WHITE, 233)
	var level: int = g.levels[i]
	var info := ""
	if i < 6:
		info = "+%s/sn" % E.fmt(g.production(i, level + count) - g.production(i, level))
	elif i == 6:
		info = "×" + ("1.65" if count == 1 else E.fmt(pow(1.65, count))) + " güç"
	elif i == 7:
		info = "+%" + str(3 * count) + " şans"
	else:
		info = "×" + E.fmt(pow(1.4, count)) + " hız"
	if count == 0:
		info = "Tamamlandı"
	text("Sv. %d" % level, 1032, y + 59, 16, MUTED, 75)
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

func draw_guide() -> void:
	box(Rect2(942, 513, 476, 236), PANEL, LINE)
	icon("info", 974, 546, 23, CYAN)
	text("Üretim bonusları", 995, 553, 21)
	var lines := ["Her tesis 25, 50 ve 100. seviyede, ardından",
		"her 100 seviyede üretimini ikiye katlar.",
		"Tıklamalara saniyelik gelirin %5’i eklenir.",
		"Kritik şansı en fazla %50 olur.",
		"Otomasyon çarpanı   ×" + E.fmt(g.speed())]
	for i in lines.size():
		text(lines[i], 965, 590 + i * 31, 17, CYAN if i == 4 else MUTED, 430, HORIZONTAL_ALIGNMENT_LEFT, false)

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
	var meter := "%s / 10M" % E.fmt(floor(g.earned))
	if g.reward() > 0:
		meter = "Hazır   +%s" % E.fmt(g.reward() * 0.5)
	text(meter, 1190, 813, 16, WHITE, 164, HORIZONTAL_ALIGNMENT_RIGHT)
	box(Rect2(1032, 831, 321, 9), Color("443562"), Color.TRANSPARENT, 4)
	var width := minf(1, g.earned / E.THRESHOLD) * 321
	if width > 0:
		box(Rect2(1032, 831, maxf(3, width), 9), PURPLE, Color.TRANSPARENT, 4)
	icon("next", 1384, 824, 23, PURPLE)

func draw_dialog() -> void:
	draw_rect(Rect2(0, 0, 1440, 900), Color("040714ce"))
	box(Rect2(420, 258, 600, 384), Color("101a32"), Color("395077"), 16)
	button("close", Rect2(952, 282, 42, 42), PANEL, LINE)
	icon("close", 973, 303, 24)
	var settings: bool = ui.dialog == "settings"
	text("Ayarlar" if settings else "Galaksi Devri", 456, 319, 32, CYAN if settings else PURPLE)
	if settings:
		for i in 2:
			var y := 352 + i*62
			var on: bool = ui.sound.enabled if i == 0 else ui.space.motion
			button("audio" if i == 0 else "motion", Rect2(455, y, 530, 52), Color("182744"), LINE)
			text("Ses efektleri" if i == 0 else "Hareket ve sarsıntı", 471, y + 34, 19)
			text("Açık" if on else "Kapalı", 859, y + 34, 19, GREEN if on else MUTED, 106, HORIZONTAL_ALIGNMENT_RIGHT)
		text("Otomatik kayıt her 5 saniyede bir yapılır.", 457, 508, 18, MUTED)
		text("Çevrimdışı kazanç en fazla 8 saat birikir.", 457, 536, 18, MUTED)
		button("save", Rect2(455, 563, 530, 53), Color("15796f"), GREEN)
		centered("Şimdi kaydet", 720, 598, 21, WHITE, 500)
	else:
		text("Bu turda kazanılan kredi", 456, 368, 19, MUTED)
		text(E.fmt(g.earned), 765, 368, 21, GOLD, 215, HORIZONTAL_ALIGNMENT_RIGHT)
		text("Kalıcı Kuantum Çarpanı", 456, 409, 19, MUTED)
		var future := g.multiplier() + g.reward() * .5
		text("×%s  →  ×%s" % [E.fmt(g.multiplier()), E.fmt(future)], 720, 409, 21, PURPLE, 260, HORIZONTAL_ALIGNMENT_RIGHT)
		text("Her 10M, 40M, 90M… eşiğinde +0.5 çarpan kazanırsın.", 456, 460, 18, WHITE, 528)
		text("Devirde filo ve geliştirmeler sıfırlanır.", 456, 498, 18, MUTED)
		text("Yeni galaksiye 30 krediyle başlarsın.", 456, 529, 18, MUTED)
		if g.reward() > 0:
			button("confirm", Rect2(455, 563, 530, 53), Color("63449f"), PURPLE)
			centered("Sıfırla ve yeni galaksiye geç", 720, 598, 20, WHITE, 500)
		else:
			box(Rect2(455, 563, 530, 53), Color("1b2944"), LINE)
			centered("Devir için 10M kredi kazan", 720, 598, 20, MUTED, 500)
