extends Control
## Authored, skippable travel vignettes. This is presentation only: no quest,
## inventory, money, or save mutations, and no model-generated routing.
signal finished

const Actor = preload("res://scripts/actor.gd")
const PlayerProfile = preload("res://scripts/player_profile.gd")
const BODY_FONT = preload("res://assets/fonts/Outfit.ttf")
const TITLE_FONT = preload("res://assets/fonts/SpaceGrotesk.ttf")
const INK := Color("101323")
const CREAM := Color("f5e9d6")
const PINK := Color("f482af")
const MINT := Color("94dfcf")
const GOLD := Color("d9b369")
const NIGHT_DRIVE = preload("res://assets/night_drive.png")
const STAGE_SIZE := Vector2(944, 422)
# Threshold on the painted street after aspect-cover cropping.
const LEFTYS_STEP := Vector2(0.355 * STAGE_SIZE.x, 296)
const DURATIONS := {"door": 3.5, "walk": 3.5, "taxi": 4.4, "elevator": 4.1, "rope": 4.1, "terrace": 3.6}

class PaintLayer extends Control:
	var paint: Callable
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		if paint.is_valid():
			paint.call(self)

var elapsed := 0.0
var duration := 3.5
var mode := "walk"
var active := false
var reduced_motion := false
var actor: Control
var skip_button: Button
var caption_label: Label
var stage: Control
var _from_id := ""
var _to_id := ""
var _departure: TextureRect
var _arrival: TextureRect
var _backdrop: PaintLayer
var _foreground: PaintLayer
var _phase_label: Label
var _progress: ColorRect
var _from_name := ""
var _to_name := ""
var _finished_emitted := false
var _body_font: FontVariation
var _title_font: FontVariation
var _player_profile: Dictionary = {}

func _init() -> void:
	set_process(false)

static func _district(id: String) -> String:
	if id in ["bar", "bathroom", "backroom", "balcony"]:
		return "leftys"
	if id in ["hotel", "garden", "penthouse", "rooftop"]:
		return "hotel"
	return id

static func mode_for(from_id: String, to_id: String) -> String:
	var origin := _district(from_id)
	var destination := _district(to_id)
	var pair := [from_id, to_id]
	if origin == destination:
		if origin == "leftys":
			return "rope" if pair.has("balcony") else "door"
		if origin == "hotel":
			var starts_upstairs := from_id in ["penthouse", "rooftop"]
			var ends_upstairs := to_id in ["penthouse", "rooftop"]
			return "elevator" if starts_upstairs != ends_upstairs else "terrace"
		return "walk"
	# A map jump can span several connected rooms. Classify by the buildings
	# first so a restroom-to-casino journey does not become a bathroom doorway.
	var districts := [origin, destination]
	if districts.has("street"):
		var other := destination if origin == "street" else origin
		if other == "leftys":
			return "door"
		return "walk" if other in ["shop", "alley"] else "taxi"
	# The casino and hotel share a neighboring entrance; other venues are farther.
	if pair.has("casino") and pair.has("hotel"):
		return "walk"
	return "taxi"

