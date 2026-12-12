extends SceneTree
## Informed practice runs exercise every possible ring position and both motion
## settings. The shot helper reads the same distance forecast shown to players.
const Dive = preload("res://scripts/sunrise_dive.gd")
const State = preload("res://scripts/game_state.gd")

class Surface:
	extends Control
	var display_font := FontVariation.new()
	var font := FontVariation.new()
	func _ready() -> void:
		font.base_font = preload("res://assets/fonts/Outfit.ttf")
		font.fallbacks = [preload("res://assets/fonts/NotoSansSymbols2.ttf")]
		font.variation_opentype = {2003265652: 450.0}
		display_font.base_font = preload("res://assets/fonts/SpaceGrotesk.ttf")
		display_font.variation_opentype = {2003265652: 650.0}
	var reduced_motion := false
	var refreshes := 0
	func _cue(_id: String) -> void: pass
	func _refresh_companion() -> void: refreshes += 1
	func _label(owner_node: Node, words:String, bounds: Rect2, pts:int, tint:Color) -> Label:
		var label := Label.new()
		label.clip_text = true
		label.text = words
		label.position = bounds.position
		label.size = bounds.size
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_override("font", font)
		label.add_theme_font_size_override("font_size", pts)
		label.add_theme_color_override("font_color", tint)
		owner_node.add_child(label)
		return label
	func _button(owner_node: Node, words:String, bounds: Rect2, callback:Callable, accent:bool) -> Button:
		var button := Button.new()
		button.text = words
		button.position = bounds.position
		button.size = bounds.size
		button.add_theme_font_override("font",font)
		if accent: button.modulate = Color("7dffff")
		button.pressed.connect(callback)
		owner_node.add_child(button)
		return button

var checks := 0
var failures := 0
var captures := false
var app := Surface.new()
var stage: Dive
var won := 0
var left := 0
var secrets := 0
var rings := {}

func _init() -> void: _run.call_deferred()

func check(value: bool, note: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + note)

func _press(key: String) -> void:
	var b: Button = stage.buttons.get(key)
	check(is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled, "Press " + key)
	if b: b.pressed.emit()

func _layout() -> void:
	for c in stage.get_children():
		if c is Label:
			check(c.get_line_count() * c.get_line_height() <= c.size.y + 1, "Caption fits " + c.text)
			if c.autowrap_mode == TextServer.AUTOWRAP_OFF:
				var font: Font = c.get_theme_font("font")
				check(font.get_string_size(c.text,HORIZONTAL_ALIGNMENT_LEFT,-1,c.get_theme_font_size("font_size")).x <= c.size.x, "Single line " + c.text)
		if c is Button or c is Label: check(stage.get_rect().encloses(c.get_rect()), "Fits stage " + c.name)

func _shot(tag: String) -> void:
	if not captures: return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image.get_pixel(50,100)!=image.get_pixel(350,100), "Renderer shows scenery")
	check(image.save_png("res://exports/sunrise-dive/" + tag + ".png") == OK, "Save scene")

func _adjust() -> void:
	for i in 11:
		var error := stage.forecast() - stage.target
		if absf(error) < 0.32: break
		_press("more" if error < 0 else "less")
	check(absf(stage.forecast() - stage.target) < 0.32,"Forecast reaches target")
	check(absf((stage._path(stage._duration()).x - Dive.START.x)/Dive.SCALE_M - stage.forecast()) <= 0.051, "Arc follows caption")
	check(is_equal_approx(stage._path(stage._duration()).y,Dive.START.y+Dive.DROP), "Duck reaches water")

func _launch(skip := false) -> void:
	var old: Button = stage.buttons.launch
	_press("launch")
	var attempts := stage._attempts
	old.pressed.emit()
	check(attempts == stage._attempts, "Stale launch ignored")
	if app.reduced_motion:
		check(not stage.buttons.has("skip") and not stage.is_processing(), "Reduced motion stays still")
	else:
		check(stage.phase == Dive.Phase.AIR and stage.buttons.has("skip"), "Real flight in progress")
		stage._process(0.3)
		check(stage.phase == Dive.Phase.AIR and stage._elapsed >= 0.3, "Animated path")
		if skip: _press("skip")
		else: stage._process(2.0)
	check(stage.phase != Dive.Phase.AIR, "Launch resolves")

