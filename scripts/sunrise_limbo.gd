extends Control
## A complete heat is three clearances. The same meter governs real-time and
## step play. Only the button press judges a dip. Animation cannot award a win.
signal won
signal secret
signal leave

const Actor = preload("res://scripts/actor.gd")
const Art = preload("res://scripts/cast_art.gd")
const NPCAnimation = preload("res://scripts/npc_animation.gd")
const Pool = preload("res://assets/backgrounds/neon-wrap.png")
const MINT := Color("62ffe4")
const PINK := Color("ff7dbb")
const GOLD := Color("ffcd67")
const CREAM := Color("fff3e0")
const INK := Color("231535")
const TARGET := [30, 55, 80]
const MARGIN := [11, 9, 8]
const SPEED := [46.0, 55.0, 63.0]
const CLEARANCE := [199, 174, 146]
const NO_DIP := 2
const TOO_LOW := 1
const CLEAR := 0
const CLOCK := 1.55
const TRACK := Rect2(30,451,900,22)
const HITS := [
	"Off comes the fruit hat. “That’s the first time somebody’s gone down on me and left with a balanced breakfast.”",
	"Didi flings her bow tie. “I usually make people buy me a drink before they get me out of a knot.”",
	"Didi peels off her tutu. “That leaves my dress. It’s staying on. I’ve got a wedding at nine and I’m the minister.”"
]
const MISSES := [
	["Your hair hits the bar. The bar owes your hair a drink.", "Your butt hits the deck. A passing waiter asks if you’re a party of two."],
	["That collar’s too stiff. Didi suggests thinking about taxes.", "The tiles have your number now. And a perfect impression of your ass."],
	["You kissed the pole. Didi asks if you two want a minute.", "Your pants just buffed the pool deck. The manager offers you a night shift."]
]

class HostPose extends NPCAnimation:
	var cheer := 0.0
	var amused := false
	var wink := false

	func pose(_reduced: bool) -> Dictionary:
		return {"left": 18.0 + cheer * 76, "right": -14.0 - cheer * 128,
			"brow": amused, "blink": wink, "mouth": 2 if cheer > 0.4 else 1}

# The local rig uses the same painted cast layers as the main scene. The
# torso hinges at the waist while knees fold and shoes plant on the tiles.
class Dipper extends Actor:
	var bend := 0.0
	var stride := 0.0
	var stumble := false
	var spill := 0.0

	func _draw() -> void:
		gesture_pose = {"mouth": 2 if stumble else 1, "brow": bend > 0.1, "blink": stumble}
		art.configure(self)
		draw_set_transform(Vector2.ZERO, 0, Vector2(1.0,0.18))
		draw_circle(Vector2.ZERO, 43, Color("210f3859"), true, -1, true)
		var waist := Vector2(9 * bend, -50 + bend * 14 + absf(stride) * 2 + 28 * spill)
		for side in [-1,1]:
			var step: float = side * stride
			var hip := waist + Vector2(9 * side, 0)
			var foot := Vector2(12 * side + step * 15 + 4 * bend + 43 * spill, -5 - maxf(0,step) * 6)
			var knee := hip.lerp(foot, 0.48) + Vector2(18 * bend + maxf(0,step) * 3, -3 * bend - 13 * spill)
			var cuff := foot + Vector2(0,-2)
			draw_set_transform_matrix(Transform2D.IDENTITY)
			for line in [[Art.INK,22], [Art.shade(art.pants),18], [art.pants,15]]:
				var shade := Color(line[0])
				var width: float = line[1]
				draw_polyline([hip,knee,cuff], shade, width, true)
				draw_circle(knee, width/2, shade, true, -1, true)
			draw_polyline([hip + Vector2(-4,0), knee + Vector2(-3,0), cuff - Vector2(4,1)], Color("c4a5b7"), 1.65, true)
			draw_set_transform(foot + Vector2(5,0), -0.03, Vector2(1.45,0.54))
			draw_circle(Vector2.ZERO, 10, Color(Art.INK), true, -1, true)
			draw_line(Vector2(4,-5), Vector2(8,-2), Color("947ca8"), 2, true)
			if role == "lux":
				draw_line(Vector2(-8,4), Vector2(8,4), Color("ffcd52"), 4, true)
		var upper := Transform2D(-1.56 * bend, waist).translated_local(Vector2(0,50))
		var coat := upper.scaled_local(Vector2(0.9 if art.female else 1,1))
		art._layer(self,"coat",Rect2(-40,-115,80,109),coat,"street")
		for side in [-1,1]:
			var angle: float = -0.3 * side + stride * 0.38 + bend * (0.55 + side * 0.16)
			var arm := Transform2D(angle,Vector2(side * 20,-87)).scaled_local(Vector2(side,1))
			art._layer(self,"arm",Rect2(-14,-11,33,67),upper * arm,"street")
		var head := Transform2D(bend * 0.42,Vector2(0,-127))
		art._layer(self,"head",Rect2(-52,-62,104,108),upper * head,"limbo" + str(gesture_pose))

