extends Control
## UI for the party's bonbon tin. The caller owns the answer and button text.
signal picked(index: int)

const Art = preload("res://scripts/cast_art.gd")
const FRAME := Vector2(960, 380)
const CENTER := FRAME / 2.0
const CELL := Rect2(-160, -69, 320, 190)
const BONBON := Rect2(-89, -57, 178, 114)
const TICKET := Rect2(-398, -134, 796, 268)
const HALF_FOIL := Rect2(-5, -146, 474, 292)
const GOLD := "url(#gold)"
const ROSE := "url(#pink)"
const INK := "#32152d"
const PAPER := "#fff8ce"
const STARS := [Color("fff69d"), Color("ff84a5"), Color("9afff3"), Color("fffde0")]

# Original deco showcard capitals. Their center lines are stamped several
# times, with a burgundy shadow and a thin engraved gold highlight.
const CAPS := {
	"G": "M30 11Q30 3 18 3Q5 3 5 16V42Q5 55 18 55Q30 55 30 43V31H20",
	"O": "M5 16Q5 3 18 3Q31 3 31 16V42Q31 55 18 55Q5 55 5 42Z",
	"L": "M5 3V55H30",
	"D": "M5 3H12Q30 3 30 20V38Q30 55 12 55H5Z",
	"E": "M30 3H5V55H31M5 29H23",
	"N": "M5 55V3L30 55V3",
	"T": "M3 3H33M18 3V55",
	"I": "M18 3V55M9 3H27M9 55H27",
	"C": "M30 14Q30 3 18 3Q5 3 5 16V42Q5 55 18 55Q30 55 30 44",
	"K": "M5 3V55M30 3L6 31L31 55"
}
static var _textures: Dictionary = {}
var _options: Array = []
var _last := -1
var _won := false
var _reduced := false
var _clock := 0.0
var _hover := -1
var _focus := -1
var _pressed := -1
var _font := FontVariation.new()

func _init() -> void:
	size = FRAME
	clip_contents = true
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_font.base_font = preload("res://assets/fonts/Outfit.ttf")
	_font.variation_opentype = {2003265652: 800.0}
	mouse_exited.connect(_exit_tin)
	visibility_changed.connect(_update_processing)
	set_process(false)

func present(options: Array, picked_index: int, won: bool, reduced_motion: bool) -> void:
	_options = options.duplicate(true)
	_last = picked_index
	_won = won
	_reduced = reduced_motion
	_clock = 0.0
	_focus = -1
	_exit_tin()
	_update_processing()

func focus_option(index: int) -> void:
	_focus = index
	queue_redraw()

func _update_processing() -> void:
	set_process(not _reduced and is_visible_in_tree() and (_won or _options.size() == 6))

func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()

func _exit_tin() -> void:
	_hover = -1
	_pressed = -1
	mouse_default_cursor_shape = CURSOR_ARROW
	queue_redraw()

func _slot(at: Vector2) -> int:
	if not Rect2(Vector2.ZERO, FRAME).has_point(at) or fmod(at.y, 190.0) >= 128: return -1
	return floori(at.x / 320.0) + 3 * floori(at.y / 190.0)

func _gui_input(event: InputEvent) -> void:
	if _won or _options.size() != 6: return
	if event is InputEventMouseMotion:
		_hover = _slot(event.position)
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if _hover >= 0 else CURSOR_ARROW
		queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		var index := _slot(event.position)
		if event.pressed:
			_pressed = index
		else:
			var click := index >= 0 and _pressed == index
			_pressed = -1
			if click: picked.emit(index)

func _draw() -> void:
	if _won:
		_reveal()
		return
	if _options.size() != 6: return
	for i in 6:
		var sweet: Dictionary = _options[i]
		var selected := i == _last
		var highlighted := i == (_hover if _hover >= 0 else _focus)
		var center := Vector2(160 + (i % 3) * 320, 69 + (i / 3) * 190)
		draw_set_transform(center)
		_paint("velvet", CELL)
		if highlighted:
			_paint("glow", CELL)
			draw_arc(Vector2.ZERO, 59, 0.0, TAU, 72, Color("7effde"), 2.8, true)
		var bite := 0.0 if _reduced or not selected else (1.0 - smoothstep(0.0, 0.5, _clock)) * sin(32.0 * _clock)
		var base := 1.05 if highlighted else 1.0
		draw_set_transform(center + Vector2(4 * bite, 0), 0.08 * bite, Vector2.ONE * base)
		if selected:
			_paint("bite", BONBON)
			_cross()
		else:
			_paint(sweet.shape + "_" + sweet.foil, BONBON)
			var shine := 0.85 if _reduced else 0.56 + 0.44 * sin(_clock * 2.7 + i * 4.1)
			_spark(Vector2(-32,-24), 5 + shine * 8, Color.WHITE)
			_spark(Vector2(37,13), 8 - shine * 4, Color("fffcab"))

