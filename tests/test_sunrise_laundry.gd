extends SceneTree
## Informed UI tests with local shuffles, real web companion snapshots and
## isolated callbacks. No player saves, music, network, or adventure rewards.
const Laundry = preload("res://scripts/sunrise_laundry.gd")
const Companion = preload("res://scripts/web_companion.gd")
const Model = preload("res://scripts/game_state.gd")

class Surface:
	extends Control
	var reduced_motion := false
	var display_font: Font
	var font: Font
	var modal: Control
	var companion: Companion
	var canvas := Control.new()
	var room_title := Label.new()
	var money_label := Label.new()
	var score_label := Label.new()
	var status := Label.new()
	var objective_text := Label.new()
	var selected_label := Label.new()
	var speaker := Label.new()
	var dialogue := RichTextLabel.new()
	var transcript: Array[String] = []
	var age_pending := false
	func _ready() -> void:
		var f := FontVariation.new()
		f.base_font = load("res://assets/fonts/Outfit.ttf")
		f.fallbacks = [load("res://assets/fonts/NotoSansSymbols2.ttf")]
		f.variation_opentype = {2003265652: 450.0}
		font = f
		var h := FontVariation.new()
		h.base_font = load("res://assets/fonts/SpaceGrotesk.ttf")
		h.variation_opentype = {2003265652: 650.0}
		display_font = h
		add_child(canvas)
		for child in [room_title,money_label,score_label,status,objective_text,selected_label,speaker,dialogue]:
			canvas.add_child(child)
		companion = Companion.new()
		add_child(companion)
		companion.app = self
	func _label(parent: Control, words: String, box: Rect2, fs: int, color: Color) -> Label:
		var b := Label.new()
		b.clip_text = true
		b.text = words
		b.position = box.position
		b.size = box.size
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_theme_font_override("font", font)
		b.add_theme_font_size_override("font_size", fs)
		b.add_theme_color_override("font_color", color)
		parent.add_child(b)
		return b
	func _button(parent: Control, words: String, box: Rect2, press: Callable, _accent := false) -> Button:
		var b := Button.new()
		b.text = words
		b.position = box.position
		b.size = box.size
		b.add_theme_font_override("font", font)
		b.pressed.connect(press)
		parent.add_child(b)
		return b
	func _cue(_id: String) -> void: pass
	func _refresh_companion() -> void: companion.refresh()

var checks := 0
var failed := 0
var captures := false
var wins := 0
var secrets := 0
var exits := 0

func _init() -> void: _run.call_deferred()

func check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL: " + reason)

func _logic() -> void:
	var unique := {}
	for k in 64:
		var board := Laundry.Hand.new(k)
		check(board.order == Laundry.Hand.new(k).order, "Reproducible seeded hand")
		unique[str(board.order)] = true
		for i in 6: check(board.order.count(i) == 2, "Every item appears twice")
		check(not board.pick(-1) and not board.pick(12), "Reject malformed picks")
		var first := 5 if k % 2 == 0 else 8
		check(board.pick(first) and not board.pick(first) and not board.toggle_peek(), "No double-tap match or peek during a turn")
		check(board.pick(13-first) and board.discovered and board.turns == 1, "Towels 06 and 09 in either order")
		check(board.toggle_peek() and board.peeking and not board.pick(1), "Studying cannot score a match")
		check(board.toggle_peek() and not board.peeking and not board.toggle_peek(), "Only one free peek")
		for i in 6:
			if i in board.matched: continue
			check(board.pick(board.order.find(i)) and board.pick(board.order.rfind(i)), "Find each pair")
			check(not board.pick(board.order.find(i)), "Matched cards retired")
		check(board.matched.size() == 6 and board.turns in [6,7], "Whole hand solvable")
	check(unique.size() == 64, "Varied deals across 64 seeds")

