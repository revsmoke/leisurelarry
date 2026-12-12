extends Control
## An optional end-credits dance on the pool deck. One clock drives the puppets,
## confetti and airborne wardrobe, so freezing a souvenir freezes every layer.
const Actor = preload("res://scripts/actor.gd")
const Art = preload("res://scripts/cast_art.gd")
const NPCAnimation = preload("res://scripts/npc_animation.gd")
const FRAME := Vector2(960, 390)
const BEATS_PER_SECOND := 90.0 / 60.0
const INK := Color("281b36")
const GOLD := Color("ffcf51")
const PAPER := Color("fff2d4")
const TINSEL := [Color("fff3a7"), Color("ff277e"), Color("68fff6"), GOLD, Color("8863eb")]
const PHOTO_BEATS := [8.25, 6.75, 10.5]

## The ensemble has put down the cards and pool cues. Use the existing
## gesture interface to choreograph arms and expressions to the same clock.
class DancePose extends NPCAnimation:
	var frame := {}

	func pose(_reduced: bool) -> Dictionary:
		return frame

var photo_index := -1
var outtake := false
var _beat := 0.0
var _golden := false
var _reduced := false
var _company: Array[Actor] = []
var _set: Texture2D
var _flares: Texture2D
var _shorts: Texture2D
var _key: Texture2D

func _init() -> void:
	size = FRAME
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_process(false)
	visibility_changed.connect(_sync_clock)

func celebrate(profile: Dictionary, guests: Array, golden: bool, reduced_motion: bool, background: Texture2D) -> void:
	for actor in _company:
		remove_child(actor)
		actor.queue_free()
	_company.clear()
	_golden = golden
	_reduced = reduced_motion
	_set = background
	_beat = 8.0 if _reduced else 0.5
	if _flares == null: _tailor()
	for guest in guests.slice(0, 5):
		_cast(guest)
	_cast({"role": profile.character, "gender": profile.gender})
	_cast({"role": profile.finale_name.to_lower(), "gender": profile.finale_gender})
	resume_dance()

func _ready() -> void:
	# A panel may set up the cast before it is attached to the modal.
	for actor in _company:
		actor.set_process(false)
	_sync_clock()

func _exit_tree() -> void:
	set_process(false)

func _cast(person: Dictionary) -> void:
	var actor := Actor.new()
	actor.role = person.role
	actor.gender = person.gender
	actor.skin = Color(str(person.get("skin", "dca483")))
	actor.is_larry = actor.role == "larry"
	actor.set_meta("hotspot_id", person.get("id", actor.role))
	actor.npc_animation = DancePose.new()
	add_child(actor)
	_company.append(actor)
	# Timeline poses are driven here, not by an independent animation timer.
	actor.dance_time_left = 1.0
	actor.set_process(false)

func show_outtake() -> void:
	if not _golden or photo_index != 2: return
	outtake = true
	_arrange()

func pose_for_photo() -> void:
	outtake = false
	photo_index = (photo_index + 1) % PHOTO_BEATS.size()
	_sync_clock()
	_arrange()

func resume_dance() -> void:
	outtake = false
	photo_index = -1
	_sync_clock()
	_arrange()

func _sync_clock() -> void:
	set_process(is_visible_in_tree() and not _company.is_empty() and photo_index < 0 and not _reduced)

func _process(delta: float) -> void:
	if not is_processing(): return
	_beat = fposmod(_beat + delta * BEATS_PER_SECOND, 16.0)
	_arrange()

func _time() -> float:
	return _beat if photo_index < 0 else PHOTO_BEATS[photo_index]

func _arrange() -> void:
	var t := _time()
	var change: int = int(t / 4) if photo_index < 0 else [2, 1, 3][photo_index]
	var guest_count := _company.size() - 2
	for i in _company.size():
		var actor := _company[i]
		var lead := i >= guest_count
		var side := -1 if (i - guest_count if lead else i) % 2 == 0 else 1
		var width := 89.0
		var height := 352.0
		var scale_factor := 1.20
		if not lead:
			var seats := ceili(guest_count / 2.0) if side == -1 else guest_count / 2
			var place := i / 2
			match seats:
				1: width = 304.0
				2: width = 242.0 + place * 142.0
				3: width = 223.0 + place * 97.0
			height = 288.0 + place * 16.0
			scale_factor = 0.75 if seats == 3 else 0.98
		var offset := 0.0 if lead or change >= 2 else i * 0.25
		var swing := sin(PI * (t + offset))
		var shift := 6.0 * swing if change == 1 else 0.0
		actor.position = Vector2(480 + side * width + shift, height)
		actor.facing_left = side == 1 and change != 3
		actor.scale = Vector2.ONE * scale_factor
		actor.rotation = 0.08 * side if photo_index == 1 else 0.0
		actor.dance_elapsed = (t + offset) * PI / 9.5
		var pose := actor.npc_animation as DancePose
		pose.frame = _dance_move(change, swing, i, lead)
		# Interpolate through the rest pose at the hip, never over the face.
		if photo_index < 0 and not _reduced:
			var countdown := fposmod(t + 0.28, 4.0) - 0.28
			var strength := smoothstep(0.0, 0.28, absf(countdown))
			pose.frame.left *= strength
			pose.frame.right *= strength
		actor.queue_redraw()
	queue_redraw()