var _app: Control
var _player: Dipper
var _host: Actor
var _pose := HostPose.new()
var _controls: Control
var _caption: Label
var _readout: Label
var _status: Label
var _target: Label
var _props: Array[Sprite2D] = []
var _round := 0
var _phase := 0.0
var _power := 0
var _stepped := false
var _result := false
var _outcome := CLEAR
var _t := 0.0
var _revision := 0
var _done := false
var _found_star := false
var _star: Sprite2D
var _left := false

func _init() -> void:
	set_process(false)
	size = Vector2(960,688)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func setup(app: Control, player: Dictionary, host: Dictionary) -> void:
	_app = app
	_stepped = app.reduced_motion
	_player = Dipper.new()
	_player.role = player.role
	_player.gender = player.gender
	_player.is_larry = player.role == "larry"
	_player.scale = Vector2.ONE * 1.51
	add_child(_player)
	_host = Actor.new()
	_host.npc_animation = _pose
	_host.role = host.role
	_host.gender = host.gender
	_host.is_larry = false
	_host.facing_left = true
	_host.position = Vector2(804,331)
	_host.scale = Vector2.ONE * 1.46
	_host.set_reduced_motion(app.reduced_motion)
	add_child(_host)
	_wardrobe()
	_star = _vip_star()
	_status = _label(Rect2(0,380,590,54), 25, MINT)
	_status.add_theme_font_override("font", app.display_font)
	_target = _label(Rect2(590,380,370,54), 21, GOLD)
	_target.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_readout = _label(Rect2(0,479,960,44), 19, CREAM)
	_readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption = _label(Rect2(5,521,950,88), 22, CREAM)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_controls = Control.new()
	_controls.position.y = 617
	_controls.size = Vector2(960,64)
	add_child(_controls)
	visibility_changed.connect(_sync_clock)
	_prepare()

func _label(bounds: Rect2, font_size: int, tone: Color) -> Label:
	var l: Label = _app._label(self, "", bounds, font_size, tone)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

func _button(key: String, title: String, x: int, width: int, action: Callable, primary := false) -> Button:
	var button: Button = _app._button(_controls, title, Rect2(x, 0, width, 64), _act.bind(_revision,action),primary)
	button.add_theme_font_size_override("font_size",20)
	button.name = key
	if primary: button.grab_focus()
	return button

func _act(revision: int, action: Callable) -> void:
	if _revision == revision and is_visible_in_tree() and not _left: action.call()

func _prepare() -> void:
	_result = false
	_phase = 0
	_power = 0
	_t = 0.0
	_outcome = CLEAR
	_caption.text = [
		"Didi grins. “Clear three bars. I’ll strip off one prop per dip. First up, this hat. My melons could use some air.”",
		"“Now bend a little farther and I’ll loosen my tie.” The pool boy puts down his net. This is clearly a two-hand job.",
		"“Last one. Get your ass under there and you can have my tutu.” A dozen honeymooners pull up chairs."
	][_round]
	_status.text = "STRIP LIMBO    /    %d OF 3" % (_round+1)
	_target.text = "DIP ZONE    %d – %d" % [TARGET[_round]-MARGIN[_round], TARGET[_round]+MARGIN[_round]]
	_menu()
	_arrange()
	_sync_clock()

func _menu() -> void:
	_revision += 1
	_app._clear(_controls)
	if _done:
		_button("Return", "Back to the deck", 0, 960, _leave, true)
	elif _result:
		_button("Continue", "Lower the bar" if _outcome == CLEAR else "Retry this bar", 0,960, _next, true)
	elif _stepped:
		_button("MinusFive", "−5",0,104,_step.bind(-5))
		_button("PlusFive", "+5",116,104,_step.bind(5))
		_button("PlusQuarter", "+25",232,104,_step.bind(25))
		_button("Dip", "Dip now!",348,325,_dip,true)
		if not _app.reduced_motion:
			_button("Timed", "Timed mode",685,275,_toggle)
		else:
			_button("Reset", "Reset to zero",685,275,_step.bind(-100))
	else:
		_button("Dip", "Dip now!",0,610,_dip,true)
		_button("StepMode", "Step mode · untimed",622,338,_toggle)
	_meter_text()
	_app._refresh_companion()

