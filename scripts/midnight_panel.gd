extends Control
## Room 69 is a side trip, like the casino tables. The adventure's room and
## exits stay put. Only earned clues and explicit choices leave this panel.
const Night = preload("res://scripts/midnight.gd")
const Stage = preload("res://scripts/midnight_stage.gd")
const Sweets = preload("res://scripts/sweet_box.gd")
const Actor = preload("res://scripts/actor.gd")
const SET = preload("res://assets/backgrounds/neon-suite.png")
const GOLD := Color("ffcb64")
const CREAM := Color("fff2db")
const ROSE := Color("ff81ad")
const MINT := Color("68f5df")
const GAMES := {"keys": "Key Party", "foley": "Skin Flick Foley"}

var night := Night.new()
var _app: Control
var _revision := 0
var _back_to_ending := false
var _buttons := {}
var _first: Button
var _scene: Control
var _shot: Tween

func setup(app: Control, from_ending: bool) -> void:
	_app = app
	_back_to_ending = from_ending
	size = Vector2(960, 778)
	night.setup(app.game)
	night.milestone.connect(_save)
	_draw_page()

func _save(note: String) -> void:
	_app._say("ROOM 69", note)
	_app._autosave()

func _text(words: String, rect: Rect2, font_size: int = 22, color: Color = CREAM, center: bool = false) -> Label:
	var label: Label = _app._label(self, _app.game.present(words), rect, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if center: label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label

func _action(key: String, label: String, rect: Rect2, callback: Callable, accent := false, enabled := true) -> Button:
	var button: Button = _app._button(self, label, rect, _dispatch.bind(_revision, callback), accent)
	button.disabled = not enabled
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.add_theme_font_size_override("font_size", 19)
	_buttons[key] = button
	if enabled and not _first: _first = button
	return button

func _dispatch(revision: int, callback: Callable) -> void:
	if revision != _revision or not is_visible_in_tree(): return
	callback.call()

func _draw_page(focus := "") -> void:
	_revision += 1
	if _shot and _shot.is_valid(): _shot.kill()
	_app._clear(self)
	_first = null
	_buttons.clear()
	match night.page:
		"suite": _suite()
		"keys", "foley": _table()
		"tin": _tin()
		"velvet", "dance", "orgy": _velvet()
	var destination := "Back to the finale" if _back_to_ending else "Back to " + str(_app.game.get_room().name)
	_action("exit", destination, Rect2(614,708,346,52), dismiss)
	if night.page != "suite":
		_action("suite", "Back to Room 69", Rect2(0,708,287,52), _enter.bind("suite"))
	_text(night.progress(), Rect2(292,708,316,52), 16, GOLD, true)
	var selected: Button = _buttons.get(focus, _first)
	if selected and not selected.disabled: selected.grab_focus()
	_app._refresh_companion()

func dismiss() -> void:
	if not is_visible_in_tree(): return
	if _back_to_ending: _app._ending()
	else: _app._close_modal()

func start_game(mode: String) -> void:
	if mode in GAMES: _enter(mode)

func _enter(which: String) -> void:
	if night.enter(which):
		_app._cue("transition")
		_draw_page()

func _set_stage(roles: Array, dancing: bool) -> void:
	var image := TextureRect.new()
	image.size = Vector2(960,380)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.texture = SET
	image.clip_contents = true
	add_child(image)
	_scene = image
	for i in roles.size():
		var id: String = roles[i]
		var person: Dictionary = _app.game.actor_profile(id)
		var actor := Actor.new()
		actor.role = person.role
		actor.set_meta("hotspot_id", id)
		actor.skin = Color(person.get("skin", "dca483"))
		actor.is_larry = actor.role == "larry"
		actor.gender = person.gender
		actor.facing_left = i >= roles.size() / 2.0
		var spacing := 206 if roles.size() == 3 else 145
		actor.position = Vector2(480 + (i - (roles.size() - 1) / 2.0) * spacing, 348 - 14 * (i % 2))
		actor.scale = Vector2.ONE * (1.23 if roles.size() == 3 else 1.03)
		actor.set_reduced_motion(_app.reduced_motion)
		image.add_child(actor)
		if not _app.reduced_motion:
			actor.dance_style = "copy" if i % 2 else "confident"
			if dancing:
				actor.dance(14.0)
				actor.dance_elapsed = i * 0.12
			else: actor.hover_react()

func _suite() -> void:
	_set_stage(["player", "dancer", "party_host"], true)
	var open: bool = night.earned("keys") and night.earned("foley")
	var vip := night.earned("ticket")
	var pitch := "Didi waves you over. “In ’76 we put our keys in a bowl. By ’77 I’d screwed nine people and still had to take the bus. Tonight we read the tags first.”"
	var tease := "Play both games to find the special chocolate. Three rounds each. Free retakes."
	if open:
		pitch = "“Those marks on the wrappers? One tells you the shape, one tells you the color. Pick the right bonbon and you’ll get an eyeful of my private function.”"
		tease = "Both clues are in. Open the chocolate tin."
	if vip:
		pitch = "“Our guest of honor! The velvet rope is yours to cross. Or sit on the sofa and eat truffles. It’s Scotchgard, darling. It’s seen worse.”"
		tease = "Your Golden Ticket is good all night. So is the upholstery."
	_text(pitch, Rect2(10,392,940,96), 23)
	_text(tease, Rect2(10,492,940,48), 20, GOLD)
	for i in 2:
		var mode: String = ["keys","foley"][i]
		var label: String = ("Replay · " if night.earned(mode) else "Play · ") + GAMES[mode]
		_action(mode, label, Rect2(486*i,554,474,60), _enter.bind(mode), not night.earned(mode))
	var tin_hint := "Chocolate tin · 1 more clue" if night.earned("keys") or night.earned("foley") else "Chocolate tin · 2 clues needed"
	var tin := _action("tin", "Show Golden Ticket" if vip else "Open the chocolate tin" if open else tin_hint, Rect2(0,627,474,59), _enter.bind("tin"), open and not vip, open)
	var door := _action("velvet", "Beyond the velvet rope" if vip else "Velvet rope · ticket only", Rect2(486,627,474,59), _enter.bind("velvet"), vip, vip)
	if vip: _first = door
	elif open: _first = tin
	elif night.earned("keys"): _first = _buttons.foley

func _table() -> void:
	var view := night.match_game.view()
	var keys: bool = night.page == "keys"
	_text("%s    /    %02d OF %02d" % [GAMES[night.page].to_upper(), view.round, view.total], Rect2(0,0,652,36), 20, MINT)
	_text("RETAKES   %02d" % view.mistakes, Rect2(740,0,220,36), 18, ROSE).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var title := _text(view.title, Rect2(0,39,960,52), 33)
	title.add_theme_font_override("font", _app.display_font)
	_text(view.clue, Rect2(0,94,960,110), 24)
	var stage := Stage.new()
	stage.size = Vector2(960,185)
	stage.position.y = 215
	add_child(stage)
	stage.show_round(view, _app.reduced_motion)
	stage.picked.connect(_pick.bind(_revision))
	_scene = stage
	for i in 3:
		var choice: Dictionary = view.options[i]
		var b := _action(choice.id, choice.label, Rect2(320*i+4,408,312,67), _answer.bind(i), false, not view.solved)
		if view.solved and choice.id == view.last_choice: b.add_theme_color_override("font_disabled_color", MINT)
		b.focus_entered.connect(stage.focus_option.bind(i))
		b.focus_exited.connect(stage.focus_option.bind(-1))
	var rules := "Offer a match only if both sides want it. If neither fits, leave both keys." if keys else "Dub the missing sound in a ’70s skin flick. Pick a prop to hear your take."
	var caption: String = rules if view.feedback.is_empty() else view.feedback
	_text(caption, Rect2(4,488,952,93), 22, MINT if view.solved else CREAM)
	if view.complete:
		_text("WRAPPER CLUE   /   " + night.stamp(night.page), Rect2(0,583,960,44), 20, GOLD)
		var other := "foley" if keys else "keys"
		if not night.earned("ticket"):
			_action("next", "Open the chocolate tin" if night.earned(other) else "Play " + GAMES[other], Rect2(0,634,559,55), _switch.bind("tin" if night.earned(other) else other), true)
		_action("again", "Play again", Rect2(585,634,375,55), _switch.bind(night.page), night.earned("ticket"))
	elif view.solved:
		_action("next", "Next invitation" if keys else "Next film", Rect2(0,604,960,65), _next, true)
	else:
		_text("Choose a key or the bowl. A miss is just another chance." if keys else "Choose any prop. Even a bad take gets a punchline.", Rect2(0,594,960,65), 19, GOLD, true)

func _switch(which: String) -> void:
	night.enter("suite")
	_enter(which)

func _pick(index: int, revision: int) -> void:
	if revision != _revision or not is_visible_in_tree(): return
	if night.page == "tin": _unwrap(index)
	else: _answer(index)

func _answer(index: int) -> void:
	var before := night.match_game.view()
	if before.solved or index < 0 or index >= before.options.size(): return
	var option: Dictionary = before.options[index]
	var solved := night.choose(option.id)
	_app.sound_effects.play_prop(option.icon)
	_draw_page("" if solved else option.id)

func _next() -> void:
	if night.match_game.advance(): _draw_page()

func _tin() -> void:
	var won := night.earned("ticket")
	_text("THE GOLDEN TICKET" if won else "ONE HOT BOX    /    SIX BONBONS", Rect2(0,0,960,50), 27, GOLD, true)
	var clues := night.stamp("keys") + " " + night.stamp("foley")
	_text("The foil peels back. One invitation to the most exclusive orgy in Lost Wages." if won else clues, Rect2(0,50,960,88), 21, CREAM, true)
	var tin := Sweets.new()
	tin.position.y = 140
	add_child(tin)
	tin.present(night.sweets, night.picked, won, _app.reduced_motion)
	tin.picked.connect(_pick.bind(_revision))
	_scene = tin
	if won:
		_text("“Come as you are. Come as you were. Come as often as you like.”", Rect2(0,535,960,66), 23, GOLD, true)
		_action("door", "Show the ticket at the velvet rope", Rect2(0,612,960,65), _switch.bind("velvet"), true)
	else:
		for i in night.sweets.size():
			var b := _action(str(i), night.sweets[i].label, Rect2(25 + 320 * (i%3), 268 + 190 * (i/3), 270, 46), _unwrap.bind(i))
			b.focus_entered.connect(tin.focus_option.bind(i))
			b.focus_exited.connect(tin.focus_option.bind(-1))
		var feedback := "Unwrap the one that matches both clues. All six are safe to lick."
		if night.picked >= 0:
			feedback = "Nougat. You’ve been faking enthusiasm for that filling since 1974. Try another."
		_text(feedback, Rect2(0,559,960,100), 22, ROSE if night.picked >= 0 else CREAM, true)

func _unwrap(index: int) -> void:
	if night.earned("ticket"): return
	var won := night.unwrap(index)
	_app._cue("pickup" if won else "refusal")
	_draw_page("" if won else str(index))

func _velvet() -> void:
	var host: String = _app.game.actor_profile("party_host").name
	var roles := ["party_shark", "player", "party_host", "party_cabbie", "bar_jazz"]
	var invitation := night.page == "velvet"
	_set_stage(roles, not invitation)
	if invitation:
		_text("THE VELVET ROPE    /    PRIVATE INVITATION", Rect2(0,380,960,46), 23, GOLD)
		_text(host + " unplugs the camera. “It’s an orgy, honey. Everyone here said yes to inviting you. Ask before anything new. Anyone can stop. Fancy joining in, or shall we just dance?”", Rect2(0,426,960,107), 22)
		# Neither choice sits under the ticket or door buttons on the previous page.
		_action("dance", "Just dance · start a conga", Rect2(0,542,468,58), _join.bind("dance"))
		_action("orgy", "Yes, join the orgy", Rect2(492,542,468,58), _join.bind("orgy"))
		_text("Or slip out for now. Your ticket is good all night.", Rect2(0,614,960,65), 20, MINT, true)
		return
	var dance := night.page == "dance"
	if not dance: _draw_curtains()
	_text("THE LONGEST LINE IN VEGAS" if dance else "THE DIRTY DOZEN    /    GIVE OR TAKE A FEW", Rect2(0,404,960,45), 23, GOLD)
	var payoff := "You shout “Conga!” Sixteen hips agree. One revolving door gets involved. By the third lap the night clerk has set up a tollbooth."
	if not dance:
		payoff = "You all check in, pair off and cheerfully lose count. {player} got laid at an orgy. At checkout, the clerk asks how many were in the suite. “Horizontal or vertical?”"
	_text(payoff, Rect2(0,454,960,113), 23)
	_text("Your sunrise with {finale} is still yours." if _app.game.completed else "The night’s still young. Your date with {finale} is a separate invitation.", Rect2(0,584,960,80), 20, MINT)
	_app._cue("punchline")

func _join(choice: String) -> void:
	if night.join(choice): _draw_page()

func _draw_curtains() -> void:
	# A sight gag behind closed doors. The camera stays in the corridor.
	_shot = create_tween().set_parallel() if not _app.reduced_motion else null
	for i in 2:
		var curtain: Panel = _app._panel(_scene, Rect2(i * 480,0,482,380), Color("721438"))
		for fold in 12:
			_app._fade(curtain, Rect2(fold*41,0,41,380), Color("440b26"), Color("b92150"), true)
		for stripe in [16, 347]:
			_app._panel(curtain,Rect2(0,stripe,482,6),GOLD)
		if _shot:
			curtain.position.x = -482 if i == 0 else 960
			_shot.tween_property(curtain, "position:x", i * 480.0, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var sign: Panel = _app._panel(_scene,Rect2(228,103,504,170),Color("291431"),GOLD,16)
	sign.pivot_offset = sign.size / 2.0
	_app._label(sign, "DO NOT DISTURB", Rect2(0,25,504,60), 39, GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_app._label(sign, "PLEASE SEND MORE HANGERS", Rect2(0,95,504,44), 23, CREAM).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _shot:
		sign.position.y = -200
		_shot.tween_property(sign,"position:y",103.0,0.58).set_trans(Tween.TRANS_BOUNCE).set_delay(0.72)
		_shot.tween_property(sign,"rotation",0.07,0.52).set_delay(1.2)