func _dance_move(change: int, swing: float, i: int, lead: bool) -> Dictionary:
	var arms := Vector2.ZERO
	match change:
		0: # One hand on the hip, finger guns to the sky.
			arms = Vector2(121 + swing * 8, 31)
		1: # Shimmy, then a wink for the camera.
			arms = Vector2(-28, -112 + swing * 7)
		2: # A synchronized cheer on the downbeat.
			arms = Vector2(1, -1) * (112 + 7 * swing)
		3: # Everyone congas toward the waterslide.
			arms = Vector2(32 + 10 * swing, -82 + 13 * swing)
	return {"left": arms.x, "right": arms.y,
		"mouth": 2 if change == 2 or (change == 0 and i % 2) else 1,
		"blink": change == 1 and lead and swing > 0.55,
		"brow": change == 3 or (change == 1 and not lead)}

func _draw() -> void:
	if _company.is_empty(): return
	if _set:
		var image := _set.get_size()
		var region := FRAME / maxf(FRAME.x / image.x, FRAME.y / image.y)
		draw_texture_rect_region(_set, Rect2(Vector2.ZERO, FRAME), Rect2((image - region) * 0.5, region))
	var t := _time()
	_lights(t)
	_confetti(t)
	if outtake:
		# The runaway inflatable steals the final shot, framed between the leads.
		var duck := preload("res://scripts/midnight_stage.gd").duck_prop()
		draw_texture_rect(duck, Rect2(344,-10,272,232), false)
	else: _flypast(t)
	if photo_index >= 0:
		var edge := GOLD if _golden else PAPER
		if photo_index == 1:
			for side in [-1, 1]:
				var center := Vector2(480 + (4 if side > 0 else -8), 186 + 9 * side)
				draw_circle(center + Vector2(-3.5, 0), 5, Color("ef1662"), true, -1, true)
				draw_circle(center + Vector2(3.5, 0), 5, Color("ef1662"), true, -1, true)
				draw_colored_polygon([center + Vector2(-8, 2), center + Vector2(8, 2), center + Vector2(0, 10)], Color("ef1662"))
				draw_circle(center + Vector2(-4, -1), 1.5, PAPER)
		draw_rect(Rect2(3, 3, 954, 384), edge, false, 6)
		for x in [1, -1]:
			for y in [1, -1]:
				var corner := Vector2(480 - 464 * x, 195 - 179 * y)
				draw_polyline([corner + Vector2(0, 22 * y), corner, corner + Vector2(27 * x, 0)], edge, 3, true)
		for i in PHOTO_BEATS.size():
			draw_circle(Vector2(462 + i * 18, 373), 4, edge if i == photo_index else INK)

func _lights(t: float) -> void:
	# Pool highlights and a sweep of reflected light under each dancer.
	for i in 35:
		var pos := Vector2(259 + i * 101 % 421, 190 + i * 23 % 32)
		var length := 6.0 + 5.0 * sin(t * PI * 0.5 + i)
		draw_line(pos, pos + Vector2(length, 0), Color(1, 1, 0.88, 0.6), 1.5, true)
	for i in _company.size():
		var person := _company[i]
		draw_set_transform(person.position, 0, Vector2(1, 0.19) * person.scale)
		var light: Color = GOLD if _golden else TINSEL[1 + i % 2]
		var radius := 66 + 5 * sin(PI * t + i)
		draw_circle(Vector2.ZERO, radius, Color(light, 0.31), true, -1, true)
		draw_arc(Vector2.ZERO, radius, 0, TAU, 48, Color(PAPER, 0.78), 2, true)
	draw_set_transform(Vector2.ZERO)
	if _golden:
		for i in 4:
			var cycle := fposmod(t + i * 1.5, 4.0)
			var center := Vector2([144, 343, 633, 811][i], 62 + 27 * (i % 2))
			var radius := 12.0 + 62.0 * (1.0 - exp(-cycle))
			var fade := 1.0 - smoothstep(1.4, 3.6, cycle)
			for j in 18:
				var ray := Vector2.from_angle(j * TAU / 18 + i) * (1.0 if j % 2 else 0.72)
				var end := center + ray * radius + Vector2(0, 5 * cycle * cycle)
				draw_line(end - ray * 17, end, Color("e67b1d", fade * 0.45), 5, true)
				draw_line(end - ray * 17, end, Color(GOLD, fade), 2, true)
				draw_circle(end, 2, Color(PAPER, fade))