func _frame(board: Laundry, key: String) -> void:
	await process_frame
	if captures:
		await create_timer(0.7).timeout
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		check(img.get_pixel(img.get_width()*4/5, img.get_height()/2) != img.get_pixel(0,0), "Rendered " + key)
		check(img.save_png("res://exports/laundry/" + key + ".png") == OK, "Saved " + key)
	for face in board._backs:
		if face.caption.is_empty(): continue
		check(face.typeface.get_string_size(face.caption, HORIZONTAL_ALIGNMENT_LEFT, -1, face.letter_size).x <= face.size.x, "Fits card " + face.caption)
	for label in board.find_children("*", "Label", true, false):
		check(label.get_line_count() * label.get_line_height() <= label.size.y + 1, "Legible " + label.text)
		if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
			check(label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x <= label.size.x, "Fits horizontally " + label.text)

func _run() -> void:
	_logic()
	captures = "--laundry-shots" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
	if captures: DirAccess.make_dir_recursive_absolute("res://exports/laundry")
	root.size = Vector2i(960,688)
	root.content_scale_size = root.size
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	var surface := Surface.new()
	root.add_child(surface)
	var state := Model.new()
	state.configure_profile("lisa", "bisexual")
	var player := state.actor_profile("player")
	var host := state.actor_profile("garden_date")
	var before := [player, host].duplicate(true)
	for reduced in [true,false]:
		var game := Laundry.new()
		surface.modal = game
		surface.reduced_motion = reduced
		surface.add_child(game)
		game.hand = Laundry.Hand.new(69)
		game.secret.connect(func(): secrets += 1)
		game.won.connect(func(): wins += 1)
		game.leave.connect(func(): exits += 1)
		game.setup(surface, player, host)
		var start := wins
		check(root.gui_get_focus_owner() == game.cards[0], "Initial focus")
		await _frame(game, "towels")
		var snapshot := surface.companion._snapshot
		check(snapshot.buttons.size() == 13 and snapshot.buttons[5].text == "Towel 06", "All 12 towels and peek available in Web controls")
		for item in Laundry.ITEMS: check(not JSON.stringify(snapshot).contains(item), "Closed board keeps prop identities private")
		for i in game.cards.size():
			var b := game.cards[i]
			check(game.get_rect().encloses(b.get_rect()), "Fits board")
			for other in game.cards.slice(i + 1): check(not other.get_rect().intersects(b.get_rect()), "Cards don't overlap")
		game.get_node("Towel06").pressed.emit()
		game.get_node("Towel06").pressed.emit()
		check(game.turns == 0 and game.get_node("Peek").disabled, "Cannot double-vote or change state mid-turn")
		game.get_node("Towel09").pressed.emit()
		check(secrets == start + 1 and game.turns == 1, "Secret fires once")
		await _frame(game,"sixtynine")
		game.get_node("Peek").pressed.emit()
		check(game.cards.all(func(b): return b.disabled), "No picking while reviewing board")
		await _frame(game,"peek")
		for item in Laundry.ITEMS:
			check(surface.companion._snapshot.buttons.filter(func(b): return b.text.contains(item)).size() == 2, "Exactly two labels per revealed prop")
		game.get_node("Peek").pressed.emit()
		check(not game.hand.peeking and game.get_node("Peek").disabled, "One look")
		check(root.gui_get_focus_owner() in game.cards, "After covering, focus goes to a closed towel")
		for item in Laundry.ITEMS:
			if Laundry.ITEMS.find(item) not in game.hand.matched:
				check(not JSON.stringify(surface.companion._snapshot).contains(item), "Covered board hides each prop in companion")
		for i in 6:
			if i in game.hand.matched: continue
			game.cards[game.hand.order.find(i)].pressed.emit()
			game.cards[game.hand.order.rfind(i)].pressed.emit()
		check(game.pairs == 6 and wins == start + 1 and game.get_node("Peek").has_focus(), "Awards single win, focuses exit")
		await _frame(game,"won")
		if captures or reduced:
			check(game._pieces.all(func(n): return not n.visible), "All props removed")
		game.get_node("Towel06").pressed.emit()
		game.get_node("Towel09").pressed.emit()
		game.get_node("Peek").pressed.emit()
		game.get_node("Peek").pressed.emit()
		check(exits == start + 1 and wins == exits and secrets == exits, "Win and departure are idempotent")
		check(before == [player,host], "No actor mutation")
		surface.remove_child(game)
		game.free()
		await process_frame
	surface.queue_free()
	await process_frame
	print("Strip Laundry: %d checks, %d failures." % [checks, failed])
	quit(1 if failed else 0)
