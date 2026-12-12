extends Control

const SoundEffects = preload("res://scripts/sound_effects.gd")
const GameState = preload("res://scripts/game_state.gd")
const PlayerProfile = preload("res://scripts/player_profile.gd")
const DressingRoom = preload("res://scripts/dressing_room.gd")
const Actor = preload("res://scripts/actor.gd")
const WorldEffects = preload("res://scripts/world_effects.gd")
const QABridge = preload("res://scripts/qa_bridge.gd")
const TravelCutscene = preload("res://scripts/travel_cutscene.gd")
const EncounterCutscene = preload("res://scripts/encounter_cutscene.gd")
const HotspotLayout = preload("res://scripts/hotspot_layout.gd")
const CasinoPanel = preload("res://scripts/casino_panel.gd")
const PartyPanel = preload("res://scripts/party_panel.gd")
const MidnightPanel = preload("res://scripts/midnight_panel.gd")
const SunrisePanel = preload("res://scripts/sunrise_panel.gd")
const WrapParty = preload("res://scripts/wrap_party.gd")
const INK := Color("0d0a20")
const PANEL := Color("211b39")
const EDGE := Color("493d62")
const CREAM := Color("fff1dd")
const MUTED := Color("c2b9d9")
const MINT := Color("53f3df")
const PINK := Color("ff76aa")
var game = GameState.new()
var canvas: Control
var scene_area: Control
var background: TextureRect
var front_door: Control
var marquee: Control
var pending_item_scroll := ""
var hotspots: Control
var actors: Control
var world_effects: Control
var larry: Control
var room_title: Label
var room_subtitle: Label
var status: Label
var objective_text: Label
var objective_scroll: ScrollContainer
var dialogue: RichTextLabel
var speaker: Label
var inventory_box: VBoxContainer
var exit_box: HFlowContainer
var hover_label: Label
var score_label: Label
var money_label: Label
var selected_label: Label
var music_button: Button
var parser: LineEdit
var modal: Control
var verbs: Dictionary = {}
var font: Font
var display_font: Font
var verb := "look"
var selected_item := ""
var current_render_room := ""
var current_background_path := ""
var show_hotspots := true
var music: AudioStreamPlayer
var music_on := true
var walk_tween: Tween
var last_message := ""
var ending_shown := false
var casino_panel: Control
var party_panel: Control
var midnight_panel: MidnightPanel
var sunrise_panel: SunrisePanel
var qa_mode := false
var qa_bridge: Node
var inventory_scroll: ScrollContainer
var dialogue_choice_buttons: Dictionary = {}
var transcript: Array[String] = []
var inventory_snapshot: Array = []
var tidy_pockets := false
var reduced_motion := false
var effects_on := true
var music_volume := 0.5
var effects_volume := 0.5
var sound_effects: Node
var web_companion: Node
var selection_cancel: Button
var arrival_label: Label
var wide_rects: Dictionary = {}
var small_rects: Dictionary = {}
var stage_lights: Control
var hint_stage := 0
var hint_objective := ""
var settings_button: Button
var travel_cutscene: Control
var animate_travel_in_tests := false
var travel_result := ""
var travel_speaker := "THE NARRATOR"
var travel_variants: Dictionary = {}
var encounter_cutscene: Control
var encounter_result := ""
var logo_label: Label
var finale_replay_button: Button
var hotspot_layout_queued := false
var setup_open := false
var setup_can_cancel := false
var setup_return_to_resume := false
var resume_pending := false
var age_pending := false
var notice_seen := false
var console_input: Node
var pockets_open := false
var pocket_drawer: Control
var pockets_button: Button

func _input(event: InputEvent) -> void:
	if is_instance_valid(sunrise_panel) and not qa_mode and sunrise_panel.drive(event):
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(console_input):
		console_input.handle(event)

func _set_pockets(open: bool) -> void:
	if pockets_open and not open: _hotspot_exit()
	pockets_open = open
	if is_instance_valid(pocket_drawer):
		pocket_drawer.visible = open
		if open and not pending_item_scroll.is_empty():
			_scroll_to_item(pending_item_scroll)
	_refresh_companion()

var draft_character := "larry"
var draft_finale := "eve"
var draft_orientation := "bisexual"

func _qa_enabled() -> bool:
	return QABridge.runtime_allowed()

func _ready() -> void:
	qa_mode = _qa_enabled()
	var body_font := FontVariation.new()
	body_font.base_font = load("res://assets/fonts/Outfit.ttf")
	body_font.fallbacks = [load("res://assets/fonts/NotoSansSymbols2.ttf")]
	body_font.variation_opentype = {2003265652: 450.0}
	font = body_font
	var heading_font := FontVariation.new()
	heading_font.base_font = load("res://assets/fonts/SpaceGrotesk.ttf")
	heading_font.variation_opentype = {2003265652: 650.0}
	display_font = heading_font
	game.new_game()
	game.interaction_started.connect(_animate_npc)
	_load_preferences()
	_build_ui()
	console_input = preload("res://scripts/console_input.gd").new()
	add_child(console_input)
	console_input.setup(self)
	resized.connect(_fit)
	_fit()
	_render()
	_say("THE NARRATOR", "Lost Wages, 1987. Eighty bucks. One polyester suit. One mission: get laid. Your fly has higher ambitions than your bank balance.")
	_start_music()
	sound_effects = SoundEffects.new()
	add_child(sound_effects)
	sound_effects.set_enabled(effects_on and not qa_mode and DisplayServer.get_name() != "headless" and not _silent_capture())
	sound_effects.set_volume(effects_volume)
	if OS.has_feature("web") and not qa_mode:
		web_companion = load("res://scripts/web_companion.gd").new()
		add_child(web_companion)
		web_companion.start(self)
	if qa_mode:
		qa_bridge = QABridge.new()
		add_child(qa_bridge)
		qa_bridge.start.call_deferred(self)
	else:
		_automation.call_deferred()
	if DisplayServer.get_name() != "headless" and not ("--capture-all" in OS.get_cmdline_user_args() or "--smoke-ui" in OS.get_cmdline_user_args()):
		_open_evening()

func _open_evening() -> void:
	if not qa_mode and not notice_seen:
		_title_screen(true)
	elif not qa_mode and FileAccess.file_exists("user://autosave.json"):
		_resume_prompt()
	else:
		_character_setup(false)

func _acknowledge() -> void:
	if not age_pending: return
	notice_seen = true
	age_pending = false
	_save_preferences()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(() => { try { window.localStorage.setItem('last-call.notice','1') } catch (_) {} })()", true)
	_close_modal()
	_open_evening()

func _title_screen(advisory: bool) -> void:
	_close_modal()
	modal = Control.new()
	modal.size = canvas.size
	canvas.add_child(modal)
	var cover := ColorRect.new()
	cover.color = INK
	cover.size = canvas.size
	modal.add_child(cover)
	var face := Control.new()
	face.size = Vector2(1440,960)
	modal.add_child(face)
	var poster := TextureRect.new()
	poster.texture = load("res://assets/night_drive.png")
	poster.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	poster.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	poster.size = face.size
	face.add_child(poster)
	_fade(face, Rect2(0,0,885,960), Color("090821fa"), Color("09082100"), true)
	_fade(face, Rect2(0,675,1440,285), Color("09082100"), INK, false)
	age_pending = advisory
	resume_pending = not advisory
	var title := _label(face, "LAST CALL", Rect2(75,197,800,165), 124)
	title.add_theme_font_override("font", display_font)
	title.rotation_degrees = -5
	title.add_theme_color_override("font_shadow_color", Color("d71c72"))
	title.add_theme_constant_override("shadow_offset_y", 7)
	title.add_theme_constant_override("shadow_outline_size", 3)
	var town := _label(face, "IN LOST WAGES", Rect2(90,338,750,108), 72, MINT)
	town.rotation_degrees = -5
	town.add_theme_font_override("font", display_font)
	town.add_theme_constant_override("outline_size", 8)
	town.add_theme_color_override("font_outline_color", Color("103453"))
	_label(face,"L E I S U R E   S U I T    /    1 9 8 7",Rect2(86,132,670,49),24,PINK).rotation_degrees = -5
	if advisory:
		var card := _panel(face, Rect2(82,499,568,305), Color("140f2cec"), Color("c25a8e"),22)
		_label(card, "18+   Adults only", Rect2(34,24,500,62),40,PINK)
		var note := _label(card, "This game contains sexual humor, suggestive scenes and simulated gambling.", Rect2(34,94,506,91),25)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_button(card, "Got it   ·   Continue", Rect2(34,207,500,65), _acknowledge, true).grab_focus()
	else:
		_label(face,"Your evening is still here.",Rect2(90,498,650,60),32)
		_button(face,"Continue evening",Rect2(90,589,455,68),_restore_autosave,true).grab_focus()
		_button(face,"Start a new evening",Rect2(90,676,455,68),_character_setup.bind(true,false,true))
	_fit()
	_refresh_companion()

func _fade(parent: Control, rect: Rect2, a: Color, b: Color, horizontal: bool) -> void:
	var ramp := GradientTexture2D.new()
	ramp.gradient = Gradient.new()
	ramp.gradient.colors = PackedColorArray([a,b])
	ramp.fill_to = Vector2.RIGHT if horizontal else Vector2.DOWN
	var paint := TextureRect.new()
	paint.texture = ramp
	paint.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paint.position = rect.position
	paint.size = rect.size
	paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(paint)

func _layout(node: Control, compact: Rect2) -> void:
	wide_rects[node] = node.get_rect()
	small_rects[node] = compact
	if node is Button: node.custom_minimum_size = Vector2.ZERO

func _fit() -> void:
	var compact := size.x < 1100 and size.y / maxf(size.x, 1) > 0.85
	var design := Vector2(1120, 1030) if compact else Vector2(1440, 960)
	canvas.size = design
	var layout := small_rects if compact else wide_rects
	for node in layout:
		node.position = layout[node].position
		node.size = layout[node].size
	scene_area.scale = Vector2.ONE * design.x / 1140.0
	dialogue.add_theme_font_size_override("normal_font_size", 25 if compact else 20)
	status.visible = not finale_replay_button.visible and not compact
	music_button.visible = compact or not finale_replay_button.visible
	var ratio := minf(size.x / design.x, size.y / design.y)
	canvas.scale = Vector2.ONE * ratio
	canvas.position = (size - design * ratio) / 2.0
	if is_instance_valid(modal):
		modal.size = design
		modal.get_child(0).size = design
		var panel: Control = modal.get_child(1)
		var factor := minf(1,design.x / panel.size.x)
		panel.scale = Vector2.ONE * factor
		panel.position = (design - panel.size * factor) / 2.0

