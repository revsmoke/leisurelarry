extends Control
## Camera and street traffic are presentation only. The right-hand buttons and
## projected landmarks both send the same travel request to the adventure.

const Blocks = preload("res://scripts/neon_blocks.gd")
const IDS := ["street", "bar", "bathroom", "backroom", "balcony", "alley",
	"shop", "casino", "disco", "hotel", "garden", "penthouse", "rooftop"]
const LANDMARKS := {
	"street": Vector3(3.8, 0.32, 0), "bar": Vector3(-8, 2.6, -3.0),
	"bathroom": Vector3(-9.75, 2.45, -5.7), "backroom": Vector3(-6.6, 2.45, -5.7),
	"balcony": Vector3(-5.55, 1.8, -4.5), "alley": Vector3(-4.0, 0.2, -3.5),
	"shop": Vector3(-8, 2.06, 4.25), "casino": Vector3(0, 6.65, -5.4),
	"disco": Vector3(0, 4.08, 4.45), "hotel": Vector3(7.9, 3.3, -2.75),
	"garden": Vector3(8, 2.12, 4.63), "penthouse": Vector3(7, 8.6, -5.5),
	"rooftop": Vector3(8.8, 7.7, -4)
}
const STOPS := ["street","bar","shop","casino","disco","hotel","garden","alley"]
const SKY := Vector2(790,657)
const AQUA := Color("70f8dc")
const PEACH := Color("ffd5a4")
const ROSE := Color("ff749f")
const INK := Color("100f27")
const HOME_YAW := -0.35
const HOME_TILT := 0.52
const HOME_SIZE := 30.0
var destinations: Dictionary = {}
var highlighted := ""
var city: SubViewport
var camera: Camera3D
var _surface: TextureRect
var _pin_layer: Control
var _caption: Label
var _state: Label
var _app: Control
var _cars: Array[MeshInstance3D] = []
var _clock := 0.0
var _dragging := false
var _press_pos := Vector2.ZERO
var _moved := false
var _start_yaw := 0.0
var _start_tilt := 0.0
var _yaw := HOME_YAW
var _tilt := HOME_TILT
var _width := HOME_SIZE
var _center := Vector3(0,3.7,0)
var _zoom_target := "street"
var _hovered_stop := ""
var _gradient := GradientTexture2D.new()
var _glow := GradientTexture2D.new()

func setup(app: Control) -> void:
	_app = app
	size = Vector2(1120,730)
	mouse_filter = MOUSE_FILTER_STOP
	_glow.gradient = Gradient.new()
	_glow.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0.45),Color(1,1,1,0.12),Color(1,1,1,0)])
	_glow.gradient.offsets = PackedFloat32Array([0.0,0.25,0.60,1.0])
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2.ONE*0.5
	_glow.fill_to = Vector2(1,0.5)
	_glow.width = 128
	_glow.height = 128
	var sky := Control.new()
	sky.size = SKY
	sky.clip_contents = true
	add_child(sky)
	sky.draw.connect(_sunset.bind(sky))
	city = SubViewport.new()
	city.own_world_3d = true
	city.transparent_bg = true
	city.size = Vector2i(SKY * (1.0 if OS.has_feature("web") else 1.5))
	city.render_target_update_mode = SubViewport.UPDATE_DISABLED
	city.gui_disable_input = true
	add_child(city)
	_surface = TextureRect.new()
	_surface.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_surface.texture = city.get_texture()
	_surface.size = SKY
	_surface.texture_filter = TEXTURE_FILTER_LINEAR
	_surface.mouse_default_cursor_shape = CURSOR_DRAG
	_surface.gui_input.connect(_map_input)
	_surface.mouse_exited.connect(_exit_landmark)
	sky.add_child(_surface)
	var scene := Node3D.new()
	city.add_child(scene)
	camera = Camera3D.new()
	camera.set_orthogonal(HOME_SIZE,0.1,90)
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	scene.add_child(camera)
	if DisplayServer.get_name() != "headless":
		var builder := Blocks.new()
		builder.build(scene)
		for paint in [Blocks.GOLD, Blocks.PINK, Blocks.CYAN, Blocks.ICE]:
			_cars.append(builder.car(paint))
	_traffic()
	_pin_layer = Control.new()
	_pin_layer.size = SKY
	_pin_layer.mouse_filter = MOUSE_FILTER_IGNORE
	sky.add_child(_pin_layer)
	_pin_layer.draw.connect(_draw_pins)
	_caption = app._label(sky,"",Rect2(24,39,510,48),31,Color.WHITE)
	_caption.add_theme_font_override("font",app.display_font)
	_state = app._label(sky,"",Rect2(25,15,510,26),16,AQUA)
	for label in [_caption,_state]:
		label.add_theme_constant_override("outline_size",7)
		label.add_theme_color_override("font_outline_color", INK)
	var hint: Label = app._label(sky,"Drag to orbit    /    Scroll to zoom    /    Pick a stop to travel",Rect2(0,616,790,30),18,PEACH)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_constant_override("outline_size",6)
	hint.add_theme_color_override("font_outline_color",INK)
	app._label(self, "DESTINATIONS", Rect2(814,3,290,32),17,AQUA)
	for i in IDS.size():
		var id: String = IDS[i]
		var here: bool = app.game.room == id
		var locked: bool = not app.game.is_unlocked(id)
		var prefix := "Locked   " if locked else ("" if here else ">  ")
		var title: String = app.game.get_room(id).name
		var b: Button = app._button(self, prefix+title, Rect2(812,43+i*53,308,47),_go.bind(id),here)
		b.disabled = locked
		b.add_theme_font_size_override("font_size",18)
		b.add_theme_color_override("font_disabled_color",Color("a5a7c9"))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.tooltip_text = app.game._gate_message(id) if locked else ("You are here" if here else "Travel to " + title)
		b.mouse_entered.connect(_select.bind(id,true))
		b.focus_entered.connect(_select.bind(id,true))
		destinations[id] = b
	var views := [["Orbit left", _orbit.bind(-0.42)],["Orbit right",_orbit.bind(0.42)],
			["Zoom in",_zoom.bind(-4.0)],["Zoom out",_zoom.bind(4.0)],["Reset view",_reset]]
	for i in views.size():
		app._button(self, views[i][0],Rect2(i*160,675,150,50),views[i][1])
	_select(app.game.room)
	_reframe()
	set_process(not app.reduced_motion and not _cars.is_empty())

