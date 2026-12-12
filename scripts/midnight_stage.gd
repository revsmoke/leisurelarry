extends Control
## The three props mirror the buttons below them. Only the model knows
## which option is right. A last_choice makes the chosen prop perform.
signal picked(index: int)

const Art = preload("res://scripts/cast_art.gd")
const MINT := Color("67ffdf")
const ROSE := Color("ff7298")
const GOLD := "url(#gold)"
const STEEL := "url(#steel)"
const PINK := "url(#pink)"
const JADE := "url(#jade)"
const CREAM := "#fff9e3"
const PLUM := "#411733"
const CELL := Vector2(300, 185)
const SLOT := Rect2(-150, 0, 300, 185)
const PROP := Rect2(-90, -80, 180, 160)
# A bounded vocabulary of original SVG layers. Like the actors, each is
# rasterized once at double resolution and reused across rounds and games.
static var _art: Dictionary = {}

var _keys := false
var _icons: Array[String] = []
var _solved := false
var _reduced := false
var _clock := 0.0
var _choice := -1
var _focus := -1
var _hover := -1
var _pressed := -1

func _ready() -> void:
	clip_contents = true
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_exited.connect(_clear_hover)
	visibility_changed.connect(_update_processing)
	_update_processing()

func show_round(view: Dictionary, reduced_motion: bool) -> void:
	_keys = view.get("mode") == "keys"
	_solved = view.get("solved", false)
	_reduced = reduced_motion
	_clock = 0.0
	_pressed = -1
	_focus = -1
	_choice = -1
	_icons.clear()
	for option in view.get("options", []):
		if option.id == view.get("last_choice", ""):
			_choice = _icons.size()
		_icons.append(option.icon)
	if _solved: _hover = -1
	mouse_default_cursor_shape = CURSOR_ARROW if _solved else CURSOR_POINTING_HAND
	_update_processing()
	queue_redraw()

func focus_option(index: int) -> void:
	_focus = index
	queue_redraw()

func _update_processing() -> void:
	set_process(not _reduced and not _icons.is_empty() and is_visible_in_tree())

func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()

func _clear_hover() -> void:
	_hover = -1
	_pressed = -1
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if _solved or _icons.size() != 3 or size.x <= 0.0: return
	if event is InputEventMouseMotion:
		_hover = floori(event.position.x / size.x * 3)
		queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		var index := floori(event.position.x / size.x * 3)
		if event.pressed:
			_pressed = index
		else:
			var pick := _pressed == index and Rect2(Vector2.ZERO, size).has_point(event.position)
			_pressed = -1
			if pick: picked.emit(index)

func _draw() -> void:
	if _icons.size() != 3: return
	var cell := Vector2(size.x / 3.0, size.y)
	var zoom := minf(cell.x / 210.0, cell.y / CELL.y)
	for i in 3:
		var origin := Vector2(cell.x * (i + 0.5), 0.0)
		draw_set_transform(origin, 0, cell / CELL)
		_paint("lounge" if _keys else "theater", SLOT)
		var selected := _choice == i
		var highlighted := not _solved and i == (_hover if _hover >= 0 else _focus)
		var won := selected and _solved
		if highlighted or won:
			_paint("light", SLOT)
			draw_line(Vector2(-133, 181), Vector2(133, 181), MINT, 4)
		var base := Transform2D(0.0, origin + Vector2(0, cell.y * 0.5)).scaled_local(Vector2.ONE * zoom)
		# Each sound uses its own timing. A gentle sway remains between cues.
		var hit := 0.0 if _reduced or not selected else maxf(0.0, 1.0 - _clock / 0.85)
		var motion := 0.0 if _reduced else sin(_clock * 2.3 + i * 2.1)
		var pulse := sin(_clock * 22.0) * hit
		if highlighted: base = base.scaled_local(Vector2.ONE * 1.06)
		if not _keys: base = base.translated_local(Vector2(0, -3))
		_present(base, _icons[i], motion, hit, pulse)
		draw_set_transform_matrix(base)
		var blink := 1.0 if _reduced else 0.76 + 0.24 * cos(_clock * 3.5 + i)
		_twinkle(Vector2(-83, -27), 7 * blink)
		_twinkle(Vector2(75, 21), 5 * (1.6 - blink))
		if selected: _verdict(won, hit)
		if _solved and not selected:
			draw_set_transform(origin, 0, cell / CELL)
			draw_rect(SLOT, Color("170f2f88"))