func _exit_tree() -> void:
	if is_instance_valid(music):
		music.stop()
		music.stream = null

func _style(bg: Color, border: Color = Color.TRANSPARENT, radius: int = 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func _panel(parent: Node, rect: Rect2, color: Color, border: Color = Color.TRANSPARENT, radius: int = 8) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", _style(color, border, radius))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p

func _label(parent: Node, text: String, rect: Rect2, font_size: int = 18, color: Color = CREAM) -> Label:
	var l := Label.new()
	# Fixed rectangles must not expand before wrapping is configured. Labels in
	# containers use zero height so their wrapped content can grow and scroll.
	l.clip_text = rect.size.y > 0
	l.text = text
	l.position = rect.position
	l.size = rect.size
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _button(parent: Node, text: String, rect: Rect2, callback: Callable, accent: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.position = rect.position
	b.size = rect.size
	b.custom_minimum_size = rect.size
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_color_override("font_color", INK if accent else CREAM)
	b.add_theme_color_override("font_hover_color", INK if accent else MINT)
	b.add_theme_color_override("font_focus_color", INK if accent else CREAM)
	b.add_theme_color_override("font_pressed_color", INK)
	b.add_theme_color_override("font_disabled_color", MUTED.darkened(0.3))
	b.add_theme_stylebox_override("normal", _style(MINT if accent else PANEL, EDGE))
	b.add_theme_stylebox_override("hover", _style(MINT.lightened(0.13) if accent else Color("202c43"), MINT))
	b.add_theme_stylebox_override("pressed", _style(MINT, MINT))
	b.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, PINK))
	b.add_theme_stylebox_override("disabled", _style(INK, EDGE))
	b.pressed.connect(func():
		if is_cinematic(): return
		if (age_pending or setup_open or resume_pending) and (not is_instance_valid(modal) or not modal.is_ancestor_of(b)): return
		callback.call()
	)
	parent.add_child(b)
	return b

func _build_ui() -> void:
	canvas = Control.new()
	canvas.size = Vector2(1440, 960)
	add_child(canvas)
	_layout(_panel(canvas,Rect2(0,0,1440,960),INK,Color.TRANSPARENT,0),Rect2(0,0,1120,1030))
	scene_area = Control.new()
	scene_area.position = Vector2.ZERO
	scene_area.size = Vector2(1140, 553)
	scene_area.clip_contents = true
	canvas.add_child(scene_area)
	background = TextureRect.new()
	background.size = scene_area.size
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	background.gui_input.connect(_background_input)
	scene_area.add_child(background)
	marquee = preload("res://scripts/marquee.gd").new()
	scene_area.add_child(marquee)
	front_door = Control.new()
	front_door.position = Vector2(350,244)
	front_door.size = Vector2(108,142)
	front_door.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	front_door.mouse_entered.connect(func(): hover_label.text = "Enter Lefty's Bar   →   Stiff drinks, loose excuses.")
	front_door.mouse_exited.connect(_hotspot_exit)
	front_door.gui_input.connect(_door_input)
	scene_area.add_child(front_door)
	world_effects = WorldEffects.new()
	world_effects.size = scene_area.size
	scene_area.add_child(world_effects)
	actors = Control.new()
	actors.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene_area.add_child(actors)
	larry = Control.new()
	larry.set_script(Actor)
	larry.position = Vector2(475, 491)
	scene_area.add_child(larry)
	hotspots = Control.new()
	hotspots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene_area.add_child(hotspots)
	_fade(scene_area,Rect2(0,0,1140,118),Color("08071df9"),Color("08071d00"),false)
	_fade(scene_area,Rect2(0,475,1140,78),Color("08071d00"),INK,false)
	arrival_label = _label(scene_area,"",Rect2(18,486,1060,28),17,MINT)
	hover_label = _label(scene_area,"",Rect2(18,516,1090,30),17,CREAM)
	_hotspot_exit()
	for line in [arrival_label,hover_label]:
		line.add_theme_constant_override("outline_size",5)
		line.add_theme_color_override("font_outline_color",INK)
	room_title = _label(canvas,"",Rect2(26,10,401,51),36)
	room_title.add_theme_font_override("font",display_font)
	room_subtitle = _label(canvas,"",Rect2(28,62,500,24),15,MINT)
	money_label = _label(canvas,"",Rect2(443,19,100,44),27,MINT)
	score_label = _label(canvas,"",Rect2(548,19,130,44),24)
	_layout(money_label,Rect2(389,15,79,42))
	_layout(score_label,Rect2(473,15,117,42))
	status = _label(canvas,"",Rect2(444,61,250,25),14,PINK)
	finale_replay_button = _button(canvas,"Replay finale",Rect2(659,20,156,48),_replay_finale,true)
	_layout(finale_replay_button,Rect2(588,13,153,48))
	finale_replay_button.visible = false
	var map_button := _button(canvas,"City map",Rect2(835,20,143,48),_map,true)
	var notes := _button(canvas,"Notebook",Rect2(990,20,131,48),_journal)
	pockets_button = _button(canvas,"Pockets",Rect2(1133,20,154,48),func(): _set_pockets(not pockets_open))
	settings_button = _button(canvas,"Options",Rect2(1299,20,116,48),_settings)
	_layout(map_button,Rect2(750,13,126,48))
	_layout(notes,Rect2(767,761,152,53))
	_layout(pockets_button,Rect2(885,13,123,48))
	_layout(settings_button,Rect2(1016,13,100,48))
	_layout(_panel(canvas,Rect2(22,702,1396,121),PANEL,EDGE,17),Rect2(22,553,1076,193))
	_layout(_panel(canvas,Rect2(23,722,5,81),PINK),Rect2(23,571,5,155))
	speaker = _label(canvas,"",Rect2(48,710,980,24),16,PINK)
	_layout(speaker,Rect2(48,569,960,30))
	dialogue = RichTextLabel.new()
	dialogue.position = Vector2(48,735)
	dialogue.size = Vector2(1346,84)
	dialogue.add_theme_font_override("normal_font",font)
	dialogue.add_theme_constant_override("line_separation", 0)
	dialogue.add_theme_color_override("default_color",CREAM)
	canvas.add_child(dialogue)
	_layout(dialogue,Rect2(48,610,1019,126))
	var labels := ["1  Look","2  Talk","3  Take","4  Use"]
	var actions := ["look","talk","take","use"]
	for i in range(4):
		var action: String = actions[i]
		verbs[action] = _button(canvas,labels[i],Rect2(24+i*133,835,123,49),_set_verb.bind(action))
		_layout(verbs[action],Rect2(24+i*137,761,127,53))
	var toggle := _button(canvas,"H",Rect2(556,835,53,49),_toggle_hotspots)
	toggle.tooltip_text = "Show or hide hotspot labels (H)"
	_layout(toggle,Rect2(575,761,56,53))
	var nudge := _button(canvas,"Need a nudge?",Rect2(620,835,176,49),_hint)
	_layout(nudge,Rect2(932,761,167,53))
	parser = LineEdit.new()
	parser.position = Vector2(812,835)
	parser.size = Vector2(606,49)
	parser.placeholder_text = "Type a command…   e.g. look taxi"
	parser.add_theme_font_override("font",font)
	parser.add_theme_font_size_override("font_size",18)
	parser.add_theme_color_override("font_color",CREAM)
	parser.add_theme_color_override("font_placeholder_color",MUTED)
	parser.add_theme_stylebox_override("normal",_style(PANEL,EDGE))
	parser.add_theme_stylebox_override("focus",_style(PANEL,MINT))
	parser.text_submitted.connect(_command)
	canvas.add_child(parser)
	_layout(parser,Rect2(24,832,1073,58))
	exit_box = HFlowContainer.new()
	exit_box.position = Vector2(24,898)
	exit_box.size = Vector2(1390,51)
	exit_box.add_theme_constant_override("separation",10)
	canvas.add_child(exit_box)
	_layout(exit_box,Rect2(24,910,1072,111))
	# Keep the plan and the full item list on one opening drawer.
	pocket_drawer = _panel(canvas,Rect2(20,125,300,534),INK,EDGE,16)
	pocket_drawer.mouse_filter = MOUSE_FILTER_STOP
	_layout(pocket_drawer,Rect2(20,125,300,534))
	_label(pocket_drawer,"THE PLAN",Rect2(20,15,245,29),17,MINT)
	_button(pocket_drawer,"×",Rect2(228,9,54,42),_set_pockets.bind(false))
	objective_scroll = ScrollContainer.new()
	objective_scroll.position = Vector2(20,57)
	objective_scroll.size = Vector2(261,128)
	objective_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pocket_drawer.add_child(objective_scroll)
	objective_text = _label(objective_scroll,"",Rect2(0,0,225,0),18)
	objective_text.custom_minimum_size = Vector2(225,0)
	objective_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	objective_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label(pocket_drawer,"POCKETS",Rect2(20,202,130,36),18,PINK)
	var tidy := _button(pocket_drawer,"Tidy",Rect2(202,201,80,39),_toggle_tidy)
	tidy.tooltip_text = "Show or hide used souvenirs"
	selected_label = _label(pocket_drawer,"",Rect2(20,243,211,45),16,MUTED)
	selected_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	selection_cancel = _button(pocket_drawer,"×",Rect2(231,245,48,40),_cancel_selection)
	selection_cancel.tooltip_text = "Cancel selected item (Escape)"
	inventory_scroll = ScrollContainer.new()
	inventory_scroll.position = Vector2(18,295)
	inventory_scroll.size = Vector2(265,222)
	inventory_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pocket_drawer.add_child(inventory_scroll)
	inventory_box = VBoxContainer.new()
	inventory_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inventory_box.add_theme_constant_override("separation",7)
	inventory_scroll.add_child(inventory_box)
	pocket_drawer.visible = false
	# Extra actions live in Options. Preserve the original button callbacks.
	logo_label = _label(pocket_drawer,"",Rect2(121,15,104,28),16,MUTED)
	music_button = _button(canvas,"Music",Rect2(702,20,119,48),_toggle_music)
	music_button.tooltip_text = "Toggle lounge music"
	_layout(music_button,Rect2(640,761,116,53))
	_set_verb("look")

func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