func _cross() -> void:
	var at := Vector2(66,-29)
	draw_circle(at, 15, Color(INK), true, -1, true)
	draw_circle(at, 12, Color("ff6a8d"), true, -1, true)
	for side in [-1,1]:
		draw_line(at + Vector2(-5,side*5), at + Vector2(5,-side*5), Color(INK), 3, true)

func _spark(at: Vector2, radius: float, tint: Color) -> void:
	for axis in [Vector2.UP, Vector2.RIGHT]:
		var points := PackedVector2Array([at + axis * radius, at + axis.orthogonal() * radius * 0.19, at - axis * radius, at - axis.orthogonal() * radius * 0.19])
		draw_colored_polygon(points, tint)

func _reveal() -> void:
	# On a still frame the foil is already open. In motion the two mirrored
	# sides part, then light runs along the gold lettering.
	var open := 1.0 if _reduced else smoothstep(0.09, 1.17, _clock)
	var pop := 1.0 if _reduced else smoothstep(0.05, 0.91, _clock)
	var rock := 0.0 if _reduced else sin(_clock * 6.8) * exp(-2 * _clock)
	draw_set_transform(CENTER)
	_paint("burst", Rect2(-CENTER, FRAME))
	for i in 34:
		var angle := i * 2.4
		var glint := 0.8 if _reduced else 0.65 + 0.35 * sin(_clock * 3.6 + i * 2.6)
		var ray := Vector2.from_angle(angle)
		var distance := ray * (0.35 + 0.65 * open) / maxf(absf(ray.x)/457, absf(ray.y)/175)
		_spark(distance * (0.85 + 0.045 * (i % 4)), glint * (8 + (i % 3) * 4), STARS[i%4])
	var lean := -0.042 + 0.1 * rock
	draw_set_transform(CENTER, lean, Vector2.ONE * (0.77 + 0.23 * pop + 0.055 * sin(PI * open)))
	_paint("ticket", TICKET)
	_type("L O S T    W A G E S", -91, -73, 20, Color(INK))
	_type("ADMIT ONE   /   ROOM 69", -91, 90, 26, Color(PAPER))
	_type("Nº 0069", 276, 98, 18, Color(INK))
	for i in 5:
		var brightness := 1.0 if _reduced else maxf(0.0, cos(_clock * 3.5 - i * 1.6))
		_spark([Vector2(-299,-38),Vector2(-118,40), Vector2(83,-33), Vector2(238,-51), Vector2(351,10)][i], 4 + 13 * brightness, Color(PAPER))
	if open < 1.0:
		var foil := "pink"
		if _last >= 0 and _last < _options.size(): foil = _options[_last].foil
		for side in [-1,1]:
			draw_set_transform(CENTER + Vector2(560 * side,62) * open, side * open * 0.33, Vector2(side, 1.0 - open * 0.12))
			_paint("foil_" + foil, HALF_FOIL)

func _type(copy: String, x: float, y: float, font_size: int, color: Color) -> void:
	draw_string(_font, Vector2(x - 200, y), copy, HORIZONTAL_ALIGNMENT_CENTER, 400, font_size, color)

func _paint(key: String, bounds: Rect2) -> void:
	if not _textures.has(key):
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="%d %d %d %d">' % [
			bounds.size.x, bounds.size.y, bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y]
		var image := Image.new()
		if image.load_svg_from_string(svg + _colors() + _illustration(key) + "</svg>", 2.0) != OK:
			push_error("Could not paint " + key)
			return
		image.fix_alpha_edges()
		image.generate_mipmaps()
		_textures[key] = ImageTexture.create_from_image(image)
	draw_texture_rect(_textures[key], bounds, false)

func _colors() -> String:
	return "<defs>" + Art.gradient("pink","#fff0ec","#ff2389","#730134") \
		+ Art.gradient("blue","#deffff","#15cceb","#1c2182") \
		+ Art.gradient("cocoa","#f09e57","#8a3820","#3c0e25") \
		+ Art.gradient("gold","#ffffa5","#f3a348","#813324") \
		+ '<linearGradient id="foil" x1="0" y1="1" x2=".9" y2="0"><stop stop-color="#d37827"/><stop offset=".25" stop-color="#ffce51"/><stop offset=".42" stop-color="#fff89f"/><stop offset=".59" stop-color="#ffc240"/><stop offset=".8" stop-color="#fff080"/><stop offset="1" stop-color="#da7e1a"/></linearGradient>' \
		+ '<radialGradient id="velvet"><stop stop-color="#9d3258"/><stop offset="1" stop-color="#2c0c24"/></radialGradient>' \
		+ '<radialGradient id="burst"><stop stop-color="#ffe688"/><stop offset=".67" stop-color="#9b1f58"/><stop offset="1" stop-color="#1d1239"/></radialGradient>' \
		+ '<radialGradient id="glow"><stop stop-color="#2bffc4" stop-opacity=".7"/><stop offset="1" stop-color="#65dbed" stop-opacity="0"/></radialGradient></defs>'

