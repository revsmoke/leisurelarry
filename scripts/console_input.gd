extends Node
## Direct play and gamepad navigation. Always operate the same visible controls
## as the mouse so that game rules, travel gates and dialogue stay authoritative.

const MOVE := {KEY_A: Vector2.LEFT, KEY_D: Vector2.RIGHT, KEY_W: Vector2.UP, KEY_S: Vector2.DOWN}
const PAD := {
	JOY_BUTTON_A: KEY_E, JOY_BUTTON_B: KEY_ESCAPE, JOY_BUTTON_X: KEY_I, JOY_BUTTON_Y: KEY_M,
	JOY_BUTTON_DPAD_LEFT: KEY_LEFT, JOY_BUTTON_DPAD_RIGHT: KEY_RIGHT,
	JOY_BUTTON_DPAD_UP: KEY_UP, JOY_BUTTON_DPAD_DOWN: KEY_DOWN,
	JOY_BUTTON_LEFT_SHOULDER: KEY_Q, JOY_BUTTON_RIGHT_SHOULDER: KEY_R,
	JOY_BUTTON_START: KEY_O, JOY_BUTTON_BACK: KEY_J,
}
const VERBS := ["look", "talk", "take", "use"]
const DIRECTIONS := [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]
const DEAD_ZONE := 0.23

var app: Control
var _keys := {}
var _stick := Vector2.ZERO
var _scroll := 0.0
var _stick_latched := false
var _walking := false
var _pad := false
var _target := ""
var _manual := ""
var _room := ""
var _active := false
var _modal_open := false

func setup(main: Control) -> void:
	app = main
	if app.qa_mode:
		set_process(false)
		return
	Input.joy_connection_changed.connect(_connection)
	for verb in app.verbs:
		app.verbs[verb].pressed.connect(_choose_verb.bind(verb))

func _connection(_device: int, connected: bool) -> void:
	if not connected: _reset_input()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT: _reset_input()

func _reset_input() -> void:
	_keys.clear()
	_stick = Vector2.ZERO
	_scroll = 0.0
	_stick_latched = false
	_stop_walking()

func _stop_walking() -> void:
	if _walking and is_instance_valid(app) and is_instance_valid(app.larry):
		app.larry.walking = false
		app._queue_hotspot_layout()
	_walking = false

func handle(event: InputEvent) -> void:
	if not is_instance_valid(app) or app.qa_mode: return
	if event is InputEventMouseButton and event.pressed:
		_reset_input()
		_active = false
		_pad = false
		_target = ""
		_manual = ""
		return
	if event is InputEventKey and not event.pressed:
		_keys.erase(event.keycode)
		return
	# Never interpret text being edited as movement or as an action.
	if app.parser.has_focus() and not is_instance_valid(app.modal):
		_reset_input()
		if (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B) or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
			app.parser.release_focus()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadMotion:
		_axis(event)
		return
	var key: int
	if event is InputEventJoypadButton:
		if not PAD.has(event.button_index): return
		get_viewport().set_input_as_handled()
		if not event.pressed: return
		key = PAD[event.button_index]
		_pad = true
	elif event is InputEventKey:
		if event.ctrl_pressed or event.alt_pressed or event.meta_pressed: return
		key = event.keycode
		if event.echo:
			if key in DIRECTIONS or key in MOVE or key in [KEY_E, KEY_I, KEY_Q, KEY_R, KEY_ENTER, KEY_SPACE]:
				get_viewport().set_input_as_handled()
			return
		_pad = false
	else:
		return

	if app.is_cinematic():
		_modal_open = true
		if key in [KEY_E, KEY_ENTER, KEY_SPACE, KEY_ESCAPE]: app._skip_cinematic()
	elif is_instance_valid(app.modal):
		_modal_open = true
		if key == KEY_ESCAPE:
			if not app.age_pending: app._dismiss_modal()
		elif key in [KEY_PAGEUP, KEY_PAGEDOWN]:
			_scroll_text(125 if key == KEY_PAGEDOWN else -125)
		elif key in DIRECTIONS or key in [KEY_E, KEY_ENTER, KEY_SPACE, KEY_TAB]:
			_menu(key, event is InputEventKey and event.shift_pressed)
		else:
			return
	elif key in MOVE:
		_keys[key] = true
	elif key == KEY_TAB:
		_active = false
		return
	elif key == KEY_ENTER:
		# Keep the command shortcut when focus is on the scenery, but let a
		# keyboard player confirm the button they just tabbed to.
		var focus := get_viewport().gui_get_focus_owner()
		if not focus is Button or focus.disabled or not focus.is_visible_in_tree(): return
		if _active and app.hotspots.is_ancestor_of(focus):
			app.parser.grab_focus()
		else:
			focus.pressed.emit()
	elif key in [KEY_E, KEY_I, KEY_Q, KEY_R, KEY_ESCAPE, KEY_M, KEY_J, KEY_O] or key in DIRECTIONS:
		_play(key)
	elif key >= KEY_1 and key <= KEY_4:
		_choose_verb(VERBS[key - KEY_1])
	else:
		return
	get_viewport().set_input_as_handled()