func _render() -> void:
	if is_cinematic(): return
	var encounter: Dictionary = game.consume_encounter()
	if not encounter.is_empty() and (DisplayServer.get_name() != "headless" or animate_travel_in_tests) and not "--smoke-ui" in OS.get_cmdline_user_args():
		_present_encounter(encounter)
		return
	logo_label.text = game.player_name().to_upper()
	larry.role = str(game.profile.character)
	larry.is_larry = larry.role == "larry"
	larry.gender = game.player_gender()
	larry.queue_redraw()
	var room: Dictionary = game.get_room()
	room_title.text = room.get("name", game.room)
	room_subtitle.text = str(room.get("subtitle", "LOST WAGES / AFTER HOURS")).to_upper()
	if objective_text.text != game.objective(): objective_scroll.scroll_vertical = 0
	objective_text.text = game.objective()
	score_label.text = "%d / 100" % game.score
	money_label.text = "$%d" % game.cash
	status.text = "NO BAD DECISIONS. YET."
	if game.turns > 2: status.text = "THE NIGHT IS YOUNG."
	if game.score >= 28: status.text = "DRESSED FOR TROUBLE."
	if game.score >= 60: status.text = "COLLAR AT FULL MAST."
	if game.score >= 88: status.text = "LAST CALL FOR LOVE."
	if game.completed: status.text = "A NIGHT TO REMEMBER"
	finale_replay_button.visible = game.completed and game.flags.get("encounter_eve", false)
	status.visible = not finale_replay_button.visible and canvas.size.x >= 1440
	music_button.visible = canvas.size.x < 1440 or not finale_replay_button.visible
	var art_path: String = WorldEffects.background_path_for(game.room, game.flags)
	if art_path != current_background_path and ResourceLoader.exists(art_path):
		background.texture = load(art_path)
		current_background_path = art_path
	if current_render_room != game.room:
		_clear(actors)
		if walk_tween and walk_tween.is_valid():
			walk_tween.kill()
		larry.walking = false
		larry.stop_dance()
		arrival_label.text = ""
		current_render_room = game.room
		_hotspot_exit()
		background.modulate = Color.WHITE if reduced_motion else Color(0.6, 0.6, 0.7)
		if not reduced_motion: create_tween().tween_property(background, "modulate", Color.WHITE, 0.4)
		_cue("transition")
		_set_pockets(false)
		larry.facing_left = game.room == "bar"
		larry.position = Vector2(824 if game.room == "bar" else 490, 493)
	front_door.visible = game.room == "street"
	marquee.show_room(game.room, reduced_motion)
	world_effects.set_reduced_motion(reduced_motion)
	larry.set_reduced_motion(reduced_motion)
	world_effects.sync_state(game.room, game.flags, _visual_profile())
	_clear(hotspots)
	# Keep NPCs through same-room UI refreshes so gestures finish naturally.
	var present_ids: Array = room.get("hotspots", []).map(func(h): return str(h.id))
	for actor in actors.get_children():
		if not present_ids.has(str(actor.get_meta("hotspot_id", ""))):
			actors.remove_child(actor)
			actor.queue_free()
	for h in room.get("hotspots", []):
		_build_hotspot(h)
	_layout_hotspots()
	_clear(exit_box)
	_label(exit_box, "GO TO", Rect2(0, 0, 55, 30), 12, MUTED).custom_minimum_size = Vector2(55, 30)
	for e in room.get("exits", []):
		var id: String = e.id
		var b := _button(exit_box, str(e.label) + "  →", Rect2(0, 0, 155, 42), _travel.bind(id))
		b.add_theme_font_size_override("font_size", 16)
	_clear(inventory_box)
	if not game.inventory.has(selected_item):
		selected_item = ""
	selected_label.text = "Use %s on…" % game.items[selected_item].name if not selected_item.is_empty() else verb.capitalize() + " · choose a target"
	selection_cancel.visible = not selected_item.is_empty()
	if game.inventory.is_empty():
		var empty := _label(inventory_box, "Nothing but optimism.\nAnd a wallet.", Rect2(0, 0, 200, 58), 16, MUTED)
		empty.custom_minimum_size = Vector2(180, 58)
	else:
		for item in game.get_inventory():
			var id: String = item.id
			if tidy_pockets and game.item_status(id) == "souvenir" and id != selected_item: continue
			var b := _button(inventory_box, ("*  " if selected_item == id else "+  ") + str(item.name), Rect2(0, 0, 202, 39), _select_item.bind(id), selected_item == id)
			b.set_meta("inventory_id", id)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.add_theme_font_size_override("font_size", 15)
			b.tooltip_text = item.get("description", "")
			b.gui_input.connect(_inventory_input.bind(id))
			if selected_item == id:
				var self_use := _button(inventory_box, "Use %s by itself" % item.name, Rect2(0, 0, 202, 52), _use_selected_self)
				self_use.add_theme_font_size_override("font_size", 14)
				self_use.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var arrived: Array = []
	for id in game.inventory:
		if not inventory_snapshot.has(id): arrived.append(id)
	inventory_snapshot = game.inventory.duplicate()
	pockets_button.text = "Pockets  %d" % game.inventory.size()
	if selected_item != "":
		hover_label.text = selected_label.text
	elif hover_label.text.begins_with("Use "):
		_hotspot_exit()

	if not arrived.is_empty():
		arrival_label.text = "POCKETED · " + ", ".join(arrived.map(func(id): return game.items[id].name))
		_cue("pickup")
		pending_item_scroll = str(arrived.back())
		if pockets_open: _scroll_to_item(pending_item_scroll)
	_refresh_companion()
	if game.completed and not ending_shown:
		ending_shown = true
		_ending.call_deferred()
	var party_host: String = game.consume_party_game()
	if not party_host.is_empty(): _open_party(party_host)
	if game.consume_suite(): _open_suite()

