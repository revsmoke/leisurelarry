extends Control
## Post-credits level. The room behind it remains available on exit. Each
## page owns its input callbacks so an old click cannot act on the next one.
const Club = preload("res://scripts/sunrise.gd")
const Deck = preload("res://scripts/sunrise_deck.gd")
const Tables := [preload("res://scripts/sunrise_limbo.gd"),preload("res://scripts/sunrise_laundry.gd"),preload("res://scripts/sunrise_dive.gd")]
const Actor = preload("res://scripts/actor.gd")
const Art = preload("res://scripts/cast_art.gd")
const Pool = preload("res://assets/backgrounds/neon-wrap.png")
const MINT := Color("65ffe5")
const GOLD := Color("ffd573")
const CREAM := Color("fff0d9")
const ROSE := Color("ff8fb0")
const INK := Color("100d24")
const ROLES := ["Strip Limbo","Strip Laundry","Strip High Dive","Pool phone","Double lounger"]

var club := Club.new()
var floor_scene: Deck
var table: Control
var page := ""
var selected := 0
var actions := {}
var _app: Control
var _revision := 0
var _score: Label
var _context: Label
var _talk: Button
var _number: Label
var _dialed := ""

func setup(app: Control) -> void:
	_app = app
	size = Vector2(960,789)
	club.setup(app.game)
	_deck()

func _begin(id: String) -> void:
	_revision += 1
	_app._clear(self)
	actions.clear()
	table = null
	floor_scene = null
	page = id
	_score = null
	_app._cue("transition")

func _ready_page(focus := "") -> void:
	var on_deck := page == "deck"
	_app._panel(self,Rect2(0,703,960,2),Color("534367"),Color.TRANSPARENT,0)
	_button("back","Back to finale" if on_deck else "Back to deck",Rect2(0,723,209,54),dismiss)
	_score = _copy("",Rect2(215,722,528,54),17,GOLD,true)
	_refresh_score()
	if page == "table":
		_copy("Phone   " + club.extension(),Rect2(752,723,208,54),20,MINT,true).name = "PhoneProgress"
	elif page == "score":
		_button("credits","Back to finale",Rect2(752,723,208,54),_app._ending)
	else:
		_button("score","Souvenirs & hints",Rect2(752,723,208,54),_scorecard)
	if actions.has(focus): actions[focus].grab_focus()
	_app._refresh_companion()

func _refresh_score() -> void:
	if _score:
		_score.text = "%d / 50    EXTRA CREDIT      •      %d / 3    WINS      •      %d / 4    SECRETS" % [club.points(),club.wins(),club.secrets()]
	_app._refresh_companion()

