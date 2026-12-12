extends SceneTree
## Exercise setup, cancel, controller and the Web companion against real controls.
const Companion = preload("res://scripts/web_companion.gd")
const Route = preload("res://tests/test_sunrise.gd").ROUTE
class Screen:
	extends "res://scripts/main.gd"
	var writes := 0
	func _start_music() -> void: pass
	func _autosave() -> void: writes += 1
	func _save_preferences() -> void: pass
	func _load_preferences() -> void: pass
	func _open_evening() -> void: pass
	func _automation() -> void: pass

var app: Screen
var companion: Companion
var checks := 0
var failures := 0
var photos := false
func _init() -> void: _run.call_deferred()

func check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		printerr("FAIL: "+reason)
		failures += 1

func _shot(id: String) -> void:
	await process_frame
	await process_frame
	if not photos: return
	await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	check(pic.save_png("res://exports/lux-qa/"+id+".png")==OK,"Saved "+id)

func _layout(id: String) -> void:
	await _shot(id)
	var panel: Control = app.modal.get_child(1)
	var bounds := panel.get_global_rect()
	check(Rect2(Vector2.ZERO,app.size).grow(1).encloses(bounds), "Setup fits "+id)
	var buttons := panel.find_children("*","Button",true,false)
	for label in panel.find_children("*","Label",true,false):
		var text_size: Vector2 = label.get_theme_font("font").get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size"))
		check(text_size.x<=label.size.x+1 and text_size.y<=label.size.y+1, "Text fits "+label.text)
		check(bounds.grow(1).encloses(label.get_global_rect()),"Inside "+label.text)
		for b in buttons:
			if b.visible: check(not b.get_global_rect().intersects(label.get_global_rect()),b.text+" vs "+label.text)
	for i in buttons.size():
		if not buttons[i].visible: continue
		check(bounds.grow(1).encloses(buttons[i].get_global_rect()),"Button inside "+buttons[i].text)
		for j in range(i):
			if buttons[j].visible: check(not buttons[j].get_global_rect().intersects(buttons[i].get_global_rect()), "Separate "+buttons[i].text+" / "+buttons[j].text)
	for lead in ["Larry","Lisa","Lux"]:
		var portrait: Control = panel.get_node("Suit"+lead)
		var model = portrait.get_child(0).model
		check(model.role==lead.to_lower(),"Correct model "+lead)
		check(portrait.get_global_rect().encloses(model.get_global_transform()*model.label_obstacle()), "Room for hair "+lead)

func _pad(key: JoyButton) -> void:
	for pressed in [true,false]:
		var event := InputEventJoypadButton.new()
		event.button_index = key
		event.pressed = pressed
		root.push_input(event,true)

func _press(label: String) -> void:
	companion.refresh()
	for b in companion._snapshot.buttons:
		if b.text.trim_prefix("✓ ") == label:
			check(companion._activate({"revision":companion.revision,"id":b.id}),"Real button "+label)
			return
	check(false,"Missing "+label)