func _build_hotspot(h: Dictionary) -> void:
	var point := Vector2(float(h.get("x", 0.5)) * 1140, float(h.get("y", 0.5)) * 506)
	if h.get("kind", "object") == "person":
		var npc := _npc_actor(str(h.id))
		var fresh := not is_instance_valid(npc)
		if fresh: npc = Actor.new()
		npc.is_larry = false
		var casting: Dictionary = game.actor_profile(str(h.id))
		if npc.role != str(casting.get("role", h.id)) or npc.gender != str(casting.get("gender", "male")):
			npc.npc_animation = Actor.NPCAnimation.new()
		npc.role = str(casting.get("role", h.id))
		npc.gender = str(casting.get("gender", "male"))
		npc.seated = bool(h.get("seated", false))
		npc.skin = Color(str(casting.get("skin", "dca483")))
		npc.suit = PINK if str(h.id).length() % 2 == 0 else Color("52b7b1")
		npc.shirt = Color("2a294d")
		npc.hair = Color("b77147")
		npc.position = point + Vector2(0, 76)
		npc.scale = Vector2.ONE * float(h.get("scale", 0.85))
		npc.set_meta("hotspot_id", str(h.id))
		if h.id == "bartender":
			npc.counter_backdrop = background.texture
			npc.stage_size = scene_area.size
		if fresh:
			actors.add_child(npc)
			# The art is drawn above a zero-size feet anchor. Give its visible body
			# a real input surface, without adding duplicate keyboard/QA buttons.
			var body := Control.new()
			body.name = "BodyHitTarget"
			body.position = Vector2(-50, -186) if npc.role.begins_with("bar_") else Vector2(-38, -158)
			body.size = Vector2(100, 192) if npc.role.begins_with("bar_") else Vector2(76, 164)
			if h.id == "bartender": body.size.y = 103
			body.mouse_filter = Control.MOUSE_FILTER_STOP
			body.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			npc.add_child(body)
			body.mouse_entered.connect(_hotspot_enter.bind(str(h.id)))
			body.mouse_exited.connect(_hotspot_exit)
			body.gui_input.connect(_npc_body_input.bind(str(h.id)))
			npc.label_bounds_changed.connect(_queue_hotspot_layout)
		npc.set_reduced_motion(reduced_motion)
		npc.sync_reaction(game.flags)
	var label_text := str(h.get("label", h.id))
	var prefix := ">  " if h.get("kind") == "exit" else ""
	var width := clampf(ceilf(font.get_string_size(prefix + label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x) + 36, 80, 260)
	width = width if show_hotspots else 32.0
	var b := _button(hotspots, prefix + label_text if show_hotspots else "+", Rect2(Vector2.ZERO, Vector2(width, 34)), _hotspot_click.bind(h))
	b.set_meta("hotspot_id", str(h.id))
	b.set_meta("hotspot_kind", str(h.get("kind", "object")))
	b.set_meta("hotspot_anchor", point)
	b.set_meta("accessible_label", label_text)
	# Names already appear on the button and hover line. A duplicate tooltip
	# below an NPC label would cover the face precisely while it is performing.
	b.tooltip_text = "" if h.get("kind", "object") == "person" else label_text
	b.add_theme_font_size_override("font_size", 14)
	b.clip_text = true
	b.size = Vector2(width, 34)
	var tint := PINK if h.get("kind") == "person" else MINT
	var backgrounds := {"normal": Color("0b0924e5"), "hover": Color("2a1c3b"), "focus": Color.TRANSPARENT, "pressed": tint}
	for state in backgrounds:
		var style := _style(backgrounds[state], tint if state != "normal" else Color(tint, 0.65), 17)
		if state == "focus": style.set_border_width_all(3)
		if not show_hotspots:
			style.content_margin_left = 3
			style.content_margin_right = 3
		style.content_margin_top = 4
		style.content_margin_bottom = 4
		b.add_theme_stylebox_override(state,style)
	b.add_theme_color_override("font_hover_color",tint)
	b.mouse_entered.connect(_hotspot_enter.bind(str(h.id)))
	b.focus_entered.connect(_hotspot_enter.bind(str(h.id)))
	b.mouse_exited.connect(_hotspot_exit)
	b.gui_input.connect(_hotspot_input.bind(h))
	b.resized.connect(_queue_hotspot_layout)

func _npc_actor(id: String) -> Control:
	if not is_instance_valid(actors): return null
	for actor in actors.get_children():
		if str(actor.get_meta("hotspot_id", "")) == id: return actor
	return null

func _hotspot_enter(id: String) -> void:
	if is_cinematic() or is_instance_valid(modal) or setup_open or resume_pending: return
	var h: Dictionary = game.get_hotspot(id)
	hover_label.text = ("Use " + str(game.items[selected_item].name) + " with " if not selected_item.is_empty() else verb.capitalize() + " · ") + str(h.get("label", id))
	var npc := _npc_actor(id)
	if is_instance_valid(npc): npc.hover_react()

func _hotspot_exit() -> void:
	if not selected_item.is_empty() and game.inventory.has(selected_item):
		hover_label.text = "Use %s on…      Esc  Cancel" % game.items[selected_item].name
		return
	hover_label.text = "WASD  Move      E  Interact      ← →  Target      ↑ ↓  Exit      I  Pockets      M  Map      ·      Click to walk"

func _npc_body_input(event: InputEvent, id: String) -> void:
	if is_cinematic() or is_instance_valid(modal) or setup_open or resume_pending: return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT: _hotspot_click(game.get_hotspot(id))
		elif event.button_index == MOUSE_BUTTON_RIGHT: _hotspot_input(event, game.get_hotspot(id))

func _animate_npc(id: String, action: String) -> void:
	if is_cinematic(): return
	var npc := _npc_actor(id)
	if is_instance_valid(npc): npc.interact_react(action)

func _queue_hotspot_layout() -> void:
	if hotspot_layout_queued: return
	hotspot_layout_queued = true
	_layout_hotspots.call_deferred()

func _layout_hotspots() -> void:
	hotspot_layout_queued = false
	if not is_instance_valid(hotspots) or not is_instance_valid(actors): return
	var hairline := 186 if larry.role == "lux" else 166
	var obstacles: Array[Rect2] = [Rect2(larry.position - Vector2(45,hairline), Vector2(90,hairline-93))]
	var subjects: Dictionary = {}
	for actor in actors.get_children():
		var bounds: Rect2 = actor.get_transform() * actor.label_obstacle()
		obstacles.append(bounds)
		subjects[str(actor.get_meta("hotspot_id", ""))] = bounds
	var occupied: Array[Rect2] = []
	var area := Rect2(Vector2(8, 88), scene_area.size - Vector2(16, 142))
	# Reserve character names first, independent of hotspot declaration order.
	for people_first in [true, false]:
		for button in hotspots.get_children():
			var is_person: bool = button.get_meta("hotspot_kind", "") == "person"
			if is_person != people_first: continue
			var subject: Rect2 = subjects.get(str(button.get_meta("hotspot_id", "")), Rect2())
			var rect: Rect2 = HotspotLayout.place(button.get_meta("hotspot_anchor", Vector2.ZERO), button.size, area, subject, obstacles, occupied)
			button.position = rect.position
			occupied.append(rect)

func _hotspot_input(event: InputEvent, h: Dictionary) -> void:
	if is_cinematic(): return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_say("THE NARRATOR", game.interact(str(h.id), "look"))
		_render()
		_autosave()

func _inventory_input(event: InputEvent, id: String) -> void:
	if is_cinematic(): return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_say("IN YOUR POCKET", game.interact(id, "look"))
		_render()
		_autosave()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
		_say("IN YOUR POCKET", game.interact(id, "use", id))
		_render()
		_autosave()

func _hotspot_click(h: Dictionary) -> void:
	if is_cinematic() or age_pending or h.is_empty(): return
	arrival_label.text = ""
	if h.id == "taxi" and verb == "use" and selected_item.is_empty():
		_say("THE DRIVER", game.interact("taxi", "use"))
		_render()
		_autosave()
		_map()
		return
	if h.id in ["slots", "blackjack"] and verb == "use" and selected_item.is_empty():
		_open_casino(str(h.id))
		return
	var subject_x := float(h.get("x", 0.5)) * 1140
	var approach_x := float(h.get("approach_x", h.get("x", 0.5))) * 1140
	if h.get("kind") == "person" and not h.has("approach_x"):
		# Leave the other character's face clear and turn to address them.
		approach_x += 80 if subject_x < 570 else -80
	_move_larry(Vector2(clampf(approach_x, 60, 1080), 492))
	if h.get("kind") == "person":
		if not reduced_motion and walk_tween and walk_tween.is_valid():
			walk_tween.tween_callback(func(): larry.facing_left = subject_x < larry.position.x)
		else: larry.facing_left = subject_x < larry.position.x
	if h.get("kind") == "exit":
		_travel(str(h.id))
		return
	if selected_item.is_empty() and verb == "use" and h.id == "bartender":
		_say("LEFTY", game.interact("bartender", "talk"))
		_render()
		_conversation("bartender")
		_autosave()
		return
	if selected_item.is_empty() and verb == "use" and h.id in ["dancer", "dancefloor"] and not game.flags.get("danced", false):
		_say("DIDI", game.interact(str(h.id), "talk"))
		_render()
		_conversation(str(h.id))
		_autosave()
		return
	var origin: String = game.room
	var result: String = game.interact(str(h.id), "use" if not selected_item.is_empty() else verb, selected_item)
	if origin != game.room:
		_present_travel(origin, result)
		return
	var dancing: bool = h.id in ["dancer", "dancefloor"] and verb == "use" and selected_item.is_empty() and game.flags.get("danced", false)
	var encore: bool = dancing and game.profile.character == "lux" and game.flags.get("dance_platform", false)
	if dancing and not encore: _play_dance()
	_say(str(h.get("label", "THE NARRATOR")).to_upper() if verb == "talk" else "THE NARRATOR", result)
	_render()
	if is_cinematic(): return
	_autosave()
	if encore:
		_platform_panic()
		return
	if selected_item.is_empty() and (verb == "talk" or (verb == "use" and (h.id == "phone" or GameState.BarRegulars.IDS.has(h.id) or GameState.PartyHosts.IDS.has(h.id)))):
		_conversation(str(h.id))

func _door_input(event: InputEvent) -> void:
	if is_cinematic() or is_instance_valid(modal) or game.room != "street": return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_travel("bar")

func _background_input(event: InputEvent) -> void:
	if is_cinematic(): return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_move_larry(Vector2(clampf(event.position.x, 50, 1090), clampf(event.position.y, 420, 505)))

func _move_larry(destination: Vector2) -> void:
	_set_pockets(false)
	larry.facing_left = destination.x < larry.position.x
	larry.stop_dance()
	if walk_tween and walk_tween.is_valid():
		walk_tween.kill()
	if reduced_motion:
		larry.position = destination
		larry.walking = false
		_queue_hotspot_layout()
		return
	larry.walking = true
	walk_tween = create_tween()
	walk_tween.tween_property(larry, "position", destination, larry.position.distance_to(destination) / 320.0)
	walk_tween.tween_callback(func(): larry.walking = false; _queue_hotspot_layout())

func _play_dance() -> void:
	if walk_tween and walk_tween.is_valid():
		walk_tween.kill()
	larry.position = Vector2(405, 459)
	larry.set_dance_style("confident" if game.flags.get("dance_confident", false) else "copy" if game.flags.get("dance_copy", false) else "careful")
	larry.dance()

func _set_verb(value: String) -> void:
	if is_cinematic(): return
	verb = value
	if value != "use":
		selected_item = ""
	for key in verbs:
		verbs[key].add_theme_stylebox_override("normal", _style(MINT if key == value else PANEL, MINT if key == value else EDGE))
		verbs[key].add_theme_color_override("font_color", INK if key == value else CREAM)
	if inventory_box:
		_render()

func _select_item(id: String) -> void:
	if is_cinematic(): return
	if not game.inventory.has(id):
		return
	selected_item = "" if selected_item == id else id
	_set_verb("use")
	_render()
	if not selected_item.is_empty():
		_say("IN YOUR POCKET", game.interact(id, "look") + " Select a target, choose Use by itself, or double-click the item.")
		_render()
		_autosave()

func is_travelling() -> bool:
	return is_instance_valid(travel_cutscene)

func is_cinematic() -> bool:
	return is_travelling() or is_instance_valid(encounter_cutscene)

func _visual_profile() -> Dictionary:
	return game.profile.merged({"name": game.player_name(), "gender": game.player_gender(), "finale_name": game.finale_name(), "finale_gender": game.finale_gender()})

func _present_encounter(encounter: Dictionary, persist: bool = true) -> void:
	if is_cinematic(): return
	_close_modal()
	if walk_tween and walk_tween.is_valid(): walk_tween.kill()
	larry.walking = false
	larry.stop_dance()
	parser.release_focus()
	selected_item = ""
	encounter_result = str(encounter.get("caption", "A little later, your collar is the only thing still standing at attention."))
	modal = Control.new()
	modal.size = canvas.size
	canvas.add_child(modal)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.025, 0.055, 0.96)
	dim.size = modal.size
	modal.add_child(dim)
	encounter_cutscene = EncounterCutscene.new()
	encounter_cutscene.size = Vector2(1000, 700)
	encounter_cutscene.position = (canvas.size - encounter_cutscene.size) / 2.0
	modal.add_child(encounter_cutscene)
	encounter_cutscene.finished.connect(_finish_encounter, CONNECT_ONE_SHOT)
	encounter_cutscene.phase_changed.connect(_refresh_companion)
	encounter_cutscene.play(_visual_profile(), encounter, reduced_motion)
	_say("DO NOT DISTURB", str(encounter.get("title", "An extremely private joke.")))
	_cue("punchline")
	if persist: _autosave()
	_refresh_companion()

func _replay_finale() -> void:
	if is_cinematic() or setup_open or resume_pending or not game.completed or not game.flags.get("encounter_eve", false): return
	ending_shown = false
	_present_encounter(game.finale_event(), false)

func _finish_encounter() -> void:
	if not is_instance_valid(encounter_cutscene): return
	encounter_cutscene = null
	_close_modal()
	_say("A LITTLE LATER…", encounter_result)
	encounter_result = ""
	_render()

func _skip_cinematic() -> void:
	if is_travelling(): _skip_travel()
	elif is_instance_valid(encounter_cutscene): encounter_cutscene.finish()

func _travel(id: String) -> void:
	if is_cinematic(): return
	var origin: String = game.room
	_close_modal()
	_present_travel(origin, game.travel(id))