# Resolve the route once, then pick the right set of authored jokes. Whole
# lines for Lux keep singular they, plural verbs and wardrobe details together.
const CAPTIONS := {
	"bar": [
		"{player} makes an entrance. {Possessive} cologne has already reserved a table.",
		"{Subject} loosens {possessive} collar. The dress code breathes a sigh of relief.",
		"Lefty's: where the drinks are stiff and the competition is mostly furniture."
	],
	"strip": [
		"{player} leaves them wanting more. Specifically, more distance.",
		"Back on the Strip. {Possessive} suit is white; {possessive} intentions have mood lighting.",
		"A fresh breeze. At last, someone willing to mess up {possessive} hair."
	],
	"bathroom": [
		"A little powder-room diplomacy. {player}'s fly requests a private audience.",
		"{Subject} follows the international symbol for regretting that last drink.",
		"Some {people} freshen up. {player} renews the lease on {possessive} cologne."
	],
	"wash": [
		"Hands washed. Hopes filthy. Standards under negotiation.",
		"{player} emerges refreshed, if not substantially improved.",
		"The mirror asked for {possessive} number. Purely for its therapist."
	],
	"rope": [
		"At last: a line that supports {object}. {player} tests it before committing.",
		"One hand on the rope. One eye on the trousers. Romance requires preparation.",
		"{player} takes it slowly. For once, everybody appreciates that."
	],
	"up": [
		"Going up? Finally, a question {player} can answer without exaggerating.",
		"{Subject} presses the right button. There's a first time for everything.",
		"The elevator has smooth moves. {player} takes notes."
	],
	"down": [
		"{player} comes down to earth. The elevator does most of the work.",
		"Going down. {player} wisely lets the elevator finish the sentence.",
		"{Subject} leaves the upper floors with {possessive} dignity. Small luggage travels well."
	],
	"rooftop": [
		"The air gets cooler. {player}'s opening line has not received the memo.",
		"A moonlit terrace. {Subject} checks {possessive} collar and lowers {possessive} expectations to charming.",
		"{finale} has the best view in town. {player} hopes to become part of the scenery."
	],
	"garden": [
		"Moonlight. Fertile soil. {player} promises to keep the conversation organic.",
		"The garden is blooming. {player} hopes it's contagious.",
		"Something here knows how to grow without bragging about it."
	],
	"taxi": [
		"'Take me somewhere hot.' The driver politely leaves the heater off.",
		"{player} slides into the back seat. {Possessive} best move all evening has a seat belt.",
		"{Subject} asks for a scenic route. The driver points out three divorce attorneys."
	],
	"backroom": [
		"Behind the velvet curtain: less mystery, considerably more feather maintenance.",
		"{player} slips backstage. {Possessive} collar has been waiting years for this moment.",
		"{Subject} walks like {subject} belongs. The shoulders are doing most of the acting."
	],
	"shop": [
		"Open all night. {player} admires a business with compatible ambitions.",
		"A little retail therapy. The wine has a better pickup line than {subject} does.",
		"{Subject} enters with champagne tastes and convenience-store timing."
	],
	"walk": [
		"{player} puts {possessive} best foot forward. The other one denies any involvement.",
		"A {person}, a plan, and trousers with absolutely no room for doubt.",
		"The night is young. {player}'s cologne remembers the original release."
	]
}

const LUX_CAPTIONS := {
	"bar": [
		"{player} makes an entrance. Their lapels hold the door for two more customers.",
		"Lefty asks {player} for ID. They hand over a signed eight-by-ten.",
		"{player} orders a stiff one. Lefty starts polishing a glass. “Oh,” says {player}."
	],
	"strip": [
		"{player} gets a standing ovation. The bar stools are still vibrating.",
		"Back on the Strip, {player} unbuttons their leisure suit. A taxi flashes its brights.",
		"{player} checks the phone number on their cuff. Damn. Another dry cleaner."
	],
	"bathroom": [
		"{player} borrows the hand dryer for a wind machine. Three fans gather at the sink.",
		"{player} checks their fly. It’s been signing autographs without them.",
		"The mirror lights up. {player} takes requests."
	],
	"rope": [
		"{player} asks for a safety net. They’re handed a pair of fishnets.",
		"The rope is rated for two adults or one pair of {player}’s platforms.",
		"{player} takes it slowly. For once, everybody appreciates that."
	],
	"up": [
		"Going up? {player} presses the penthouse button. Their boots are already on six.",
		"{player} leans on the buttons. Every floor lights up. They still have it.",
		"The elevator plays a lounge version of {player}’s single. They’d rather take the stairs."
	],
	"down": [
		"{player} comes down to earth. It takes another floor for their hair to land.",
		"Going down. {player} wisely lets the elevator finish the sentence.",
		"{player} hits the lobby button. It’s the first thing they’ve turned on in this lift."
	],
	"rooftop": [
		"{player} has played to packed houses. Tonight they’re nervous about an audience of one.",
		"On the terrace, {player} checks their breath. Then they take a deep one.",
		"{finale} has the best view in town. {player} offers front-row seats."
	],
	"garden": [
		"Somewhere in the garden a sprinkler wolf-whistles. {player} bows.",
		"{player} sings to the begonias. Two bloom. One throws its pot.",
		"The birds have gone to bed. The bees are still asking {player} for tips."
	],
	"taxi": [
		"“Going solo?” asks the driver. “I’m trying to put a duet together,” says {player}.",
		"{player} slides into the cab. Their flares catch the next one.",
		"The driver asks {player} to buckle up. They start with the wrong belt."
	],
	"backroom": [
		"The velvet curtain parts for {player}. Professional courtesy.",
		"{player} slips backstage. Their ruffles are already on the guest list.",
		"{player} winks at the coat rack. It’s the only thing backstage wearing more than they are."
	],
	"shop": [
		"{player} hits the only place in town that sells hairspray by the gallon.",
		"{player} has a hit single. The clerk would prefer two fives.",
		"They came for a quickie. Turns out it’s just the name of the store."
	],
	"walk": [
		"{player} puts their best platform forward. Somewhere below, a sidewalk begs for mercy.",
		"A star, a plan, and trousers with absolutely no room for doubt.",
		"{player} is shedding glitter. The vice squad calls it a paper trail."
	],
	"wash": [
		"{player} heads for the exit. The mirror whistles after them.",
		"{player} emerges refreshed. The mirror needs a cigarette.",
		"{player} leaves the washroom with their dignity and a yard of two-ply."
	]
}