func _leave() -> void:
	_left = true
	set_process(false)
	leave.emit()

func _toggle() -> void:
	_stepped = not _stepped
	_phase = 0.0
	_power = 0
	_menu()
	_sync_clock()
	queue_redraw()

func _step(amount: int) -> void:
	_power = clampi(_power + amount,0,100)
	_meter_text()
	queue_redraw()
	_app._refresh_companion()

func _meter_text() -> void:
	if _result:
		_readout.text = "DIP   %d     •     " % _power + ["Right in the zone!", "Too deep! Aim for a smaller number.", "Too shallow! Aim for a bigger number."][_outcome]
	elif _stepped:
		_readout.text = "DIP   %d     /     Set your dip inside the zone with the buttons, then hit Dip now!" % _power
	else:
		_readout.text = "Hit Dip now! when the white marker is inside the striped zone. Step mode stops the clock."

func _dip() -> void:
	_result = true
	_outcome = NO_DIP if _power < TARGET[_round]-MARGIN[_round] else TOO_LOW if _power > TARGET[_round]+MARGIN[_round] else CLEAR
	_done = _outcome == CLEAR and _round == 2
	_t = 1.0 if _app.reduced_motion else 0.0
	if _outcome == CLEAR:
		_caption.text = HITS[_round]
		_status.text = "LIMBO ROYALTY    /    3 OF 3" if _done else "CLEARED    /    %d OF 3" % (_round+1)
		_app._cue("punchline" if _done else "pickup")
	else:
		_caption.text = MISSES[_round][int(_outcome == TOO_LOW)] + " Didi resets the bar."
		_status.text = "ONE MORE BEND    /    %d OF 3" % (_round+1)
		_app._cue("refusal")
	var first_star := _power == 100 and not _found_star
	if _power == 100:
		_caption.text = "A patch of wet cement takes an impression of your ass. You’ve got a star on the Walk of Shame! Didi resets the bar."
		_status.text = "MAXIMUM EXPOSURE    /    %d OF 3" % (_round+1)
		_found_star = true
	_menu()
	_arrange()
	_sync_clock()
	if first_star: secret.emit()
	elif _done: won.emit()

func _next() -> void:
	if _outcome == CLEAR: _round += 1
	_prepare()

func _sync_clock() -> void:
	set_process(is_visible_in_tree() and not _left and not _app.reduced_motion and ((_result and _t < 1.0) or (not _result and not _stepped)))

func _process(delta: float) -> void:
	if not is_processing(): return
	if _result:
		_t = minf(1.0, _t + delta / CLOCK)
		_arrange()
		if _t >= 1.0: _sync_clock()
	else:
		# A short hold at full extension makes the maximum-dip gag reachable
		# even when a browser drops a frame at the turn of the sweep.
		var hold: float = 0.19 * SPEED[_round]
		_phase = fposmod(_phase + delta * SPEED[_round],200.0 + hold)
		_power = roundi(minf(100.0, minf(_phase, 200.0 + hold - _phase)))
		queue_redraw()

