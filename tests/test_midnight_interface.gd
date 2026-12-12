extends SceneTree
## Informed regression. No save files from a player's profile are used.
const State = preload("res://scripts/game_state.gd")
const Session = preload("res://scripts/midnight.gd")
const Wrap = preload("res://scripts/wrap_party.gd")

class TestMain:
	extends "res://scripts/main.gd"
	var writes := 0
	func _start_music() -> void: pass
	func _autosave() -> void: writes += 1
	func _load_preferences() -> void: pass
	func _save_preferences() -> void: pass
	func _open_evening() -> void: pass
	func _automation() -> void: pass

var app: TestMain
var checks := 0
var failed := 0
var captures := false
var path := "user://room69-isolated-%s.json" % OS.get_process_id()

func _init() -> void: _run.call_deferred()

func check(value: bool, reason: String) -> void:
	checks += 1
	if not value:
		printerr("FAIL: " + reason)
		failed += 1

func _shot(title: String) -> void:
	await process_frame
	await process_frame
	if captures:
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		check(frame.get_pixel(frame.get_width()/2, frame.get_height()/2) != frame.get_pixel(0,0), title + " rendered")
		check(frame.save_png("res://exports/room69-qa/" + title + ".png") == OK, "Wrote " + title)
	var panel: Control = app.modal.get_child(1)
	check(Rect2(Vector2.ZERO, app.size).grow(1).encloses(panel.get_global_rect()), title + " fits canvas")
	for child in panel.find_children("*", "Label", true, false):
		if child.clip_text and not child.text.is_empty():
			check(child.get_line_count() * child.get_line_height() <= child.size.y + 1, title + " readable: " + child.text)
	if app.midnight_panel:
		var buttons: Array = app.midnight_panel._buttons.values()
		for i in buttons.size():
			var b: Button = buttons[i]
			check(app.midnight_panel.get_global_rect().grow(1).encloses(b.get_global_rect()), "Button fits " + b.text)
			for other in buttons.slice(i+1): check(not b.get_rect().intersects(other.get_rect()), b.text + " clears " + other.text)

func press(id: String) -> void:
	var b: Button = app.midnight_panel._buttons.get(id)
	check(b != null and not b.disabled and b.is_visible_in_tree(), "Operable " + id)
	if b and not b.disabled: b.pressed.emit()

func play(mode: String) -> void:
	var panel := app.midnight_panel
	var before := app.writes
	for i in 3:
		var view := panel.night.match_game.view()
		check(view.mode == mode and view.round == i+1, "Round through real controls")
		await _shot(mode + str(i))
		# Deliberately try options until feedback says the puzzle is solved.
		for option in view.options:
			var stale: Button = panel._buttons[option.id]
			press(option.id)
			var answer := panel.night.match_game.view()
			stale.pressed.emit()
			check(answer == panel.night.match_game.view() and not answer.feedback.is_empty(), "Stale clicks are inert")
			if answer.solved: break
		check(app.writes == before + (1 if i == 2 else 0), "Only completed sessions autosave")
		await _shot(mode + "-solved-" + str(i))
		if i < 2: press("next")

func _save_checks() -> void:
	var state := State.new()
	check(state.load_game(path).contains("restored") and state.flags == app.game.flags, "Midnight progress round-trips")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	data.flags.erase("midnight_foley")
	data.flags.midnight_ticket = true
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	check(state.load_game(path).contains("unchanged") and state.flags == app.game.flags, "Reject impossible ticket without mutating current game")
	DirAccess.remove_absolute(path)

func _session_checks() -> void:
	for seed_value in 6:
		var state := State.new()
		state.new_game(seed_value)
		state.configure_profile("lisa" if seed_value % 2 == 1 else "larry", ["bisexual","heterosexual","homosexual"][seed_value/2])
		var night := Session.new()
		night.setup(state)
		check(not night.enter("velvet") and not night.enter("tin") and not night.join("orgy") and not night.unwrap(0), "No invitation, ticket or encounter before earning clues")
		for mode in ["foley","keys"]:
			night.enter(mode)
			night.enter("suite")
			check(not night.earned(mode), "Abandoning never awards a clue")
			night.enter(mode)
			for i in 3:
				for option in night.match_game.view().options:
					if night.choose(option.id): break
				if i < 2: night.match_game.advance()
			night.enter("suite")
			if mode == "foley": check(not night.enter("tin"), "One clue is insufficient")
		state.save_game(path)
		var restored := State.new()
		restored.load_game(path)
		var later := Session.new()
		later.setup(restored)
		check(later.stamp("keys") == night.stamp("keys") and later.stamp("foley") == night.stamp("foley"), "Clues stable over save")
		check(later.enter("tin"), "Clues unlock tin on reload")
		for i in 6:
			if i != seed_value: check(not later.unwrap(i), "No ticket in mismatched wrapper")
		check(later.unwrap(seed_value) and not later.unwrap(seed_value), "Unique winning wrapper")
		check(not later.join("orgy") and not restored.completed, "Golden Ticket alone grants no consent")
		later.enter("suite")
		check(later.enter("tin") and later.picked == seed_value, "Replaying the ticket preserves the wrapper")
		later.enter("suite")
		check(later.enter("velvet") and later.join("dance") and not later.earned("orgy"), "Dance is a complete separate choice")
		check(not later.join("orgy"), "No stale invitation")
		later.enter("suite")
		later.enter("velvet")
		check(later.join("orgy") and not later.join("orgy"), "Fresh invitation required and recorded once")
		later.enter("suite")
		check(later.enter("velvet") and later.page == "velvet" and later.join("dance"), "Prior consent never skips a new invitation")
		check(restored.score == 0 and not restored.completed and restored.cash == 80 and restored.inventory.is_empty(), "No economy, romance or score exploits")
		restored.new_game()
		check(restored.flags.is_empty() and not restored.consume_suite(), "Reset progress")
	DirAccess.remove_absolute(path)