func _present_travel(origin: String, result: String, who: String = "THE NARRATOR") -> void:
	selected_item = ""
	# The model decides gates, route length and state exactly once. Animation is
	# presentation only; skipping never grants progress or replays the journey.
	if origin == game.room or (DisplayServer.get_name() == "headless" and not animate_travel_in_tests) or "--smoke-ui" in OS.get_cmdline_user_args():
		_say(who, result)
		_render()
		_autosave()
		return
	_close_modal()
	if walk_tween and walk_tween.is_valid(): walk_tween.kill()
	larry.walking = false
	larry.stop_dance()
	parser.release_focus()
	travel_result = result
	travel_speaker = who
	var destination: String = game.room
	var route_key := origin + ">" + destination
	if TravelCutscene.mode_for(origin, destination) == "taxi": route_key = "taxi"
	var variant := int(travel_variants.get(route_key, 0))
	travel_variants[route_key] = variant + 1
	modal = Control.new()
	modal.size = canvas.size
	canvas.add_child(modal)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.025, 0.055, 0.96)
	dim.size = modal.size
	modal.add_child(dim)
	travel_cutscene = TravelCutscene.new()
	travel_cutscene.size = Vector2(1000, 700)
	travel_cutscene.position = (canvas.size - travel_cutscene.size) / 2.0
	modal.add_child(travel_cutscene)
	travel_cutscene.finished.connect(_finish_travel, CONNECT_ONE_SHOT)
	var from_art: Texture2D = load(WorldEffects.background_path_for(origin, game.flags))
	var to_art: Texture2D = load(WorldEffects.background_path_for(destination, game.flags))
	travel_cutscene.play(origin, destination, game.get_room(origin), game.get_room(destination), from_art, to_art, reduced_motion, variant, _visual_profile())
	_say("ON THE MOVE", TravelCutscene.caption_for(origin, destination, variant, _visual_profile()))
	_cue("travel_" + TravelCutscene.mode_for(origin, destination))
	# Accepted travel is already complete in the model. Persist before the movie
	# so closing a tab mid-scene cannot lose the destination or duplicate moves.
	_autosave()
	_refresh_companion()

func _skip_travel() -> void:
	if is_travelling(): travel_cutscene.finish()

func _finish_travel() -> void:
	if not is_travelling(): return
	travel_cutscene = null
	_close_modal()
	_say(travel_speaker, travel_result)
	travel_result = ""
	_render()

func _command(text: String) -> void:
	if age_pending: return
	if is_cinematic() or setup_open or resume_pending: return
	if text.strip_edges().is_empty():
		return
	var normalized := text.strip_edges().to_lower()
	if normalized in ["pool party", "go pool party", "play pool party", "sunrise swim club"]:
		parser.clear()
		parser.release_focus()
		if GameState.Sunrise.unlocked(game): _open_sunrise()
		else: _say("SUNRISE SWIM CLUB", "The pool party starts after your private sunrise with {finale}. Finish the rooftop story first.")
		return
	if normalized in ["room 69", "go room 69", "enter room 69", "key party", "play key party", "play foley"]:
		parser.clear()
		parser.release_focus()
		var host: String = {"hotel": "party_host", "disco": "dancer", "rooftop": "eve"}.get(game.room, "")
		var choice := "ending_afterparty" if host == "eve" else "midnight"
		if not host.is_empty() and game.dialogue_options(host).any(func(option): return option.id == choice):
			game.interact(host, "talk")
			_choose_dialogue(choice)
			if is_instance_valid(midnight_panel) and normalized in ["play key party", "key party", "play foley"]:
				midnight_panel.start_game("foley" if normalized == "play foley" else "keys")
			return
		_say("ROOM 69", "Ask the party host in the Come-On Inn lobby about Room 69. Didi also has invitations after her show.")
		return
	if qa_mode and normalized in ["save", "save game", "load", "load game", "restore"]:
		parser.clear()
		_say("QA SESSION", "Save and load are disabled in this isolated playtest.")
		return
	if normalized in ["load", "load game", "restore"]:
		parser.clear()
		parser.release_focus()
		_load()
		return
	if game.room == "casino" and normalized in ["blackjack", "play blackjack", "use blackjack", "play 21", "slots", "play slots", "use slots"]:
		parser.clear()
		parser.release_focus()
		_open_casino("slots" if "slots" in normalized else "blackjack")
		return
	if game.room == "street" and normalized in ["use taxi", "use cab", "use taxi stand"]:
		selected_item = ""
		parser.clear()
		parser.release_focus()
		_set_verb("use")
		_hotspot_click(game.get_hotspot("taxi"))
		return
	if normalized == "choose dance_platform":
		parser.clear()
		parser.release_focus()
		_choose_dialogue("dance_platform")
		return
	var offer_target := ""
	if normalized.begins_with("use "):
		var party_target: String = game._resolve_target(normalized.substr(4))
		if GameState.PartyHosts.IDS.has(party_target) and game.room == GameState.PartyHosts.ROOMS[party_target]: offer_target = party_target
	if normalized.begins_with("play "):
		for host in GameState.PartyHosts.IDS:
			var mode: String = GameState.PartyHosts.mode_for(host)
			if game.room == GameState.PartyHosts.ROOMS[host] and normalized in ["play " + mode, "play strip " + mode, "play never have i ever"] and (mode == "never" or normalized != "play never have i ever"):
				parser.clear()
				parser.release_focus()
				game.interact(host, "talk")
				_choose_dialogue("party|" + host + "|play")
				return
	if game.room == "bar" and normalized in ["use lefty", "use bartender", "use barman"]: offer_target = "bartender"
	if game.room == "bar" and normalized.begins_with("use "):
		var person_target: String = game._resolve_target(normalized.substr(4))
		if GameState.BarRegulars.IDS.has(person_target): offer_target = person_target
	if game.room == "disco" and normalized in ["dance", "dance with didi", "use didi", "use dancer", "use dance floor", "use dancefloor", "use floor"]: offer_target = "dancer"
	if not offer_target.is_empty():
		selected_item = ""
		parser.clear()
		parser.release_focus()
		_set_verb("use")
		_hotspot_click(game.get_hotspot(offer_target))
		return
	var origin: String = game.room
	var result: String = game.command(text)
	if origin != game.room:
		parser.clear()
		parser.release_focus()
		_present_travel(origin, result, "> " + text.to_upper())
		return
	_say("> " + text.to_upper(), result)
	parser.clear()
	parser.release_focus()
	_render()
	if is_cinematic(): return
	_autosave()
	if normalized.begins_with("talk ") or normalized.begins_with("call ") or normalized.begins_with("dial ") or normalized.begins_with("choose ") or normalized in ["use phone", "use telephone", "555-0987", "5550987"]:
		_conversation(game.get_dialogue_target())

func _say(who: String, text: String) -> void:
	who = game.present(who)
	text = game.present(text)
	speaker.text = who
	dialogue.text = text
	dialogue.scroll_to_line(0)
	last_message = text
	transcript.append(who + ": " + text)
	if transcript.size() > 120: transcript.pop_front()
	_refresh_companion()

func _save() -> void:
	if is_cinematic(): return
	if qa_mode:
		return
	_say("SAVED FOR POSTERITY", game.save_game())

func _load() -> void:
	if is_cinematic(): return
	if qa_mode:
		return
	var restored: String = game.load_game()
	_say("PREVIOUSLY, ON " + game.player_name().to_upper() + "…", restored)
	current_render_room = ""
	inventory_snapshot = game.inventory.duplicate()
	pending_item_scroll = ""
	ending_shown = game.completed
	_render()

func _autosave() -> void:
	if qa_mode:
		return
	if "--smoke-ui" in OS.get_cmdline_user_args() or "--capture-all" in OS.get_cmdline_user_args():
		return
	game.save_game("user://autosave.json")

func _hint() -> void:
	if is_cinematic(): return
	if hint_objective != game.objective():
		hint_stage = 0
		hint_objective = game.objective()
	var p := _modal_base("A little help, on your terms.", ["A gentle clue", "A narrower lead", "The exact solution · spoilers"][hint_stage], 450)
	var body := _label(p, game.hint_level(hint_stage), Rect2(34, 140, 730, 184), 22)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_button(p, "Back to the evening", Rect2(34, 350, 350, 54), _close_modal)
	if hint_stage < 2:
		_button(p, "Narrow the lead" if hint_stage == 0 else "Reveal exact solution", Rect2(403, 350, 363, 54), _next_hint)
	_refresh_companion()

func _next_hint() -> void:
	hint_stage = mini(2, hint_stage + 1)
	_hint()

func _toggle_hotspots() -> void:
	show_hotspots = not show_hotspots
	_render()

func _silent_capture() -> bool:
	# Automated captures can exit before even the first audio mix finishes.
	var args := OS.get_cmdline_user_args()
	return "--capture-all" in args or "--smoke-ui" in args

func _start_music() -> void:
	music = AudioStreamPlayer.new()
	add_child(music)
	if qa_mode or DisplayServer.get_name() == "headless" or _silent_capture():
		_apply_music_preferences()
		return
	if ResourceLoader.exists("res://assets/audio/last_call.wav"):
		music.stream = load("res://assets/audio/last_call.wav")
		music.finished.connect(func():
			if music_on: music.play()
		)
		music.play()
	_apply_music_preferences()

func _toggle_music() -> void:
	if qa_mode:
		return
	music_on = not music_on
	_apply_music_preferences()
	_save_preferences()

func _modal_base(title: String, subtitle: String, height: float = 660, width: float = 800) -> Control:
	_set_pockets(false)
	_close_modal()
	modal = Control.new()
	modal.size = canvas.size
	canvas.add_child(modal)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.015, 0.08, 0.76)
	dim.size = modal.size
	modal.add_child(dim)
	var p := _panel(modal, Rect2((canvas.size.x - width) / 2, (canvas.size.y - height) / 2, width, height), Color("18132d"), Color("594668"), 22)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	_label(p, title, Rect2(34, 25, width - 170, 54), 31)
	_label(p, subtitle, Rect2(34, 86, width - 75, 34), 16, MUTED)
	_button(p, "×", Rect2(width - 89, 27, 52, 43), _dismiss_modal)
	_refresh_companion()
	return p

func _dismiss_modal() -> void:
	if is_instance_valid(sunrise_panel): sunrise_panel.dismiss()
	elif is_instance_valid(midnight_panel): midnight_panel.dismiss()
	else: _close_modal()