func _confetti(t: float) -> void:
	for i in (150 if _golden else 85):
		var sway := TAU * (t / 8.0) + i * 0.83
		var x := (i * 379) % 961 + sin(sway) * 17
		var y := fposmod(i * 107 + t * 26 * (2 + (i % 2)), 416) - 13
		var color: Color = GOLD if _golden and i % 2 else TINSEL[i % TINSEL.size()]
		var dir := Vector2.from_angle(sway * 2.0) * (3.0 + sin(sway) * 1.5)
		var pos := Vector2(x, y)
		draw_line(pos - dir, pos + dir, color, 2.6, true)
		if i % 7 == 0:
			draw_line(pos - dir.orthogonal(), pos + dir.orthogonal(), PAPER, 1.6, true)

func _flypast(t: float) -> void:
	# The title's wayward trousers have somehow qualified for a pilot's licence.
	# Two pairs of souvenir shorts launch in pursuit after the first four beats.
	var share := smoothstep(0, 5.0, t)
	var exit := smoothstep(10.5, 16.0, t)
	var center := Vector2(480 - (1.0 - share) * 600 + exit * 780, 32 + 5 * sin(t * PI * 0.5))
	if t > 4.0:
		for side in [-1, 1]:
			var entry := smoothstep(4.0, 8.0, t)
			var pos := center + Vector2(side * (126.0 + 495.0 * (1 - entry)), 22 + 7 * sin(t * PI + side))
			_chopper(_shorts, pos, 0.65, t + side * 0.1)
	if _golden:
		draw_set_transform(center + Vector2(21, 10), -0.92 + sin(t * PI) * 0.16)
		draw_texture_rect(_key, Rect2(-13, -4, 28, 68), false)
	_chopper(_flares, center, 1.0, t)
	draw_set_transform(Vector2.ZERO)

func _chopper(fabric: Texture2D, at: Vector2, zoom: float, t: float) -> void:
	var angle := 0.14 * sin(t * PI)
	var hub := Vector2(0, -12)
	draw_set_transform(at + (hub * zoom).rotated(angle), angle, Vector2(1, 0.1) * zoom)
	draw_circle(Vector2.ZERO, 58, Color(PAPER, 0.22))
	draw_arc(Vector2.ZERO, 58, 0, TAU, 30, Color(INK, 0.45), 2, true)
	draw_set_transform(at, angle, Vector2.ONE * zoom)
	draw_line(Vector2(0, -12), Vector2(0, 4), INK, 5, true)
	var spin := t * TAU if photo_index < 0 else PI / 8
	var rotor := Vector2(58 * cos(spin), 5 * sin(spin))
	draw_line(hub - rotor, hub + rotor, INK, 6, true)
	draw_line(hub - rotor, hub + rotor, GOLD if _golden else Color("63fede"), 3, true)
	draw_circle(hub, 5.0, INK)
	draw_circle(hub, 3.0, PAPER)
	draw_texture_rect(fabric, Rect2(-40, -4, 80, 84), false)

func _fabric(content: String, fabric: String) -> Texture2D:
	var defs := Art.gradient("cloth", "#fffaf3", fabric, "#a26bab") + Art.gradient("gold", "#fff6bb", "#ffce32", "#ba5109")
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="80" height="84" viewBox="-40 -4 80 84"><defs>' + defs + '</defs>' + content + '</svg>'
	var image := Image.new()
	if image.load_svg_from_string(svg, 2.0) != OK:
		push_error("Invalid party prop")
		return null
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func _tailor() -> void:
	var flares := Art.path("M-22 0Q0 5 22 0L19 33Q21 54 36 69Q16 79 6 72L0 30L-6 72Q-16 79 -36 69Q-22 52 -20 33Z", "url(#cloth)", 3)
	flares += Art.line("M-20 9L-19 19L-9 12M20 9L19 19L9 12M-28 64L-12 67M28 64L12 67", "#9f81ad", 2)
	flares += Art.path("M-22 0Q0 5 22 0V8Q0 13 -22 8Z", Art.INK, 2)
	flares += Art.path("M-8 0H8V12H-8Z", "url(#gold)", 2) + Art.shine(-5, 4)
	_flares = _fabric(flares, "#fff6db")
	var shorts := Art.path("M-30 0Q0 6 30 0L38 47Q18 55 5 48L0 32L-5 48Q-18 55 -38 47Z", "url(#cloth)", 4)
	shorts += Art.path("M-30 0Q0 6 30 0L31 9Q0 15 -31 9Z", "#ed2d5a", 3)
	for x in [-18, 18]:
		shorts += '<g transform="translate(%d,27)">' % x + Art.path("M0 -5C-9 -17 -19 -4 0 10C19 -4 9 -17 0 -5Z", "#ee2858", 1.6) + '</g>'
	_shorts = _fabric(shorts, "#fff3da")
	var key := Art.path("M-9 33 A17 17 0 1 1 9 33V50H22V60H9V65H25V76H-9Z", "url(#gold)", 3)
	key += Art.dot(0, 17, 7, 7, Art.INK) + Art.shine(-11, 10)
	_key = _fabric(key, Art.GOLD)