static func _caption_key(from_id: String, to_id: String) -> String:
	if to_id == "bar": return "bar"
	if from_id == "bar" and to_id == "street": return "strip"
	if to_id == "bathroom": return "bathroom"
	if from_id == "bathroom": return "wash"
	var mode := mode_for(from_id, to_id)
	if mode == "rope": return "rope"
	if mode == "elevator": return "up" if to_id in ["penthouse", "rooftop"] else "down"
	if to_id in ["rooftop", "garden"]: return to_id
	if mode == "taxi": return "taxi"
	if to_id in ["backroom", "shop"]: return to_id
	return "walk"

static func caption_for(from_id: String, to_id: String, variant: int = 0, player_profile: Dictionary = {}) -> String:
	var key := _caption_key(from_id, to_id)
	var lux: bool = player_profile.get("character") == "lux"
	var lines: Array = LUX_CAPTIONS[key] if lux else CAPTIONS[key]
	return personalize(lines[posmod(variant, lines.size())], player_profile)

static func personalize(text: String, profile: Dictionary) -> String:
	var lead: Dictionary = PlayerProfile.PRONOUNS.get(profile.get("character"), PlayerProfile.PRONOUNS.larry)
	return text.format({
		"player": profile.get("name", PlayerProfile.name_for(profile)),
		"finale": profile.get("finale_name", profile.get("finale_partner", PlayerProfile.finale_name(profile))),
		"subject": lead.subject, "Subject": lead.subject.capitalize(),
		"possessive": lead.possessive, "Possessive": lead.possessive.capitalize(),
		"object": lead.object, "person": lead.person,
		"people": {"he":"men", "she":"women", "they":"people"}[lead.subject]
	})

func play(from_id: String, to_id: String, from_room: Dictionary, to_room: Dictionary, from_texture: Texture2D, to_texture: Texture2D, reduced: bool = false, variant: int = 0, player_profile: Dictionary = {}) -> void:
	# Replaying the same instance is supported without leaving animation children.
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_from_id = from_id
	_to_id = to_id
	_from_name = str(from_room.get("name", from_id.capitalize()))
	_to_name = str(to_room.get("name", to_id.capitalize()))
	_player_profile = player_profile.duplicate(true)
	mode = mode_for(from_id, to_id)
	reduced_motion = reduced
	duration = 1.0 if reduced else float(DURATIONS[mode])
	elapsed = 0.0
	_finished_emitted = false
	active = true
	size = Vector2(1000, 700)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build(from_texture, to_texture, caption_for(from_id, to_id, variant, _player_profile))
	_update_scene()
	set_process(true)
	queue_redraw()
	if is_inside_tree():
		skip_button.grab_focus()

func finish() -> void:
	if _finished_emitted:
		return
	active = false
	_finished_emitted = true
	set_process(false)
	if is_instance_valid(actor):
		actor.walking = false
		actor.set_process(false)
	if is_instance_valid(skip_button):
		skip_button.disabled = true
	finished.emit()

func _exit_tree() -> void:
	active = false
	set_process(false)
	if is_instance_valid(actor):
		actor.walking = false
		actor.set_process(false)

func _process(delta: float) -> void:
	if not active:
		return
	elapsed = minf(duration, elapsed + maxf(0.0, delta))
	_update_scene()
	if elapsed >= duration:
		finish()

func _style(color: Color, edge: Color, radius: int = 10) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = edge
	box.set_border_width_all(2)
	box.set_corner_radius_all(radius)
	return box

