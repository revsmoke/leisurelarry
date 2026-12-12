extends SceneTree
## Informed full-route bonus play with real controls. No production saves.
const Game = preload("res://scripts/game_state.gd")
const Club = preload("res://scripts/sunrise.gd")
const PanelScript = preload("res://scripts/sunrise_panel.gd")
const ROUTE := [
	"go hotel","go casino","take pass","go street","go disco","talk didi","choose rehearsal_start","choose rehearsal_correct","choose show_start","choose skip_show",
	"use phone","choose manager_setup","choose manager_intro","go street","go hotel","talk receptionist","choose hotel_introduction",
	"go street","take newspaper","read newspaper","go alley","take core","use core","go street","go hotel","go garden","take stool","plant seeds",
	"go hotel","go penthouse","use stool on cabinet","take pitcher","fill pitcher","go hotel","go garden","water planter","take apple",
	"go hotel","go penthouse","go rooftop","talk eve","choose eve_story","choose eve_gardens","give apple to eve","talk eve","choose ending_flirt"
]

class TestMain:
	extends "res://scripts/main.gd"
	var writes := 0
	func _start_music() -> void: pass
	func _autosave() -> void: writes += 1
	func _save_preferences() -> void: pass
	func _load_preferences() -> void: pass
	func _open_evening() -> void: pass
	func _automation() -> void: pass

var app: TestMain
var panel: PanelScript
var path := "user://sunrise-check-%d.json" % OS.get_process_id()
var checks := 0
var failures := 0
var photos := false

func _init() -> void: _run.call_deferred()

func check(ok: bool, title: String) -> void:
	checks += 1
	if not ok:
		printerr("FAIL: "+title)
		failures += 1

func _view(title: String) -> void:
	await process_frame
	await process_frame
	var box: Control = app.modal.get_child(1)
	check(Rect2(Vector2.ZERO,app.size).grow(1).encloses(box.get_global_rect()),title+" modal fits screen")
	if panel and panel.page in ["guest","gossip","date","kiss"]:
		check(panel.get_child(0).size == Vector2(960,348),title+" backdrop stays above the dialogue")
	for label in box.find_children("*","Label",true,false):
		if not label.is_visible_in_tree() or not label.clip_text or label.text.is_empty(): continue
		check(label.get_line_count()*label.get_line_height() <= label.size.y+1,title+" visible: "+label.text)
		if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
			check(label.get_theme_font("font").get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x <= label.size.x+1,title+" fits: "+label.text)
	var buttons := box.find_children("*","Button",true,false)
	for i in buttons.size():
		var b: Button = buttons[i]
		if not b.is_visible_in_tree(): continue
		check(box.get_global_rect().grow(1).encloses(b.get_global_rect()), title+" fits "+b.text)
		for other in buttons.slice(i+1):
			if other.is_visible_in_tree(): check(not b.get_global_rect().intersects(other.get_global_rect()),title+" clear "+b.text+" & "+other.text)
	if photos:
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		check(picture.get_pixel(picture.get_width()/2,picture.get_height()/2) != picture.get_pixel(0,0),title+" nonblank")
		check(picture.save_png("res://exports/sunrise-qa/"+title+".png")==OK,"Saved "+title)

func _finish(game: RefCounted, character: String, orientation: String, n: int) -> void:
	game.new_game(n)
	game.configure_profile(character,orientation)
	for cmd in ROUTE: game.command(cmd)
	check(Club.unlocked(game), "Earned ending "+character+" / "+orientation)

