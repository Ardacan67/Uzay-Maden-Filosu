extends Node2D

const CENTER := Vector2(460, 458)
const BELT := preload("res://art/belt.png")
const ORE := preload("res://art/ore.png")
const RUBBLE := preload("res://art/rubble.png")
const TINT := ["7abaff", "42eaff", "52ffb0", "ffe967", "ff8a50", "ff63bc", "bb7aff","60b7ff","fa7939","50eaff","ffc26d","aa83ff","ff5c96"]
var ships := []
var sector := 0
var t := 0.0
var motion := true
var hover := false
var flash := 0.0
var sparks := []
var stars := []
var glow: GradientTexture2D
var stone: Sprite2D
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for i in 12:
		ships.append(load("res://art/unit%d.png" % i))
	rng.seed = 918273
	for i in 200:
		stars.append(Vector2(rng.randf_range(0, 920), rng.randf_range(100, 880)))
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
	stone = Sprite2D.new()
	stone.texture = ORE
	add_child(stone)
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform float hue = 0.;
void fragment(){
	vec4 tex = COLOR;
	vec3 k = vec3(0.57735);
	vec3 c = tex.rgb;
	vec3 shifted = c*cos(hue)+cross(k,c)*sin(hue)+k*dot(k,c)*(1.-cos(hue));
	COLOR = vec4(mix(c,shifted,smoothstep(.05,.32,c.r-c.b)),tex.a);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	stone.material = mat
	set_sector(0)

func set_sector(index: int) -> void:
	sector = index
	stone.material.set_shader_parameter("hue", [0., .16, 1.3, 2.2, 2.85, -1.46, -.68, 3.6, .35, 2.6, -.24, -1.95, -1.05][sector])

func impact(critical: bool) -> void:
	flash = 1.6 if critical else 1.0
	if motion:
		for i in (32 if critical else 14):
			var angle := randf() * TAU
			sparks.append([Vector2.from_angle(angle), randf_range(85, 320), randf_range(.25, .54), 0.0])

func _process(delta: float) -> void:
	if motion:
		t += delta
	flash = maxf(flash - delta * 7, 0)
	stone.position = CENTER + Vector2(0, 5 * sin(t * 1.7))
	if motion:
		stone.position += Vector2(randf_range(-4, 4), randf_range(-4, 4)) * flash
	stone.rotation = .037 * sin(.72 * t)
	stone.scale = Vector2.ONE * (2.08 - (flash * .105 if motion else 0.0) + (.045 if hover else 0.0))
	stone.self_modulate = Color.WHITE * (1 + flash * .42 + (.08 if hover else 0.0))
	for i in range(sparks.size() - 1, -1, -1):
		sparks[i][3] += delta
		if sparks[i][3] > sparks[i][2]:
			sparks.remove_at(i)
	queue_redraw()

func halo(pos: Vector2, radius: float, color: Color) -> void:
	draw_texture_rect(glow, Rect2(pos - Vector2.ONE * radius, Vector2.ONE * radius * 2), false, color)

func orbit(a: float, r: float) -> Vector2:
	return CENTER + Vector2(cos(a) * r, sin(a) * r * .645).rotated(-.21)

func ship(i: int, pos: Vector2, size: float) -> void:
	var nozzle := pos + Vector2(-.27, .27) * size if i == 2 else pos + Vector2(0, .18) * size
	halo(nozzle, 39 + sin(t * 9) * 5, Color(.1, .66, 1, .6))
	if i in [0, 1, 4, 8, 10] and sector > 0:
		var target := CENTER + (pos - CENTER).normalized() * 133
		draw_line(pos, target, Color(.1,.68,1,.23), 6, true)
		draw_line(pos, target, Color(.4,1,1,.8 + .2 * sin(t * 12)), 1.5, true)
	draw_texture_rect(ships[i], Rect2(pos - Vector2.ONE * size * .5, Vector2.ONE * size), false)

func _draw() -> void:
	var pad := position
	draw_texture_rect(BELT, Rect2(-pad.x, -pad.y, 920 + 2*pad.x, 900 + pad.y * 2), false)
	var accent := Color(TINT[sector])
	halo(CENTER, 400, Color(accent, .20 + sector * .045))
	for i in 58 + sector * 10:
		var point: Vector2 = stars[i]
		var lum := .56 + .42 * sin(i + t * (i % 4 + 1))
		if i % 4 == 0:
			halo(point, 15, Color(.3, .69, 1, lum * .67))
			draw_line(point - Vector2(5, 0), point + Vector2(5, 0), Color(.62,.77,1,lum), 1.4)
			draw_line(point - Vector2(0, 6), point + Vector2(0, 6), Color(.62,.77,1,lum), 1.4)
		draw_rect(Rect2(point, Vector2(2,2)), Color(1,1,1,lum))
	for r in [[56,631,71],[141,562,32],[755,276,49],[847,319,23],[825,677,100],
			[744,638,31],[723,675,15],[179,714,23],[192,254,20],[126,600,15],[693,215,17],[263,689,32]]:
		var pos := Vector2(r[0], r[1] + 6 * cos(t * .6 + r[0]))
		draw_set_transform(pos, r[0] + .07 * t)
		draw_texture_rect(RUBBLE, Rect2(-r[2]*.5,-r[2]*.5,r[2],r[2]), false, Color(.68,.7,1,.77))
	draw_set_transform(Vector2.ZERO)
	for j in 1 + int(sector >= 3) + int(sector >= 5):
		var radius := 338.0 - j * 36
		for i in 140:
			var a := TAU * i / 140.0 + t * .035
			draw_line(orbit(a, radius), orbit(a + .021, radius), Color(accent, .45 - j*.12), 1.3, true)
	halo(CENTER, 240, Color(1,.37,.1,.2 + flash*.35))
	ship(2, orbit(2.96 + t * .22, 338), 76)
	for i in sector:
		ship(i, orbit(2.96 + t * .22 + (i + 1) * TAU / (sector + 1), 338 - (i%2) * 32), 58)
	for i in 28 + 7 * sector:
		var pos := CENTER + Vector2.from_angle(i * 42.4 + t * .12) * (174 + i%9 * 6)
		var alpha := .52 + .48 * sin(t * 2.4 + i)
		draw_rect(Rect2(pos, Vector2.ONE * (2 + i%3)), Color("ffc55f", alpha))
	for s in sparks:
		var pos: Vector2 = CENTER + s[0] * (126 + s[1] * s[3])
		draw_line(pos, pos + s[0] * 11, Color(1,.73,.21,1.0-s[3]/s[2]),4)