func _text(value: String, rect: Rect2, font_size: int, color: Color = CREAM) -> Label:
	var label := Label.new()
	label.clip_text = true
	label.position = rect.position
	label.size = rect.size
	label.text = value
	label.add_theme_font_override("font", _body_font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label

func _image(texture: Texture2D) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.size = STAGE_SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(picture)
	return picture

func _build(from_texture: Texture2D, to_texture: Texture2D, caption: String) -> void:
	_body_font = FontVariation.new()
	_body_font.base_font = BODY_FONT
	_body_font.variation_opentype = {2003265652: 450.0}
	_title_font = FontVariation.new()
	_title_font.base_font = TITLE_FONT
	_title_font.variation_opentype = {2003265652: 650.0}
	var panel := Panel.new()
	panel.size = size
	panel.add_theme_stylebox_override("panel", _style(INK, Color("776078"), 18))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	_text("MEANWHILE, IN LOST WAGES…", Rect2(30, 17, 710, 27), 15, MINT)
	var title := _text(_to_name, Rect2(28, 42, 944, 45), 31)
	title.add_theme_font_override("font", _title_font)
	stage = Control.new()
	stage.name = "TravelStage"
	stage.position = Vector2(28, 101)
	stage.size = STAGE_SIZE
	stage.clip_contents = true
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	_departure = _image(from_texture)
	_arrival = _image(to_texture)
	_backdrop = PaintLayer.new()
	_backdrop.size = STAGE_SIZE
	_backdrop.paint = _draw_backdrop
	stage.add_child(_backdrop)
	actor = Actor.new()
	actor.role = _player_profile.get("character", "larry")
	actor.gender = PlayerProfile.gender_for(_player_profile)
	actor.is_larry = actor.role == "larry"
	actor.name = "Travel" + PlayerProfile.name_for(_player_profile)
	actor.set_reduced_motion(reduced_motion)
	stage.add_child(actor)
	_foreground = PaintLayer.new()
	_foreground.size = STAGE_SIZE
	_foreground.paint = _draw_foreground
	stage.add_child(_foreground)
	_phase_label = _text("", Rect2(47, 116, 898, 31), 17)
	_phase_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	_phase_label.add_theme_constant_override("shadow_offset_x", 2)
	_phase_label.add_theme_constant_override("shadow_offset_y", 2)
	caption_label = _text(caption, Rect2(34, 539, 932, 77), 24)
	caption_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var track := ColorRect.new()
	track.position = Vector2(34, 626)
	track.size = Vector2(460, 4)
	track.color = Color("343749")
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(track)
	_progress = ColorRect.new()
	_progress.size = Vector2(0, 4)
	_progress.color = MINT
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(_progress)
	_text("%s  →  %s" % [_from_name, _to_name], Rect2(34, 642, 544, 27), 14, Color("c1b6c8"))
	skip_button = Button.new()
	skip_button.name = "SkipTravel"
	skip_button.text = "Skip travel · Space / Escape"
	skip_button.position = Vector2(593, 633)
	skip_button.size = Vector2(372, 43)
	skip_button.add_theme_font_override("font", _body_font)
	skip_button.add_theme_font_size_override("font_size", 18)
	skip_button.add_theme_color_override("font_color", CREAM)
	skip_button.add_theme_stylebox_override("normal", _style(Color("202c3d"), Color("536377")))
	skip_button.add_theme_stylebox_override("hover", _style(Color("304052"), MINT))
	skip_button.add_theme_stylebox_override("pressed", _style(Color("435064"), PINK))
	skip_button.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, PINK))
	skip_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	skip_button.pressed.connect(finish)
	add_child(skip_button)
	if reduced_motion:
		_departure.size = Vector2(466, STAGE_SIZE.y)
		_arrival.position = Vector2(478, 0)
		_arrival.size = Vector2(466, STAGE_SIZE.y)
		_phase_label.text = "DEPARTURE"
		var arrival_label := _text("ARRIVAL", Rect2(524, 116, 420, 31), 17)
		arrival_label.add_theme_color_override("font_shadow_color", Color.BLACK)
		arrival_label.add_theme_constant_override("shadow_offset_x", 2)
		arrival_label.add_theme_constant_override("shadow_offset_y", 2)

func _ramp(start: float, end: float, progress: float) -> float:
	return smoothstep(start, end, progress)