func _present(base: Transform2D, icon: String, motion: float, hit: float, pulse: float) -> void:
	var tilt := 0.055 * motion + pulse * 0.14
	var animated := base
	match icon:
		"heart", "star":
			# The brass ring turns on the fixed peg. The key swings freely
			# behind the enamel fob with a small counter-swing of its own.
			_layer("hook", base)
			var peg := Vector2(0, -60)
			_layer("key", base * Transform2D(0.28 - tilt, peg).translated_local(-peg))
			animated = base * Transform2D(tilt, peg).translated_local(-peg)
		"pass":
			animated = base.translated_local(Vector2(0, -absf(pulse) * 8))
		"fan":
			_layer("stand", base)
			_layer("rotor", base * Transform2D(_clock * 2.2 + hit * 9, Vector2(0, -9)))
		"maracas":
			_layer("rattle", base * Transform2D(-0.5 + tilt, Vector2(-15, 0)))
			animated = base * Transform2D(0.5 - tilt, Vector2(15, 0))
		"cork":
			_layer("bottle", base)
			var pop := sin(hit * PI)
			animated = base * Transform2D(-pop * 0.48, Vector2(-pop * 29, -pop * 38))
		"zipper":
			_layer("zip", base)
			animated = base.translated_local(Vector2(0, sin(hit * PI) * 29))
		"spring", "plunger":
			var squash := absf(pulse) * 0.28 + motion * 0.035
			animated = base.translated_local(Vector2(0, squash * 54)).scaled_local(Vector2(1 + squash * 0.2, 1 - squash))
		"bell":
			_layer("base", base)
			animated = base * Transform2D(pulse * 0.09, Vector2(0, absf(pulse) * 5))
		"duck":
			animated = base * Transform2D(tilt, Vector2(0, -absf(pulse) * 8))
	_layer(icon, animated)

func _twinkle(at: Vector2, radius: float) -> void:
	var points := PackedVector2Array()
	for n in 8:
		points.append(at + Vector2.UP.rotated(n * PI / 4.0) * radius * (1.0 if n % 2 == 0 else 0.26))
	draw_colored_polygon(points, Color("fff3bd"))
	points.append(points[0])
	draw_polyline(points, Color("fff3bd"), 1, true)

func _verdict(won: bool, hit: float) -> void:
	var at := Vector2(78, -44)
	if won:
		for n in 8:
			var ray := Vector2.from_angle(n * PI / 4.0 + hit)
			_twinkle(ray * Vector2(88, 66) * (1.0 - hit * 0.6), 5 + hit * 5)
	draw_circle(at, 16, Color(Art.INK), true, -1, true)
	draw_circle(at, 13, MINT if won else ROSE, true, -1, true)
	if won:
		draw_polyline([at + Vector2(-7, 0), at + Vector2(-2, 5), at + Vector2(7, -6)], Color(Art.INK), 3, true)
	else:
		for x in [-6, 6]:
			draw_line(at + Vector2(x, -6), at + Vector2(-x, 6), Color(Art.INK), 3, true)

func _layer(id: String, transform_2d: Transform2D) -> void:
	draw_set_transform_matrix(transform_2d)
	_paint(id, PROP)

func _paint(id: String, bounds: Rect2) -> void:
	var texture := _texture_for(id, bounds)
	if texture: draw_texture_rect(texture, bounds, false)

static func duck_prop() -> Texture2D:
	return _texture_for("duck", PROP)

static func _texture_for(id: String, bounds: Rect2) -> Texture2D:
	if not _art.has(id):
		var content := _artwork(id)
		if content.is_empty(): return null
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="%d %d %d %d">' % [
			bounds.size.x, bounds.size.y, bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y]
		var image := Image.new()
		if image.load_svg_from_string(svg + _colors() + content + "</svg>", 2.0) != OK:
			push_error("Unable to paint midnight stage layer " + id)
			return null
		image.fix_alpha_edges()
		image.generate_mipmaps()
		_art[id] = ImageTexture.create_from_image(image)
	return _art[id]

