extends Control
## Walkable pool deck and independent puppets. Floor clicks move without
## activating a choice. Only the five guest targets can start a conversation.
signal approached(index: int)
signal nearest_changed(index: int)
const Actor = preload("res://scripts/actor.gd")
const Pool = preload("res://assets/backgrounds/neon-wrap.png")
const Art = preload("res://scripts/cast_art.gd")
const TINT := [Color("ffcb61"),Color("ff80b6"),Color("51e4ef"),Color("d4afff"),Color("ff9067")]
const LANE := Rect2(56,365,848,53)
const FACES := [100,290,480,670,860]
var guests: Array[Actor] = []
var labels: Array[Button] = []
var player: Actor
var _app: Control
var _destination := Vector2.ZERO
var _time := 0.0
var _keys := {}
var _stick := Vector2.ZERO
var _active := -1
var _walk_to := false
var _party := false
var _collection := false
var _cup: Texture2D
var _duck: Texture2D
var _costumes: Texture2D

func setup(app: Control, people: Array, selected: int, encore := false, collected := false) -> void:
	_app = app
	_party = encore
	_collection = collected
	size = Vector2(960,440)
	clip_contents = true
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_active = selected
	if encore:
		_cup = _trophy()
		_duck = preload("res://scripts/midnight_stage.gd").duck_prop()
		_costumes = _silk()
	else:
		mouse_default_cursor_shape = CURSOR_CROSS
	for i in people.size():
		var pos := Vector2(FACES[i], 282 if i % 2 == 0 else 305)
		var guest := _actor(people[i],pos,1.0)
		guests.append(guest)
		guest.facing_left = i >= 2
		guest.dance_style = "copy" if i%2 else "confident"
		if not app.reduced_motion:
			guest.dance(3600.0)
			guest.dance_elapsed = 0.11 * i
		if not encore:
			var b: Button = app._button(self, people[i].name, Rect2(pos.x-78, pos.y-259, 156, 43), visit.bind(i))
			b.set_meta("pool_guest",i)
			b.add_theme_font_size_override("font_size",20)
			b.add_theme_stylebox_override("normal",app._style(Color("211337ed"),TINT[i],18))
			b.add_theme_color_override("font_color",TINT[i])
			b.focus_entered.connect(highlight.bind(i))
			b.mouse_entered.connect(guest.hover_react)
			labels.append(b)
	player = _actor(app.game.actor_profile("player"), Vector2(391,405),1.13)
	if encore:
		# Make room for the prize between the player and their date.
		player.position = Vector2(310,407)
		guests[4].position = Vector2(650,407)
		guests[4].scale = player.scale
		for i in 4: guests[i].position = Vector2([74,213,747,886][i],257+44*(i%2))
		if not app.reduced_motion:
			player.dance(3600)
		_time = 2.6 if app.reduced_motion else 0.0
	else:
		_set_destination(selected, true)
		Input.joy_connection_changed.connect(_connection)
	visibility_changed.connect(_sync)
	_sync()

func _actor(profile: Dictionary, pos: Vector2, factor: float) -> Actor:
	var actor := Actor.new()
	actor.role = profile.role
	actor.is_larry = actor.role == "larry"
	actor.gender = profile.gender
	actor.set_meta("hotspot_id",profile.get("id",profile.role))
	actor.skin = Color(profile.get("skin","dca483"))
	actor.position = pos
	actor.scale = Vector2.ONE * factor
	actor.set_reduced_motion(_app.reduced_motion)
	add_child(actor)
	return actor

func _sync() -> void:
	set_process(is_visible_in_tree() and (not _app.reduced_motion or _walk_to or not _keys.is_empty() or not _stick.is_zero_approx()))

func _connection(_device: int, connected: bool) -> void:
	if not connected:
		_stick = Vector2.ZERO
		player.walking = false
		_sync()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_keys.clear()
		_stick = Vector2.ZERO
		if is_instance_valid(player):
			player.walking = false
			_sync()

func _set_destination(i: int, snap: bool) -> void:
	_destination = Vector2(FACES[i] + (88 if i < 2 else -88),400)
	if snap:
		player.position = _destination
		player.facing_left = player.position.x > FACES[i]
	_walk_to = not snap
	_sync()