func _update_scene() -> void:
	var p := clampf(elapsed / duration, 0.0, 1.0)
	_progress.size.x = 460.0 * p
	if reduced_motion:
		actor.visible = false
		actor.walking = false
		_departure.modulate = Color.WHITE
		_arrival.modulate = Color.WHITE
		_progress.size.x = 460.0
		return
	var arrival_blend := _ramp(0.53, 0.72, p)
	_arrival.modulate.a = arrival_blend
	_departure.modulate.a = 1.0
	actor.visible = true
	actor.rotation = 0.0
	actor.scale = Vector2(1.15, 1.15)
	actor.modulate = Color.WHITE
	actor.walking = true
	_phase_label.text = ("LEAVING  ·  " + _from_name) if p < 0.57 else ("ARRIVING  ·  " + _to_name)
	match mode:
		"taxi": _update_taxi(p)
		"elevator": _update_elevator(p)
		"rope":
			actor.position = Vector2(lerpf(218, 718, p), 303 + sin(p * PI) * 42)
			actor.rotation = sin(p * TAU) * 0.045
			actor.scale = Vector2(0.95, 0.95)
			actor.walking = p < 0.9
		"door", "terrace":
			if _at_leftys():
				_update_leftys(p)
			elif p < 0.56:
				actor.position = Vector2(lerpf(136, 582, _ramp(0.02, 0.52, p)), 350)
				actor.modulate.a = 1.0 - _ramp(0.43, 0.54, p)
				actor.scale = Vector2.ONE * lerpf(1.2, 0.93, _ramp(0.2, 0.52, p))
			else:
				actor.position = Vector2(lerpf(219, 454, _ramp(0.62, 0.96, p)), 350)
				actor.modulate.a = _ramp(0.62, 0.7, p)
				actor.scale = Vector2.ONE * lerpf(0.95, 1.2, _ramp(0.62, 0.96, p))
			actor.walking = p < 0.96
		_:
			actor.position = Vector2(lerpf(123, 820, _ramp(0.02, 0.97, p)), 349)
			actor.walking = p < 0.97
	_backdrop.queue_redraw()
	_foreground.queue_redraw()

func _at_leftys() -> bool:
	return (_from_id == "street" and _to_id == "bar") or (_from_id == "bar" and _to_id == "street")

func _update_leftys(p: float) -> void:
	# Step into the existing illuminated doorway, shrinking with the perspective.
	var leaving := p < 0.56
	var outside := (_from_id == "street") == leaving
	var approach := _ramp(0.02, 0.51, p) if leaving else 1.0 - _ramp(0.61, 0.96, p)
	var threshold := LEFTYS_STEP if outside else Vector2(170, 338)
	var start := Vector2(114 if leaving else 555, 373) if outside else Vector2(473, 370)
	actor.position = start.lerp(threshold, approach)
	actor.facing_left = leaving and not outside
	actor.scale = Vector2.ONE * lerpf(1.13, 0.62 if outside else 0.95, approach)
	actor.modulate.a = 1.0 - _ramp(0.42, 0.54, p) if leaving else _ramp(0.61, 0.71, p)

func _drive_frame(p: float) -> Rect2:
	# Dolly into the cab during the ride. The rider, lights and hood share this frame.
	var push := _ramp(0.24, 0.8, p)
	var bounce := sin(p * 47.0) * sin(push * PI)
	var width := lerpf(957, 1190, push)
	return Rect2(-8 - 232 * push, -82 - 56 * push + 2 * bounce,
		width, width * NIGHT_DRIVE.get_height() / NIGHT_DRIVE.get_width())

func _update_taxi(p: float) -> void:
	# Boarding happens on an exterior curb, even when the departure room is indoors.
	# The car disappears fully before the destination interior can be revealed.
	_arrival.modulate.a = _ramp(0.76, 0.88, p)
	_phase_label.text = ("OUTSIDE  ·  " + _from_name) if p < 0.3 else "ON THE NEON STRIP" if p < 0.76 else ("ARRIVING  ·  " + _to_name)
	var frame := _drive_frame(p)
	if p < 0.24:
		actor.position = Vector2(lerpf(113, 413, _ramp(0.0, 0.23, p)), 356)
		actor.modulate.a = 1.0 - _ramp(0.19, 0.24, p)
	elif p < 0.77:
		actor.scale = Vector2.ONE * frame.size.x * 0.00068
		actor.position = frame.position + frame.size * Vector2(0.637, 0.462)
		actor.position.y += 127 * actor.scale.y + 1.4 * sin(p * 47.0)
		actor.modulate = Color("e4c4ff")
		actor.walking = false
		actor.modulate.a = _ramp(0.24, 0.29, p) * (1.0 - _ramp(0.66, 0.75, p))
	else:
		actor.position = Vector2(lerpf(550, 853, _ramp(0.77, 0.96, p)), 356)
		actor.modulate.a = _ramp(0.81, 0.87, p)
		actor.walking = p < 0.97