static func _colors() -> String:
	return "<defs>" + Art.gradient("gold", "#fffda3", "#ffb431", "#99422d") \
		+ Art.gradient("steel", "#dbffff", "#779cce", "#56486d") \
		+ Art.gradient("pink", "#ffacbd", "#fa356d", "#900958") \
		+ Art.gradient("jade", "#80fff3", "#12c0be", "#124878") \
		+ '<radialGradient id="velvet"><stop stop-color="#bc3664"/><stop offset="1" stop-color="#351432"/></radialGradient>' \
		+ '<radialGradient id="glow"><stop stop-color="#45efdf" stop-opacity=".5"/><stop offset="1" stop-color="#45efdf" stop-opacity="0"/></radialGradient>' \
		+ '<linearGradient id="spot" x2="0" y2="1"><stop stop-color="#ffdc99" stop-opacity=".65"/><stop offset="1" stop-color="#f788dd" stop-opacity=".12"/></linearGradient>' \
		+ "</defs>"

static func _artwork(id: String) -> String:
	match id:
		"lounge": return _lounge()
		"theater": return _theater()
		"light": return Art.dot(0, 90, 147, 139, "url(#glow)")
		"hook": return Art.dot(0,-63,12,12,GOLD,2.5) + Art.dot(0,-63,6,6,PLUM)
		"heart", "star": return _fob(id)
		"key": return _key()
		"pass": return _bowl()
		"duck": return _duck()
		"stand", "rotor", "fan": return _fan(id)
		"bottle", "cork": return _bottle(id)
		"zip", "zipper": return _zipper(id)
		"base", "bell": return _bell(id)
		"maracas", "rattle": return _maraca(id)
		"spring": return _spring()
		"plunger": return _plunger()
	return ""

static func _lounge() -> String:
	var art := Art.path("M-150 0H150V185H-150Z", "url(#velvet)")
	# Deep-buttoned upholstery, brass trim and shell ornaments.
	for side in [-1, 1]:
		art += '<g transform="scale(%d 1)">' % side
		for n in range(-7, 4):
			art += Art.line("M%d 0l230 230" % (n * 48), "#46102d", 2.5)
			art += Art.line("M%d 0l230 230" % (n * 48 + 3), "#9c3b56", 1.4)
		art += '</g>'
	for row in 7:
		for col in range(-3, 4):
			var x := col * 48 + ((row + 1) % 2) * 24
			if absi(x) < 140:
				art += Art.dot(x, 24 * row + 24, 2.5, 2.5, "#dd9863", 1.7)
	art += Art.path("M-150 0H150V185H-150ZM-131 133L-89 169H89L131 133V47L89 13H-89L-131 47Z", PLUM)
	art += Art.line("M-145 181V38L-101 4H101L145 38V181M-132 134L-88 170H88L132 134V46L89 13H-89L-132 46Z", GOLD, 3)
	for side in [-1, 1]:
		art += '<g transform="scale(%d 1)">' % side
		art += Art.line("M141 55V126M135 67V114M101 177L139 145V177Z", "#c07d49", 2)
		art += Art.dot(126, 165, 3, 3, GOLD)
		art += "</g>"
	return art + Art.line("M-150 179H150", GOLD, 4)

