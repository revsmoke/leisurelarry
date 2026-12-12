extends Control
## State-driven stage dressing over the painted room, below actors and labels.
## Clean background plates remove baked props; the code owns every collectible layer.
## Draw at the soil line, keeping the planter label above the planting bed.
const PlayerProfile = preload("res://scripts/player_profile.gd")
const PLANTER_ANCHOR := Vector2(560, 294)
const GROW_SECONDS := 1.1
const PROP_ROOMS := ["bar", "bathroom", "backroom", "casino", "disco", "alley", "hotel", "balcony", "garden", "penthouse", "rooftop"]
const INK := Color("25243b")
const BRASS := Color("c59b59")
const CREAM := Color("f0d7ab")
const TEAL := Color("418e8b")
const PINK := Color("e96f99")
var room_id := ""
var state: Dictionary = {}
var player_profile: Dictionary = {}
var reduced_motion := false
var _font := FontVariation.new()
var seeds_planted := false
var apple_grown := false
var apple_taken := false
var growth := 1.0
var water_glimmer := 0.0

static func background_path_for(room: String, _flags: Dictionary) -> String:
	if room == "street": return "res://assets/backgrounds/strip.png"
	return "res://assets/backgrounds/neon-%s.png" % room

func _ready() -> void:
	_font.base_font = preload("res://assets/fonts/SpaceGrotesk.ttf")
	_font.variation_opentype = {2003265652: 650.0}
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)

func sync_state(next_room: String, flags: Dictionary, profile: Dictionary = {}) -> void:
	var was_garden := room_id == "garden"
	var was_grown := apple_grown
	room_id = next_room
	state = flags.duplicate(true)
	player_profile = profile.duplicate(true)
	seeds_planted = bool(flags.get("seeds_planted", false))
	apple_grown = bool(flags.get("apple_grown", false))
	apple_taken = bool(flags.get("taken_apple", false))
	visible = room_id in PROP_ROOMS
	if room_id == "garden" and was_garden and not was_grown and apple_grown and not reduced_motion:
		growth = 0.0
		water_glimmer = 1.6
	elif room_id != "garden" or not was_garden or not apple_grown or reduced_motion:
		growth = 1.0
		water_glimmer = 0.0
	set_process(visible and (growth < 1.0 or water_glimmer > 0.0))
	queue_redraw()

func _process(delta: float) -> void:
	growth = minf(1.0, growth + delta / GROW_SECONDS)
	water_glimmer = maxf(0.0, water_glimmer - delta)
	set_process(growth < 1.0 or water_glimmer > 0.0)
	queue_redraw()

func set_reduced_motion(value: bool) -> void:
	reduced_motion = value
	if reduced_motion:
		growth = 1.0
		water_glimmer = 0.0
		set_process(false)
	queue_redraw()

func visual_state() -> Dictionary:
	# These semantic states also drive the actual rendering; tests inspect this
	# contract without pretending it measures aesthetic quality.
	return {
		"stool_on_rack": room_id == "garden" and not state.get("taken_stool", false),
		"stool_at_cabinet": room_id == "penthouse" and state.get("stool_placed", false),
		"core": room_id == "alley" and not state.get("taken_core", false),
		"mallet": room_id == "alley" and not state.get("taken_hammer", false),
		"pitcher": room_id == "penthouse" and not state.get("taken_pitcher", false),
		"cabinet_open": room_id == "penthouse" and state.get("stool_placed", false),
		"studio_pass": room_id == "casino" and not state.get("taken_pass", false),
		"ring": room_id == "bathroom" and not state.get("taken_ring", false),
		"candy": room_id == "backroom" and not state.get("taken_candy", false),
		"voucher": room_id == "balcony" and state.get("window_open", false) and not state.get("taken_voucher", false),
		"window_open": room_id == "balcony" and state.get("window_open", false),
		"spare_rope": room_id == "disco" and not state.get("rope_taken", false),
		"anchored_rope": room_id in ["backroom", "balcony"] and state.get("rope_anchored", false),
		"bowling": room_id == "bar" and state.get("tv_distracted", false),
		"coffee": room_id == "hotel" and (state.get("coffee_delivered", false) or state.get("award_coffee_given", false)),
		"show": room_id == "disco" and state.get("show_started", false),
		"show_beat": 3 if state.get("show_completed", false) else 2 if state.get("show_beat_2", false) else 1 if state.get("show_beat_1", false) else 0,
		"seeds": room_id == "garden" and seeds_planted,
		"tree": room_id == "garden" and apple_grown,
		"tree_apple": room_id == "garden" and apple_grown and not apple_taken
	}