func highlight(index: int) -> void:
	if not is_visible_in_tree() or _party: return
	_active = index
	guests[index].hover_react()
	_set_destination(index,_app.reduced_motion)
	nearest_changed.emit(index)
	queue_redraw()

func visit(index: int) -> void:
	if not is_visible_in_tree() or _party: return
	approached.emit(index)

func _over_guest(point: Vector2) -> int:
	for i in guests.size():
		if Rect2(guests[i].position - Vector2(76,202),Vector2(152,204)).has_point(point):
			return i
	return -1

func _gui_input(event: InputEvent) -> void:
	if _party: return
	if event is InputEventMouseMotion:
		var hover := _over_guest(event.position)
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if hover >= 0 else CURSOR_CROSS
		if hover >= 0: guests[hover].hover_react()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		var person := _over_guest(event.position)
		if person >= 0:
			visit(person)
			return
		_destination = event.position.clamp(LANE.position,LANE.end)
		_walk_to = true
		_sync()

# Directional buttons retain the standard modal focus cycle. WASD and the left
# stick go to the floor until the player opens a guest or leaves the deck.
func drive(event: InputEvent) -> bool:
	if _party: return false
	if event is InputEventKey and event.keycode in [KEY_W,KEY_A,KEY_S,KEY_D] and not (event.ctrl_pressed or event.meta_pressed or event.alt_pressed):
		if event.pressed: _keys[event.keycode] = true
		else: _keys.erase(event.keycode)
	elif event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
		var value: float = event.axis_value if absf(event.axis_value) >= 0.24 else 0.0
		if event.axis == JOY_AXIS_LEFT_X: _stick.x = value
		else: _stick.y = value
	else: return false
	if not _stick.is_zero_approx() or not _keys.is_empty(): _walk_to = false
	_sync()
	return true

func _process(delta: float) -> void:
	var dt := minf(delta,0.08)
	if not _app.reduced_motion:
		_time = fposmod(_time+dt,3600.0)
		queue_redraw()
	if _party: return
	var dir := _stick + Vector2(int(_keys.has(KEY_D))-int(_keys.has(KEY_A)),int(_keys.has(KEY_S))-int(_keys.has(KEY_W)))
	var start := player.position
	if not dir.is_zero_approx():
		var end := start + dir.limit_length() * dt * Vector2(420,190)
		player.position = end.clamp(LANE.position, LANE.end)
	elif _walk_to:
		player.position = start.move_toward(_destination,dt*580) if not _app.reduced_motion else _destination
		if player.position.is_equal_approx(_destination):
			_walk_to = false
			_sync()
	var moving := not start.is_equal_approx(player.position)
	player.walking = moving and not _app.reduced_motion
	if moving and not is_equal_approx(start.x, player.position.x): player.facing_left = start.x > player.position.x
	if not moving or _walk_to: return
	if dir.is_zero_approx() and _active >= 0 and _destination.x == FACES[_active] + (88 if _active < 2 else -88):
		player.facing_left = player.position.x > FACES[_active]
		return
	var closest := clampi(roundi((player.position.x-100.0)/190.0),0,4)
	if closest != _active or not labels[closest].has_focus():
		_active = closest
		# Focus follows walking without steering the character back to a mark.
		labels[closest].set_block_signals(true)
		labels[closest].grab_focus()
		labels[closest].set_block_signals(false)
		nearest_changed.emit(closest)
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(player): return
	draw_texture_rect(Pool, Rect2(Vector2.ZERO,size),false)
	for n in 34:
		var at := Vector2(254+n*109%576,216+n*17%37)
		draw_line(at,at+Vector2(7+5*sin(n+_time*4),0),Color("fffdc794"),1.6,true)
	for i in guests.size():
		var at := guests[i].position
		draw_set_transform(at,0,Vector2(1,0.2))
		draw_circle(Vector2.ZERO,67,Color(TINT[i],0.32),true,-1,true)
		if i == _active and not _party:
			draw_arc(Vector2.ZERO,70+3*sin(_time*5),0,TAU,60,Color("ffffff"),5,true)
		draw_set_transform(Vector2.ZERO)
		if not _party:
			var mark := at - Vector2(0,212)
			draw_colored_polygon([mark-Vector2(9,1),mark+Vector2(9,-1),mark+Vector2(0,10)], TINT[i])
	if _party: _fountain()