func _illustration(id: String) -> String:
	match id:
		"velvet": return _velvet()
		"glow": return Art.dot(0,0,125,76,"url(#glow)")
		"ticket": return _ticket()
		"burst": return _burst()
		"bite": return _bite()
	var parts := id.split("_")
	if parts[0] == "foil": return _foil(parts[1])
	return _bonbon(parts[0], parts[1])

func _velvet() -> String:
	var art := Art.path("M-160 -69H160V121H-160Z", GOLD)
	art += '<rect x="-156" y="-65" width="312" height="182" rx="14" fill="url(#velvet)" stroke="#370f24" stroke-width="4"/>'
	art += '<rect x="-149" y="-58" width="298" height="168" rx="12" fill="none" stroke="#b97047" stroke-width="1.5"/>'
	for side in [-1,1]:
		art += '<g transform="scale(%d 1)">' % side
		art += Art.line("M85 -51H135L142 -44V35L135 43H85L138 -4Z", GOLD, 1.4)
		art += Art.path("M87 -4L102 -15L119 -4L102 7Z", GOLD)
		art += Art.dot(102,-4,5,5,INK)
		art += Art.dot(86,-4,3,3,GOLD)
		art += "</g>"
	art += Art.dot(0,3,65,55,"#1c0618")
	art += Art.dot(0,-1,63,54,"#71353b",2.4)
	for i in 36:
		art += '<g transform="scale(1.15 1) rotate(%d)">' % (10*i)
		art += Art.path("M-5 -50L0 -57L5 -50L3 -27L-3 -27Z", GOLD, 1.3)
		art += Art.path("M0 -56L5 -50L3 -29Z", "#8b362b")
		art += "</g>"
	return art + Art.dot(0,0,51,44,"#48172e",2.3)

func _shape(shape: String) -> String:
	match shape:
		"star": return "M0 -45L15 -17L49 -14L25 10L31 40L0 25L-31 40L-25 10L-49 -14L-15 -17Z"
		"heart": return "M0 40C-13 31 -51 10 -48 -16C-45 -43 -14 -48 0 -30C14 -48 45 -43 48 -16C51 10 13 31 0 40Z"
		"lips": return "M-67 0C-34 -11 -28 -44 0 -24C28 -44 34 -11 67 0Q39 34 0 33Q-39 34 -67 0Z"
	return ""

func _bonbon(shape: String, foil: String) -> String:
	var d := _shape(shape)
	var art := '<g transform="translate(0 5)">' + Art.path(d,"#360e28",4.8) + '</g>'
	art += Art.path(d, "url(#%s)" % foil, 3.5, INK)
	art += '<g transform="scale(.94)">' + Art.line(d, "#f9cfe4" if foil == "pink" else "#81faff", 1.8) + '</g>'
	if shape == "lips":
		art += Art.path("M-59 0Q-36 4 -12 -4Q0 -7 12 -4Q36 4 59 0Q24 9 12 6Q0 14 -12 6Q-24 9 -59 0Z", INK)
		art += Art.path("M-22 2Q0 -4 22 2Q0 8 -22 2Z", PAPER)
		art += Art.line("M-27 -16Q-18 -24 -9 -20M6 20Q20 19 28 14", "#fffaea", 4)
	elif shape == "heart":
		art += Art.line("M-35 -13Q-34 -30 -16 -27M15 -25Q25 -32 30 -27", "#fffaea", 5)
		art += Art.line("M26 10L18 16L13 10M-35 0L-28 10L-29 2", "#ffcebf" if foil == "pink" else "#aeffff", 2.1)
	else:
		art += Art.line("M-7 -17L0 -32L7 -18M-35 -10L-21 -11", "#fffaea", 3)
		art += '<g opacity=".34">' + Art.path("M0 4L0 -37L11 -14ZM0 4L42 -11L22 8ZM0 4L27 34L0 20ZM0 4L-28 36L-20 7ZM0 4L-40 -12L-12 -12Z", PAPER) + '</g>'
	return art