func _close_modal() -> void:
	if is_cinematic():
		_skip_cinematic()
		return
	if age_pending or resume_pending: return
	if setup_open and not setup_can_cancel: return
	var return_to_resume := setup_open and setup_return_to_resume
	setup_open = false
	setup_return_to_resume = false
	if is_instance_valid(casino_panel):
		casino_panel.close_game()
		casino_panel = null
	if is_instance_valid(party_panel):
		party_panel.close_game()
		party_panel = null
	midnight_panel = null
	sunrise_panel = null
	if is_instance_valid(modal):
		remove_child_if_needed(modal)
		modal.queue_free()
	modal = null
	dialogue_choice_buttons.clear()
	_refresh_companion()
	if return_to_resume:
		# Startup has not loaded the stored evening yet. Cancelling its draft
		# must return to Continue, never expose the placeholder fresh game.
		_resume_prompt()

func _open_casino(mode: String) -> void:
	if is_cinematic(): return
	var p := _modal_base("The Lucky Chip · " + mode.capitalize(), "A little luck. A little arithmetic. An absolutely enormous collar.", 646)
	casino_panel = CasinoPanel.new()
	casino_panel.position = Vector2(34, 136)
	p.add_child(casino_panel)
	casino_panel.setup(game, font, mode)
	casino_panel.outcome.connect(func(message: String):
		_say("THE LUCKY CHIP", message)
		_render()
		_autosave()
	)
	casino_panel.dismissed.connect(_close_modal)

func _open_suite(from_ending := false) -> void:
	if from_ending and not game.completed: return
	if is_cinematic() or age_pending or setup_open or resume_pending: return
	var panel := _modal_base("Room 69    /    Didi’s after-party", "THE COME-ON INN     •     ADULTS ONLY     •     KEYS CHECKED, INHIBITIONS OPTIONAL", 900, 1024)
	midnight_panel = MidnightPanel.new()
	midnight_panel.position = Vector2(32,120)
	panel.add_child(midnight_panel)
	midnight_panel.setup(self, from_ending)
	_cue("travel_elevator")

func _open_party(host: String) -> void:
	if not GameState.PartyHosts.IDS.has(host) or game.room != GameState.PartyHosts.ROOMS[host]: return
	var person: Dictionary = game.actor_profile(host)
	var p := _modal_base(GameState.PartyHosts.TITLES[GameState.PartyHosts.mode_for(host)] + " · " + person.name, "Every game here is a strip game. The city planner has a lot to answer for.", 884)
	party_panel = PartyPanel.new()
	party_panel.position = Vector2(34, 134)
	p.add_child(party_panel)
	party_panel.setup(game, host, font, reduced_motion, not qa_mode)
	party_panel.changed.connect(_refresh_companion)
	party_panel.completed.connect(func(result: String):
		game.record_party_game(host, result)
		_say(person.name.to_upper(), result)
		_autosave()
	)
	party_panel.dismissed.connect(_close_modal)
	party_panel.invitation.connect(func():
		_close_modal()
		_say(person.name.to_upper(), game.interact(host, "talk"))
		_conversation(host)
		_autosave()
	)
	_refresh_companion()

func remove_child_if_needed(node: Node) -> void:
	if node.get_parent():
		node.get_parent().remove_child(node)

func _map() -> void:
	if is_cinematic(): return
	var p := _modal_base("Lost Wages   /   City map","Taxi rides are free. Your dignity travels separately.",830,1090)
	var city := preload("res://scripts/neon_city.gd").new()
	city.position = Vector2(24,125)
	city.scale = Vector2.ONE * 0.93
	p.add_child(city)
	city.setup(self)
	city.destinations[game.room].grab_focus()
	_refresh_companion()

func _map_travel(destination: String) -> void:
	if is_cinematic(): return
	# Follow actual unlocked exits, preserving every puzzle gate and move count.
	var frontier: Array = [[game.room]]
	var visited: Dictionary = {game.room: true}
	while not frontier.is_empty():
		var route: Array = frontier.pop_front()
		var here: String = route.back()
		if here == destination:
			var origin: String = game.room
			_close_modal()
			var result := "You are already here. The map remains impressed."
			for i in range(1, route.size()):
				result = game.travel(route[i])
			_present_travel(origin, result)
			return
		for e in game.get_room(here).exits:
			if not visited.has(e.id) and game.is_unlocked(e.id):
				visited[e.id] = true
				frontier.append(route + [e.id])
	_say("THE NARRATOR", "That route is still closed. A few good conversations may open it.")

func _journal() -> void:
	if is_cinematic(): return
	var p := _modal_base("Notes to a future, wiser " + game.player_name(), "Clues are recorded here as you discover them.")
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(34, 139)
	scroll.size = Vector2(732, 475)
	p.add_child(scroll)
	var body := Label.new()
	body.custom_minimum_size = Vector2(697, 0)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_override("font", font)
	body.add_theme_font_size_override("font_size", 20)
	body.add_theme_color_override("font_color", CREAM)
	body.text = "CURRENT PLAN\n" + game.objective() + "\n\n"
	for entry in game.journal:
		body.text += "•  " + str(entry) + "\n\n"
	if game.journal.is_empty():
		body.text += "The page is empty. Much like your evening's itinerary. Try looking around Lefty's."
	scroll.add_child(body)

func _help() -> void:
	if is_cinematic(): return
	var p := _modal_base("How to make an impression", "A point-and-click adventure with a soft spot for the text parser.", 706)
	# Wrapped Labels grow beyond a requested rectangle; the scrolling viewport
	# keeps the complete instructions readable above the fixed footer.
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(34, 135)
	scroll.size = Vector2(732, 436)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(scroll)
	var body := _label(scroll, "LOOK at things. TALK to people. TAKE useful objects.\nUSE an item by selecting it in your pockets, then clicking its target.\n\nConversations offer topics. Choices can open alternate routes.\nNeed a nudge? starts with a clue; exact solutions require another request.\nOptions include reduced motion, separate sound levels and a transcript.\n\nClick an exit or use the City map to travel. Click the scenery to walk.\nRight-click any object to inspect it. Your notebook keeps the clues.\n\nWASD / left stick moves. E / A interacts. Left and right select targets. Up and down select exits. Q and R / bumpers cycle verbs. I / X opens pockets. M / Y opens the 3D map. Escape / B returns. The right stick scrolls. Options includes Save, Load and New evening.\n\nKeyboard: 1–4 verbs · M map · J notebook · H hotspots · O options · T transcript\nF5 save · F9 load · Enter type a command · Escape close / deselect\n\nTry: look sink, take ring, talk lefty, use whiskey on patron.\nSave writes your manual slot; Load restores it. Progress also autosaves.\n\nA loving, unofficial reimagining of Softporn Adventure and Larry 1.\nOriginal art, dialogue and music. All characters are adults; romance\nstays suggestive and consensual. Polyester remains inexcusable.", Rect2(0, 0, 697, 0), 20)
	body.custom_minimum_size = Vector2(697, 0)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_button(p, "Back to a questionable evening", Rect2(34, 609, 464, 48), _close_modal, true)
	_button(p, "Restore autosave", Rect2(514, 609, 252, 48), _restore_autosave)

func _restore_autosave() -> void:
	if is_cinematic(): return
	if qa_mode:
		return
	resume_pending = false
	_close_modal()
	_say("PICKING UP THE PIECES", game.load_game("user://autosave.json"))
	current_render_room = ""
	inventory_snapshot = game.inventory.duplicate()
	pending_item_scroll = ""
	ending_shown = game.completed
	_render()

func _resume_prompt() -> void:
	resume_pending = false
	_title_screen(false)

func _new_game_prompt() -> void:
	if is_cinematic(): return
	var p := _modal_base("Another night, another suit?", "Start over? Your manual save stays available through Load.", 300)
	_button(p, "Keep this evening", Rect2(34, 162, 344, 62), _close_modal)
	_button(p, "Start a new evening", Rect2(402, 162, 364, 62), _character_setup.bind(true), true)

func _character_setup(can_cancel: bool = true, keep_draft: bool = false, return_to_resume: bool = false) -> void:
	if is_cinematic(): return
	var resume_on_cancel := setup_return_to_resume if keep_draft else return_to_resume
	resume_pending = false
	if not keep_draft:
		draft_character = "larry"
		draft_orientation = "bisexual"
		draft_finale = "eve"
	setup_open = false
	var p := _modal_base("Dress for trouble.", "THE MISSION IS TO GET LAID.    THE OBSTACLE IS YOU.", 930, 1040)
	var drive := TextureRect.new()
	drive.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	drive.texture = load("res://assets/night_drive.png")
	drive.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	drive.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	drive.modulate = Color(0.72,0.64,0.84)
	modal.get_child(0).add_child(drive)
	setup_open = true
	setup_can_cancel = can_cancel
	setup_return_to_resume = resume_on_cancel
	for child in p.get_children():
		if child is Button and child.text == "×": child.visible = can_cancel
	for i in PlayerProfile.LEADS.size():
		_dressing_room(p, i)
	_label(p, "WHO TURNS YOUR HEAD?", Rect2(34, 550, 970, 34), 18, PINK)
	var lux := draft_character == "lux"
	var choices := PlayerProfile.LUX if lux else PlayerProfile.CLASSIC
	var hints := ["Eve on the roof", "Adam on the roof", "Pick your rooftop date"] if lux else ["Opposite gender", "Same gender", "Women and men"]
	for i in choices.size():
		var option: String = choices[i]
		var selected := draft_orientation == option
		var x := 34 + i * 329
		var pick := _button(p, ("✓ " if selected else "") + option.capitalize(), Rect2(x, 594, 314, 54), _select_orientation.bind(option), selected)
		pick.add_theme_font_size_override("font_size", 21)
		_label(p, hints[i], Rect2(x, 657, 314, 36), 18, MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var draft := PlayerProfile.make(draft_character, draft_orientation, draft_finale)
	var choose_date := lux and draft_orientation == "bisexual"
	_panel(p,Rect2(34,704,972,104),Color("251d3f"),EDGE,14)
	_label(p, "Tonight's dream date: " + PlayerProfile.finale_name(draft), Rect2(57,717,465,43), 26, CREAM)
	var tagline := "Flirt with women and men. Choose your date here." if choose_date else "Flings are optional. Everyone you meet is an adult."
	_label(p, tagline, Rect2(57,764,498,36), 18, MUTED)
	if choose_date:
		for i in 2:
			var date: String = ["eve","adam"][i]
			var selected := draft_finale == date
			var pick := _button(p, ("✓ " if selected else "") + date.capitalize(), Rect2(574+206*i,725,190,62), _select_finale.bind(date), selected)
			pick.add_theme_font_size_override("font_size", 22)
	var start := _button(p, "Start evening as " + draft_character.capitalize(), Rect2(34,833,972 if not can_cancel else 668,63), _new_game, true)
	start.add_theme_font_size_override("font_size",24)
	if can_cancel: _button(p, "Keep this evening", Rect2(718,833,288,63), _close_modal)
	start.grab_focus()
	_refresh_companion()

func _dressing_room(p: Control, i: int) -> void:
	var character: String = PlayerProfile.LEADS[i]
	var chosen := draft_character == character
	var stage := DressingRoom.new()
	var frame := _panel(p, Rect2(34 + 329*i,121,314,411), Color(stage.PALETTES[character][2]), EDGE, 18)
	frame.clip_contents = true
	frame.name = "Suit" + character.capitalize()
	frame.add_child(stage)
	stage.setup(character, chosen, reduced_motion)
	var border := _style(stage.base,stage.tint if chosen else EDGE,18)
	if chosen: border.set_border_width_all(3)
	frame.add_theme_stylebox_override("panel",border)
	var title := _label(frame, character.capitalize(), Rect2(20,266,138,52), 33, stage.tint)
	title.add_theme_font_override("font",display_font)
	var pronouns: Dictionary = PlayerProfile.PRONOUNS[character]
	var pronoun_text: String = pronouns.subject.capitalize() + "/" + pronouns.object
	_label(frame,pronoun_text,Rect2(155,278,138,38),21).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var quip: String = ["Collar first. Brain later.", "Melisa, if you’re her mother.", "High heels. Low intentions."][i]
	_label(frame,quip,Rect2(20,314,288,34),18,MUTED)
	var pick := _button(frame, ("✓ " if chosen else "") + "Play as " + character.capitalize(), Rect2(16,352,282,45), _select_character.bind(character), chosen)
	pick.add_theme_font_size_override("font_size",19)
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	frame.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if not reduced_motion: frame.mouse_entered.connect(stage.model.hover_react)
	frame.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			pick.pressed.emit()
	)