func _go(id: String) -> void:
	if _app.game.is_unlocked(id) and is_inside_tree():
		_app._map_travel(id)

func _select(id: String, recenter := false) -> void:
	highlighted = id
	_caption.text = _app.game.get_room(id).name
	var here: bool = _app.game.room == id
	var locked: bool = not _app.game.is_unlocked(id)
	_state.text = "YOU ARE HERE" if here else ("LOCKED" if locked else "TAXI  /  COMPLIMENTARY")
	_state.add_theme_color_override("font_color",ROSE if locked else AQUA)
	if recenter and _width < HOME_SIZE:
		_zoom_target = id
		_reframe()
	else:
		_pin_layer.queue_redraw()

func _reset() -> void:
	_yaw = HOME_YAW
	_tilt = HOME_TILT
	_width = HOME_SIZE
	_reframe()

func _orbit(angle: float) -> void:
	_yaw += angle
	_reframe()

func _zoom(amount: float) -> void:
	if amount < 0: _zoom_target = highlighted
	_width = clampf(_width+amount,14.0,37.0)
	_reframe()

func _reframe() -> void:
	var center := _center.lerp(LANDMARKS[_zoom_target],clampf((HOME_SIZE-_width)/16.0,0.0,1.0))
	camera.size = _width
	camera.position = center + Vector3(sin(_yaw)*cos(_tilt),sin(_tilt),cos(_yaw)*cos(_tilt))*50.0
	camera.look_at(center)
	camera.force_update_transform()
	city.render_target_update_mode = SubViewport.UPDATE_ONCE
	_pin_layer.queue_redraw()

func _screen_point(id: String) -> Vector2:
	return camera.unproject_position(LANDMARKS[id]) * SKY / Vector2(city.size)

func _nearest(point: Vector2) -> String:
	var nearest := ""
	var best := 52.0
	for id in STOPS:
		var distance := point.distance_to(_screen_point(id))
		if distance < best:
			nearest = id
			best = distance
	return nearest

func _exit_landmark() -> void:
	_hovered_stop = ""
	_surface.mouse_default_cursor_shape = CURSOR_DRAG