func _fountain() -> void:
	var t := _time
	var progress := minf(t / 1.1,1)
	for side in [-1,1]:
		for n in 3:
			var path := PackedVector2Array()
			for i in 37:
				var p := i / 36.0 * progress
				path.append(Vector2(480 + side * (55+p*(246+60*n)),235-4*p*(1-p)*(156-30*n+5*sin(t*3+n))))
			draw_polyline(path,Color("129ccaa1"),9,true)
			draw_polyline(path,Color("d4fff6db"),3,true)
		var turn := fposmod(t*0.29+(0.0 if side>0 else 0.5),1.0)
		draw_set_transform(Vector2(480+side*(55+turn*332),215-4*turn*(1-turn)*147),side*(turn-0.5)*1.3)
		draw_texture_rect(_duck if side>0 else _costumes,Rect2(-55,-48,110,96),false)
		draw_set_transform(Vector2.ZERO)
	var y := 283+230*pow(1.0-progress,3)+6.0*sin(4*t)
	draw_set_transform(Vector2(480,y),0.045*sin(3*t))
	draw_texture_rect(_cup,Rect2(-128,-138,256,276),false)
	draw_set_transform(Vector2.ZERO)
	for i in (130 if _collection else 65):
		var p := Vector2(i*191%960,fposmod(i*307+t*(70+i%47),444))
		draw_line(p,p+Vector2.from_angle(t*4+i)*6,Color("ffef73") if i%2 else TINT[i%5],3.0,true)

func _texture(shapes: String) -> Texture2D:
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="276" viewBox="0 0 256 276"><defs>'
	svg += Art.gradient("g","#ffffdc","#ffca27","#b24309")+Art.gradient("v","#f868ef","#902083","#2b0d51")+"</defs>"+shapes+"</svg>"
	var image := Image.new()
	if image.load_svg_from_string(svg,2.0) != OK: push_error("Swim club award art")
	image.fix_alpha_edges()
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func _silk() -> Texture2D:
	return _texture(Art.path("M18 52Q128 93 238 52L210 206Q165 177 139 214L128 153L117 214Q87 174 46 206Z","url(#v)",6) + Art.line("M22 83Q128 124 234 83","#ffda70",12) + Art.path("M128 147C80 116 110 102 128 118C146 102 176 116 128 147Z","#ffdb57",4))

func _trophy() -> Texture2D:
	var g := "url(#g)"
	var svg := Art.path("M89 66Q-5 -2 27 90Q52 135 108 117M167 66Q261 -2 229 90Q204 135 148 117","none",19)
	svg += Art.line("M89 66Q-5 -2 27 90Q52 135 108 117M167 66Q261 -2 229 90Q204 135 148 117","#ffcc55",11)
	svg += Art.path("M116 128H140L150 204H106ZM87 222Q128 153 169 222Z",g,5)
	svg += Art.path("M49 32Q128 57 207 32Q198 158 128 163Q58 158 49 32Z",g,5)
	svg += Art.path("M50 40Q128 64 206 40L203 70Q139 86 134 146L122 146Q115 86 53 70Z","url(#v)",5)
	svg += Art.line("M70 82Q77 112 98 123","#fffbd2",7)
	svg += Art.path("M55 211H201L219 264H37Z","url(#v)",6)
	svg += Art.path("M61 221H195L203 252H53Z",g,4)
	for n in 3:
		var x := 85+43*n
		var fill := "#ff307a" if _collection or n == 1 else "#ea9212"
		svg += '<g transform="translate(%d,235)">'%x + Art.path("M0 11C-28 -4 -5 -15 0 -6C5 -15 28 -4 0 11Z",fill,2)+"</g>"
	if _collection:
		svg += Art.path("M78 37L59 2L102 21L128 4L154 21L197 2L178 37Z",g,4)
	for i in [Vector2i(184,85),Vector2i(118,194),Vector2i(48,48)]:
		svg += Art.shine(i.x,i.y)
	return _texture(svg)
