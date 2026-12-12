extends SceneTree
## Local timing arithmetic, real Godot controls, and optional native frame checks.
const Limbo = preload("res://scripts/sunrise_limbo.gd")
const Model = preload("res://scripts/game_state.gd")
class TestApp:
	extends "res://scripts/main.gd"
	var updates := 0
	func _ready() -> void:
		var outfit := FontVariation.new()
		outfit.base_font = load("res://assets/fonts/Outfit.ttf")
		outfit.variation_opentype = {2003265652: 450.0}
		font = outfit
		var headings := FontVariation.new()
		headings.base_font = load("res://assets/fonts/SpaceGrotesk.ttf")
		headings.variation_opentype = {2003265652: 650.0}
		display_font = headings
	func _refresh_companion() -> void: updates += 1
	func _cue(_id: String) -> void: pass
	func _exit_tree() -> void: pass

var app: TestApp
var table: Limbo
var shots := false
var wins := 0
var returns := 0
var secrets := 0
var checks := 0
var failures := 0

func _init() -> void: _run.call_deferred()

func check(value: bool, title: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + title)

func _open(role: String, reduced: bool) -> void:
	app.reduced_motion = reduced
	var game := Model.new()
	game.configure_profile(role,"bisexual")
	table = Limbo.new()
	wins = 0
	returns = 0
	secrets = 0
	table.secret.connect(func(): secrets += 1)
	table.won.connect(func(): wins += 1)
	table.leave.connect(func(): returns += 1)
	app.add_child(table)
	table.setup(app,game.actor_profile("player"),game.actor_profile("dancer"))

func _press(key: String) -> void:
	var button: Button = table._controls.get_node(key)
	var was := app.updates
	check(button.is_visible_in_tree() and not button.disabled, "Can use " + key)
	button.pressed.emit()
	if key != "Return": check(app.updates > was,"Companion notified on " + key)

func _shot(id: String) -> void:
	if not shots: return
	var enabled := table.is_processing()
	table.set_process(false)
	await process_frame
	await RenderingServer.frame_post_draw
	var file := "res://exports/limbo/" + id + ".png"
	var image := root.get_texture().get_image()
	check(image.get_pixel(50,100) != image.get_pixel(180,200), "Frame has art")
	check(image.save_png(file) == OK,"Saved " + id)
	table.set_process(enabled)

func _layout() -> void:
	var rect := table.get_global_rect()
	var buttons := table._controls.get_children()
	for i in buttons.size():
		var b: Button = buttons[i]
		check(rect.encloses(b.get_global_rect()), "Button fits " + b.text)
		for other in buttons.slice(i+1): check(not b.get_rect().intersects(other.get_rect()), "Buttons separated")
	for l in table.find_children("*","Label",true,false):
		check(rect.encloses(l.get_global_rect()) and l.get_line_count() * l.get_line_height() <= l.size.y + 1, "Readable " + l.text)

func _run() -> void:
	shots = "--limbo-shots" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	if shots: DirAccess.make_dir_recursive_absolute("res://exports/limbo")
	root.size = Vector2i(960,688)
	root.content_scale_size = root.size
	app = TestApp.new()
	root.add_child(app)
	app.size = root.size
	for role in ["larry","lisa","lux"]:
		_open(role, false)
		check(table.is_processing(),"Timed game drives meter")
		table._process(0.5)
		check(table._power == 23,"Timed gain")
		table.hide()
		check(not table.is_processing(),"Hidden panel stops clock")
		table.show()
		for round_id in 3:
			_layout()
			await _shot(role + "-start" + str(round_id))
			if round_id == 0: _press("StepMode")
			check(not table.is_processing() and table._power == 0, "Untimed meter rests")
			_press("MinusFive")
			check(table._power == 0, "Clamped min")
			_press("Dip")
			_layout()
			table._process(0.5 * Limbo.CLOCK)
			if round_id == 0: await _shot(role + "-bonk")
			check(wins == 0 and table._outcome == Limbo.NO_DIP, "Insufficient dip is a miss")
			_press("Continue")
			for i in 5: _press("PlusQuarter")
			check(table._power == 100, "Clamped max")
			check(secrets == mini(round_id,1), "Choosing 100 alone does not unlock a secret")
			_press("Dip")
			_layout()
			table._process(0.5 * Limbo.CLOCK)
			if round_id == 0: await _shot(role + "-spill")
			check(secrets == 1 and table._star.visible,"Maximum dip awards a single secret per heat")
			table._process(Limbo.CLOCK)
			if round_id == 0: await _shot(role + "-star")
			check(wins == 0 and table._outcome == Limbo.TOO_LOW, "Overdip is a miss")
			_press("Continue")
			_press("Timed")
			table._process(float(Limbo.TARGET[round_id])/Limbo.SPEED[round_id])
			var old_button := table._controls.get_node("Dip")
			_press("Dip")
			_layout()
			check(table._outcome == Limbo.CLEAR,"Success using timing")
			old_button.pressed.emit()
			check((wins == 1) == (round_id == 2),"Win at threshold only")
			table._process(0.5*Limbo.CLOCK)
			await _shot(role + "-dip" + str(round_id))
			table._process(0.25 * Limbo.CLOCK)
			if round_id == 0: await _shot(role + "-toss")
			table._process(Limbo.CLOCK)
			await _shot(role + "-end" + str(round_id))
			check(not table.is_processing(),"Stops after animated dip")
			if round_id < 2:
				_press("Continue")
				_press("StepMode")
		var final_button := table._controls.get_node("Return")
		_press("Return")
		final_button.pressed.emit()
		check(returns == 1 and wins == 1, "Just one return and award")
		table.free()
		_open(role,true)
		for round_id in 3:
			check(not table.is_processing(),"Reduced motion is untimed")
			_layout()
			for i in Limbo.TARGET[round_id]/5: _press("PlusFive")
			check(table._readout.text.contains(str(Limbo.TARGET[round_id])),"Untimed visible exact value")
			_press("Dip")
			check(not table.is_processing() and table._outcome == Limbo.CLEAR,"Still result")
			if round_id < 2: _press("Continue")
		check(wins == 1 and returns == 0 and secrets == 0, "Step-mode win without discovering the secret")
		table.free()
		_open(role,false)
		table._process(100.0 / Limbo.SPEED[0])
		table._process(0.12)
		check(table._power == 100, "A dropped frame at peak still allows a maximum dip")
		_press("Dip")
		check(secrets == 1 and wins == 0, "Timed peak awards the secret too")
		_press("Continue")
		_press("StepMode")
		for round_id in 3:
			for i in round_id + 1: _press("PlusQuarter")
			_press("Dip")
			check(table._outcome == Limbo.CLEAR, "Aiming anywhere within the displayed zone works")
			if round_id < 2: _press("Continue")
		check(secrets == 1 and wins == 1, "A single heat can still win after a secret")
		table.free()
	app.free()
	await process_frame
	print("Strip Limbo: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
