extends Control
## A match strips a donated costume piece off Pinky, the plastic pool flamingo.
## Only this hand knows the order. Leaving never modifies the adventure wallet.
signal won()
signal leave()
signal secret()

const Art = preload("res://scripts/cast_art.gd")
const CREAM := Color("fff1d2")
const MINT := Color("74ffdb")
const GOLD := Color("ffcf70")
const ITEMS := ["Tiara", "Shades", "Bow tie", "Medallion", "Garter", "Platform"]
const QUIPS := [
	"The tiara’s off. Pinky loses Miss Wet Plastic on a technicality.",
	"Off come the shades. Half the pool is naked. The other half is a reflection.",
	"The bow tie hits the deck. Just like that, the party’s gone from formal to oral.",
	"A gold medallion plops into the deep end. Three lounge singers dive in after it.",
	"The garter lands in the punch. Well, somebody did order a stiff one.",
	"Off comes a six-inch heel. The lifeguard maintains it was closer to four."
]
const MISSES := [
	"That’s a mixed load, darling. Try a fresh pair.",
	"Two singles. The hotel charges extra for that. Try two more.",
	"They’ve decided to see other towels. Pick two more.",
	"Wrong pair. Keep looking. It’s the only peep show here with free refills."
]
const SPOTS := [
	Rect2(122, 4, 114, 72), Rect2(133, 66, 110, 70),
	Rect2(120, 137, 103, 73), Rect2(81, 153, 96, 110),
	Rect2(86, 264, 63, 45), Rect2(91, 302, 100, 64)
]
const TILE := Vector2(150,145)
const PINK := "url(#pink)"
const GILT := "url(#gold)"
const AQUA := "url(#aqua)"
const WINE := "#4b1648"

# Keep the artwork caption on the card itself. The companion reads the
# parent button’s accessible_label once, without duplicating 12 labels.
class Face:
	extends TextureRect

	var caption := ""
	var typeface: Font
	var letter_size: int
	var baseline: float
	var ink: Color

	func _draw() -> void:
		if not caption.is_empty():
			draw_string(typeface, Vector2(0,baseline), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, letter_size, ink)

class Hand:
	extends RefCounted

	var order: Array[int] = []
	var matched: Array[int] = []
	var lifted: Array[int] = []
	var turns := 0
	var peeking := false
	var used_peek := false
	var discovered := false

	func _init(seed_value := -1) -> void:
		var rng := RandomNumberGenerator.new()
		if seed_value < 0: rng.randomize()
		else: rng.seed = seed_value
		for i in 12:
			order.append(i % 6)
			var j := rng.randi_range(0, i)
			var swap := order[j]
			order[j] = order[i]
			order[i] = swap

	func face_up(index: int) -> bool:
		return peeking or index in lifted or order[index] in matched

	func can_peek() -> bool:
		return not used_peek and matched.size() < 6 and lifted.size() != 1

	func toggle_peek() -> bool:
		if peeking:
			peeking = false
		elif can_peek():
			lifted.clear()
			used_peek = true
			peeking = true
		else: return false
		return true

	func pick(index: int) -> bool:
		if peeking or index < 0 or index >= order.size() or order[index] in matched: return false
		# A miss stays legible until the next turn. No timer or reflex check.
		if lifted.size() == 2: lifted.clear()
		if index in lifted: return false
		lifted.append(index)
		if lifted.size() == 2:
			turns += 1
			if 5 in lifted and 8 in lifted: discovered = true
			if order[lifted[0]] == order[index]:
				matched.append(order[index])
				lifted.clear()
		return true

var hand := Hand.new()
var cards: Array[Button] = []
var pairs: int:
	get: return hand.matched.size()
var turns: int:
	get: return hand.turns

var _app: Control
var _host: String
var _player: String
var _feedback: Label
var _readout: Label
var _bird: TextureRect
var _peek: Button
var _pieces: Array[TextureRect] = []
var _backs: Array[Face] = []
var _card_tweens: Array[Tween] = []
var _peek_position := 0
var _departing := false
static var _art := {}