static func _theater() -> String:
	var art := Art.path("M-150 0H150V185H-150Z", "#14142c")
	art += Art.path("M-138 14H138V169H-138Z", "#392048")
	art += Art.path("M-138 141H138V169H-138Z", "#23142f")
	for side in [-1, 1]:
		art += '<g transform="scale(%d 1)">' % side
		art += Art.path("M140 12V170H94Q103 127 117 111Q61 97 31 12Z", "url(#velvet)", 2)
		art += Art.path("M54 15Q64 72 120 104Q87 81 83 15M104 15Q96 59 123 99L129 15M105 168L124 119L122 168", "#791a49")
		art += Art.line("M34 16Q67 97 119 110M100 168Q107 138 119 118", "#e47865", 2.4)
		art += Art.path("M114 101L139 106V115L112 111Z", GOLD, 1.7)
		art += "</g>"
	art += Art.path("M-23 14H23L105 142H-105Z", "url(#spot)")
	art += Art.dot(0,143,105,18,"#af5680")
	art += Art.dot(0,142,96,15,"#ffb06a")
	art += Art.dot(0,142,84,13,"#fff1ba")
	art += Art.dot(0,144,57,8,"#a64b63")
	for y in [4,173]:
		for n in range(-144, 149, 20):
			art += '<rect x="%d" y="%d" width="9" height="7" rx="2" fill="#ac799a"/>' % [n,y]
	return art

static func _key() -> String:
	var art := Art.path("M-25 -17V63L-7 67V59H-12V52H-5V46H-14V-17Z", GOLD, 3.5)
	art += Art.dot(-19,-22,21,21,GOLD,3.5)
	art += Art.dot(-19,-23,10,10,PLUM,2.4)
	art += Art.line("M-21 5V59M-32 -31Q-25 -42 -12 -37",CREAM,3.1)
	return art + Art.line("M-18 -31Q-7 -52 0 -60", "#faae52", 5)

static func _fob(icon: String) -> String:
	var art := Art.line("M-16 -54C-9 -66 12 -64 14 -51S21 -29 21 -24", "#260e2e", 8)
	art += Art.line("M-16 -54C-9 -66 12 -64 14 -51S21 -29 21 -24", "#ffcf6a", 4)
	art += Art.path("M14 -38Q20 -45 29 -38L60 6Q63 14 58 20L26 60Q19 66 12 59L-20 17Q-23 12 -18 5Z", GOLD, 3.8)
	art += Art.path("M20 -33L53 12L20 55L-13 12Z", PLUM, 2)
	if icon == "heart":
		art += Art.path("M20 35C12 30 -10 11 2 0Q12 -7 20 3Q30 -8 39 1C48 11 29 29 20 35Z", PINK, 2.5, "#ff9a9c")
		art += Art.line("M4 9Q4 3 9 3", CREAM, 3.5)
	else:
		art += Art.path("M20 -12L26 5L43 5L30 16L35 33L20 23L5 33L10 15L-3 5H14Z", JADE, 2.5, "#affff1")
		art += Art.line("M20 -4V15L5 8", "#3b98b2", 1.6)
	return art + Art.dot(20,-30,4,4,GOLD,1.7) + Art.shine(48,1)

static func _bowl() -> String:
	var art := Art.dot(0,53,54,11,PLUM)
	art += Art.dot(0,48,47,10,GOLD,2.2)
	art += Art.dot(0,46,37,6,JADE,2.1)
	art += Art.dot(0,-3,75,20,JADE,3.4)
	art += Art.dot(0,-3,68,15,PLUM,2.5)
	for side in [-1,1]:
		art += '<g transform="translate(%d -7) rotate(%d) scale(.8)">' % [side * 11, side * 34]
		art += Art.path("M-6 -19V24H6V-19", GOLD, 3)
		art += Art.dot(0,-23,19,19,GOLD,3)
		art += Art.dot(0,-23,10,10,PINK if side == -1 else JADE,3)
		art += Art.line("M-13 -28Q-10 -36 -4 -36", CREAM, 3)
		art += '</g>'
	art += Art.path("M-75 -4Q0 30 75 -4Q61 44 0 48Q-61 44 -75 -4Z", JADE, 3.5)
	art += Art.line("M-71 5Q-4 36 71 5", "#ffc166", 4)
	art += Art.line("M-57 13L-35 32M-31 21L-12 39M-8 21L9 40M16 21L30 35M39 17L46 26", "#89ffed", 3.5)
	return art + Art.shine(-54,12) + Art.shine(44,-6)