func _draw() -> void:
	var props := visual_state()
	match room_id:
		"bar": _draw_bar(props)
		"bathroom": _draw_jewelry(props)
		"backroom": _draw_backroom(props)
		"disco": _draw_disco(props)
		"alley": _draw_alley(props)
		"casino":
			if props.studio_pass:
				draw_set_transform(Vector2(1060, 268), -0.18)
				_plate(Rect2(-35, -15, 70, 30), "VIP 69", PINK)
				draw_set_transform(Vector2.ZERO)
		"hotel": _draw_hotel(props)
		"balcony": _draw_balcony(props)
		"garden": _draw_loan_rack(props)
		"penthouse": _draw_cabinet(props)
		"rooftop": _draw_rooftop()
	_draw_camp_dressing()
	_draw_garden()

func _draw_camp_dressing() -> void:
	# Small set-dressing jokes belong to the room's furniture, never a screen
	# overlay. No flashing and no new hotspots or puzzle-relevant fake objects.
	match room_id:
		"bar":
			_camp_sign(Rect2(75, 213, 150, 43), "STIFF DRINKS", "LOOSE EXCUSES", PINK)
		"bathroom":
			_camp_sign(Rect2(925, 284, 194, 52), "FOR A GOOD TIME", "TRY BASIC HYGIENE", TEAL)
		"disco":
			_camp_sign(Rect2(58, 275, 200, 54), "THE PELVIC AUDIT", "ALL ACCOUNTS WELCOME", PINK, true)
		"hotel":
			_camp_sign(Rect2(751, 310, 140, 52), "HOURLY RATES", "ETERNAL ALIBIS", BRASS, true)
		"penthouse":
			_camp_sign(Rect2(681, 313, 182, 53), "AFTER HOURS", "BEFORE REGRETS", PINK, true)
		"rooftop":
			_camp_sign(Rect2(62, 305, 195, 53), "PARADISE SUITE", "FIG LEAVES OPTIONAL", PINK, true)

func _oval(center: Vector2, radii: Vector2, tint: Color) -> void:
	var points := PackedVector2Array()
	for i in range(32):
		points.append(center + radii * Vector2.from_angle(i * TAU / 32.0))
	draw_colored_polygon(points, tint)

func _letter(rect: Rect2, words: String, tint: Color, font_size: int) -> void:
	var available := rect.size.x - 12
	while font_size > 9 and _font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > available:
		font_size -= 1
	var baseline := rect.get_center().y + (_font.get_ascent(font_size) - _font.get_descent(font_size)) * 0.5
	draw_string(_font, Vector2(rect.position.x + 6, baseline), words, HORIZONTAL_ALIGNMENT_CENTER, available, font_size, tint)