func setup(app: Control, player: Dictionary, host: Dictionary) -> void:
	_app = app
	_host = host.name
	_player = player.name
	size = Vector2(960,688)
	var title := _print("Strip Laundry", Rect2(2,0,480,52), 30, CREAM)
	title.add_theme_font_override("font", app.display_font)
	_readout = _print("", Rect2(494,1,462,50), 20, MINT)
	_readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_print("Flip two towels. Match pairs to strip the cast’s accessories off Pinky, our plastic flamingo.", Rect2(2,49,956,41), 20, GOLD)
	for i in hand.order.size(): _add_card(i)
	var booth := _picture(self, "stage", Rect2(654,96,306,382))
	booth.clip_contents = true
	_bird = _picture(booth, "bird", Rect2(Vector2.ZERO, booth.size))
	_bird.pivot_offset = Vector2(117,238)
	# The chain hangs underneath the bow. The other four layers are independent.
	_pieces.resize(ITEMS.size())
	for id in [0,1,3,2,4,5]:
		var spot: Rect2 = SPOTS[id]
		_pieces[id] = _picture(booth, ITEMS[id], spot)
	_peek = app._button(self, "", Rect2(654,490,306,61), _bonus, true)
	_peek.name = "Peek"
	_peek.add_theme_font_size_override("font_size", 19)
	_feedback = _print(_host + " hands you the hamper. “" + _player + ", that bird’s wearing half the floor show. Get her down to the bare plastic.”", Rect2(4,562,952,121), 22, CREAM)
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sync()
	cards[0].grab_focus()

func _print(copy: String, rect: Rect2, size_px: int, color: Color) -> Label:
	var line: Label = _app._label(self, copy, rect, size_px, color)
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return line

func _add_card(i: int) -> void:
	var button: Button = _app._button(self, "", Rect2(Vector2(162 * (i % 4), 96 + 155 * (i / 4)), TILE), _pick.bind(i))
	button.name = "Towel%02d" % (i + 1)
	cards.append(button)
	var back := Face.new()
	_set_picture(back, button, "back", Rect2(5,5,140,135))
	_backs.append(back)
	_card_tweens.append(null)

func _bonus() -> void:
	if _departing or not is_visible_in_tree(): return
	if pairs == ITEMS.size():
		_departing = true
		leave.emit()
		return
	if not hand.toggle_peek(): return
	if hand.peeking:
		_feedback.text = _host + " looks away. “Your one free peek. Memorize the numbers, then cover up.”"
		_peek.grab_focus()
	else:
		_feedback.text = "Back under the towels. Find a pair while the image is still indecently fresh."
	_sync()
	if not hand.peeking: _next_card(_peek_position)

func _next_card(start: int) -> void:
	for i in cards.size():
		var pick := (start + i) % cards.size()
		if not hand.face_up(pick):
			cards[pick].grab_focus()
			return

func _pick(index: int) -> void:
	if _departing or not is_visible_in_tree(): return
	var found := hand.discovered
	var previous := pairs
	if not hand.pick(index): return
	var id := hand.order[index]
	var gag := hand.discovered and not found
	_peek_position = (index + 1) % cards.size()
	if pairs > previous:
		_strip(id)
		_feedback.text = QUIPS[id]
		_app._cue("pickup")
	elif hand.lifted.size() == 2:
		_feedback.text = MISSES[(turns - pairs - 1) % MISSES.size()]
		_app._cue("refusal")
	else:
		_feedback.text = "Towel %02d hides the %s. Find its twin under another towel." % [index + 1, ITEMS[id].to_lower()]
		_app._cue("transition")
	if pairs == ITEMS.size():
		_feedback.text = "Six pairs in %d turns! “%s, you’ve stripped a flamingo.” Pinky takes a bow. The entire pool gives her a standing ovation." % [turns, _player]
	if gag:
		_feedback.text = "06 + 09    /    “Hand wash separately,” says the label. Somebody clearly missed the memo. " + ("Pinky’s bare!" if pairs == ITEMS.size() else "A pair!" if pairs > previous else "No match. Pick two more.")
		_app._cue("punchline")
	_sync()
	if pairs == ITEMS.size():
		_peek.grab_focus()
		_bow()
	else: _next_card(_peek_position)
	if gag: secret.emit()
	if pairs == ITEMS.size(): won.emit()