func _axis(event: InputEventJoypadMotion) -> void:
	if event.axis == JOY_AXIS_RIGHT_Y:
		_scroll = event.axis_value if absf(event.axis_value) > DEAD_ZONE else 0.0
		return
	if event.axis == JOY_AXIS_LEFT_X: _stick.x = event.axis_value
	elif event.axis == JOY_AXIS_LEFT_Y: _stick.y = event.axis_value
	else: return
	get_viewport().set_input_as_handled()
	if _stick.length() < DEAD_ZONE:
		_stick_latched = false
		return
	_pad = true
	if _stick_latched or _stick.length() < 0.55: return
	if is_instance_valid(app.modal) or app.pockets_open:
		_stick_latched = true
		if app.is_cinematic(): return
		var key := KEY_UP if _stick.y < 0 else KEY_DOWN
		if absf(_stick.x) > absf(_stick.y):
			key = KEY_LEFT if _stick.x < 0 else KEY_RIGHT
		if is_instance_valid(app.modal): _menu(key)
		else: _play(key)

func _process(delta: float) -> void:
	if not is_instance_valid(app) or app.qa_mode: return
	if _scroll != 0.0 and not app.is_cinematic():
		_scroll_text(_scroll * delta * 480.0)
	if is_instance_valid(app.modal) or app.parser.has_focus() or app.is_cinematic():
		_modal_open = is_instance_valid(app.modal)
		_keys.clear()
		_stop_walking()
		if is_instance_valid(app.modal) and _pad and not app.is_cinematic():
			var focus := get_viewport().gui_get_focus_owner()
			if not focus or not app.modal.is_ancestor_of(focus) or (focus is Button and focus.disabled):
				var options := _menu_options()
				if not options.is_empty(): _focus(options[0])
		return
	if _modal_open:
		_modal_open = false
		if (_pad or _active) and not app.pockets_open and not get_viewport().gui_get_focus_owner():
			_select_target(0, _room != app.game.room)
	var direction := Vector2.ZERO
	for key in _keys: direction += MOVE[key]
	if _stick.length() > DEAD_ZONE and not _stick_latched and not app.pockets_open:
		direction += _stick.normalized() * ((_stick.length() - DEAD_ZONE) / (1.0 - DEAD_ZONE))
	if direction.is_zero_approx():
		_stop_walking()
		return
	if not _walking:
		if app.walk_tween and app.walk_tween.is_valid(): app.walk_tween.kill()
		app.larry.stop_dance()
		_close_pockets()
		_walking = true
	var actor: Control = app.larry
	var next := actor.position + direction.limit_length() * minf(delta, 0.08) * Vector2(370, 165)
	next = next.clamp(Vector2(50, 420), Vector2(1090, 505))
	if absf(direction.x) > 0.05: actor.facing_left = direction.x < 0.0
	if actor.walking != (next != actor.position): actor.walking = next != actor.position
	actor.position = next
	_select_target(0, true)