func _camp_sign(rect: Rect2, headline: String, punchline: String, tint: Color, standing: bool = false) -> void:
	if standing:
		var foot := Vector2(rect.get_center().x, rect.end.y + 50)
		_oval(foot + Vector2(3, 3), Vector2(31, 7), Color("130b2466"))
		_oval(foot, Vector2(23, 5), BRASS.darkened(0.45))
		_oval(foot - Vector2(0, 2), Vector2(21, 3), BRASS)
		draw_line(rect.get_center(), foot, BRASS.darkened(0.4), 7)
		draw_line(rect.get_center(), foot, CREAM, 2)
	draw_rect(Rect2(rect.position + Vector2(3, 5), rect.size).grow(4), Color("1a092c77"))
	draw_rect(rect.grow(4), INK)
	draw_rect(rect.grow(3), BRASS)
	draw_rect(rect.grow(1), Color("160f2b"))
	for x in [rect.position.x + 3, rect.end.x - 3]:
		draw_circle(Vector2(x, rect.get_center().y), 1.5, CREAM)
	var neon := tint.lightened(0.35)
	draw_line(rect.position + Vector2(6, 3), rect.position + Vector2(rect.size.x - 6, 3), neon, 2)
	var half := Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.5))
	half.position.y += 3
	_letter(half, headline, neon, 18)
	half.position.y = rect.get_center().y - 2
	_letter(half, punchline, Color("fff1d5"), 15)

func _draw_garden() -> void:
	if room_id != "garden" or not seeds_planted:
		return
	draw_set_transform(PLANTER_ANCHOR)
	# Disturbed soil and three visible seed markers keep planting legible before water.
	_oval(Vector2.ZERO, Vector2(43, 8), Color("382130"))
	if not apple_grown:
		for x in [-24.0, 0.0, 24.0]:
			_oval(Vector2(x, -3), Vector2(5, 3), CREAM)
		draw_set_transform(Vector2.ZERO)
		return
	# The trunk grows from the same soil patch; the crown reaches the tree hotspot.
	var eased := 1.0 - pow(1.0 - growth, 3.0)
	draw_set_transform(PLANTER_ANCHOR, 0.0, Vector2(0.4 + eased * 0.6, maxf(0.02, eased)))
	_draw_tree()
	draw_set_transform(PLANTER_ANCHOR)
	if water_glimmer > 0.0:
		var opacity := minf(1.0, water_glimmer)
		for i in range(7):
			var x := -46.0 + float(i) * 15.0
			var y := -10.0 - fmod((1.6 - water_glimmer) * 42.0 + float(i) * 13.0, 46.0)
			draw_rect(Rect2(x, y, 3, 7), Color(0.45, 0.9, 0.95, opacity))

func _apple(center: Vector2) -> void:
	draw_line(center, center - Vector2(3, 19), BRASS, 3)
	_oval(center + Vector2(4, -15), Vector2(7, 4), Color("a2ee61"))
	for offset in [-5, 5]:
		var p := center + Vector2(offset, 0)
		_oval(p + Vector2(0, 2), Vector2(10, 13), Color("9f1243"))
		_oval(p, Vector2(9, 12), Color("fa3155"))
	_oval(center - Vector2(7, 5), Vector2(3, 4), Color("fff2b4"))

func _draw_tree() -> void:
	var trunk := PackedVector2Array([Vector2.ZERO, Vector2(-6, -42), Vector2(5, -78), Vector2(3, -120)])
	draw_polyline(trunk, Color("4e2633"), 17, true)
	draw_polyline(trunk, Color("c48055"), 8, true)
	draw_polyline(PackedVector2Array([Vector2(-46, -104), Vector2(-2, -65), Vector2(42, -103)]), Color("874749"), 8, true)
	var leaf := Color("609845") if state.get("cultivar_midlife", false) else Color("118561")
	for p in [Vector2(-21, -105), Vector2(27, -101), Vector2(-46, -127), Vector2(45, -123), Vector2(5, -146), Vector2(-15, -132)]:
		draw_circle(p, 35, Color("123846"))
		draw_circle(p - Vector2(1, 3), 31, leaf.darkened(0.26))
		draw_circle(p - Vector2(4, 9), 25, leaf)
		for i in range(3):
			_oval(p + Vector2(i * 11 - 15, -19 - (i % 2) * 6), Vector2(5, 3), Color("99cf63"))
	if not apple_taken:
		_apple(Vector2(27, -136))