func _map_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = event.pressed
			if _dragging:
				_moved = false
				_start_yaw = _yaw
				_start_tilt = _tilt
				_press_pos = event.position
			elif not _moved:
				var id := _nearest(event.position)
				if not id.is_empty():
					_select(id)
					_go(id)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_zoom(-2.0 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 2.0)
	elif event is InputEventMouseMotion:
		if _dragging:
			var delta_pos: Vector2 = event.position - _press_pos
			if delta_pos.length() < 5 and not _moved: return
			_moved = true
			_yaw = _start_yaw - delta_pos.x*0.008
			_tilt = clampf(_start_tilt + delta_pos.y*0.006,0.29,1.24)
			_reframe()
		else:
			var id := _nearest(event.position)
			if id == _hovered_stop: return
			_hovered_stop = id
			if id.is_empty(): _exit_landmark()
			else:
				_select(id)
				_surface.mouse_default_cursor_shape = CURSOR_POINTING_HAND if _app.game.is_unlocked(id) else CURSOR_FORBIDDEN

func _traffic() -> void:
	for i in _cars.size():
		var direction := -1 if i%2 else 1
		_cars[i].position = Vector3(direction*(fposmod(_clock*3.0+i*5.5,22.0)-11),0.03,direction*0.66)
		_cars[i].rotation.y = PI if direction < 0 else 0.0

func _process(delta: float) -> void:
	# Throttle independent street traffic. Drag and zoom always redraw immediately.
	var frame := floori(_clock*30)
	_clock += delta
	if floori(_clock*30) != frame:
		_traffic()
		city.render_target_update_mode = SubViewport.UPDATE_ONCE

func _draw_pins() -> void:
	for id in ["casino","hotel","bar","disco","garden","shop"]:
		var source: Vector2 = _screen_point(id)
		var diameter := 150.0*HOME_SIZE/_width
		var tint := Color(1.0,0.17,0.49,0.30)
		if id in ["hotel","garden"]: tint = Color(0.13,0.86,1.0,0.29)
		if id == "shop": tint = Color(0.24,1,0.64,0.20)
		_pin_layer.draw_texture_rect(_glow,Rect2(source-Vector2.ONE*diameter*0.5,Vector2.ONE*diameter),false,tint)
	for id in STOPS:
		var p := _screen_point(id)
		var tint := AQUA if id==_app.game.room else (PEACH if _app.game.is_unlocked(id) else ROSE)
		_pin_layer.draw_circle(p,8,INK)
		_pin_layer.draw_circle(p,5,tint)
	var pin := _screen_point(highlighted)
	var accent := AQUA if _app.game.is_unlocked(highlighted) else ROSE
	_pin_layer.draw_arc(pin,14,0,TAU,42,INK,5,true)
	_pin_layer.draw_arc(pin,14,0,TAU,42,accent,3,true)
	_pin_layer.draw_colored_polygon(PackedVector2Array([pin+Vector2(-9,-36),pin+Vector2(9,-36),pin+Vector2(0,-21)]),accent)

func _sunset(sky: Control) -> void:
	# Synthwave horizon behind the transparent 3D viewport.
	var colors := PackedColorArray([Color("121639"), Color("221951"), Color("952864"), Color("301b54"), Color("110f26")])
	var gradient := Gradient.new()
	gradient.colors = colors
	gradient.offsets = PackedFloat32Array([0.0,0.17,0.38,0.51,1.0])
	_gradient.gradient = gradient
	_gradient.fill_to = Vector2.DOWN
	_gradient.width = 8
	_gradient.height = 512
	sky.draw_texture_rect(_gradient, Rect2(Vector2.ZERO, SKY),false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 135
	for i in 116:
		sky.draw_circle(Vector2(rng.randf()*SKY.x,rng.randf()*221),rng.randf_range(0.45,1.58),Color("aebbee"))
	sky.draw_texture_rect(_glow, Rect2(428,-65,412,412),false,Color(1,0.36,0.19,0.75))
	for y in 172:
		if y>65 and y%13<4: continue
		var radius := sqrt(86.0*86.0 - pow(86.0-y,2))
		sky.draw_rect(Rect2(634-radius,55+y,radius*2,1.35),Color("ffd96a").lerp(Color("fe3f89"),float(y)/172))
	for layer in 2:
		var color := Color("47245c") if layer==0 else Color("301b4d")
		var ridge := PackedVector2Array([Vector2(0,334)])
		for j in 24:
			ridge.append(Vector2(j*35.0, rng.randf_range(160,235)+layer*43))
		ridge.append(Vector2(815,334))
		sky.draw_colored_polygon(ridge,color)
	for i in 47:
		var h := rng.randf_range(20,103)
		var p := Vector2(i*17,331-h)
		sky.draw_rect(Rect2(p, Vector2(18,h)), Color("231844"))
		for j in floori(h/6):
			if rng.randf()<0.5:
				sky.draw_rect(Rect2(p+Vector2(3,4+j*6),Vector2(10,2)),Color("914675"))