static func _duck() -> String:
	var art := Art.path("M-13 -3C-42 1 -55 -10 -64 -20C-69 -26 -72 18 -56 35C-40 56 29 67 45 28Q53 9 35 3C67 -39 19 -70 -7 -45Q-26 -29 -13 -3Z", GOLD, 3.5)
	art += Art.path("M-36 5Q-8 2 -4 16Q-12 40 -45 21L-33 20Q-45 18 -48 9L-36 12Z", "#ffcd48", 2.1, "#d0682a")
	art += Art.line("M-44 34Q-20 50 7 44M-7 -29Q0 -44 12 -43", "#fffbad", 5.3)
	art += Art.path("M38 -27Q56 -18 67 -27Q67 -6 39 -7Z", "#fe772b", 2.7)
	art += Art.line("M41 -18Q53 -14 63 -20", "#b23435", 2.2)
	art += Art.dot(21,-29,7,9,Art.INK)
	art += Art.dot(23,-32,2.5,3,CREAM)
	art += Art.line("M16 -36L12 -40M13 -32L8 -33", Art.INK, 2.3)
	art += Art.dot(6,-16,8,4,"#fa7376")
	art += Art.path("M17 5L-4 -5L-7 16L15 11L32 19L37 0Z", PINK, 2.5)
	return art + Art.dot(15,7,6,6,PINK,2.1)

static func _fan(id: String) -> String:
	if id == "stand":
		var art := Art.path("M-12 7L-18 42Q-37 43 -38 57H39Q38 43 17 42L13 7Z", JADE, 3.2)
		art += Art.line("M-26 49H-8", CREAM, 2.8) + Art.dot(20,49,6,4,PINK,1.5)
		return art + Art.dot(0,-9,49,49,"#303453",4)
	if id == "rotor":
		var blades := ""
		for angle in [0,90,180,270]:
			blades += '<g transform="rotate(%d)">' % angle
			blades += Art.path("M-6 0C-70 -34 22 -65 16 -30L4 0Z", JADE, 2.8)
			blades += Art.line("M-19 -24Q-23 -34 -6 -39", "#99fcf5", 2.5)
			blades += "</g>"
		return blades
	var grille := Art.dot(0,-9,47,47,"none",5)
	for r in [24,37,47]:
		grille += '<circle cx="0" cy="-9" r="%d" fill="none" stroke="url(#steel)" stroke-width="%d"/>' % [r,4 if r==47 else 1.7]
	for i in 6:
		grille += '<g transform="translate(0 -9) rotate(%d)">' % (i * 30)
		grille += Art.line("M-46 0H46", "#ddedfd", 1.3) + "</g>"
	return grille + Art.dot(0,-9,13,13,GOLD,2.8) + Art.dot(0,-9,6,6,PINK,1.8)

static func _bottle(id: String) -> String:
	if id == "cork":
		return Art.path("M-9 -14L-13 -29C-24 -47 23 -47 13 -29L10 -14Z", GOLD, 3.3) \
			+ Art.dot(0,-33,13,5,"#fff098",2.1) + Art.line("M-6 -23H-2M5 -20V-22","#934337",2.4)
	var art := Art.path("M-12 -18V-7C-12 2 -26 2 -26 22V49C-26 61 26 61 26 49V22C26 2 12 2 12 -8V-18Z", JADE, 3.5)
	art += Art.path("M-12 -19V-8L-17 2L0 9L18 2L12 -8V-19Z", GOLD, 2.6)
	art += Art.path("M-15 -21V-14H15V-21Z", GOLD, 2.8)
	art += Art.line("M-18 40V20Q-18 12 -11 10", "#beffff", 5)
	art += Art.path("M-26 29Q-16 8 0 15Q17 8 26 29V41H-26Z", CREAM, 2)
	art += Art.path("M0 39L-10 29Q-14 19 0 23Q14 19 10 29Z", PINK, 2.2)
	for side in [-1,1]:
		art += '<g transform="scale(%s 1)">' % side
		art += Art.line("M21 -12Q39 -26 45 -42M30 -6L53 -13M23 -23L27 -38", "#ffde8a", 3)
		art += Art.dot(53,-31,5,5,"#fff0a2",1.8) + Art.dot(43,1,3,3,"#ffcf56")
		art += "</g>"
	return art + Art.shine(16,8)