func _run() -> void:
	_session_checks()
	captures = "--midnight-shots" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	if captures: DirAccess.make_dir_recursive_absolute("res://exports/room69-qa")
	root.size = Vector2i(1280, 820)
	app = TestMain.new()
	root.add_child(app)
	app.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	check(app.canvas.scale.x > 0, "Real viewport scale")
	app.game.new_game(5)
	app.game.configure_profile("lisa","homosexual")
	app.game.travel("hotel")
	app._render()
	for mode in ["keys", "foley"]:
		app._command("play foley" if mode == "foley" else "play key party")
		check(app.midnight_panel != null and app.midnight_panel.night.page == mode, "Enter game from parser")
		press("exit")
	app._command("talk to the party host")
	app.dialogue_choice_buttons.midnight.pressed.emit()
	check(app.midnight_panel != null, "Lobby conversation opens side trip")
	await _shot("suite")
	press("keys")
	await play("keys")
	press("next")
	await play("foley")
	press("next")
	await _shot("tin")
	press("1")
	check(not app.midnight_panel.night.earned("ticket"), "Wrong bonbon is recoverable")
	press("5")
	app.game.save_game(path)
	_save_checks()
	if captures: await create_timer(1.25).timeout
	await _shot("ticket")
	var ticket_button: Rect2 = app.midnight_panel._buttons.door.get_global_rect()
	press("door")
	await _shot("invite")
	check(not ticket_button.intersects(app.midnight_panel._buttons.orgy.get_global_rect()), "A double click on the ticket cannot accept")
	check(root.gui_get_focus_owner() == app.midnight_panel._buttons.dance, "Confirmation never defaults to sex")
	var before := app.writes
	press("exit")
	check(not is_instance_valid(app.modal) and app.writes == before and not app.game.flags.has("midnight_orgy"), "Player can leave without consenting")
	app._command("room 69")
	var velvet_button: Rect2 = app.midnight_panel._buttons.velvet.get_global_rect()
	press("velvet")
	check(not velvet_button.intersects(app.midnight_panel._buttons.orgy.get_global_rect()), "A double click on the velvet rope cannot accept")
	press("dance")
	await _shot("dance")
	press("suite")
	press("velvet")
	press("orgy")
	if captures: await create_timer(1.8).timeout
	await _shot("velvet")
	check(app.writes == before + 3 and not app.game.completed, "Return, dance and separate yes save once each")
	press("exit")
	# Model travel with no shortcuts or item grants. Inspect the branch via real dialogue buttons.
	for command in ["go casino","take pass","go street","go disco","talk didi","choose rehearsal_start","choose rehearsal_correct","choose show_start","choose skip_show","choose midnight"]:
		app.game.command(command)
	check(app.game.consume_suite() and not app.game.consume_suite(), "Show detour opens once")
	for command in ["use phone","choose manager_setup","choose manager_intro","go street","go hotel","talk receptionist","choose hotel_introduction","go street","take newspaper","read newspaper","go alley","take core","use core","go street","go hotel","go garden","take stool","plant seeds","go hotel","go penthouse","use stool on cabinet","take pitcher","fill pitcher","go hotel","go garden","water planter","take apple","go hotel","go penthouse","go rooftop","talk eve","choose eve_story","choose eve_gardens","give apple to eve"]:
		app.game.command(command)
	app._render()
	app._command("talk eve")
	check(app.dialogue_choice_buttons.has("ending_afterparty"), "After-party appears at the end of the real story")
	if app.dialogue_choice_buttons.has("ending_afterparty"):
		app.dialogue_choice_buttons.ending_afterparty.pressed.emit()
		check(app.midnight_panel != null and not app.game.completed and app.game.room == "rooftop", "Party preserves open rooftop story")
		press("exit")
		app._command("talk eve")
		app.animate_travel_in_tests = true
		app.dialogue_choice_buttons.ending_flirt.pressed.emit()
		check(app.game.completed and app.is_cinematic() and app.game.finale_event().interlude.contains("BOING"), "Distinct private finale with Foley callback")
		app._skip_cinematic()
		await _shot("credits")
		var panel: Control = app.modal.get_child(1)
		var photos := panel.get_node("Pose")
		var writes := app.writes
		for i in 3:
			photos.pressed.emit()
			await _shot("pose" + str(i))
		check(photos.text.contains("outtake"), "Golden ticket unlocks one lost reel")
		photos.pressed.emit()
		await _shot("outtake")
		var wrap: Wrap
		for child in panel.get_children():
			if child is Wrap: wrap = child
		check(wrap.outtake, "Bonus picture played")
		panel.get_node("ResumeDance").pressed.emit()
		check(not wrap.outtake, "Resuming ends the outtake")
		check(app.writes == writes and app.game.epilogue().contains("thank-you card"), "Credit photos are pure, epilogue recalls opt-in")
		app._open_suite(true)
		var back := InputEventJoypadButton.new()
		back.pressed = true
		back.button_index = JOY_BUTTON_B
		root.push_input(back, true)
		check(app.modal and app.modal.get_child(1).has_node("Pose"), "Controller back returns to wrap party")
		app._open_suite(true)
		press("exit")
		check(app.modal.get_child(1).has_node("Pose") and app.writes == writes, "Return to victory without repeating any rewards")
	app._close_modal()
	app.sound_effects.set_enabled(false)
	if captures: await create_timer(0.3).timeout
	app.queue_free()
	await process_frame
	print("Room 69 interface: %d checks, %d failures." % [checks, failed])
	quit(1 if failed else 0)