func _update_elevator(p: float) -> void:
	_arrival.modulate.a = _ramp(0.64, 0.8, p)
	actor.position = Vector2(lerpf(176, 471, _ramp(0.0, 0.26, p)), 353)
	actor.scale = Vector2.ONE * lerpf(1.15, 0.94, _ramp(0.0, 0.28, p))
	actor.walking = p < 0.27 or p > 0.78
	if p > 0.78:
		actor.position = Vector2(lerpf(471, 696, _ramp(0.78, 0.98, p)), 353)
		actor.scale = Vector2.ONE * lerpf(0.94, 1.15, _ramp(0.78, 0.98, p))

func _draw_backdrop(layer: Control) -> void:
	if reduced_motion:
		layer.draw_rect(Rect2(468, 0, 8, STAGE_SIZE.y), INK)
		return
	var p := clampf(elapsed / duration, 0.0, 1.0)
	layer.draw_rect(Rect2(Vector2.ZERO, STAGE_SIZE), Color(0.03, 0.02, 0.08, 0.16))
	if _at_leftys():
		return # The illustrated door and pavement already meet at LEFTYS_STEP.
	if mode == "taxi":
		_draw_city(layer, p)
		return
	layer.draw_rect(Rect2(0, 354, 944, 68), Color(0.035, 0.03, 0.07, 0.72))
	layer.draw_line(Vector2(0, 356), Vector2(944, 356), Color(0.96, 0.4, 0.7, 0.28), 2)
	match mode:
		"door", "terrace": _draw_door(layer, p)
		"elevator":
			layer.draw_rect(Rect2(326, 77, 292, 279), Color("252334"))
			layer.draw_rect(Rect2(343, 93, 257, 262), Color("4b3847"))
			layer.draw_rect(Rect2(348, 99, 247, 249), Color("30212f"))
			layer.draw_line(Vector2(352, 274), Vector2(590, 274), GOLD, 5)
			layer.draw_rect(Rect2(391, 54, 160, 33), Color("151822"))
			var up := _to_id in ["penthouse", "rooftop"]
			var level := int(lerpf(1, 8, _ramp(0.4, 0.66, p)))
			layer.draw_string(_title_font, Vector2(405, 77), ("UP  %02d" % level) if up else ("DOWN  %02d" % (9 - level)), HORIZONTAL_ALIGNMENT_CENTER, 132, 20, GOLD)
			layer.draw_circle(Vector2(644, 213), 14, GOLD)
			layer.draw_circle(Vector2(644, 213), 8, PINK)
		"rope": _draw_rope(layer)

func _draw_door(layer: Control, p: float) -> void:
	var departing := p < 0.6
	var x := 582.0 if departing else 205.0
	var visibility := 1.0 - _ramp(0.49, 0.61, p) if departing else _ramp(0.6, 0.73, p)
	var trim := GOLD if mode == "door" else MINT
	var door_color := Color("4a263c") if mode == "door" else Color("244444")
	layer.draw_rect(Rect2(x - 63, 127, 139, 229), Color(trim, visibility))
	layer.draw_rect(Rect2(x - 55, 135, 123, 219), Color(INK, visibility))
	# The hinged panel narrows as the player opens it.
	var openness := _ramp(0.18, 0.41, p) if departing else 1.0 - _ramp(0.78, 0.97, p)
	var panel_width := lerpf(120, 23, openness)
	layer.draw_colored_polygon(PackedVector2Array([Vector2(x - 54, 136), Vector2(x - 54 + panel_width, 136 + openness * 13), Vector2(x - 54 + panel_width, 354 - openness * 12), Vector2(x - 54, 354)]), Color(door_color, visibility))
	layer.draw_line(Vector2(x - 53, 136), Vector2(x - 53, 354), Color(trim, visibility), 3)
	layer.draw_circle(Vector2(x - 61 + panel_width, 247), 4, Color(GOLD, visibility))
	var sign := "LEFTY'S" if _to_id == "bar" else "EXIT" if _from_id == "bar" and _to_id == "street" else "WC" if _to_id == "bathroom" else "BACKSTAGE" if _to_id == "backroom" else "TERRACE" if mode == "terrace" else "THIS WAY"
	layer.draw_rect(Rect2(x - 95, 84, 196, 32), Color(INK, visibility))
	layer.draw_string(_body_font, Vector2(x - 90, 108), sign, HORIZONTAL_ALIGNMENT_CENTER, 184, 18, Color(trim, visibility))
	if mode == "terrace":
		for offset in [-110.0, 109.0]:
			layer.draw_rect(Rect2(x + offset - 17, 322, 34, 34), Color("6b4c61"))
			layer.draw_circle(Vector2(x + offset, 313), 25, Color("305343"))
			layer.draw_circle(Vector2(x + offset - 7, 287), 16, Color("457352"))