func _arrange() -> void:
	var success := _result and _outcome == CLEAR
	var h := smoothstep(0.0,0.90,_t)
	var travel := h if success else 0.5 * sin(h * PI)
	var bend := smoothstep(0.08,0.30,_t) * (1.0 - smoothstep(0.76,0.98,_t))
	var extent: float = [0.73,0.88,1.0][_round] if success else (0.14 if _outcome == NO_DIP else 0.98)
	var slip := smoothstep(0.32,0.46,_t) * (1.0 - smoothstep(0.61,0.82,_t)) if _outcome == TOO_LOW else 0.0
	_player.spill = slip
	_player.bend = extent * bend - slip * 0.38
	_player.position = Vector2(128 + travel * 497, 328)
	_player.stride = sin(h * TAU * 3) * (1.0 - 0.65 * bend)
	_player.stumble = _result and not success and _t > 0.3
	_player.queue_redraw()
	_pose.amused = _result and not success
	_pose.wink = success and _t > 0.7
	_pose.cheer = smoothstep(0.25,0.53,_t) * (1.0 - 0.63 * smoothstep(0.78,0.98,_t))
	_host.queue_redraw()
	_star.visible = _result and _power == 100 and _t > 0.40
	if _star.visible:
		var pop := smoothstep(0.40,0.76,_t)
		_star.scale = Vector2.ONE * (pop * 0.5 + sin(PI*pop)*0.13)
		_star.rotation = 0.1 - (1.0-pop) * 1.3
	var toss := smoothstep(0.51,0.98,_t)
	for i in _props.size():
		var prop := _props[i]
		var progress := 1.0 if i < _round else toss if i == _round and success else 0.0
		var perch := _host.position + Vector2(0, [-164,-91,-52][i]) * _host.scale
		var landing := Vector2(48 + 80 * i, 353)
		prop.position = perch.lerp(landing, progress) + Vector2(0,-(60 + i * 42) * sin(progress*PI))
		prop.scale = Vector2.ONE * lerpf(0.71, 0.46, progress)
		prop.rotation = -progress * TAU + progress * (i-1) * 0.18
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(_player): return
	draw_texture_rect(Pool,Rect2(0,0,960,380),false)
	var y: float = 328 - CLEARANCE[_round]
	var knock := sin(PI*clampf((_t-0.34)/0.46,0,1)) if _outcome == NO_DIP else 0.0
	for side in [-1,1]:
		var x: float = 376 + 72 * side
		var bottom: float = 315 - side * 26
		draw_set_transform(Vector2(x,bottom),0,Vector2(1,0.26))
		draw_circle(Vector2.ZERO,42,Color("36144580"),true,-1,true)
		draw_circle(Vector2.ZERO,30,INK,true,-1,true)
		draw_circle(Vector2(0,-6),25,GOLD,true,-1,true)
		draw_set_transform(Vector2.ZERO)
		var base := Vector2(x,bottom-3)
		var top := Vector2(x,64)
		draw_line(base,top,INK,16,true)
		draw_line(base,top,GOLD,10,true)
		draw_line(base-Vector2(2,0),top-Vector2(2,0),CREAM,3,true)
		for height in CLEARANCE:
			draw_circle(Vector2(x,328-height), 5.0, INK)
		draw_circle(top,15,INK,true,-1,true)
		draw_circle(top,12,Color("fc397e"),true,-1,true)
		draw_circle(top+Vector2(-3,-4),5,CREAM,true,-1,true)
	var a := Vector2(270,y-28*knock)
	var b := Vector2(482,y+12*knock)
	draw_line(a,b,INK,25,true)
	draw_line(a,b,Color("fa2c72"),18,true)
	for i in 14:
		var point := a.lerp(b,(i+0.4)/14.0)
		draw_line(point + Vector2(-4,8),point + Vector2(4,-8),CREAM,7,true)
	draw_line(a-Vector2(0,5),b-Vector2(0,5),Color("fff1ca8f"),3,true)
	if _result:
		var burst := smoothstep(0.32,0.70,_t)
		var at := a.lerp(b, 0.22) if _outcome == NO_DIP else Vector2(378,313) if _outcome == TOO_LOW else Vector2(787,139)
		for i in 14:
			var ray := Vector2.from_angle(TAU * i/14.0)
			var point := at + ray * lerpf(23,132,burst)
			var tip := point + ray * (12 + 8 * (i%2))
			if tip.y < 376: draw_line(point, tip, Color([GOLD,MINT,PINK][i%3],sin(PI*burst)), 5, true)
	_meter()

func _meter() -> void:
	draw_rect(TRACK.grow(7), Color("39274c"))
	draw_rect(TRACK, Color("705174"))
	var center: float = TRACK.position.x + TARGET[_round] * 9
	var half: float = MARGIN[_round] * 9
	draw_rect(Rect2(center-half,451,2*half,22),Color("138f94"))
	for x in range(int(center-half)+8,int(center+half)-14,14):
		draw_line(Vector2(x,472),Vector2(x+11,452),MINT,6,true)
	for p in [center-half,center+half]:
		draw_line(Vector2(p,447),Vector2(p,477),GOLD,4,true)
	var marker := TRACK.position.x + _power * 9
	var diamond := PackedVector2Array([Vector2(marker-11,462), Vector2(marker,440), Vector2(marker+11,462), Vector2(marker,484)])
	draw_colored_polygon(diamond,Color.WHITE)
	diamond.append(diamond[0])
	draw_polyline(diamond,INK,3,true)
	draw_circle(Vector2(marker,462),4,INK,true,-1,true)