func _select_character(character: String) -> void:
	# Only the bisexual choice means the same thing across both sets of buttons.
	if (character == "lux") != (draft_character == "lux"): draft_orientation = "bisexual"
	draft_character = character
	_character_setup(setup_can_cancel, true)

func _select_orientation(orientation: String) -> void:
	draft_orientation = orientation
	if orientation in ["women","men"]: draft_finale = "eve" if orientation == "women" else "adam"
	_character_setup(setup_can_cancel, true)

func _select_finale(date: String) -> void:
	draft_finale = date
	_character_setup(setup_can_cancel, true)

func _new_game() -> void:
	if is_cinematic(): return
	setup_open = false
	_close_modal()
	game.new_game()
	game.configure_profile(draft_character, draft_orientation, draft_finale)
	transcript.clear()
	travel_variants.clear()
	inventory_snapshot.clear()
	pending_item_scroll = ""
	arrival_label.text = ""
	hint_stage = 0
	selected_item = ""
	ending_shown = false
	current_render_room = ""
	_set_verb("look")
	_render()
	if draft_character == "lux":
		_say("THE NARRATOR", "Lux strides onto the Strip. They’ve got eighty bucks, a lavender leisure suit and one ambition — get laid with {finale}. Their platform boots have already made it to second base with the pavement.")
	else:
		_say("THE NARRATOR", "Welcome, %s. Tonight's mission: get laid with %s. A few willing detours are available along the way. Lefty's is open, your collar is enormous, and your standards are wearing platform shoes." % [game.player_name(), game.finale_name()])
	_autosave()

func _open_sunrise() -> void:
	if not GameState.Sunrise.unlocked(game) or is_cinematic() or age_pending or resume_pending or setup_open: return
	var p := _modal_base("Sunrise Swim Club    /    Extra credit", "WIN THREE STRIP GAMES   •   COLLECT THE DIGITS   •   CALL THE POOL PHONE", 930, 1024)
	sunrise_panel = SunrisePanel.new()
	sunrise_panel.position = Vector2(32,120)
	p.add_child(sunrise_panel)
	sunrise_panel.setup(self)

func _ending() -> void:
	var golden: bool = game.flags.get("midnight_ticket", false)
	var guests := GameState.Midnight.guests(game)
	var cast := ", ".join(guests.map(func(guest): return guest.name))
	var heading := "The Golden Ticket pool party" if golden else "The morning after-party"
	var p := _modal_base(game.ending_title() + "    /    " + heading, "", 930, 1024)
	var credit: Label = p.get_child(1)
	credit.position.y = 80
	credit.add_theme_color_override("font_color", Color("ffcd72") if golden else MINT)
	credit.add_theme_font_size_override("font_size", 19)
	var stage := WrapParty.new()
	stage.position = Vector2(32,115)
	p.add_child(stage)
	stage.celebrate(_visual_profile(), guests, golden, reduced_motion, preload("res://assets/backgrounds/neon-wrap.png"))
	var billing := game.present("Starring {player} & {finale}   •   With ") + cast
	credit.text = billing
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(36, 521)
	scroll.size = Vector2(952, 159)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(scroll)
	var body := _label(scroll, game.ending_text() + "\n\nLATER THAT MORNING…\n\n" + game.epilogue(), Rect2(0, 0, 918, 0), 22)
	body.custom_minimum_size = Vector2(918, 0)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label(p, "%d / 100 EXPLORATION POINTS    •    %d MOVES    •    SCROLL FOR THE MORNING GOSSIP" % [game.score, game.turns], Rect2(36, 694, 950, 32), 16, MINT)
	var play := _button(p, "Play the pool party", Rect2(32,742,305,61), _open_sunrise, true)
	play.name = "SwimClub"
	play.add_theme_font_size_override("font_size",21)
	var pose := _button(p, "Pose for a photo", Rect2(350,742,305,61), _party_photo.bind(stage, credit, billing, false))
	var resume := _button(p, "Back to the party" if reduced_motion else "Resume dancing", Rect2(668,742,324,61), _party_photo.bind(stage, credit, billing, true))
	_button(p, "Replay finale", Rect2(32,818,212,61), _replay_finale)
	_button(p, "Room 69 · velvet rope" if golden else "Room 69 · key party", Rect2(257,818,250,61), _open_suite.bind(true))
	_button(p, "Stay a little longer", Rect2(520,818,230,61), _close_modal)
	_button(p, "One more evening", Rect2(763,818,229,61), _character_setup.bind(true))
	resume.disabled = true
	resume.name = "ResumeDance"
	pose.name = "Pose"
	play.grab_focus()
	_refresh_companion()

func _party_photo(stage: WrapParty, credit: Label, billing: String, resume: bool) -> void:
	if not is_instance_valid(stage) or not stage.is_visible_in_tree(): return
	if resume:
		stage.resume_dance()
		credit.text = billing
	elif stage.photo_index == 2 and game.flags.get("midnight_ticket", false) and not stage.outtake:
		stage.show_outtake()
		sound_effects.play_prop("duck")
		credit.text = "OUTTAKE   /   The pool toy got top billing. It was the only one with a squeaky-clean record."
	else:
		stage.pose_for_photo()
		_cue("pickup")
		var captions := [
			"01   /   {player}’s pants went on to a successful career in aviation.",
			"02   /   {finale} kept this one. On the fridge. Right next to a very suggestive zucchini.",
			"03   /   They found the last of the conga line in the pool filter the following Tuesday."
		]
		credit.text = game.present(captions[stage.photo_index])
	var panel := stage.get_parent()
	panel.get_node("ResumeDance").disabled = resume
	panel.get_node("Pose").text = "Pose for a photo" if resume else "Next pose"
	if stage.photo_index == 2 and game.flags.get("midnight_ticket", false) and not stage.outtake:
		panel.get_node("Pose").text = "Lost reel · play outtake"
	panel.get_node("Pose").grab_focus()
	_refresh_companion()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if is_cinematic():
		if event.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER]: _skip_cinematic()
		get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_ESCAPE:
		if is_instance_valid(modal):
			_dismiss_modal()
		else:
			selected_item = ""
			parser.release_focus()
			_render()
		return
	if parser.has_focus() or is_instance_valid(modal):
		return
	match event.keycode:
		KEY_1: _set_verb("look")
		KEY_2: _set_verb("talk")
		KEY_3: _set_verb("take")
		KEY_4: _set_verb("use")
		KEY_M: _map()
		KEY_J: _journal()
		KEY_H: _toggle_hotspots()
		KEY_O: _settings()
		KEY_T: _transcript()
		KEY_F5: _save()
		KEY_F9: _load()
		KEY_F11: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		KEY_ENTER: parser.grab_focus()

func _automation() -> void:
	var args := OS.get_cmdline_user_args()
	if "--capture-all" in args:
		DirAccess.make_dir_recursive_absolute("res://exports/screenshots")
		for id in game.rooms:
			game.room = id
			_render()
			_say("THE NARRATOR", str(game.get_room().description))
			await get_tree().create_timer(0.5).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://exports/screenshots/" + id + ".png")
		game.room = "casino"
		_render()
		_open_casino("blackjack")
		casino_panel.deal_blackjack(5)
		await get_tree().create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://exports/screenshots/blackjack.png")
		_close_modal()
		_open_casino("slots")
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://exports/screenshots/slots.png")
		_close_modal()
		get_tree().quit()
		return
	if "--capture" in args:
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://exports/gameplay.png")
	if "--smoke-ui" in args:
		await get_tree().process_frame
		_set_verb("take")
		_hotspot_click(game.get_hotspot("newsbox"))
		assert(game.inventory.has("newspaper"), "UI newspaper pickup")
		_select_item("newspaper")
		assert(game.flags.get("newspaper_read", false), "Inventory selection records reading")
		_map_travel("garden")
		assert(game.room == "garden", "Map follows multi-room route")
		_map_travel("bar")
		assert(game.room == "bar", "Map can return through hub")
		_map_travel("rooftop")
		assert(game.room == "bar", "Map respects rooftop gate")
		_map()
		_close_modal()
		_journal()
		_close_modal()
		_help()
		_close_modal()
		game.room = "casino"
		_open_casino("blackjack")
		var before_bet: int = game.cash
		var opening_cards: Array[int] = [10, 9, 7, 8]
		casino_panel.set_draw_sequence(opening_cards)
		casino_panel.deal_blackjack(5)
		_close_modal()
		assert(game.cash == before_bet, "Closing casino refunds unsettled hand")
		_open_casino("slots")
		_close_modal()
		_toggle_hotspots()
		_toggle_hotspots()
		for action in ["look", "talk", "take", "use"]:
			_set_verb(action)
		for id in game.rooms:
			game.room = id
			_render()
			await get_tree().process_frame
		game.new_game()
		_render()
		print("UI_SMOKE_OK: all rooms, verbs, map routes/gates, inventory clue, notebook, help and hotspots")
		music.stop()
		music.stream = null
		await get_tree().process_frame
		await get_tree().process_frame
		get_tree().quit()