func _scroll_text(amount: float) -> void:
	var bar: VScrollBar
	if is_instance_valid(app.modal):
		for child in app.modal.find_children("*", "Control", true, false):
			if not (child is ScrollContainer or child is RichTextLabel): continue
			var candidate: VScrollBar = child.get_v_scroll_bar()
			if child.is_visible_in_tree() and candidate.max_value > candidate.page:
				bar = candidate
				break
	elif app.pockets_open:
		bar = app.objective_scroll.get_v_scroll_bar()
	else:
		bar = app.dialogue.get_v_scroll_bar()
	if bar: bar.value += amount

func _play(key: int) -> void:
	_keys.clear()
	_stop_walking()
	if _stick.length() >= DEAD_ZONE: _stick_latched = true
	_sync_room()
	var focus := get_viewport().gui_get_focus_owner()
	var step := -1 if key in [KEY_LEFT, KEY_UP, KEY_Q] else 1
	if app.pockets_open:
		if key in DIRECTIONS:
			_cycle(_buttons(app.inventory_box), step)
			return
		var selected := _in_pockets()
		_close_pockets()
		if key == KEY_E and selected and focus is Button and not focus.disabled:
			focus.pressed.emit()
			_manual = ""
		if key in [KEY_I, KEY_ESCAPE, KEY_E]:
			_select_target()
			return
	if key == KEY_E and focus and app.exit_box.is_ancestor_of(focus):
		if focus is Button and not focus.disabled: focus.pressed.emit()
		return
	if focus and app.hotspots.is_ancestor_of(focus):
		_target = focus.get_meta("hotspot_id", _target)
	match key:
		KEY_M: app._map()
		KEY_O: app._settings()
		KEY_J: app._journal()
		KEY_UP, KEY_DOWN:
			_cycle(_buttons(app.exit_box), step)
			_prompt("Travel", get_viewport().gui_get_focus_owner())
		KEY_I:
			app._set_pockets(true)
			var items := _buttons(app.inventory_box)
			if items.is_empty():
				app.hover_label.text = "Nothing in your pockets yet.     %s  Back" % ["B" if _pad else "Esc"]
				return
			_focus(items[0])
		KEY_LEFT, KEY_RIGHT: _select_target(step)
		KEY_Q, KEY_R:
			_select_target()
			_choose_verb(VERBS[posmod(VERBS.find(_verb()) + step, VERBS.size())])
		KEY_E:
			_select_target()
			if _target.is_empty(): return
			var action := _verb()
			if app.verb != action: app._set_verb(action)
			var spot: Dictionary = app.game.get_hotspot(_target)
			if not spot.is_empty(): app._hotspot_click(spot)
			_manual = ""
			if not is_instance_valid(app.modal): _select_target()
		KEY_ESCAPE:
			_manual = ""
			if not app.selected_item.is_empty(): app._cancel_selection()
			_select_target()

func _in_pockets() -> bool:
	var focus := get_viewport().gui_get_focus_owner()
	return focus != null and app.inventory_box.is_ancestor_of(focus) and focus.is_visible_in_tree()

func _close_pockets() -> void:
	if app.pockets_open:
		if _in_pockets(): get_viewport().gui_release_focus()
		app._set_pockets(false)

func _choose_verb(verb: String) -> void:
	_sync_room()
	_manual = verb
	if app.verb != verb: app._set_verb(verb)
	if _active: _select_target()

func _verb() -> String:
	if not app.selected_item.is_empty(): return "use"
	if not _manual.is_empty(): return _manual
	var spot: Dictionary = app.game.get_hotspot(_target)
	if spot.get("kind") == "person": return "talk"
	match _target:
		"newsbox", "ring", "candy", "pass", "core", "hammer", "stool", "voucher", "pitcher", "tree": return "take"
		"taxi", "slots", "blackjack", "television", "dancefloor", "phone", "rigging", "railing", "window", "espresso", "elevator", "cabinet", "sink", "planter": return "use"
	return "look"

func _sync_room() -> void:
	if _room != app.game.room:
		_manual = ""
		_target = ""
		_room = app.game.room

