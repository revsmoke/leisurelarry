extends Control
## Duck-sized platform diving. The spring sets horizontal velocity, the arc
## sets vertical impulse and the breeze acts over the whole flight. The drawn
## guide, keyboard forecast and final splash use the same equation of motion.
signal won
signal leave
signal secret

const Actor = preload("res://scripts/actor.gd")
const Art = preload("res://scripts/cast_art.gd")
const Props = preload("res://scripts/midnight_stage.gd")
const SKY = preload("res://assets/backgrounds/neon-wrap.png")
const FRAME := Rect2(0, 52, 960, 375)
const MINT := Color("68f5df")
const GOLD := Color("ffcd69")
const CREAM := Color("fff4d8")
const ROSE := Color("ff81ad")
const INK := Color("23152e")
const START := Vector2(171,171)
const SURFACE := 315.0
const SCALE_M := 63.0
const DROP := 123.0
const GRAVITY := 650.0
const GATE := 3.0
const TOLERANCE := 0.4
const BREEZES := [0.0, -1.2, 1.0]
const HINTS := [
	"Tap the water or tune the spring. Land the duck within 0.4 m of the ring.",
	"Duck under the laundry. Watch the headwind and the little red hearts.",
	"Lob over the beach balls. The tailwind gives your duck extra oomph."
]
const SPLASHES := [
	"“Off come the coconuts. I can’t tell you how long it took me to grow a pair.”",
	"“There goes my lei. I usually get one before breakfast. Today I gave one.”",
	"“Goodbye, inner tube! The rest stays on. I’d hate to upstage the duck.”"
]
const MISSES := [
	"Premature evacuation of the diving board.",
	"The only thing that got wet was the lifeguard’s clipboard.",
	"That’s the first duck I’ve seen fake a splash."
]
enum Phase { AIM, AIR, MISS, HIT, DONE, EXIT }

var buttons := {}
var phase := Phase.AIM
var round_index := 0
var spring := 3
var lob := false
var wins := 0
var target := 4.8
var _app: Control
var _player: Actor
var _guest: Actor
var _guest_name: String
var _player_name: String
var _outfit: Array[Sprite2D] = []
var _duck: Texture2D
var _ball: Texture2D
var _shorts: Texture2D
var _water: GradientTexture2D
var _score: Label
var _readout: Label
var _hint: Label
var _reply: Label
var _reduced := false
var _clock := 0.0
var _elapsed := 0.0
var _attempts := 0
var _hit_gate := false
var _knickers := false
var _souvenir: Texture2D
var _revision := 0
var _rng := RandomNumberGenerator.new()

func _init() -> void:
	size = Vector2(960, 688)
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_process(false)
	visibility_changed.connect(_sync)

func setup(app: Control, player: Dictionary, host: Dictionary) -> void:
	_app = app
	_reduced = app.reduced_motion
	_guest_name = host.name
	_player_name = player.name
	_rng.randomize()
	_duck = Props.duck_prop()
	_water = GradientTexture2D.new()
	_water.gradient = Gradient.new()
	_water.gradient.colors = PackedColorArray([Color("58eaf7"), Color("1194bb"), Color("15426f")])
	_water.fill_to = Vector2.DOWN
	_ball = _prop(_beach_ball())
	_shorts = _prop(_boxers())
	_souvenir = _prop(_boxers(false))
	_player = _cast(player, Vector2(66,190), 0.88, false)
	_guest = _cast(host, Vector2(878,278), 1.03, true)
	# The guest brings their own three sacrificial accessories. This works for
	# every possible cameo without borrowing or changing their story clothes.
	var props := [_coconuts(), _lei(), _tube()]
	for i in [2, 1, 0]:
		var badge := Sprite2D.new()
		badge.texture = _prop(props[i])
		badge.scale = Vector2.ONE * [0.51, 0.65, 1.0][i] / badge.texture.get_width() * 128
		badge.position.y = [-75, -86, -45][i]
		_guest.add_child(badge)
		_outfit.push_front(badge)
	var title := _label(Rect2(0,0,495,48), 29, CREAM)
	title.add_theme_font_override("font", app.display_font)
	title.text = "Strip High Dive"
	_score = _label(Rect2(495,0,465,48), 20, GOLD)
	_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_readout = _label(Rect2(0,433,960,44), 20, MINT)
	_hint = _label(Rect2(0,479,960,42), 20, GOLD)
	_reply = _label(Rect2(0,523,960,85), 21, CREAM)
	_reply.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_next_dive()
	_sync()