func _draw_city(layer: Control, p: float) -> void:
	var strength := 1.0 - _ramp(0.76, 0.88, p)
	if strength <= 0.0:
		return
	var frame := _drive_frame(p)
	layer.draw_texture_rect(NIGHT_DRIVE, frame, false, Color(Color.WHITE, strength))
	# The chauffeur sits just between the fuzzy dice and the lipstick print.
	var driver := frame.position + frame.size * Vector2(0.754, 0.465)
	layer.draw_set_transform(driver, 0, Vector2.ONE * frame.size.x / 1000.0)
	var shadow := Color(Color("251832"), strength)
	layer.draw_circle(Vector2.ZERO, 15, shadow, true, -1, true)
	layer.draw_circle(Vector2(1, 15), 11, shadow, true, -1, true)
	layer.draw_circle(Vector2(-13, 3), 4, shadow, true, -1, true)
	layer.draw_colored_polygon(PackedVector2Array([Vector2(-19, -12), Vector2(-16, -19),
		Vector2(12, -17), Vector2(16, -7), Vector2(-13, -8)]), shadow)
	layer.draw_line(Vector2(-16, -10), Vector2(13, -9), Color(GOLD, strength), 2, true)
	layer.draw_line(Vector2(-22, -8), Vector2(1, -7), shadow, 3, true)
	layer.draw_line(Vector2(-11, -2), Vector2(-7, 1), Color(MINT, strength), 1.5, true)
	layer.draw_line(Vector2(-1, -2), Vector2(3, 1), Color(MINT, strength), 1.5, true)
	layer.draw_set_transform(Vector2.ZERO)
	var speed := _ramp(0.24, 0.36, p) * (1.0 - _ramp(0.68, 0.76, p))
	if speed <= 0.0:
		return
	# Gold and hot-pink reflections streak towards the lens on wet asphalt.
	var vanishing := frame.position + frame.size * Vector2(0.391, 0.65)
	for i in range(24):
		var t := fposmod(i * 0.379 + p * 3.8, 1.0)
		var ray := Vector2(-508 + (i * 83) % 487, 165)
		var point := vanishing + ray * t * t
		var tint := PINK if i % 3 else GOLD
		layer.draw_line(point, point + ray * 0.24 * t, Color(tint, speed * t * 0.58), 0.6 + 3.0 * t, true)

func _draw_hood(layer: Control, p: float) -> void:
	var frame := _drive_frame(p)
	if p >= 0.24 and p < 0.75:
		# Repaint just the hood over the passenger and restore the chrome antenna.
		var edge := PackedVector2Array([Vector2(0.57, 0.519), Vector2(0.615, 0.5),
			Vector2(0.653, 0.5), Vector2(0.685, 0.514), Vector2(0.685, 0.69), Vector2(0.57, 0.69)])
		var points := PackedVector2Array()
		for uv in edge:
			points.append(frame.position + frame.size * uv)
		layer.draw_polygon(points, PackedColorArray([Color.WHITE]), edge, NIGHT_DRIVE)
		layer.draw_line(frame.position + frame.size * Vector2(0.649, 0.5),
			frame.position + frame.size * Vector2(0.663, 0.405), Color("ffebce"), 1.4, true)
	var glow := (1.0 - _ramp(0.73, 0.85, p)) * (0.7 + sin(p * 26) * 0.25)
	for uv in [Vector2(0.693, 0.61), Vector2(0.745, 0.632)]:
		var lamp: Vector2 = frame.position + frame.size * uv
		for i in range(1, 7):
			layer.draw_circle(lamp, 11 + 8 * i, Color(1, 0.78, 0.38, glow * 0.06), true, -1, true)
			layer.draw_line(lamp - Vector2(21 * i, 0), lamp + Vector2(21 * i, 0),
				Color(1, 0.94, 0.78, glow * 0.11), 7.0 / i, true)