func _vip_star() -> Sprite2D:
	var star := Art.path("M0 -83L23 -28L82 -24L36 14L50 72L0 40L-50 72L-36 14L-82 -24L-23 -28Z","url(#gold)",4)
	star += Art.path("M0 -67L18 -21L64 -18L28 11L39 57L0 31L-39 57L-28 11L-64 -18L-18 -21Z","url(#berry)",2.5)
	star += Art.dot(0,0,33,33,"url(#gold)",3) + Art.dot(0,0,27,27,"#ffebb8",1.5)
	star += Art.path("M-15 -13L13 -13Q31 10 10 15Q3 16 0 11Q-3 16 -10 15Q-30 10 -15 -13Z","#f78a65",2.5)
	star += Art.line("M0 12Q-4 0 0 -5M-8 -7Q-4 -10 0 -5Q3 -10 7 -7M-2 -12Q-2 -9 0 -5",Art.INK,2)
	star += Art.shine(-12,6) + Art.shine(0,-48) + Art.shine(36,43) + Art.shine(-50,-16)
	var prop := _sew(star,184,184,-92,-92)
	prop.position = Vector2(570,144)
	return prop

func _wardrobe() -> void:
	var hat := Art.path("M-30 -10 Q-18 -24 -2 -18 Q22 -32 31 -9 L27 5 Q0 12 -26 5Z","url(#gold)",2.6)
	hat += Art.path("M-13 -20L-25 -43L-9 -32L-9 -51L1 -33L9 -44L4 -21Z","#40da91",2.3)
	hat += Art.dot(-5,-20,13,16,"url(#gold)",2.3)
	hat += Art.line("M-16 -23L0 -12M-8 -31L6 -20M-14 -13L5 -24M-18 -20L-4 -31","#c47113",1.6)
	hat += Art.dot(-23,-13,11,11,"url(#berry)",2.3) + Art.dot(14,-10,12,12,"url(#berry)",2.3)
	hat += Art.path("M8 -14Q28 -24 31 -36Q42 -8 8 -4Z","url(#gold)",2.4)
	hat += Art.path("M-38 -8Q0 3 37 -8L29 7Q1 15 -29 7Z","url(#berry)",2.5)
	hat += Art.shine(-26,-17) + Art.shine(9,-10)
	var tie := Art.path("M0 0Q-31 -23 -31 -10Q-36 22 -26 14L0 5Q34 24 32 8L31 -11Q26 -20 0 0Z","url(#berry)",2.5)
	tie += Art.line("M-24 -5L-5 2L-21 7M24 -5L6 1L22 6","#b21869",2.3)
	tie += Art.dot(0,1,8,9,"url(#gold)",2.3) + Art.shine(-3,-1)
	var tutu := Art.path("M-23 -8Q0 -3 23 -8L47 14Q36 23 31 16Q21 24 13 18Q1 26 -9 18Q-17 25 -26 16Q-37 24 -47 15Z","url(#berry)",2.7)
	tutu += Art.line("M-41 14L-24 0L-27 14L-11 0L-12 15L0 3L10 14L13 3L25 13L21 1L39 14","#ff98d8",3.1)
	tutu += Art.path("M-24 -10Q-1 -4 24 -10L24 -3Q1 4 -24 -3Z","url(#gold)",2.2)
	for item in [hat,tie,tutu]:
		var prop := _sew(item,104,92,-52,-55)
		prop.offset = Vector2(0,-18)
		_props.append(prop)

func _sew(art: String, w: int, h: int, x: int, y: int) -> Sprite2D:
	var defs := Art.gradient("gold","#fffec4","#ffce3c","#f38c32") + Art.gradient("berry","#ffb9d3","#ff3289","#ab1c7e")
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="%d %d %d %d"><defs>' % [w,h,x,y,w,h] + defs + '</defs>' + art + '</svg>'
	var image := Image.new()
	var prop := Sprite2D.new()
	add_child(prop)
	if image.load_svg_from_string(svg,2.0) != OK:
		push_error("Unable to sew Didi’s costume")
		return prop
	image.fix_alpha_edges()
	image.generate_mipmaps()
	prop.texture = ImageTexture.create_from_image(image)
	prop.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return prop