func _label(rect: Rect2, pts: int, color: Color) -> Label:
	var label: Label = _app._label(self, "", rect, pts, color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label

func _cast(person: Dictionary, at: Vector2, zoom: float, left: bool) -> Actor:
	var actor := Actor.new()
	actor.role = person.role
	actor.gender = person.gender
	actor.skin = Color(person.get("skin","dca483"))
	actor.is_larry = actor.role == "larry"
	actor.set_meta("hotspot_id", person.get("id", actor.role))
	actor.facing_left = left
	actor.position = FRAME.position + at
	actor.scale = Vector2.ONE * zoom
	actor.set_reduced_motion(_reduced)
	add_child(actor)
	return actor

func _next_dive() -> void:
	round_index = wins
	phase = Phase.AIM
	_hit_gate = false
	lob = false
	# Each wind change resets spring tension. A high lob on dive 2 will
	# always reach the clothesline, even after a very weak first-round lob.
	spring = [3,6,8][round_index]
	# Re-deal the rings without rerolling on a miss. Every draw has a legal shot.
	var ranges: Array = [[4.4,4.8,5.2], [4.6,5.0,5.4], [5.7,6.3,6.9,7.4]][round_index]
	target = ranges[_rng.randi_range(0, ranges.size() - 1)]
	_hint.text = HINTS[round_index]
	_reply.text = _guest_name + "  /  " + [
		"“One accessory off per hit. Three rings. Unlimited tries. The duck’s already naked.”",
		"“Those are the bellhop’s lucky shorts. You didn’t hear this from me, but I’d love to see them on the duck.”",
		"“Two enormous balls, one tiny rubber. I trust you’ve done this before?”"
	][round_index]
	_controls("arc" if round_index == 2 else "more")

# Positive Y points down. The duck's center comes to rest just above the water.
func _duration() -> float:
	return 1.45 if lob else 1.0

func _velocity() -> float:
	var t := _duration()
	return (DROP - 0.5 * GRAVITY * t * t) / t

func _distance(t: float, setting: int) -> float:
	return (2.0 + 0.4 * setting) * t + 0.5 * float(BREEZES[round_index]) * t * t

func _path(t: float) -> Vector2:
	return START + Vector2(SCALE_M * _distance(t, spring), _velocity() * t + 0.5 * GRAVITY * t * t)

func forecast() -> float:
	# The scorecard judges in tenths, exactly as printed on the dial.
	return snappedf(_distance(_duration(), spring), 0.1)

func _gate_time() -> float:
	if round_index == 0 or _distance(_duration(), spring) < GATE: return INF
	var v := 2.0 + 0.4 * spring
	var crossing := 2.0 * GATE / (v + sqrt(v * v + 2.0 * float(BREEZES[round_index]) * GATE))
	var y := _path(crossing).y
	if (round_index == 1 and y < 133.0) or (round_index == 2 and y > 119.0):
		return crossing
	return INF

func _in_ring() -> bool:
	return absf(forecast() - target) <= TOLERANCE + 0.00001

func _move_spring(value: int) -> void:
	if spring == value and phase == Phase.AIM: return
	spring = clampi(value, 1, 10)
	_aim()

func _aim() -> void:
	if phase == Phase.MISS:
		_reply.text = _guest_name + "  /  “A fresh duck, a clean board and another chance to score.”"
	phase = Phase.AIM
	_hit_gate = false
	_update_readout()
	buttons.less.disabled = spring == 1
	buttons.more.disabled = spring == 10
	buttons.arc.text = "Use low shot" if lob else "Use high lob"
	var focus := get_viewport().gui_get_focus_owner()
	if not focus or (focus is Button and focus.disabled): buttons.arc.grab_focus()
	_app._refresh_companion()
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if phase not in [Phase.AIM, Phase.MISS]: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if not Rect2(210,FRAME.position.y + 258,646,117).has_point(event.position): return
		var aim: float = (event.position.x - START.x) / SCALE_M
		var closest := 1
		for value in range(2,11):
			if absf(_distance(_duration(), value) - aim) < absf(_distance(_duration(), closest) - aim):
				closest = value
		_move_spring(closest)
		accept_event()

func _button(key: String, label: String, rect: Rect2, accent := false) -> void:
	var b: Button = _app._button(self, label, rect, _press.bind(key, _revision), accent)
	b.add_theme_font_size_override("font_size", 20)
	buttons[key] = b

func _controls(preferred: String) -> void:
	_revision += 1
	for old in buttons.values():
		remove_child(old)
		old.queue_free()
	buttons.clear()
	if phase in [Phase.AIM, Phase.MISS]:
		_button("less", "Less spring", Rect2(0,618,202,62))
		_button("more", "More spring", Rect2(214,618,202,62))
		_button("arc", "Use low shot" if lob else "Use high lob", Rect2(428,618,222,62))
		_button("launch", "Launch duck", Rect2(662,618,298,62), true)
		buttons.less.disabled = spring == 1
		buttons.more.disabled = spring == 10
	elif phase == Phase.AIR:
		_button("skip", "Skip flight", Rect2(0,618,260,62))
	else:
		_button("launch", "Next dive" if phase == Phase.HIT else "Take a bow", Rect2(325,618,310,62), true)
	_update_readout()
	if buttons[preferred].disabled: preferred = "arc"
	buttons[preferred].grab_focus()
	_app._refresh_companion()
	queue_redraw()

func _update_readout() -> void:
	var wind: String = ["Calm", "Headwind", "Tailwind"][round_index]
	var guide := "Snag!" if is_finite(_gate_time()) else "Clear"
	_readout.text = "Spring %d/10    •    %s    •    %s    •    Range %.1f m    •    Ring %.1f m    •    %s" % [
		spring, "High lob" if lob else "Low shot", wind, forecast(), target, guide]
	_score.text = "DIVE  %d / 3     •     HITS  %d     •     TRIES  %d" % [round_index + 1, wins, _attempts]

func _press(key: String, revision: int) -> void:
	if revision != _revision or not is_visible_in_tree() or is_queued_for_deletion(): return
	if not buttons.has(key) or buttons[key].disabled: return
	match key:
		"less": _move_spring(spring - 1)
		"more": _move_spring(spring + 1)
		"arc":
			lob = not lob
			_aim()
		"skip": _land()
		"launch":
			match phase:
				Phase.AIM, Phase.MISS: _launch()
				Phase.HIT: _next_dive()
				Phase.DONE:
					phase = Phase.EXIT
					leave.emit()

func _launch() -> void:
	_attempts += 1
	_elapsed = 0.0
	_hit_gate = is_finite(_gate_time())
	phase = Phase.AIR
	if _reduced:
		_land()
		return
	_player.interact_react("use")
	_prop_sound("spring", "travel_elevator")
	_reply.text = "“Give it some tongue, darling. That whistle isn’t going to blow itself.”"
	_controls("skip")

func _prop_sound(icon: String, fallback: String) -> void:
	var effects: Variant = _app.get("sound_effects")
	if is_instance_valid(effects): effects.play_prop(icon)
	else: _app._cue(fallback)

func _land() -> void:
	if phase != Phase.AIR: return
	_elapsed = 0.0
	var hit := not _hit_gate and _in_ring()
	if hit:
		_outfit[wins].hide()
		_reply.text = _guest_name + "  /  " + SPLASHES[wins]
		if wins == 2 and _knickers:
			_reply.text = _guest_name + "  /  “Off with the tube! That’s enough. Even the duck put its pants back on.”"
		wins += 1
		phase = Phase.DONE if wins == 3 else Phase.HIT
		_hint.text = "Bull’s-eye! That’s one more souvenir for the lost and found."
		if wins == 3:
			var applause := "Three for three!" if _attempts == 3 else "All three rings!"
			_hint.text = applause + " The hotel puts your name on the diving board."
		if not _reduced:
			_player.dance(1.4)
			_guest.interact_react("talk")
		_app._cue("pickup")
		_controls("launch")
		if phase == Phase.DONE: won.emit()
	else:
		phase = Phase.MISS
		var new_secret := not _knickers and _hit_gate and round_index == 1
		if _hit_gate:
			if round_index == 1:
				_knickers = true
				_reply.text = "SECRET   /   The duck comes up wearing the bellhop’s shorts. “I was hoping for a bigger tip.” Shoot low to clear the next pair."
			else:
				_reply.text = "The balls are bouncing. So’s your duck. Try a high lob."
		else:
			_reply.text = MISSES[(_attempts - 1) % MISSES.size()] + (" Short! Add spring." if forecast() < target else " Too far! Ease off.")
		if not _reduced: _player.interact_react("take")
		_prop_sound("duck" if _hit_gate else "plunger", "refusal")
		_controls("arc" if _hit_gate else "more" if forecast() < target else "less")
		if new_secret: secret.emit()

func _sync() -> void:
	set_process(is_visible_in_tree() and is_instance_valid(_app) and not _reduced)

func _process(delta: float) -> void:
	if not is_visible_in_tree() or is_queued_for_deletion(): return
	_clock = fposmod(_clock + delta, 20 * TAU)
	_elapsed += delta
	if phase == Phase.AIR and _elapsed >= _duration():
		_land()
		return
	queue_redraw()

func _draw() -> void:
	if not _duck: return
	draw_set_transform(FRAME.position)
	var region := SKY.get_size() * Vector2(1,0.78)
	draw_texture_rect_region(SKY, Rect2(0,0,960,279), Rect2(Vector2.ZERO,region))
	draw_rect(Rect2(0,0,960,280),Color("29043c3d"))
	draw_rect(Rect2(0,268,960,16),Color("2a1c4a"))
	draw_rect(Rect2(0,267,960,6),Color("ffd9ab"))
	draw_texture_rect(_water,Rect2(0,277,960,98),false)
	for i in 69:
		var y := (i*31)%90
		var x := fposmod(i*157 + 9*sin(_clock*1.3 + i),900)
		var wave := Vector2(x,281+y)
		draw_line(wave, wave + Vector2(16+10*cos(_clock*2.4+i),0), Color("faffea6b") if i%3 else Color("1458855b"),2)
	_draw_board()
	_draw_gate()
	var center := Vector2(START.x + SCALE_M * target, SURFACE)
	_ring(center, PI)
	var landing := _path(_duration())
	if _hit_gate: landing.x = START.x + SCALE_M * GATE - 56
	match phase:
		Phase.AIM:
			_preview()
			_rubber(START,0)
		Phase.AIR:
			_flight(landing)
		_:
			_rubber(landing + Vector2(0,2.5*sin(_clock*4)), 0.09*sin(_clock*3))
			if _elapsed < 0.7 and not _reduced:
				_spray(landing, _elapsed/0.7)
	_ring(center,0)
	if phase in [Phase.HIT, Phase.DONE] and _elapsed < 1.1 and not _reduced:
		_toss(_elapsed / 1.1)
	draw_rect(Rect2(0,333,960,37), Color("10204587"))
	for i in 11:
		var tick := Vector2(START.x + i*SCALE_M,358)
		draw_line(tick, tick+Vector2(0,9), Color("fcfad1b0"),2)
		if i%2 == 0: draw_string(_app.font,tick-Vector2(16,4),str(i),HORIZONTAL_ALIGNMENT_CENTER,32,15,CREAM)
	draw_rect(Rect2(1,1,958,373),Color("fbba9766"),false,2)
	draw_set_transform(Vector2.ZERO)

func _draw_board() -> void:
	# A pair of bolted legs and a coil under the adjustable springboard.
	for x in [23,88]:
		draw_rect(Rect2(x,198,19,80), INK)
		draw_rect(Rect2(x+3,198,13,76), Color("8eb5d2"))
		draw_rect(Rect2(x+9,198,4,76), CREAM)
		for y in [210,263]: draw_circle(Vector2(x+9,y),4,INK)
	draw_rect(Rect2(0,256,137,17),INK)
	draw_rect(Rect2(0,259,134,8),ROSE)
	var coil := PackedVector2Array()
	for i in 10:
		coil.append(Vector2(104+31*(i%2),207+5*i))
	draw_polyline(coil, INK, 9, true)
	draw_polyline(coil, GOLD, 5, true)
	draw_rect(Rect2(0,190,212,20), INK)
	draw_rect(Rect2(0,193,209,13), Color("e84874"))
	draw_rect(Rect2(0,193,209,4), CREAM)
	for i in 10:
		draw_rect(Rect2(10+19*i,198,13,6), MINT if i<spring else INK)
	if wins == 3:
		draw_rect(Rect2(2,195,206,24), INK)
		draw_string(_app.font,Vector2(4,213), _player_name.to_upper() + "  •  CHAMP", HORIZONTAL_ALIGNMENT_CENTER,202,16,GOLD)
	draw_rect(Rect2(830,274,130,18),INK)
	draw_rect(Rect2(833,277,127,11),ROSE)
	draw_rect(Rect2(833,277,127,4),CREAM)

func _draw_gate() -> void:
	var x := START.x + SCALE_M*GATE
	var nudge := 0.0
	if phase == Phase.AIR and _hit_gate and _elapsed >= _gate_time():
		nudge = 0.45*sin((_elapsed-_gate_time())*20.0)
	if round_index == 1:
		draw_line(Vector2(x,0),Vector2(x,51),INK,7)
		draw_line(Vector2(x,0),Vector2(x,51),GOLD,3)
		draw_set_transform(FRAME.position + Vector2(x,35),0.07*sin(_clock*3)+nudge)
		draw_texture_rect(_shorts,Rect2(-70,-20,140,99),false)
		draw_set_transform(FRAME.position)
	elif round_index == 2:
		for i in 2:
			draw_set_transform(FRAME.position+Vector2(x, SURFACE-41-83*i),0.5+i+0.08*sin(_clock*2+i)+nudge)
			draw_texture_rect(_ball,Rect2(-58,-42,116,84),false)
		draw_set_transform(FRAME.position)

func _ring(center: Vector2, start: float) -> void:
	draw_set_transform(FRAME.position + center,0,Vector2(1,0.26))
	draw_arc(Vector2.ZERO,47,start,start+PI,32,INK,21,true)
	draw_arc(Vector2.ZERO,47,start,start+PI,32,Color("ff325a"),14,true)
	for i in 4:
		var a := start + (i+0.25)*PI/4
		draw_arc(Vector2.ZERO,47,a,a+0.30,6,CREAM,14,true)
	draw_set_transform(FRAME.position)

func _preview() -> void:
	var stop := minf(_gate_time(), _duration())
	for i in range(1,26):
		var t := i/26.0*_duration()
		if t > stop: break
		var pos := _path(t)
		draw_circle(pos,4.8, INK,true,-1,true)
		draw_circle(pos,3.0, CREAM,true,-1,true)
	var end := _path(stop)
	if stop < _duration():
		for direction in [-1,1]:
			var arm := Vector2(10,10*direction)
			draw_line(end-arm,end+arm,INK,9,true)
			draw_line(end-arm,end+arm,ROSE,5,true)
	else:
		draw_circle(end,10,INK,true,-1,true)
		draw_circle(end,7,MINT if _in_ring() else GOLD,false,4,true)

func _rubber(at: Vector2, angle: float) -> void:
	draw_set_transform(FRAME.position + at, angle)
	draw_texture_rect(_duck,Rect2(-39,-34,78,68),false)
	if _knickers: draw_texture_rect(_souvenir,Rect2(-28,1,49,24),false)
	draw_set_transform(FRAME.position)

func _flight(landing: Vector2) -> void:
	var fly := minf(_elapsed, _duration())
	var gate := _gate_time()
	if fly < gate:
		var angle := -0.4 + fly * 0.85
		if lob: angle += TAU * smoothstep(0.15,1.23,fly)
		_rubber(_path(fly), angle)
	else:
		var frac := (fly-gate) / maxf(0.001, _duration()-gate)
		var bounced := _path(gate).lerp(landing, frac)
		bounced.y -= 106.0 * frac * (1-frac)
		_rubber(bounced, -TAU * frac)

func _toss(t: float) -> void:
	# Accessories somersault into the foreground. Their arc stays to the
	# guest's left so their expression is visible for the whole gag.
	var garment := _outfit[wins-1]
	var origin := _guest.position + garment.position * _guest.scale
	var point := origin + Vector2(-170*t, 450*t*t - 300*t)
	var zoom := garment.scale * (1.0 + 0.7*t) * (1.0 - smoothstep(0.76,1.0,t))
	draw_set_transform(point, -TAU * t, zoom)
	draw_texture(garment.texture, -garment.texture.get_size()/2)
	draw_set_transform(FRAME.position)

func _spray(at: Vector2, t: float) -> void:
	for i in 22:
		var side := -1.0 if i%2==0 else 1.0
		var velocity := Vector2(side*(44.0+i*4), -150-(i*79)%174)
		var point := at + velocity*t + Vector2(side*23,14+365*t*t)
		if point.y > SURFACE + 9: continue
		var tint := GOLD if phase in [Phase.HIT, Phase.DONE] and i%3==0 else MINT
		draw_circle(point,5.0-3*t,tint,true,-1,true)
		draw_circle(point-Vector2.ONE,2,CREAM,true,-1,true)

# Original little pool props, rasterized once when a guest takes the podium.
func _prop(content: String) -> Texture2D:
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="92" viewBox="-64 -46 128 92"><defs>'
	svg += Art.gradient("lemon","#fff8a6","#ffbd22","#de5e25")
	svg += Art.gradient("cherry","#ff9cc2","#ed2678","#af1853")
	svg += Art.gradient("sea","#cefffe","#36e0ed","#105f92")
	var image := Image.new()
	if image.load_svg_from_string(svg + "</defs>" + content + "</svg>", 2.0) != OK:
		push_error("Invalid High Dive accessory")
		return null
	image.fix_alpha_edges()
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func _coconuts() -> String:
	var art := Art.line("M-54 2H54", Art.INK, 6)
	for side in [-1,1]:
		art += '<g transform="translate(%d 0)">' % (side * 24)
		art += Art.dot(0,0,23,21,"#84412b",4)
		art += Art.line("M-15 -5Q-11 -17 6 -14","#ef9754",4)
		art += Art.line("M14 4L11 10M7 5L4 13M0 8L-3 14","#4a2341",3)
		art += Art.dot(-11,-9,3,3,Art.CREAM) + '</g>'
	return art

func _lei() -> String:
	var flowers := ""
	for i in 11:
		var angle := PI*i/10
		var p := Vector2(39*cos(angle),47*sin(angle)-23)
		flowers += Art.dot(p.x,p.y,11,11,"url(#lemon)" if i%2 else "url(#cherry)",1.7)
		flowers += Art.dot(p.x,p.y,4,4,Art.CREAM)
	return flowers

func _tube() -> String:
	var tube := Art.path("M-59 -5Q-57 -15 -30 -13Q-45 -3 0 -4Q45 -3 30 -13Q57 -15 59 -5C74 29 -74 29 -59 -5Z","url(#sea)",3)
	tube += Art.line("M-34 -1L-39 13M34 -1L39 13",Art.CREAM,12)
	return tube + Art.line("M-25 2Q0 7 20 3",Art.CREAM,3)

func _beach_ball() -> String:
	var ball := Art.dot(0,0,44,44,Art.CREAM,3)
	ball += Art.path("M-41 -11C-33 -18 -2 -20 13 -14Q10 -30 -9 -42Q-33 -36 -41 -11Z","url(#cherry)")
	ball += Art.path("M12 -12Q-14 -9 -26 34Q-12 45 9 42Q22 15 12 -12Z","url(#lemon)")
	ball += Art.path("M11 -13Q33 -14 43 -2Q41 -25 22 -36Z","url(#sea)")
	ball += Art.dot(12,-13,7,7,Art.PINK,2)
	return ball + Art.line("M-26 -18Q-19 -30 -9 -31",Art.CREAM,5)

func _boxers(hanging := true) -> String:
	var shorts := Art.path("M-43 -22L37 -22L51 36L5 40L0 18L-7 40L-50 35Z",Art.CREAM,4)
	shorts += Art.path("M-43 -22H37L39 -11H-44Z", "url(#cherry)",2)
	for p in [Vector2(-22,13),Vector2(24,17)]:
		shorts += '<g transform="translate(%s %s)">' % [p.x,p.y] + Art.path("M0 -4C-10 -21 -24 -5 0 13C24 -5 10 -21 0 -4Z","url(#cherry)",2) + '</g>'
	if not hanging: return shorts
	for x in [-31,27]:
		shorts += Art.path("M%d -33h9v20h-9Z" % x,"url(#lemon)",2)
	return shorts + Art.line("M-50 -25H51",Art.INK,3)