func _copy(words: String, rect: Rect2, pts := 22, color := CREAM, center := false) -> Label:
	var label: Label = _app._label(self,_app.game.present(words),rect,pts,color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if pts > 24: label.add_theme_font_override("font",_app.display_font)
	if center: label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label

func _button(id: String, words: String, rect: Rect2, action: Callable, primary := false) -> Button:
	var b: Button = _app._button(self,_app.game.present(words),rect,_press.bind(action,_revision),primary)
	b.name = id
	b.add_theme_font_size_override("font_size",19)
	actions[id] = b
	return b

func _press(action: Callable, revision: int) -> void:
	if revision == _revision and is_visible_in_tree(): action.call()

func dismiss() -> void:
	if not is_visible_in_tree(): return
	if page == "deck": _app._ending()
	else: _deck()

func drive(event: InputEvent) -> bool:
	return page == "deck" and is_instance_valid(floor_scene) and floor_scene.drive(event)

func _deck() -> void:
	_begin("deck")
	floor_scene = Deck.new()
	add_child(floor_scene)
	floor_scene.setup(_app,club.cast,selected)
	floor_scene.approached.connect(_talk_to)
	floor_scene.nearest_changed.connect(_select_guest)
	_context = _copy("",Rect2(0,450,630,53),24,GOLD)
	_talk = _button("talk","Talk",Rect2(658,450,302,53),_talk_to_nearest,true)
	_copy("Walk with WASD or the left stick. Click a guest or select a name to talk.",Rect2(0,506,960,45),20)
	for i in 3:
		var title: String = ("✓  " if club.got(Club.GAMES[i]) else "") + Club.TITLES[i]
		_button(Club.GAMES[i],title,Rect2(324*i,563,312,54),_play.bind(i))
	if club.got("hotline"):
		_button("phone","Replay the trophy show",Rect2(0,629,473,55),_encore,club.points()==50)
	else:
		_button("phone","Pool phone  ·  "+club.extension(),Rect2(0,629,473,55),_talk_to.bind(3),club.wins()==3)
	_button("date","A moment with {finale}",Rect2(486,629,474,55),_talk_to.bind(4))
	_select_guest(selected)
	_ready_page()
	floor_scene.labels[selected].grab_focus()

func _select_guest(which: int) -> void:
	selected = which
	var name_text: String = club.cast[which].name
	_context.text = name_text + "    /    " + ROLES[which]
	_talk.text = "Talk to " + name_text
	_app._refresh_companion()

func _talk_to_nearest() -> void: _talk_to(selected)

func _vignette(index: int) -> void:
	var bg := TextureRect.new()
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.texture = Pool
	bg.size = Vector2(960,348)
	bg.clip_contents = true
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)
	for i in 2:
		var info: Dictionary = club.cast[index] if i else _app.game.actor_profile("player")
		var a := Actor.new()
		a.role = info.role
		a.gender = info.gender
		a.skin = Color(info.get("skin","dca483"))
		a.set_meta("hotspot_id",info.get("id","player"))
		a.is_larry = info.role == "larry"
		a.facing_left = i == 1
		a.position = Vector2(335+i*290,331)
		a.scale = Vector2.ONE * 1.64
		a.set_reduced_motion(_app.reduced_motion)
		bg.add_child(a)
		if i: a.interact_react("talk")
		else: a.hover_react()
		if not _app.reduced_motion:
			var mark := a.position.x
			a.position.x += 150 if i else -150
			a.create_tween().tween_property(a,"position:x",mark,0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _talk_to(index: int) -> void:
	if index < 0 or index >= club.cast.size() or not is_visible_in_tree(): return
	selected = index
	_begin("guest")
	_vignette(index)
	_copy(club.cast[index].name + "    /    " + ROLES[index],Rect2(0,356,960,52),29,GOLD)
	_copy(club.pitch(index),Rect2(0,413,960,122),23)
	if index < 3:
		_button("play",("Replay " if club.got(Club.GAMES[index]) else "Play ") + Club.TITLES[index],Rect2(0,550,464,62),_play.bind(index),true)
	elif index == 3:
		_button("dial","Dial the pool phone",Rect2(0,550,464,62),_phone,true)
	else:
		_button("breakfast","How about breakfast?",Rect2(0,550,464,62),_date.bind(false),true)
	_button("gossip","What happened last night?",Rect2(482,550,478,62),_gossip)
	if index == 4:
		_button("invite","Ask about sharing that lounger",Rect2(0,625,960,58),_date.bind(true))
	else:
		_button("rumor","Any dirty little secrets?",Rect2(0,625,960,58),_gossip.bind(true))
	_ready_page(["play","play","play","dial","breakfast"][index])

func _gossip(rumor := false) -> void:
	_begin("gossip")
	_vignette(selected)
	_copy(club.cast[selected].name + ("   /   Strictly off the record" if rumor else "   /   Last night"),Rect2(0,363,960,58),28,GOLD)
	_copy("“" + (Club.HINTS[selected] if rumor else club.greeting(selected)) + "”",Rect2(0,435,960,120),24)
	_button("more","Keep talking",Rect2(0,602,468,69),_talk_to.bind(selected),true)
	_button("next","Talk to " + club.cast[(selected+1)%5].name,Rect2(482,602,478,69),_talk_to.bind((selected+1)%5))
	_ready_page("more")

func _date(invite: bool) -> void:
	_begin("date")
	_vignette(4)
	_copy("{finale}    /    " + ("A standing offer" if invite else "The morning menu"),Rect2(0,366,960,54),28,GOLD)
	if invite:
		_copy("“I’d love to kiss you again, {player}. Your call. We could always just split a Danish and watch the lifeguard try to fold a fitted sheet.”",Rect2(0,421,960,123),23)
		_button("coffee","Just the Danish",Rect2(0,553,465,62),_date.bind(false))
		_button("kiss","Yes, I’d love a kiss",Rect2(483,553,477,62),_kiss)
		_ready_page("coffee")
	else:
		_copy("“The chef’s special is eggs over easy, served on a bed of lies.” {player} orders a Danish. {finale} gets the coffee. The lifeguard is still inside the sheet.",Rect2(0,428,960,136),23)
		_button("more","Sit with {finale}",Rect2(0,600,960,62),_talk_to.bind(4),true)
		_ready_page("more")

func _kiss() -> void:
	_begin("kiss")
	_vignette(4)
	var stage := get_child(0)
	for person in stage.get_children():
		var mark := 480.0 + (68 if person.facing_left else -68)
		if _app.reduced_motion: person.position.x = mark
		else: person.create_tween().tween_property(person,"position:x",mark,0.65).set_delay(0.46)
	var heart := _copy("♥",Rect2(366,0,228,76),46,ROSE,true)
	heart.add_theme_constant_override("outline_size",5)
	heart.add_theme_color_override("font_outline_color",INK)
	if not _app.reduced_motion:
		heart.modulate.a = 0
		heart.create_tween().tween_property(heart,"modulate:a",1,0.2).set_delay(1.08)
	_copy("Four lips, one lounger",Rect2(0,366,960,54),28,GOLD)
	_copy("One long kiss. One very short squeak. The lounger folds you into a sandwich. “Sunday,” says {finale}, “we’re doing this on something with a warranty.”",Rect2(0,428,960,136),23)
	_button("more","Untangle yourselves",Rect2(0,600,960,62),_deck,true)
	_ready_page("more")

func _play(index: int) -> void:
	if index < 0 or index >= Tables.size(): return
	selected = index
	_begin("table")
	table = Tables[index].new()
	add_child(table)
	table.connect("won",_award.bind(Club.GAMES[index],_revision),CONNECT_ONE_SHOT)
	table.connect("secret",_award.bind(Club.SECRETS[index],_revision),CONNECT_ONE_SHOT)
	table.connect("leave",_press.bind(_deck,_revision),CONNECT_ONE_SHOT)
	table.setup(_app,_app.game.actor_profile("player"),club.cast[index])
	_ready_page()

func _award(id: String, revision: int) -> void:
	if revision != _revision or not is_visible_in_tree(): return
	var note := club.record(id)
	if note.is_empty(): return
	_app._say("SUNRISE SWIM CLUB",note)
	_app._autosave()
	_refresh_score()
	if page == "table":
		if id in Club.GAMES:
			get_node("PhoneProgress").text = "Phone   " + club.extension()
			_score.text = "WIN   +10     •     PHONE   " + club.extension() + "     •     %d / 50" % club.points()
		else:
			_score.text = "SECRET   +5     •     " + Club.GAGS[Club.SECRETS.find(id)] + "     •     %d / 50" % club.points()
		if club.points()==50:
			_score.text = "PERFECT 50!     •     Replay the trophy show on deck."

func _scorecard() -> void:
	_begin("score")
	_copy("The morning report",Rect2(0,0,630,62),33,GOLD)
	_copy("POOL PHONE    " + club.extension(),Rect2(638,0,322,62),21,MINT,true)
	_copy("Each win earns 10 points. Each secret earns 5. Replays are just for kicks.",Rect2(0,67,960,49),21)
	for i in 3:
		var x := i*324
		var earned := club.got(Club.GAMES[i])
		_app._panel(self,Rect2(x,128,312,112),Color("312145"),GOLD if earned else Color("604567"),14)
		_copy(Club.TITLES[i],Rect2(x,137,312,42),21,GOLD if earned else CREAM,true)
		_copy("Won   /   Digit " + club.code[i] if earned else "Still to play",Rect2(x,180,312,41),19,MINT if earned else ROSE,true)
	for i in 4:
		var y := 263+104*i
		var won := club.got(Club.SECRETS[i])
		_copy(("✓   "+ Club.GAGS[i]) if won else "SECRET    /    0"+str(i+1),Rect2(0,y,960,38),19,GOLD if won else ROSE)
		_copy(Club.NOTES[Club.SECRETS[i]] if won else Club.HINTS[i],Rect2(0,y+39,960,55),20)
	_ready_page("back")

func _phone() -> void:
	_begin("phone")
	_dialed = ""
	_copy("For a good time, call…",Rect2(0,16,960,68),34,GOLD,true)
	var hint := "Enter all three digits, then press Call." if club.wins()==3 else "Win each strip game to reveal its digit."
	_copy("The extension is " + club.extension() + ". " + hint,Rect2(0,94,960,63),22,CREAM,true)
	_number = _copy("Waiting for a little action…",Rect2(0,164,960,74),27,MINT,true)
	_handset()
	_app._panel(self,Rect2(165,250,630,412),Color("9b2858"),Color("f7ad79"),36)
	for i in 9:
		var digit := str(i+1)
		_button("key"+digit,digit,Rect2(212+(i%3)*185,281+(i/3)*87,166,72),_dial.bind(digit))
	_button("clear","Clear",Rect2(212,551,166,75),_clear_number)
	_button("call","Call",Rect2(397,551,351,75),_call,true)
	_ready_page("key1")

func _handset() -> void:
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="960" height="446"><defs>'
	svg += Art.gradient("r","#ffb9a4","#ff3375","#8a114b") + "</defs>"
	var cord := "M79 323Q76 374 143 383"
	for x in range(143,823,20):
		cord += "c34 -38 30 45 0 0l20 0"
	svg += Art.line(cord,"#ff6597",5) + Art.line("M823 383Q914 397 910 300","#ff6597",5)
	svg += Art.path("M109 39Q19 10 19 195T109 351L109 274C55 259 55 119 109 118Z","url(#r)",6)
	svg += Art.line("M33 209Q25 89 74 63","#ffcebf",7)
	for y in [31,262]:
		svg += '<g transform="translate(94,%d)">' % y
		svg += Art.path("M0 19Q5 -5 41 4V94Q5 100 0 76Z","url(#r)",5)
		svg += Art.line("M16 19L27 16","#ffdfc9",6) + "</g>"
	svg += Art.path("M867 288C765 201 833 167 867 207C901 167 969 201 867 288Z","url(#r)",6)
	svg += Art.line("M832 222Q835 206 846 212","#ffdfc9",7)
	for p in [Vector2i(898,61),Vector2i(840,121),Vector2i(922,156),Vector2i(119,179)]:
		svg += Art.shine(p.x,p.y)
	var img := Image.new()
	if img.load_svg_from_string(svg+"</svg>",1.5) != OK: return
	img.generate_mipmaps()
	var receiver := TextureRect.new()
	receiver.mouse_filter = Control.MOUSE_FILTER_IGNORE
	receiver.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	receiver.texture = ImageTexture.create_from_image(img)
	receiver.size = Vector2(960,446)
	receiver.position.y = 244
	add_child(receiver)

func _clear_number() -> void:
	_dialed = ""
	_number.text = "Ready when you are."
	_app._refresh_companion()

func _dial(digit: String) -> void:
	if _dialed.length() >= 3: _dialed = ""
	_dialed += digit
	_number.text = "DIALING     " + _dialed
	_app.sound_effects.play_prop("bell" if int(digit)%2 else "pass")
	_app._refresh_companion()

func _call() -> void:
	if club.wins() == 3 and _dialed == club.code:
		_award("hotline",_revision)
		_encore()
		return
	if club.wins() != 3:
		_number.text = "The operator needs three wins. Try the strip games."
	elif _dialed.length() != 3:
		_number.text = "“I need three digits, honey. It’s a local call.”"
	else:
		_number.text = "“Wrong extension. This is the premature checkout desk.”"
	_dialed = ""
	_app._cue("refusal")
	_app._refresh_companion()

func _encore() -> void:
	if not club.got("hotline"): return
	_begin("encore")
	floor_scene = Deck.new()
	add_child(floor_scene)
	floor_scene.setup(_app,club.cast,-1,true,club.points()==50)
	_app._cue("swim_club")
	var title := "The Golden G-String" if club.points()<50 else "Perfect 50   /   The Crown Jewels"
	_copy(title,Rect2(0,446,960,59),29,GOLD,true)
	var text := "“Dial-a-Moan. What’s your complaint?” “I didn’t get a trophy!” The jets erupt. {finale} pins the Golden G-String on {player}. It fits like a medal. Almost."
	if club.points()==50:
		text = "“Dial-a-Moan. You’ve reached the climax of our rewards program.” The jets salute you. {finale} crowns {player} with the only trophy in town that rides up."
	_copy(text,Rect2(0,505,960,122),22,CREAM,true)
	_button("dance","Another lap around the deck",Rect2(0,637,960,54),_deck,true)
	_ready_page("dance")