func _plate(rect: Rect2, title: String, color: Color = TEAL) -> void:
	draw_rect(rect.grow(3), BRASS.darkened(0.35))
	draw_rect(rect, INK)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 3)), color)
	_letter(rect, title, CREAM, 16)

func _stool(anchor: Vector2) -> void:
	_oval(anchor, Vector2(44, 8), Color("180e3d77"))
	for side in [-1, 1]:
		var top := anchor + Vector2(-26 * side, -47)
		var bottom := anchor + Vector2(26 * side, 0)
		draw_line(top, bottom, INK, 9, true)
		draw_line(top, bottom, BRASS, 6, true)
		draw_line(top, bottom, CREAM, 2, true)
		draw_rect(Rect2(bottom - Vector2(8, 4), Vector2(16, 6)), INK)
	draw_circle(anchor - Vector2(0, 24), 5, INK)
	draw_circle(anchor - Vector2(0, 24), 3, CREAM)
	draw_rect(Rect2(anchor + Vector2(-34, -60), Vector2(68, 15)), INK)
	draw_rect(Rect2(anchor + Vector2(-32, -58), Vector2(64, 10)), Color("b83567"))
	draw_rect(Rect2(anchor + Vector2(-32, -58), Vector2(64, 4)), PINK)

func _draw_loan_rack(props: Dictionary) -> void:
	if props.stool_on_rack:
		_stool(Vector2(315, 432))

func _draw_jewelry(props: Dictionary) -> void:
	_oval(Vector2(297, 281), Vector2(41, 10), INK)
	_oval(Vector2(297, 277), Vector2(41, 10), BRASS)
	_oval(Vector2(297, 276), Vector2(36, 7), Color("552047"))
	if props.ring:
		draw_arc(Vector2(297, 266), 11, 0.0, TAU, 32, Color("ffe778"), 4, true)
		draw_colored_polygon(PackedVector2Array([Vector2(297, 247), Vector2(307, 254), Vector2(297, 263), Vector2(287, 254)]), PINK)
		draw_circle(Vector2(294, 253), 3, Color.WHITE)

func _draw_backroom(props: Dictionary) -> void:
	if props.candy:
		_oval(Vector2(838, 298), Vector2(61, 15), INK)
		_oval(Vector2(838, 294), Vector2(61, 15), BRASS)
		_oval(Vector2(838, 293), Vector2(57, 13), Color("632e42"))
		for row in range(2):
			for col in range(5):
				var p := Vector2(799 + col * 20 - row * 5, 284 + row * 11)
				_oval(p, Vector2(9, 7), Color("a75c42") if col % 2 else Color("da4472"))
				_oval(p - Vector2(2, 3), Vector2(4, 2), CREAM)
	if props.anchored_rope:
		_draw_rope(PackedVector2Array([Vector2(606, 204), Vector2(620, 219), Vector2(634, 209), Vector2(620, 200), Vector2(606, 212), Vector2(621, 255), Vector2(610, 308)]))

func _draw_alley(props: Dictionary) -> void:
	if props.core:
		_oval(Vector2(279, 226), Vector2(23, 6), Color("18082ba0"))
		draw_line(Vector2(279, 194), Vector2(275, 183), BRASS, 4)
		_oval(Vector2(283, 185), Vector2(8, 4), Color("89dd4a"))
		draw_rect(Rect2(272, 196, 14, 24), CREAM)
		for y in [196, 220]:
			_oval(Vector2(279, y), Vector2(15, 6), Color("ec2759"))
			_oval(Vector2(273, y - 2), Vector2(5, 2), Color("ffe499"))
	draw_rect(Rect2(711, 275, 118, 54), INK)
	draw_rect(Rect2(714, 278, 112, 48), Color("513557"))
	for x in [720, 820]:
		draw_circle(Vector2(x, 302), 4, BRASS)
	if props.mallet:
		draw_line(Vector2(735, 316), Vector2(784, 295), BRASS, 10, true)
		draw_line(Vector2(735, 314), Vector2(784, 293), CREAM, 3, true)
		draw_line(Vector2(781, 277), Vector2(796, 311), INK, 28, true)
		draw_line(Vector2(781, 277), Vector2(796, 311), Color("8183a4"), 23, true)
		draw_line(Vector2(774, 278), Vector2(789, 312), Color("c9cbdf"), 4, true)
	else:
		_letter(Rect2(720, 275, 100, 54), "ON LOAN", CREAM, 15)