func _draw_rope(layer: Control) -> void:
	layer.draw_rect(Rect2(130, 311, 105, 111), Color("322d41"))
	layer.draw_rect(Rect2(711, 311, 105, 111), Color("322d41"))
	for x in [178, 765]:
		layer.draw_line(Vector2(x, 202), Vector2(x, 355), Color("768797"), 7)
		layer.draw_line(Vector2(x - 42, 220), Vector2(x + 42, 220), Color("92a0ad"), 5)
	var rope := PackedVector2Array()
	var hand_rope := PackedVector2Array()
	for i in range(31):
		var t := float(i) / 30.0
		rope.append(Vector2(lerpf(185, 757, t), 311 + sin(t * PI) * 42))
		hand_rope.append(Vector2(lerpf(185, 757, t), 224 + sin(t * PI) * 26))
	layer.draw_polyline(rope, Color("493325"), 8, true)
	layer.draw_polyline(rope, GOLD, 4, true)
	layer.draw_polyline(hand_rope, GOLD, 4, true)

func _draw_foreground(layer: Control) -> void:
	if reduced_motion:
		layer.draw_rect(Rect2(1, 1, 942, 420), Color(0.88, 0.7, 0.46, 0.7), false, 2)
		return
	var p := clampf(elapsed / duration, 0.0, 1.0)
	if actor.role == "lux" and actor.walking and actor.modulate.a > 0.0:
		_boot_glints(layer)
	if mode == "taxi" and p < 0.85:
		_draw_hood(layer, p)
	elif mode == "elevator":
		var closure := _ramp(0.26, 0.4, p) * (1.0 - _ramp(0.68, 0.8, p))
		var door_width := 126.0 * closure
		layer.draw_rect(Rect2(345, 96, door_width, 260), Color("6c5662"))
		layer.draw_rect(Rect2(598 - door_width, 96, door_width, 260), Color("806975"))
		if closure > 0.01:
			layer.draw_line(Vector2(345 + door_width, 96), Vector2(345 + door_width, 356), GOLD, 2)
			layer.draw_line(Vector2(598 - door_width, 96), Vector2(598 - door_width, 356), GOLD, 2)
	# Restrained cinematic mattes and a stable gold frame. Never flash to white.
	layer.draw_rect(Rect2(0, 0, 944, 10), Color(0.02, 0.02, 0.05, 0.8))
	layer.draw_rect(Rect2(0, 412, 944, 10), Color(0.02, 0.02, 0.05, 0.8))
	layer.draw_rect(Rect2(1, 1, 942, 420), Color(0.88, 0.7, 0.46, 0.7), false, 2)

func _boot_glints(layer: Control) -> void:
	# Two staggered glints, timed to the platform boots' alternating steps.
	var forward := -1.0 if actor.facing_left else 1.0
	for i in 2:
		var t := fposmod(actor.tick * 12.0 / TAU + 0.5 * i, 1.0)
		var strength := sin(t * PI) * actor.modulate.a
		if strength < 0.04: continue
		var offset := Vector2(-forward * (25 + t * 56), -6 - t * (21 + i * 23))
		var point: Vector2 = actor.position + actor.scale * offset
		var radius: float = (11 + 3 * i) * strength * actor.scale.y
		var gold := Color("ffcc59", strength)
		layer.draw_circle(point, radius * 1.6, Color("ffac46", 0.15 * strength), true, -1, true)
		layer.draw_set_transform(point, (t - 0.5) * 0.7, Vector2.ONE * radius)
		layer.draw_colored_polygon(PackedVector2Array([
			Vector2.UP, Vector2(0.2,-0.2), Vector2(0.8,0), Vector2(0.2,0.2),
			Vector2.DOWN, Vector2(-0.2,0.2), Vector2(-0.8,0), Vector2(-0.2,-0.2)
		]), gold)
		layer.draw_set_transform(Vector2.ZERO)
		layer.draw_circle(point, radius * 0.24, Color(CREAM, strength), true, -1, true)