func _sync() -> void:
	_readout.text = "%d / 6   PAIRS      •      %02d   %s" % [pairs, turns, "TURN" if turns == 1 else "TURNS"]
	_peek.disabled = not hand.peeking and not hand.can_peek() and pairs < ITEMS.size()
	if pairs == ITEMS.size(): _peek.text = "Take a bow"
	elif hand.peeking: _peek.text = "Cover the towels"
	elif hand.used_peek: _peek.text = "Peek used"
	elif hand.lifted.size() == 1: _peek.text = "Finish this turn to peek"
	else: _peek.text = "Sneak a peek · once"
	for i in cards.size():
		var item := hand.order[i]
		var up := hand.face_up(i)
		var paired := item in hand.matched
		var name_tag := "%02d" % (i + 1)
		var desc := "Towel " + name_tag
		if up: desc = name_tag + " · " + ITEMS[item] + (" ✓" if paired else "")
		var button := cards[i]
		button.disabled = hand.peeking or paired or (hand.lifted.size() == 1 and i in hand.lifted)
		if button.get_meta("accessible_label", "") == desc: continue
		var initial := not button.has_meta("accessible_label")
		button.set_meta("accessible_label", desc)
		# Only the artwork flips. The real Button keeps a fixed hitbox and focus.
		if _card_tweens[i] and _card_tweens[i].is_valid(): _card_tweens[i].kill()
		_backs[i].scale = Vector2.ONE
		if _app.reduced_motion or initial:
			_paint_card(i, up, paired, desc, name_tag)
		else:
			var move := create_tween()
			_card_tweens[i] = move
			move.tween_property(_backs[i], "scale:x", 0.02, 0.065)
			move.tween_callback(_paint_card.bind(i, up, paired, desc, name_tag))
			move.tween_property(_backs[i], "scale:x", 1.0, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_app._refresh_companion()

func _paint_card(i: int, up: bool, paired: bool, desc: String, number: String) -> void:
	var back := _backs[i]
	back.texture = _texture("paired" if paired else "open" if up else "back")
	var icon := back.get_node_or_null("Prop") as TextureRect
	if up:
		if not icon:
			icon = _picture(back, ITEMS[hand.order[i]], Rect2(8,4,124,96))
			icon.name = "Prop"
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.visible = true
	elif icon: icon.visible = false
	back.caption = desc if up else number
	back.typeface = _app.font if up else _app.display_font
	back.letter_size = 15 if up else 38
	back.baseline = 119 if up else 81
	back.ink = MINT if paired else CREAM
	back.queue_redraw()

func _bow() -> void:
	if _app.reduced_motion: return
	# The torso bows at the hip while both legs stay planted.
	var motion := create_tween()
	motion.tween_interval(0.5)
	motion.tween_property(_bird, "rotation", 0.27, 0.32).set_trans(Tween.TRANS_SINE)
	motion.tween_property(_bird, "rotation", 0.0, 0.56).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

func _strip(id: int) -> void:
	var prop := _pieces[id]
	if _app.reduced_motion:
		prop.hide()
		return
	var tween := create_tween().set_parallel()
	tween.tween_property(prop, "position:y", -prop.size.y, 0.53).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(prop, "rotation", TAU, 0.53)
	tween.chain().tween_callback(prop.hide)

func _picture(parent: Control, id: String, rect: Rect2) -> TextureRect:
	var picture := TextureRect.new()
	_set_picture(picture, parent, id, rect)
	return picture

func _set_picture(picture: TextureRect, parent: Control, id: String, rect: Rect2) -> void:
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.texture = _texture(id)
	picture.position = rect.position
	picture.size = rect.size
	picture.pivot_offset = rect.size / 2
	parent.add_child(picture)

static func _texture(id: String) -> Texture2D:
	if _art.has(id): return _art[id]
	var box := Vector2(140,135)
	var content: String
	if id in ["stage", "bird"]:
		box = Vector2(306,382)
		content = _booth() if id == "stage" else _torso()
	elif id in ITEMS:
		box = SPOTS[ITEMS.find(id)].size
		content = _costume(id)
	else:
		content = _towel(id)
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">' % [box.x,box.y,box.x,box.y]
	svg += '<defs>' + Art.gradient("pink","#ffb196","#ff387e","#b31767") + Art.gradient("gold","#fffbb1","#ffc643","#bd4925") + Art.gradient("aqua","#bafffb","#11d9cf","#1566b8") + Art.gradient("night","#844894","#352963","#24193e") + Art.gradient("sky","#793c98","#fa728e","#ffca64") + Art.gradient("deck","#60fbe8","#238ad2","#52489f") + '</defs>'
	var img := Image.new()
	if img.load_svg_from_string(svg + content + "</svg>", 2.0) != OK:
		push_error("Missing laundry illustration " + id)
		return null
	img.fix_alpha_edges()
	img.generate_mipmaps()
	_art[id] = ImageTexture.create_from_image(img)
	return _art[id]

static func _towel(id: String) -> String:
	var result := Art.path("M11 2H129Q138 2 138 12V123Q138 133 129 133H11Q2 133 2 123V12Q2 2 11 2Z", "url(#night)" if id == "back" else "#173f50" if id == "paired" else "#65205c", 2, "#6bfada" if id == "paired" else "#d87599")
	if id == "back":
		for side in ["", ' transform="translate(140 135) rotate(180)"']:
			result += "<g" + side + ">"
			result += Art.path("M3 17H137V27H3Z", PINK)
			result += Art.line("M4 13H136M4 32H136", "#ffcc7b", 2)
			result += Art.line("M8 22L15 27 23 17 31 27 39 17 47 27 55 17 63 27 71 17 79 27 87 17 95 27 103 17 111 27 119 17 127 27 133 22", "#ffb19c", 1.5)
			result += Art.line("M25 66H15L10 55M25 70H15L10 81", "#d98498", 2)
			result += Art.shine(18,68)
			result += "</g>"
		result += Art.path("M70 35L97 42 113 68 97 94 70 101 43 94 27 68 43 42Z", "#372254", 2, "#fbaa8d")
	else:
		result += Art.line("M8 99H132", "#69ffd8" if id == "paired" else "#ffc075", 1.8)
		result += Art.dot(70,87,38,7,"#291838")
		for x in [18,122]:
			result += Art.shine(x,20 if x == 18 else 72)
	return result

static func _booth() -> String:
	# Floor show on the diving board, with a backdrop cut like a motel postcard.
	var art := Art.path("M14 2H292Q304 2 304 15V367Q304 380 292 380H14Q2 380 2 367V15Q2 2 14 2Z", "url(#sky)", 3,"#ffba63")
	art += Art.dot(88,165,69,69,"#ffe698")
	for i in 4:
		art += Art.line("M9 %dH165" % (149+i*14),"#fb9694", 3+i)
	art += Art.path("M4 224V184H19V151H36V163H44V202H51V191H76V212H182V195H225V181H251V163H266V187H281V139H302V227Z","#9b417d")
	art += Art.path("M4 222H302V362Q302 378 288 378H18Q4 378 4 365Z","url(#deck)")
	art += Art.line("M5 222H301M8 237H111M231 247H283M29 291H91M213 308H278M170 341H299M9 356H37", "#caffe5",3)
	for x in [0,306]:
		art += '<g transform="translate(%d %d) scale(%d 1)">' % [x, 0 if x == 0 else 48, 1 if x == 0 else -1]
		art += Art.path("M6 219Q6 132 31 75Q18 147 17 219Z", "#53245a")
		art += Art.path("M29 82Q10 64 5 74L6 59Q14 58 23 64Q8 52 19 15Q40 36 32 66Q52 18 91 36Q57 37 39 71Q61 55 92 81Q54 66 41 81Q67 86 55 122Q47 93 29 82", "#502057")
		art += "</g>"
	art += Art.dot(146,352,111,16,"#382a73")
	art += Art.dot(146,350,110,12,"#7866c7", 2.8)
	# The curled rear leg and its rubber seam.
	art += Art.line("M154 229L164 260Q166 268 176 266L217 250 227 266", WINE,15)
	art += Art.line("M154 229L164 260Q166 268 176 266L217 250 227 266", "#ff755c",8)
	art += Art.line("M116 234L117 333Q118 349 130 347L150 343",WINE,19)
	art += Art.line("M116 234L117 333Q118 349 130 347L150 343","#ff805a",11)
	art += Art.path("M115 333Q148 321 173 338Q186 353 171 354H121Q104 354 115 333Z",PINK,4)
	for p in [Vector2i(102,43), Vector2i(65,109), Vector2i(264,40), Vector2i(248,187), Vector2i(53,287), Vector2i(234,304)]:
		art += Art.shine(p.x, p.y)
	return art

static func _torso() -> String:
	var art := Art.path("M154 113C114 113 132 153 161 164L145 182C99 168 74 195 42 152Q39 193 57 209C54 263 180 283 203 218Q218 176 180 142Q173 133 177 128C208 151 239 130 233 95C233 38 153 43 154 113Z",PINK,4.5)
	art += Art.path("M158 215C155 181 117 192 79 190Q73 222 112 231Q99 234 90 229Q119 259 158 215Z","#ff9e9c",3.5,WINE)
	art += Art.line("M158 82Q173 51 206 67M143 120Q140 138 153 144M190 185Q203 208 183 225M86 199Q126 200 137 215","#ffd5b9",5)
	art += Art.path("M226 91Q279 89 259 146Q245 121 218 120Z", GILT,4)
	art += Art.path("M248 100Q273 94 259 146Q253 134 240 129Z",Art.INK)
	art += Art.line("M229 107L251 113","#a74642",2)
	art += Art.dot(202,94,14,19,"#fff5e5",3)
	art += Art.dot(206,96,7,11,Art.INK)
	art += Art.dot(209,92,2.5,3,"white")
	art += Art.line("M184 70Q200 65 210 74M212 83L221 74M216 88L226 85", Art.INK,3)
	art += Art.dot(184,116,13,6,"#e73979")
	art += Art.line("M72 223Q132 289 193 225","#c82470",2.8)
	art += Art.dot(76,215,8,8,"#dc4579",1.6)
	art += Art.dot(76,215,4,4,"#f6a2b4",1.5)
	return art

static func _costume(id: String) -> String:
	var art := ""
	match id:
		"Tiara":
			art = Art.path("M7 25L37 37 55 7 75 37 106 21 95 63Q56 53 17 68Z",GILT,4)
			art += Art.line("M19 57Q48 45 97 54", "#fff8b0",4)
			art += Art.path("M56 23L68 37 57 53 45 38Z", AQUA,3)
			art += Art.line("M56 29L50 37","#edffff",3)
			for p in [Vector2i(8,24),Vector2i(55,8),Vector2i(105,21),Vector2i(29,46),Vector2i(86,43)]:
				art += Art.dot(p.x,p.y,6,6,PINK,2.5)
				art += Art.dot(p.x-1,p.y-2,2,2,"#fffeb6")
		"Shades":
			art = Art.line("M5 29L105 24", Art.INK,11)
			art += Art.line("M5 29L105 24", "#ffe673",5)
			for x in [30,80]:
				art += '<g transform="translate(%d 28)">' % x
				art += Art.path("M0 24C-46 -7 -17 -35 0 -14C19 -41 40 -3 0 24Z", WINE,10)
				art += Art.path("M0 24C-46 -7 -17 -35 0 -14C19 -41 40 -3 0 24Z", "url(#night)",5.7,"#ffcd45")
				art += Art.line("M-13 2L-2 -9M-8 9L12 -11", "#7ffff4",3)
				art += Art.shine(11,-12) + "</g>"
		"Bow tie":
			art = Art.path("M45 29Q-10 -20 8 35Q-6 95 46 48L57 48Q116 97 96 36Q110 -20 57 29Z",AQUA,4)
			art += Art.line("M18 26L41 36 18 48M83 26L62 36 82 47", "#176999",3)
			art += Art.path("M40 31Q53 20 63 30L62 48Q52 53 42 47Z", GILT,3)
			art += Art.line("M18 15L32 22M73 22L87 15","#e6fff7",4)
		"Medallion":
			for i in 14:
				var x := 10 + i * 6
				var y := int(7 + 61 * sin(PI * i / 13))
				art += Art.dot(x,y,7,6,GILT,2.8)
			art += Art.dot(49,78,29,29,GILT,4)
			art += Art.dot(49,78,22,22,WINE,2)
			art += Art.path("M49 60L54 72 68 72 57 81 61 94 49 86 37 94 41 81 30 72 44 72Z", GILT)
			art += Art.shine(67,59)
		"Garter":
			art = Art.path("M6 11Q10 1 16 7Q24 0 31 6Q38 0 45 7Q57 2 58 12L58 31Q54 42 46 36Q39 43 31 36Q24 43 17 36Q6 41 6 31Z", "#fff4e1",2)
			art += Art.path("M5 11Q21 15 58 11V31Q30 35 5 31Z",PINK,2)
			art += Art.path("M34 19Q57 -1 50 22Q56 43 33 26Q11 45 17 23Q10 0 34 19Z",WINE,1.5)
			art += Art.dot(34,22,6,6,GILT,1.8)
		"Platform":
			art = Art.path("M10 15L31 9Q47 39 65 23Q98 27 96 49Q83 64 48 58L24 39 21 60H12Q18 39 6 32Z",GILT,3.5)
			art += Art.path("M9 5L31 4Q46 37 64 21Q91 20 96 41Q60 53 42 39L9 22Z", PINK,3)
			art += Art.line("M25 8Q49 46 67 28L77 31", "#ffd8b5",3)
			art += Art.shine(85,32) + Art.shine(13,13)
	return art