func _run() -> void:
	captures = "--dive-shots" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	if captures: DirAccess.make_dir_recursive_absolute("res://exports/sunrise-dive")
	root.size = Vector2i(960,688)
	root.add_child(app)
	app.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var game := State.new()
	var hosts := ["party_host","party_cabbie","party_shark","bar_red","bar_jazz","bar_rox","bar_kit","bar_bo","lounge_date","garden_date","casino_date","eve"]
	for trial in 48:
		game.new_game(trial)
		game.configure_profile("lisa" if trial%2==0 else "larry", ["bisexual","heterosexual","homosexual"][(trial/2)%3])
		app.reduced_motion = trial % 4 >= 2
		var host: String = hosts[trial % hosts.size()]
		var people := [game.actor_profile("player"), game.actor_profile(host).merged({"id":host})]
		var before := people.duplicate(true)
		won = 0
		left = 0
		secrets = 0
		stage = Dive.new()
		app.add_child(stage)
		stage.won.connect(func(): won += 1)
		stage.leave.connect(func(): left += 1)
		stage.secret.connect(func(): secrets += 1)
		stage.setup(app,people[0],people[1])
		stage._rng.seed = trial
		stage._next_dive()
		_layout()
		check(stage.buttons.more.has_focus(),"Keyboard focus on launch adjustments")
		var attempts := stage._attempts
		stage.hide()
		stage.buttons.launch.pressed.emit()
		check(not stage.is_processing() and attempts == stage._attempts, "Hidden input blocked")
		stage.show()
		if trial == 0: await _shot("opener")
		var ring := stage.target
		var practice := trial%3 != 1
		if practice:
			_launch(true)
			check(stage.phase == Dive.Phase.MISS and stage.wins == 0 and stage.target == ring and won == 0, "Short dive doesn't advance")
			_layout()
		for level in 3:
			var id := "%d/%s" % [level, stage.target]
			rings[id] = true
			if level > 0 and practice:
				if level == 1: _press("arc")
				_launch()
				check(stage._hit_gate and stage.phase == Dive.Phase.MISS, "Obstruction prevents scoring")
				if level == 1:
					check(secrets == 1 and stage._knickers, "Shorts fly onto duck")
					_layout()
					if trial == 0: await _shot("secret")
					_launch(true)
					check(secrets == 1 and won == 0, "No duplicate souvenir, no false victory")
				_press("arc")
			elif level == 2:
				_press("arc")
			if trial % 4 == 0:
				var tap := InputEventMouseButton.new()
				tap.button_index = MOUSE_BUTTON_LEFT
				tap.pressed = true
				tap.position = Dive.FRAME.position+Vector2(Dive.START.x+Dive.SCALE_M*stage.target,Dive.SURFACE)
				root.push_input(tap,true)
				check(stage._in_ring(), "Tap the ring directly")
			else: _adjust()
			_layout()
			if trial == 0: await _shot("aim%d" % level)
			_launch(trial%2==1)
			check(stage.wins == level+1 and won == int(level==2),"Exactly one prize at three hits")
			check(stage._outfit.filter(func(item):return item.visible).size()==2-level,"One accessory per hit")
			_layout()
			if trial == 0: await _shot("hit%d" % level)
			_press("launch")
		stage.buttons.launch.pressed.emit()
		check(left == 1 and won == 1, "Exit once after winning")
		if not practice:
			check(stage._attempts == 3 and secrets == 0 and not stage._knickers, "Perfect runs do not auto-discover the shorts")
		check(before == people and game.score == 0 and game.flags.is_empty(), "Profile and game untouched")
		stage.queue_free()
		await process_frame
	check(rings.size()==10,"All target variants seen")
	check(app.refreshes>100,"Companion notified")
	app.queue_free()
	await process_frame
	print("Strip High Dive: %d checks, %d failures, %d rings." % [checks, failures,rings.size()])
	quit(1 if failures > 0 else 0)