func _draw_cabinet(props: Dictionary) -> void:
	draw_rect(Rect2(963, 85, 120, 86), BRASS)
	draw_rect(Rect2(966, 88, 114, 80), Color("432241"))
	draw_rect(Rect2(970, 92, 106, 72), Color("18172d"))
	if props.pitcher:
		draw_arc(Vector2(1040, 132), 15, -PI / 2, PI / 2, 20, BRASS, 6, true)
		draw_colored_polygon(PackedVector2Array([Vector2(993, 108), Vector2(1041, 108), Vector2(1041, 160), Vector2(1003, 160), Vector2(1003, 119)]), Color("85dcea"))
		draw_rect(Rect2(1007, 119, 29, 37), Color("4b88ad"))
		draw_rect(Rect2(1010, 121, 6, 32), CREAM)
		draw_rect(Rect2(993, 108, 48, 4), Color.WHITE)
	if props.cabinet_open:
		draw_colored_polygon(PackedVector2Array([Vector2(965, 86), Vector2(945, 98), Vector2(945, 182), Vector2(965, 170)]), Color("ac704e"))
		_stool(Vector2(1020, 417))
	else:
		draw_rect(Rect2(968, 89, 110, 76), Color("55769b66"))
		draw_line(Vector2(977, 145), Vector2(1027, 95), Color("ffffff66"), 6)
		draw_circle(Vector2(1069, 129), 5, BRASS)

func _draw_rope(points: PackedVector2Array) -> void:
	draw_polyline(points, Color("594c42"), 10, true)
	draw_polyline(points, Color("d2aa69"), 6, true)
	for p in points:
		draw_circle(p, 3, CREAM)

func _draw_balcony(props: Dictionary) -> void:
	if not props.window_open:
		draw_rect(Rect2(680, 113, 224, 172), Color("160f25"))
		for y in range(115, 281, 12):
			draw_rect(Rect2(682, y, 220, 10), Color("37324e"))
			draw_rect(Rect2(682, y, 220, 2), Color("646788"))
		for x in [683, 896]:
			draw_rect(Rect2(x, 114, 5, 170), BRASS.darkened(0.35))
		draw_rect(Rect2(745, 203, 94, 36), BRASS)
		draw_rect(Rect2(748, 206, 88, 30), Color("721539"))
		_letter(Rect2(748, 206, 88, 30), "CLOSED", CREAM, 18)
		draw_rect(Rect2(767, 266, 50, 8), BRASS)
		draw_rect(Rect2(770, 267, 44, 2), CREAM)
	if props.voucher:
		draw_set_transform(Vector2(792, 272), -0.07)
		draw_rect(Rect2(-45, -16, 90, 32), INK)
		draw_rect(Rect2(-43, -14, 86, 28), CREAM)
		draw_rect(Rect2(-40, -11, 80, 22), PINK.darkened(0.3), false, 2)
		_letter(Rect2(-40, -11, 80, 22), "COFFEE", INK, 16)
		draw_set_transform(Vector2.ZERO)