func _bite() -> String:
	var art := Art.path("M-47 2Q-43 -49 5 -37Q0 -24 17 -23Q12 -6 31 -7Q30 6 46 5Q39 43 0 43Q-38 43 -47 2Z", "url(#cocoa)", 4)
	art += Art.path("M4 -36Q0 -24 17 -23Q12 -6 31 -7Q30 6 46 5L37 17Q27 8 19 10Q12 0 4 5Q0 -9 -9 -8Q-13 -21 4 -36Z", "#f4c87a", 2.2)
	art += Art.line("M-35 -4Q-45 -18 -13 -30Q-47 9 -14 -6Q-32 28 0 5Q-17 40 21 20", "#ffaf6a", 4)
	for point in [Vector2(34,-20), Vector2(18,-34), Vector2(50,-6), Vector2(49,27), Vector2(35,36)]:
		art += Art.dot(point.x,point.y,4,3,"url(#cocoa)",2)
	return art

func _burst() -> String:
	var art := Art.path("M-480 -190H480V190H-480Z", "url(#burst)")
	art += '<g opacity=".13">'
	for i in 24:
		art += '<g transform="rotate(%d)">' % (15*i) + Art.path("M0 0L-24 -560L30 -560Z", PAPER) + "</g>"
	return art + "</g>"

func _foil(foil: String) -> String:
	var art := Art.path("M-4 -142L421 -142L443 -119V124L418 141H-4Z", "url(#%s)" % foil, 3)
	for i in range(17):
		var x := i * 24 + 24
		art += '<g transform="translate(%d 0)">' % x
		art += '<g opacity=".3">' + Art.path("M-18 -139L12 -112L-8 -108L10 -83ZM-14 140L8 90L22 120Z", PAPER) + "</g>"
		art += "</g>"
	art += Art.path("M-4 -142L73 -103L49 -48L100 13L66 64L96 103L-4 141Z", "url(#foil)", 2.5, "#af5c3c")
	art += Art.line("M66 -133V133M416 -139V139", GOLD, 6)
	art += Art.line("M-2 -112L17 -90L-1 -16L46 8L15 42L37 110L3 128", PAPER, 3)
	art += '<g transform="translate(235 0) scale(1.5)">' + Art.dot(0,0,80,60,INK,4) + Art.path(_shape("lips"), GOLD, 3)
	return art + Art.line("M-54 0Q-33 3 -13 -3Q0 -5 12 -3Q32 3 54 0", INK, 4) + "</g>"

func _lettering() -> String:
	var letters := "GOLDEN TICKET"
	var art := ""
	for i in letters.length():
		if letters[i] == " ": continue
		var x := -257 + i * 43 - (18 if i > 6 else 0)
		art += '<g transform="translate(%d -38) scale(1 1.23)">' % x
		var d: String = CAPS[letters[i]]
		art += '<g transform="translate(0 4)">' + Art.line(d, "#b7521e", 12) + '</g>'
		art += Art.line(d, PAPER, 14) + Art.line(d, INK, 11)
		art += Art.line(d, "#9e3a3d", 4.5) + Art.line(d, "#ffc25b", 1.4) + "</g>"
	return art

func _ticket() -> String:
	var ticket := "M-390 -112Q-367 -112 -365 -129H188Q201 -105 215 -129H364Q367 -111 390 -112V-28Q338 0 390 28V112Q367 112 365 129H215Q201 105 188 129H-365Q-367 112 -390 112V28Q-338 0 -390 -28Z"
	var art := Art.path(ticket,"url(#foil)",5,INK)
	art += '<g transform="scale(.978 .937)">' + Art.line(ticket, INK, 2.8) + "</g>"
	art += '<g transform="translate(-91 0)">' + _lettering()
	for side in [-1,1]:
		art += '<g transform="scale(%d 1)">' % side
		art += Art.line("M-277 -65V-100H-242M-261 -65V-88H-226M-245 -65V-76H-152", INK, 3)
		art += Art.line("M-277 65V100H-242M-261 65V88H-226M-245 65V76H-195", INK, 3)
		art += Art.path("M-142 -84L-122 -91L-121 -81L-117 -77Z", INK)
		art += Art.path("M-179 83L-198 70L-197 96Z", INK)
		art += "</g>"
	art += Art.path("M-162 58H162L176 81L162 104H-162L-176 81Z", INK)
	art += Art.line("M-241 -52H241M-241 53H241", "#c17d30", 2)
	art += "</g>"
	for y in range(-103,105,14):
		art += Art.line("M201 %dv7" % y, INK, 3)
	art += Art.dot(278,-10,68,68,INK) + Art.dot(278,-10,63,63,GOLD)
	art += Art.dot(278,-10,57,57,INK)
	for i in 36:
		art += '<g transform="translate(278 -10) rotate(%d)">' % (i*10)
		art += Art.line("M0 -54V-50", "#ffdf88", 2) + "</g>"
	art += '<g transform="translate(278 -6) scale(.83)">' + _bonbon("heart","pink") + '</g>'
	art += Art.dot(278,-17,8,8,INK) + Art.path("M275 -14H281L286 2H270Z", INK)
	return art + Art.shine(250,-34)