func _profiles() -> void:
	var order := {}
	for p in ["larry","lisa"]:
		for o in ["bisexual","heterosexual","homosexual"]:
			var s := Game.new()
			var c := Club.new()
			c.setup(s)
			check(c.record("limbo").is_empty() and c.record("hotline").is_empty(), "No credit before winning")
			_finish(s,p,o,order.size()+19)
			c.setup(s)
			check(c.cast.size()==5 and c.cast[4].name==s.finale_name() and c.cast[0].name=="Didi","Correct five guests")
			order[c.code] = true
			check(c.extension()=="???" and c.record("hotline").is_empty(),"Phone requires all three wins")
			for i in [2,0,1]:
				check(not c.record(Club.GAMES[i]).is_empty() and c.record(Club.GAMES[i]).is_empty(),"First credit only")
				check(c.extension()[i]==c.code[i],"Correct digit fills in any order")
			check(c.points()==30 and c.extension()==c.code,"All three digits")
			for key in Club.SECRETS: check(not c.record(key).is_empty(),"Collect "+key)
			check(c.points()==50,"All souvenirs")
			s.save_game(path)
			var restored := Game.new()
			var loaded := Club.new()
			check(restored.load_game(path).contains("restored"),"Load completed")
			loaded.setup(restored)
			check(loaded.extension()==c.extension() and loaded.points()==50 and restored.flags==s.flags, "Restore progress")
			var bad: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
			bad.flags.erase("sunrise_limbo")
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_string(JSON.stringify(bad))
			file.close()
			check(restored.load_game(path).contains("unchanged") and loaded.points()==50,"Corrupt saves are atomic")
			restored.new_game()
			check(loaded.points()==0 and not Club.unlocked(restored),"New evening resets")
	check(order.size()>=3,"Different party extensions")
	check(not Club.valid({"sunrise_cement":true},false),"Reject secrets on an unfinished evening")
	check(not Club.valid({"sunrise_invented":true,"encounter_eve":true},true),"Reject unknown prizes")
	DirAccess.remove_absolute(path)

func press(id: String) -> void:
	var b: Button = panel.actions.get(id)
	check(is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled,"Select "+id)
	if b and not b.disabled: b.pressed.emit()

func _pad(key: JoyButton) -> void:
	for down in [true,false]:
		var e := InputEventJoypadButton.new()
		e.pressed = down
		e.button_index = key
		root.push_input(e,true)