static func _zipper(id: String) -> String:
	if id == "zipper":
		return Art.path("M-19 -16H19L12 10L-12 10Z", STEEL, 3.3) \
			+ Art.path("M-8 -5H8L14 24H-14Z", GOLD, 3.3) \
			+ Art.line("M-5 15H5", PLUM, 4) + Art.dot(0,-8,5,5,GOLD,2)
	var art := Art.path("M-74 -53H-33L0 -9L34 -53H74V54H-74Z", PINK, 3.4)
	for side in [-1,1]:
		art += '<g transform="scale(%d 1)">' % side
		art += Art.path("M0 54L0 -9L34 -53H51L15 -4V54Z", PLUM)
		art += Art.line("M61 -51L24 2V53", "#ff9c8a", 2.5)
		for n in 6:
			art += Art.line("M%d %dl9 7" % [34 - n * 5, -49 + n * 7], GOLD, 5)
			art += Art.line("M0 %dh12" % (3 + n * 9 + side * 2), GOLD, 4.6)
		art += Art.dot(62,40,6,6,GOLD,2.2)
		art += "</g>"
	return art

static func _bell(id: String) -> String:
	if id == "base":
		return Art.dot(0,46,66,12,Art.INK,2.9) + Art.dot(0,40,66,12,PINK,2.8)
	var art := Art.path("M-6 -24V-41H6V-24Z", STEEL, 3)
	art += Art.dot(0,-40,17,8,STEEL,3)
	art += Art.path("M-56 31Q-49 -29 0 -29Q49 -29 56 31Q0 43 -56 31Z", GOLD, 3.5)
	art += Art.line("M-42 15Q-36 -8 -17 -15", "#fffada", 7)
	art += Art.line("M-58 31Q0 43 58 31", PLUM, 8)
	art += Art.line("M-58 31Q0 43 58 31", "#ffcf62", 3)
	for side in [-1,1]:
		art += '<g transform="scale(%d 1)">' % side
		art += Art.line("M41 -26L52 -41M49 -18L67 -25M51 -10L65 -9", "#fff09e", 3.5)
		art += "</g>"
	return art + Art.shine(-34,1)

static func _maraca(id: String) -> String:
	var art := Art.path("M-5 -17L-9 53Q-5 64 9 53L5 -17Z", GOLD, 3.5)
	art += Art.dot(0,-23,23,34,PINK if id == "maracas" else JADE, 3)
	art += Art.path("M-23 -37L-11 -24L0 -35L10 -24L21 -37V-21L11 -9L0 -20L-10 -9L-23 -21Z", GOLD, 2.4)
	art += Art.line("M-8 9H8M-9 15H9", PLUM, 3.2)
	return art + Art.line("M-14 -38Q-9 -48 -2 -48", CREAM, 4)

static func _spring() -> String:
	var art := Art.dot(0,46,46,10,STEEL,3.3)
	for i in range(5):
		var coil := "M-34 0C-38 -24 34 -24 34 -9S-34 -1 -34 -19"
		art += '<g transform="translate(0 %d)">' % (45 - 19 * i)
		art += Art.line(coil, Art.INK, 12) + Art.line(coil, STEEL, 7.2)
		art += Art.line("M-26 -10Q-4 6 26 -3", "#faffff", 2.4)
		art += "</g>"
	return art + Art.line("M-58 6L-65 -4L-53 -11L-62 -21M53 -3L62 -11L52 -18L61 -28", "#ffc866", 4)

static func _plunger() -> String:
	var art := Art.path("M-7 19L-10 -40C-26 -67 26 -67 10 -40L7 19Z", GOLD, 3.5)
	art += Art.line("M-4 -50L-3 -9", CREAM, 3)
	art += Art.path("M-50 47Q-45 7 -18 6L-15 -5H15L18 6Q45 7 50 47Z", PINK, 3.5)
	art += Art.line("M-34 33Q-28 15 -14 15", "#ffbcbc", 7)
	art += Art.dot(0,47,54,10,PINK,3.2)
	return art + Art.line("M-32 44H6", "#ffd8d8", 3.3)