func _draw_disco(props: Dictionary) -> void:
	if props.spare_rope:
		draw_circle(Vector2(164, 180), 8, INK)
		draw_circle(Vector2(164, 180), 5, CREAM)
		for i in range(4):
			draw_arc(Vector2(164, 211), 19.0 + i * 4.0, 0.0, TAU, 40, CREAM if i % 2 else BRASS, 4, true)
		draw_rect(Rect2(157, 177, 14, 22), Color("ae3659"))
	else:
		_camp_sign(Rect2(74, 180, 180, 52), "ON LOAN", "NOT THE CEILING!", PINK)
	if state.get("rehearsal_started", false) or props.show:
		for center in [Vector2(414, 419), Vector2(572, 398)]:
			draw_line(center - Vector2(14, 6), center + Vector2(14, 6), CREAM, 4)
			draw_line(center + Vector2(-14, 6), center + Vector2(14, -6), CREAM, 4)
	if props.show:
		var color := PINK if int(props.show_beat) % 2 == 0 else TEAL
		# No flashing or time-sensitive action: each beat advances on player input.
		for x in range(327, 761, 42):
			draw_rect(Rect2(x, 439, 13, 8), color)
		var show_text := "DIDI PRESENTS • THE ACCOUNTANTS OF DESIRE"
		if state.get("show_completed", false): show_text = "ENCORE! • THANK YOU, " + str(player_profile.get("name", PlayerProfile.name_for(player_profile))).to_upper()
		_plate(Rect2(303, 101, 394, 29), show_text, color)
		if state.get("gift_ring", false):
			draw_arc(Vector2(640, 376), 13, 0.0, TAU, 16, BRASS, 5)
			draw_rect(Rect2(633, 358, 14, 10), PINK)
		if state.get("gift_flowers", false):
			for x in [660, 672, 681]:
				draw_line(Vector2(671, 410), Vector2(x, 376), TEAL, 3)
				draw_rect(Rect2(x - 5, 370, 10, 10), PINK)
		if state.get("gift_candy", false):
			draw_rect(Rect2(685, 397, 34, 18), Color("ab546f"))
			draw_rect(Rect2(698, 397, 5, 18), CREAM)

func _draw_bar(props: Dictionary) -> void:
	if props.bowling:
		draw_rect(Rect2(1038, 57, 56, 46), Color("222b43"))
		draw_string(_font, Vector2(1039, 68), "CHANNEL 6", HORIZONTAL_ALIGNMENT_LEFT, 90, 9, CREAM)
		for x in [1055, 1067, 1079]:
			draw_rect(Rect2(x, 78, 4, 12), CREAM)
		draw_circle(Vector2(1045, 90), 6, PINK)
	if state.get("whiskey_given", false):
		draw_rect(Rect2(1070, 390, 10, 24), BRASS)
		draw_rect(Rect2(1073, 383, 4, 9), CREAM)
		draw_rect(Rect2(1070, 397, 10, 8), PINK)

func _draw_hotel(props: Dictionary) -> void:
	if props.coffee:
		_oval(Vector2(758, 280), Vector2(23, 5), INK)
		_oval(Vector2(758, 278), Vector2(23, 4), CREAM)
		draw_arc(Vector2(770, 265), 8, -PI / 2, PI / 2, 14, BRASS, 4, true)
		draw_rect(Rect2(746, 253, 24, 24), CREAM)
		draw_rect(Rect2(763, 253, 7, 24), BRASS)
		_oval(Vector2(758, 253), Vector2(13, 4), Color.WHITE)
		_oval(Vector2(758, 253), Vector2(11, 3), Color("503448"))
	if state.get("hotel_social", false):
		_plate(Rect2(425, 298, 180, 27), "CABARET GUEST LIST", TEAL)

func _draw_rooftop() -> void:
	# The host holds the gifted apple. Keep the terrace free of duplicates.
	if state.get("ending_friends", false):
		_plate(Rect2(859, 130, 230, 30), "GOOD COMPANY. NO SCRIPT.", TEAL)
	elif state.get("ending_flirt", false):
		_plate(Rect2(859, 130, 230, 30), "SUNRISE • TABLE FOR TWO", PINK)
