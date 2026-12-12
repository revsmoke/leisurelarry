extends SceneTree
## Synthetic keyboard, stick and button events through the real viewport.
## No live controller, browser driver, network or player save files are used.
class TestMain:
	extends "res://scripts/main.gd"
	func _start_music() -> void: pass
	func _autosave() -> void: pass
	func _save_preferences() -> void: pass
	func _load_preferences() -> void: pass
	func _automation() -> void: pass

var app: Control
var checks := 0
var failures := 0

func _init() -> void:
	_run.call_deferred()

func _check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: ", description)

func _key(code: Key, pressed := true, echo := false) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = pressed
	e.echo = echo
	root.push_input(e, true)

func _press(code: Key) -> void:
	_key(code)
	_key(code, false)

func _axis(axis: JoyAxis, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	root.push_input(e, true)

func _pad(button: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		root.push_input(e, true)

func _focus() -> String:
	var focus := root.gui_get_focus_owner()
	return focus.get_meta("hotspot_id", focus.text) if focus is Button else ""

func _confirm(label: String, cycle: JoyButton, metadata: String = "") -> void:
	for i in 24:
		var focus := root.gui_get_focus_owner()
		if focus is Button and focus.is_visible_in_tree() and not focus.disabled:
			if (metadata.is_empty() and focus.text.contains(label)) or (not metadata.is_empty() and focus.get_meta(metadata, "") == label):
				_pad(JOY_BUTTON_A)
				_check(true, "Activated " + label)
				return
		_pad(cycle)
	_check(false, "Cannot find " + label + " from " + app.game.room + " at " + _focus())

func _route() -> void:
	# Informed controller-only route using the same visible targets as the
	# player. Travel through exits, choose the volunteer route and use the
	# apple core in the drawer. No game state or quest items are injected.
	var actions := [
		"bartender", "?promotion_brief", "promotion", "patron", "?regular_ticket",
		"bartender", "?promotion_regular", ">Backstage", ">Lefty", ">Neon Strip",
		">Lucky Chip", "pass", ">Neon Strip", ">Studio 69", "dancer",
		"?rehearsal_start", "?rehearsal_correct", "?dance_copy",
		"?show_start", "?show_next", "?show_next", "?show_next", "phone",
		"?manager_setup", "?manager_intro", ">Neon Strip", ">Hotel Lobby", "receptionist",
		"?hotel_introduction", ">Neon Strip", ">Service Alley", "core", "+core", "*",
		">Neon Strip", ">Hotel Lobby", ">Moonlight Garden", "stool", "+seeds", "planter",
		">Hotel Lobby", ">Penthouse", "+stool", "cabinet", "pitcher", "sink",
		">Hotel Lobby", ">Moonlight Garden", "planter", "tree", ">Hotel Lobby",
		">Penthouse", ">Rooftop", "eve", "?eve_story", "?eve_gardens", "+apple",
		"eve", "eve", "?ending_flirt"
	]
	for action: String in actions:
		if is_instance_valid(app.modal) and not action.begins_with("?"):
			_pad(JOY_BUTTON_B)
		match action.left(1):
			"?": _confirm(action.substr(1), JOY_BUTTON_DPAD_DOWN, "dialogue_choice")
			">":
				_confirm(action.substr(1), JOY_BUTTON_DPAD_DOWN)
				_check(app.is_cinematic(), "Travel by controller " + action)
				_pad(JOY_BUTTON_A)
			"+", "*":
				_pad(JOY_BUTTON_X)
				if action == "*": _confirm("by itself", JOY_BUTTON_DPAD_DOWN)
				else: _confirm(action.substr(1), JOY_BUTTON_DPAD_DOWN, "inventory_id")
			_: _confirm(action, JOY_BUTTON_DPAD_RIGHT, "hotspot_id")
		if failures: return
	_check(app.game.completed and app.is_cinematic(), "Controller reaches the finale through the social route")
	_pad(JOY_BUTTON_B)
	_check(not app.is_cinematic() and app.game.completed, "Skipping the finale retains the completed evening")

func _run() -> void:
	app = TestMain.new()
	app.size = Vector2(1440, 960)
	root.add_child(app)
	await process_frame
	await process_frame
	var input: Node = app.console_input
	app._title_screen(true)
	_check(app.age_pending and _focus().contains("Got it"), "Only the age notice is actionable at startup")
	_pad(JOY_BUTTON_B)
	_press(KEY_ESCAPE)
	_pad(JOY_BUTTON_Y)
	_pad(JOY_BUTTON_DPAD_DOWN)
	_press(KEY_TAB)
	_check(app.age_pending and _focus().contains("Got it") and not app.notice_seen, "Back, Map and Tab cannot bypass the notice")
	_pad(JOY_BUTTON_A)
	_check(app.notice_seen and not app.age_pending and (app.setup_open or app.resume_pending), "One acknowledgement reaches the launch options")
	# Never choose Continue on a real player's save.
	if app.resume_pending:
		_confirm("Start a new evening", JOY_BUTTON_DPAD_DOWN)
	else:
		_check(app.setup_open, "Fresh launch goes straight to character setup")
	_check(app.setup_open and not app.age_pending, "Starting fresh does not reopen the advisory")
	_confirm("Start evening", JOY_BUTTON_DPAD_DOWN)
	_press(KEY_I)
	_check(app.pockets_open, "I opens even an empty pocket drawer")
	_pad(JOY_BUTTON_B)
	_check(not app.pockets_open, "B returns from empty pockets")
	app._character_setup(false)
	_pad(JOY_BUTTON_B)
	_check(app.setup_open and is_instance_valid(app.modal), "First profile selection cannot be cancelled")
	for i in 12:
		if _focus().contains("Play as Lisa"): break
		_pad(JOY_BUTTON_DPAD_LEFT)
	_pad(JOY_BUTTON_A)
	_check(app.draft_character == "lisa" and _focus().contains("Play as Lisa"), "Profile selection retains focus after redraw")
	for i in 12:
		if _focus().contains("Start evening"): break
		_pad(JOY_BUTTON_DPAD_RIGHT)
	_pad(JOY_BUTTON_A)
	_check(not is_instance_valid(app.modal) and app.game.player_name() == "Lisa", "A starts the chosen evening")
	root.gui_release_focus()
	_press(KEY_ENTER)
	_check(app.parser.has_focus(), "Enter still opens the parser from the world")
	app.parser.release_focus()
	app.verbs.look.grab_focus()
	_press(KEY_TAB)
	_check(root.gui_get_focus_owner() == app.verbs.talk, "Tab advances across world buttons")
	_press(KEY_ENTER)
	_check(app.verb == "talk", "Enter activates the focused world button")
	_pad(JOY_BUTTON_B)
	var origin: Vector2 = app.larry.position
	_axis(JOY_AXIS_LEFT_X, -0.1)
	input._process(0.04)
	_check(app.larry.position == origin, "Stick dead zone ignores drift")
	_axis(JOY_AXIS_LEFT_X, -0.8)
	input._process(0.04)
	_check(app.larry.position.x < origin.x and app.larry.walking and app.larry.facing_left, "Left stick moves and turns the player")
	_axis(JOY_AXIS_LEFT_X, 0.0)
	input._process(0.04)
	_check(not app.larry.walking, "Neutral stick stops walking")
	_key(KEY_D)
	_key(KEY_W)
	for i in 70: input._process(0.06)
	_check(app.larry.position == Vector2(1090, 420) and not app.larry.facing_left, "Diagonal movement clamps to the walkable stage")
	_key(KEY_D, false)
	_key(KEY_W, false)
	_key(KEY_A)
	for i in 60: input._process(0.06)
	_key(KEY_A, false)
	input._process(0.05)
	_check(_focus() == "newsbox" and app.hover_label.text.contains("Take"), "Walk selects the nearest action")
	var before: int = app.game.turns
	_press(KEY_E)
	_key(KEY_E, true, true)
	_check(app.game.inventory.has("newspaper") and app.game.turns == before + 1, "Interact picks up one paper and ignores key echoes")
	_pad(JOY_BUTTON_X)
	_check(app.inventory_box.is_visible_in_tree() and _focus().contains("Newspaper"), "Pockets open with a focused item")
	_pad(JOY_BUTTON_A)
	_check(app.selected_item == "newspaper" and app.game.flags.get("newspaper_read", false), "Pocket select goes through the real inspection callback")
	_check(not app.pockets_open, "Selecting an item closes pockets to show its targets")
	_pad(JOY_BUTTON_B)
	_check(app.selected_item.is_empty(), "Cancel drops the active selection")
	_pad(JOY_BUTTON_DPAD_RIGHT)
	_check(_focus() == "flowercart", "D-pad moves by spatial order")
	_pad(JOY_BUTTON_RIGHT_SHOULDER)
	_check(app.verb == "talk", "Shoulder cycles the selected verb")
	_pad(JOY_BUTTON_B)
	_pad(JOY_BUTTON_DPAD_RIGHT)
	_check(_focus() == "party_cabbie", "D-pad reaches the cabbie")
	_check(app.hover_label.text.contains("Talk to") and app.hover_label.text.contains("LB RB"), "Context prompt advertises controller actions")
	_pad(JOY_BUTTON_A)
	_check(is_instance_valid(app.modal) and _focus().contains("Play Strip Poker"), "Context action opens the cabbie conversation")
	_pad(JOY_BUTTON_A)
	_check(is_instance_valid(app.party_panel), "A confirms the selected invitation exactly once")
	_confirm("start the game", JOY_BUTTON_DPAD_DOWN)
	_confirm("Replace", JOY_BUTTON_DPAD_DOWN)
	_check(app.party_panel.model.view().visuals.player_cards[0].discard, "Poker hand accepts one exchange request")
	_pad(JOY_BUTTON_B)
	_check(not is_instance_valid(app.modal), "B closes the game")
	_key(KEY_D)
	input._process(0.05)
	input._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var stopped_position: Vector2 = app.larry.position
	input._process(0.05)
	_check(not app.larry.walking and app.larry.position == stopped_position, "Focus loss clears movement without waiting for key-up")
	_key(KEY_D, false)
	app.parser.grab_focus()
	var typing_origin: Vector2 = app.larry.position
	_key(KEY_A)
	_press(KEY_E)
	_press(KEY_I)
	_press(KEY_M)
	input._process(0.05)
	_check(app.larry.position == typing_origin and not is_instance_valid(app.modal), "Parser owns typed gameplay keys")
	_key(KEY_A, false)
	app.parser.release_focus()
	_pad(JOY_BUTTON_START)
	_check(is_instance_valid(app.modal), "Start opens Options")
	_pad(JOY_BUTTON_DPAD_DOWN)
	var first := _focus()
	_axis(JOY_AXIS_LEFT_Y, 0.9)
	_check(first != _focus(), "Stick moves through modal choices")
	var second := _focus()
	_axis(JOY_AXIS_LEFT_Y, 0.8)
	_check(_focus() == second, "Held stick cannot skip several modal choices")
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	_pad(JOY_BUTTON_B)
	_pad(JOY_BUTTON_Y)
	_check(is_instance_valid(app.modal), "Y opens the city map")
	_pad(JOY_BUTTON_B)
	_pad(JOY_BUTTON_BACK)
	_check(is_instance_valid(app.modal), "View opens the notebook")
	_pad(JOY_BUTTON_B)
	app.animate_travel_in_tests = true
	_pad(JOY_BUTTON_DPAD_DOWN)
	_check(_focus().contains("Lefty"), "Down selects an exit")
	_check(app.hover_label.text.contains("Go to") and app.hover_label.text.contains("Lefty"), "Exit prompt identifies destination")
	_pad(JOY_BUTTON_A)
	_check(app.is_cinematic(), "Confirm starts normal travel")
	_pad(JOY_BUTTON_B)
	_check(not app.is_cinematic() and app.game.room == "bar", "Skip arrives once in the selected room")
	input._process(0.05)
	_check(not app.hover_label.text.contains("Go to") and app.hover_label.text.contains("LB RB"), "Travel returns focus to the new room")
	# A mouse click on the map switches off pad focus before arrival.
	# There will be no new focus event to replace the old command prompt.
	_press(KEY_M)
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	input.handle(mouse)
	app._map_travel("casino")
	app._skip_travel()
	input._process(0.05)
	_check(app.game.room == "casino" and app.hover_label.text.contains("WASD"), "Map travel by mouse clears the previous room's controller prompt")
	app._map()
	app._map_travel("bar")
	app._skip_travel()
	if not failures: _route()
	app.qa_mode = true
	origin = app.larry.position
	_key(KEY_D)
	_axis(JOY_AXIS_LEFT_Y, 1.0)
	_pad(JOY_BUTTON_A)
	input._process(0.05)
	_check(app.larry.position == origin and not is_instance_valid(app.modal), "QA sessions ignore direct play")
	app.queue_free()
	await process_frame
	print("Console input: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