func _refresh_companion() -> void:
	if is_instance_valid(web_companion): web_companion.refresh.call_deferred()

func _cue(id: String) -> void:
	if is_instance_valid(sound_effects): sound_effects.play_cue(id)

func _cancel_selection() -> void:
	selected_item = ""
	_render()

func _toggle_tidy() -> void:
	tidy_pockets = not tidy_pockets
	_render()
	_say("YOUR POCKETS", "Used souvenirs are tucked away. Press Tidy again to see them." if tidy_pockets else "All pocket items are visible, including souvenirs from earlier puzzles.")

func _scroll_to_item(id: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree(): return
	for child in inventory_box.get_children():
		if child.get_meta("inventory_id", "") == id:
			if not pockets_open or id != pending_item_scroll: return
			inventory_scroll.ensure_control_visible(child)
			pending_item_scroll = ""
			return

func _conversation(target: String) -> void:
	if is_cinematic(): return
	if is_instance_valid(party_panel) or is_instance_valid(midnight_panel): return
	var options: Array = game.dialogue_options(target)
	if options.is_empty(): return
	_animate_npc(target, "talk")
	var title: String = str(game.get_hotspot(target).get("label", target.capitalize()))
	var p := _modal_base("A word with " + title, "Choose a topic, or close this conversation to explore.", 790)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(34, 138)
	scroll.size = Vector2(732, 547)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(scroll)
	_button(p, "Back to the room", Rect2(34, 708, 732, 48), _close_modal)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(710, 0)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 14)
	scroll.add_child(column)
	var reply_parent: Control = column
	var reply_width := 697.0
	var npc := _npc_actor(target)
	if is_instance_valid(npc):
		# The dialog covers the room; let the same character perform its reply
		# here immediately, without delaying any conversation controls.
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		column.add_child(row)
		var stage := Control.new()
		var bar_portrait: bool = npc.role.begins_with("bar_")
		stage.custom_minimum_size = Vector2(124 if bar_portrait else 100, 158)
		stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(stage)
		var portrait := Actor.new()
		portrait.name = "ConversationActor"
		portrait.is_larry = false
		portrait.role = npc.role
		portrait.set_meta("hotspot_id", target)
		portrait.gender = npc.gender
		portrait.skin = npc.skin
		portrait.suit = npc.suit
		portrait.shirt = npc.shirt
		portrait.hair = npc.hair
		portrait.position = Vector2(62 if bar_portrait else 50, 152)
		portrait.scale = Vector2.ONE * (0.8 if bar_portrait else 0.85)
		stage.add_child(portrait)
		portrait.set_reduced_motion(reduced_motion)
		portrait.sync_reaction(game.flags)
		portrait.interact_react("talk")
		reply_parent = row
		reply_width = 557.0 if bar_portrait else 581.0
	var reply := _label(reply_parent, last_message, Rect2(0, 0, reply_width, 0), 21)
	reply.custom_minimum_size = Vector2(reply_width, 0)
	reply.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for option in options:
		var id := str(option.id)
		var b := _button(column, str(option.label), Rect2(0, 0, 697, 64), _choose_dialogue.bind(id), id.begins_with("ending_"))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.set_meta("dialogue_choice", id)
		dialogue_choice_buttons[id] = b
	if not dialogue_choice_buttons.is_empty(): dialogue_choice_buttons.values()[0].grab_focus()
	_refresh_companion()

func _choose_dialogue(id: String) -> void:
	if is_cinematic(): return
	_close_modal()
	var duet: bool = id == "dance_platform" and not game.flags.get("danced",false)
	var response: String = game.choose_dialogue(id)
	_say("THE CONVERSATION", response)
	if id.begins_with("dance_") and id != "dance_platform": _play_dance()
	if id in ["show_next", "show_start", "rehearsal_correct"]: _cue("punchline")
	_render()
	if is_cinematic(): return
	_autosave()
	if duet and game.flags.get("dance_platform",false):
		_platform_panic()
	else:
		_conversation(game.get_dialogue_target())

func _platform_panic() -> void:
	var p := _modal_base("The Platform Panic", "STUDIO 69    /    LUX & DIDI    /    LIVE ON THE FLOOR", 844, 1024)
	var duet := preload("res://scripts/platform_panic.gd").new()
	duet.name = "Duet"
	duet.position = Vector2(32,122)
	p.add_child(duet)
	duet.setup(reduced_motion)
	var lines := _label(p, last_message, Rect2(34,577,956,158), 20)
	lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lines.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if not reduced_motion:
		_button(p, "Dance it again", Rect2(34,750,346,60), duet.replay)
	var left := 34 if reduced_motion else 398
	_button(p, "Back to Didi", Rect2(left,750,990-left,60), _conversation.bind("dancer"), true).grab_focus()
	_refresh_companion()

func _transcript() -> void:
	if is_cinematic(): return
	var p := _modal_base("The evening, in your own words.", "The most recent 120 exchanges from this session. Scroll to read.", 750)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(34, 139)
	scroll.size = Vector2(732, 560)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(scroll)
	var body := _label(scroll, "\n\n".join(transcript), Rect2(0, 0, 697, 0), 20)
	body.custom_minimum_size = Vector2(697, 0)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_refresh_companion()

func _settings() -> void:
	if is_cinematic(): return
	var p := _modal_base("Make yourself comfortable.", "Every sound has visible feedback. Settings stay on this device.", 650)
	_button(p, "Reduced motion: " + ("ON" if reduced_motion else "OFF"), Rect2(34, 142, 732, 50), _toggle_motion)
	_button(p, "Music: " + ("ON" if music_on else "OFF"), Rect2(34, 212, 250, 50), func(): _toggle_music(); _settings())
	_settings_slider(p, "Music volume", Vector2(320, 229), music_volume, _music_level)
	_button(p, "Effects: " + ("ON" if effects_on else "OFF"), Rect2(34, 282, 250, 50), _toggle_effects)
	_settings_slider(p, "Effects volume", Vector2(320, 299), effects_volume, _effects_level)
	if GameState.Sunrise.unlocked(game):
		_button(p,"Transcript",Rect2(34,371,192,55),_transcript)
		_button(p,"Replay finale",Rect2(240,371,212,55),_replay_finale)
		_button(p,"Play the pool party",Rect2(466,371,300,55),_open_sunrise,true)
	else:
		_button(p,"Read conversation transcript",Rect2(34,371,732,55),_transcript)
	var body := _label(p, "Keyboard: Tab moves focus. Enter selects. Esc closes a panel. Open Text & keyboard controls in your browser for readable text and the same actions.", Rect2(34, 447, 732, 112), 20, MUTED)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_button(p,"Save",Rect2(34,573,134,48),func(): _close_modal(); _save()).disabled = qa_mode
	_button(p,"Load",Rect2(184,573,134,48),func(): _close_modal(); _load()).disabled = qa_mode
	_button(p,"Help",Rect2(334,573,134,48),_help)
	_button(p,"New evening",Rect2(484,573,282,48),_new_game_prompt).disabled = qa_mode
	_refresh_companion()

func _settings_slider(parent: Node, title: String, pos: Vector2, value: float, changed: Callable) -> void:
	var slider := HSlider.new()
	slider.position = pos
	slider.size = Vector2(435, 28)
	slider.min_value = 0
	slider.max_value = 1
	slider.step = 0.05
	slider.value = value
	slider.tooltip_text = title
	slider.value_changed.connect(changed)
	parent.add_child(slider)

func _toggle_motion() -> void:
	if is_cinematic(): return
	reduced_motion = not reduced_motion
	marquee.show_room(game.room, reduced_motion)
	if walk_tween and walk_tween.is_valid(): walk_tween.kill()
	larry.walking = false
	larry.stop_dance()
	_render()
	_save_preferences()
	_settings()

func _toggle_effects() -> void:
	effects_on = not effects_on
	sound_effects.set_enabled(effects_on and not qa_mode and DisplayServer.get_name() != "headless" and not _silent_capture())
	_save_preferences()
	_settings()

func _music_level(value: float) -> void:
	music_volume = value
	_apply_music_preferences()
	_save_preferences()

func _effects_level(value: float) -> void:
	effects_volume = value
	sound_effects.set_volume(value)
	_save_preferences()

func _load_preferences() -> void:
	if qa_mode or DisplayServer.get_name() == "headless": return
	var config := ConfigFile.new()
	if OS.has_feature("web"):
		notice_seen = JavaScriptBridge.eval("(() => { try { return window.localStorage.getItem('last-call.notice') || '' } catch (_) { return '' } })()", true) == "1"
	if config.load("user://preferences.cfg") != OK: return
	notice_seen = notice_seen or bool(config.get_value("play", "notice_seen", false))
	reduced_motion = bool(config.get_value("play", "reduced_motion", false))
	music_on = bool(config.get_value("audio", "music_on", true))
	effects_on = bool(config.get_value("audio", "effects_on", true))
	music_volume = clampf(float(config.get_value("audio", "music_volume", 0.5)), 0, 1)
	effects_volume = clampf(float(config.get_value("audio", "effects_volume", 0.5)), 0, 1)

func _save_preferences() -> void:
	if qa_mode or DisplayServer.get_name() == "headless": return
	var config := ConfigFile.new()
	config.set_value("play", "notice_seen", notice_seen)
	config.set_value("play", "reduced_motion", reduced_motion)
	config.set_value("audio", "music_on", music_on)
	config.set_value("audio", "effects_on", effects_on)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "effects_volume", effects_volume)
	config.save("user://preferences.cfg")

func _use_selected_self() -> void:
	if is_cinematic(): return
	if selected_item.is_empty() or not game.inventory.has(selected_item): return
	_say("IN YOUR POCKET", game.interact(selected_item, "use", selected_item))
	_render()
	if is_cinematic(): return
	_autosave()

func _apply_music_preferences() -> void:
	music_button.text = "Music" if music_on else "Muted"
	if is_instance_valid(music):
		music.volume_db = linear_to_db(maxf(music_volume, 0.00001)) - 9.0
		music.stream_paused = not music_on or music_volume == 0.0