func _move(down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_D
	event.pressed = down
	root.push_input(event,true)

func _limbo() -> void:
	press("limbo")
	var limbo = panel.table
	if not app.reduced_motion: limbo._controls.get_node("StepMode").pressed.emit()
	await _view("limbo")
	for i in 4: limbo._controls.get_node("PlusQuarter").pressed.emit()
	limbo._controls.get_node("Dip").pressed.emit()
	check(panel.club.got("cement") and panel.club.wins()==0, "Miss awards just the gag")
	limbo._controls.get_node("Continue").pressed.emit()
	for i in 3:
		for n in i+1: limbo._controls.get_node("PlusQuarter").pressed.emit()
		limbo._controls.get_node("Dip").pressed.emit()
		if i < 2: limbo._controls.get_node("Continue").pressed.emit()
	await _view("cleared")
	check(panel.club.got("limbo"), "Limbo complete")
	limbo._controls.get_node("Return").pressed.emit()

func _laundry() -> void:
	press("laundry")
	var board = panel.table
	await _view("towels")
	board.cards[5].pressed.emit()
	board.cards[8].pressed.emit()
	check(panel.club.got("towels"),"Pair 6 + 9")
	board.get_node("Peek").pressed.emit()
	var pairs := {}
	for b in board.cards:
		var item: String = b.get_meta("accessible_label")
		var text := item.split(" · ")[1]
		if not pairs.has(text): pairs[text]=[]
		pairs[text].append(b)
	await _view("peek")
	board.get_node("Peek").pressed.emit()
	for pair in pairs.values():
		for b in pair:
			if not b.disabled: b.pressed.emit()
	await _view("pinky")
	check(panel.club.got("laundry"),"Memory complete")
	board.get_node("Peek").pressed.emit()

func _dive() -> void:
	press("dive")
	var dive = panel.table
	for i in 3:
		if i == 1:
			dive.buttons.arc.pressed.emit()
			dive.buttons.launch.pressed.emit()
			if dive.buttons.has("skip"): dive.buttons.skip.pressed.emit()
			check(panel.club.got("shorts"),"Duck catches shorts")
			dive.buttons.arc.pressed.emit()
		if i == 2: dive.buttons.arc.pressed.emit()
		for j in 10:
			if absf(dive.forecast()-dive.target)<0.39: break
			dive.buttons["less" if dive.forecast()>dive.target else "more"].pressed.emit()
		if i == 1: await _view("duck")
		dive.buttons.launch.pressed.emit()
		if dive.buttons.has("skip"): dive.buttons.skip.pressed.emit()
		check(dive.wins==i+1,"Dive clears hoop")
		dive.buttons.launch.pressed.emit()
	check(panel.club.got("dive"),"Diving complete")

func _run() -> void:
	photos = "--pool-shots" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	if photos: DirAccess.make_dir_recursive_absolute("res://exports/sunrise-qa")
	_profiles()
	root.size = Vector2i(1280,820)
	app = TestMain.new()
	root.add_child(app)
	app.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	app._command("pool party")
	check(not is_instance_valid(app.modal),"No early party")
	_finish(app.game,"lisa","bisexual",41)
	app._render()
	if app.is_cinematic(): app._skip_cinematic()
	await _view("credits")
	var story: Array = [app.game.cash,app.game.score,app.game.turns,app.game.room,app.game.inventory.duplicate()]
	var writes := app.writes
	_pad(JOY_BUTTON_A)
	panel = app.sunrise_panel
	check(panel and panel.page=="deck","Controller opens party")
	await _view("deck")
	_move(true)
	for i in 8: panel.floor_scene._process(0.08)
	_move(false)
	check(panel.selected==2,"Walking selects the nearest guest")
	_pad(JOY_BUTTON_A)
	check(panel.page=="guest" and panel.selected==2,"Talk using controller")
	_pad(JOY_BUTTON_B)
	panel.floor_scene.labels[4].grab_focus()
	var drift := InputEventJoypadMotion.new()
	drift.axis = JOY_AXIS_LEFT_X
	drift.axis_value = -0.03
	root.push_input(drift,true)
	for i in 12: panel.floor_scene._process(0.08)
	check(panel.selected==4 and panel.floor_scene.player.position.x>700,"Neutral stick leaves automatic walk intact")
	for i in 5:
		panel.floor_scene.labels[i].pressed.emit()
		await _view("guest"+str(i))
		press("gossip")
		await _view("conversation"+str(i))
		press("more")
		if i<4:
			press("rumor")
			press("back")
		else:
			press("invite")
			press("coffee")
			await _view("coffee")
			press("more")
			press("invite")
			press("kiss")
			if photos: await create_timer(1.48).timeout
			await _view("kiss")
			press("back")
	press("phone")
	press("dial")
	for d in panel.club.code: press("key"+d)
	press("call")
	check(not panel.club.got("hotline") and panel.page=="phone","No bypass via a guessed number")
	press("back")
	press("limbo")
	var stale := panel.table
	_pad(JOY_BUTTON_B)
	stale.emit_signal("won")
	stale.emit_signal("secret")
	check(app.writes==writes and panel.club.points()==0,"Guests, leaving and stale inputs never alter rewards")
	await _limbo()
	await _laundry()
	await _dive()
	check(panel.club.points()==45,"Ready for last five points")
	press("phone")
	press("dial")
	await _view("dial")
	for i in 3: press("key1")
	press("call")
	check(panel.page=="phone" and not panel.club.got("hotline"),"Wrong number can retry")
	for d in panel.club.extension(): press("key"+d)
	press("call")
	if photos: await create_timer(1.45).timeout
	await _view("trophy")
	check(panel.page=="encore" and panel.club.points()==50 and app.writes==writes+7,"Seven distinct rewards")
	press("back")
	press("score")
	await _view("collection")
	press("back")
	press("phone")
	check(panel.page=="encore" and app.writes==writes+7,"Replay free")
	check(app.game.completed and [app.game.cash,app.game.score,app.game.turns,app.game.room,app.game.inventory]==story,"Main outcome unchanged")
	_pad(JOY_BUTTON_B)
	_pad(JOY_BUTTON_B)
	check(not app.sunrise_panel and app.modal.get_child(1).has_node("Pose"),"Return to intact finale")
	app._close_modal()
	app._settings()
	for b in app.modal.find_children("*","Button",true,false):
		if b.text=="Play the pool party": b.pressed.emit()
	check(app.sunrise_panel and app.sunrise_panel.club.points()==50,"Options reopens party")
	app._close_modal()
	app.reduced_motion = true
	app._command("pool party")
	panel = app.sunrise_panel
	panel.floor_scene.labels[4].grab_focus()
	check(not panel.floor_scene.player.facing_left,"Face date with reduced motion")
	panel.floor_scene.labels[0].grab_focus()
	check(panel.floor_scene.player.facing_left,"Face Didi with reduced motion")
	_move(true)
	for i in 7: panel.floor_scene._process(0.08)
	_move(false)
	check(panel.selected==2 and not panel.floor_scene.player.walking, "Accessible movement without animation")
	app.size = Vector2(884,886)
	app._fit()
	await _view("compact")
	app._close_modal()
	app.sound_effects.set_enabled(false)
	if photos: await create_timer(0.3).timeout
	app.queue_free()
	await process_frame
	print("Sunrise bonus: %d checks, %d failures."%[checks,failures])
	quit(1 if failures else 0)