func _run() -> void:
	photos = "--lux-shots" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	if photos: DirAccess.make_dir_recursive_absolute("res://exports/lux-qa")
	root.size = Vector2i(1440,960)
	app = Screen.new()
	root.add_child(app)
	app.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	companion = Companion.new()
	root.add_child(companion)
	companion.app = app
	await process_frame
	app._character_setup(false)
	await _layout("lineup")
	for i in 10:
		var current := root.gui_get_focus_owner()
		if current is Button and current.text.contains("Play as Lux"): break
		_pad(JOY_BUTTON_DPAD_LEFT)
	_pad(JOY_BUTTON_A)
	check(app.draft_character=="lux" and app.draft_orientation=="bisexual","Choose Lux by controller")
	check(root.gui_get_focus_owner().text.contains("Play as Lux"), "Retain controller focus")
	_press("Adam")
	await _layout("lux")
	_press("Women")
	check(app.draft_orientation == "women" and app.draft_finale=="eve", "Women always leads to Eve")
	_press("Men")
	check(app.draft_orientation == "men" and app.draft_finale=="adam","Men always leads to Adam")
	_press("Play as Lisa")
	check(app.draft_orientation=="bisexual","No binary translation of Lux's preferences")
	_press("Homosexual")
	_press("Play as Lux")
	_press("Eve")
	app.size = Vector2(884,886)
	app._fit()
	await _layout("compact")
	app.size = Vector2(1440,960)
	app._fit()
	check(app.game.player_name()=="Larry" and app.writes==0, "Selection still a draft")
	_press("Start evening as Lux")
	check(app.larry.role=="lux" and app.larry.gender=="nonbinary" and app.logo_label.text=="LUX","Live actor and title")
	check(app.last_message.contains("get laid with Eve") and app.last_message.contains("They") and app.writes==1,"Narrator and one save")
	app._character_setup(true)
	_press("Play as Lux")
	_press("Men")
	await _layout("men")
	_press("Keep this evening")
	check(app.writes==1 and app.game.finale_name()=="Eve","Cancel leaves Lux and their date intact")
	for line in Route:
		app.game.command(line)
		if line == "talk didi": break
	app._render()
	app._command("choose dance_platform")
	check(app.modal.get_child(1).has_node("Duet"),"Typed dialogue choice plays the duet")
	app._close_modal()
	var writes_before := app.writes
	app._character_setup(true)
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = app.modal.get_child(1).get_node("SuitLux").get_global_rect().get_center()
		event.global_position = event.position
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event,true)
	check(app.draft_character=="lux","Choose Lux by clicking their suit")
	_press("Adam")
	_press("Start evening as Lux")
	check(app.game.finale_name()=="Adam" and app.writes==writes_before+1,"Start Lux with Adam")
	if photos: await create_timer(0.6).timeout
	await _shot("strip")
	for line in Route:
		app.game.command(line)
		if line != "talk didi": continue
		app._render()
		app._conversation("dancer")
		_press("Teach Didi the Platform Panic")
		check(app.game.flags.get("dance_platform",false) and app.game.flags.get("danced",false),"Duet earns the dance milestone")
		var score_before: int = app.game.score
		var saves := app.writes
		var duet = app.modal.get_child(1).get_node("Duet")
		duet._process(2.85)
		await _shot("duet")
		_press("Dance it again")
		check(score_before==app.game.score and app.writes==saves and duet.beat<0.2,"Replay without changing score or save")
		_press("Back to Didi")
		check(app.dialogue_choice_buttons.has("rehearsal_start") and not app.dialogue_choice_buttons.has("dance_platform"), "Didi resumes after the duet")
		app._close_modal()
		app.reduced_motion = true
		app._command("dance")
		var reprise = app.modal.get_child(1).get_node("Duet")
		check(reprise.still and not reprise.is_processing() and app.last_message.contains("encore") and app.game.score==score_before,"Untimed encore keeps the dance earned")
		_press("Back to Didi")
		app._close_modal()
		app.reduced_motion = false
	check(app.game.completed, "Completed rooftop with Adam")
	app._render()
	if app.is_cinematic(): app._skip_cinematic()
	await _shot("party")
	_press("Play the pool party")
	check(app.sunrise_panel.floor_scene.player.role=="lux" and app.sunrise_panel.club.cast[4].name=="Adam","Correct leads on deck")
	await _shot("pool")
	_press("Strip Limbo")
	await _shot("limbo")
	_press("Back to deck")
	_press("Strip High Dive")
	await _shot("dive")
	_press("Back to deck")
	_press("A moment with Adam")
	if photos: await create_timer(0.55).timeout
	await _shot("date")
	_press("Back to deck")
	_press("Back to finale")
	_press("One more evening")
	app.reduced_motion = true
	_press("Play as Lux")
	var stage: Control = app.modal.get_child(1).get_node("SuitLux").get_child(0)
	check(not stage.is_processing() and stage.model.dance_time_left==0,"No automatic motion when reduced")
	_press("Keep this evening")
	app.sound_effects.set_enabled(false)
	if photos: await create_timer(0.28).timeout
	companion.queue_free()
	app.queue_free()
	await process_frame
	print("Dressing room: %d checks, %d failures." % [checks,failures])
	quit(1 if failures else 0)