func _select_target(step: int = 0, nearest: bool = false) -> void:
	_sync_room()
	var buttons := _buttons(app.hotspots)
	if buttons.is_empty():
		_target = ""
		return
	var closest := INF
	var index := 0
	if step != 0: buttons.sort_custom(func(a, b): return _anchor(a).x < _anchor(b).x)
	for i in buttons.size():
		var button: Button = buttons[i]
		if not nearest and button.get_meta("hotspot_id") == _target:
			index = i
			break
		var point := _anchor(button)
		var distance := Vector2(point.x, 420 + point.y / 6.0).distance_squared_to(app.larry.position)
		if distance < closest:
			index = i
			closest = distance
	var target: Button = buttons[posmod(index + step, buttons.size())]
	if nearest and _active and target.has_focus(): return
	_active = true
	_target = target.get_meta("hotspot_id")
	_focus(target)
	var action := _verb().capitalize()
	if action == "Talk": action = "Talk to"
	elif action == "Look": action = "Look at"
	elif action == "Take" and _target in ["flowercart", "wine_shelf"]: action = "Buy"
	if not app.selected_item.is_empty(): action = "Use " + str(app.game.items[app.selected_item].name) + " on"
	_prompt(action, target)

func _anchor(button: Button) -> Vector2:
	return button.get_meta("hotspot_anchor")

func _prompt(action: String, button: Button) -> void:
	if not button: return
	var title: String = button.get_meta("accessible_label", button.text)
	title = title.trim_prefix("*  ").trim_prefix("+  ").trim_suffix("  →")
	var hint := "LB RB  Verbs      ↑ ↓  Exits      X  Pockets      Y  Map" if _pad else "Q R  Verbs      ↑ ↓  Exits      I  Pockets      M  Map"
	if action == "Travel":
		action = "Go to"
		hint = "↑ ↓  Choose exit      B  Back" if _pad else "↑ ↓  Choose exit      Esc  Back"
	elif action == "Choose":
		hint = "D-pad  Browse      B  Back" if _pad else "↑ ↓  Browse      Esc  Back"
	app.hover_label.text = "%s  ·  %s %s          %s" % ["A" if _pad else "E", action, title, hint]

func _buttons(parent: Control) -> Array[Control]:
	var found: Array[Control] = []
	for child in parent.get_children():
		if child is Button and child.is_visible_in_tree() and not child.disabled:
			found.append(child)
	return found

func _focus(control: Control) -> void:
	if not control.has_focus(): control.grab_focus()
	var parent := control.get_parent()
	while parent != null:
		if parent is ScrollContainer: parent.ensure_control_visible(control)
		parent = parent.get_parent()
	if _in_pockets(): _prompt("Choose", control)

func _cycle(controls: Array[Control], step: int) -> void:
	if controls.is_empty(): return
	var index := controls.find(get_viewport().gui_get_focus_owner())
	if index == -1: index = 0 if step == 1 else -1
	else: index += step
	_focus(controls[posmod(index, controls.size())])

func _menu_options() -> Array[Control]:
	var controls: Array[Control] = []
	var close: Button
	for child in app.modal.find_children("*", "Control", true, false):
		if not child.is_visible_in_tree() or child.focus_mode == Control.FOCUS_NONE: continue
		if child is Button and not child.disabled:
			if child.text == "×": close = child
			else: controls.append(child)
		elif child is Slider and child.editable: controls.append(child)
	if close: controls.append(close)
	return controls

func _menu(key: int, reverse: bool = false) -> void:
	# Trap navigation inside the current modal. A refreshed conversation or
	# card hand may legitimately have destroyed the previous focused button.
	var controls := _menu_options()
	if controls.is_empty(): return
	var focus := get_viewport().gui_get_focus_owner()
	if not controls.has(focus):
		_focus(controls[0])
		return
	if key in [KEY_E, KEY_ENTER, KEY_SPACE]:
		if focus is Button:
			var setup_choice: bool = app.setup_open
			var index := controls.find(focus)
			focus.pressed.emit()
			# Character and orientation changes rebuild the profile picker.
			if setup_choice and app.setup_open:
				var refreshed := _menu_options()
				if index < refreshed.size(): _focus(refreshed[index])
	elif focus is Slider and key in [KEY_LEFT, KEY_RIGHT]:
		focus.value += focus.step * (-1 if key == KEY_LEFT else 1)
	else:
		_cycle(controls, -1 if reverse or key in [KEY_LEFT, KEY_UP] else 1)
