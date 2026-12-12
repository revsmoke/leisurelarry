extends RefCounted
## A single visit to the after-show suite. Only milestones persist in the evening.
## Nothing in the drawing, audio or replay path can award a stamp or an encounter.
const Games = preload("res://scripts/midnight_games.gd")
const FOILS := ["pink", "blue"]
const SHAPES := ["heart", "star", "lips"]
const SHAPE_HINTS := ["Cupid's favorite target", "five points and a dressing room of its own", "a kiss you can put in your mouth"]
const FOIL_HINTS := ["pink as a flamingo's bare ass", "blue as the motel pool before the bachelor party"]

signal milestone(note: String)
var match_game := Games.new()
var page := "suite"
var sweets: Array[Dictionary] = []
var picked := -1
var _foil: int
var _shape: int
var _state: RefCounted

func setup(state: RefCounted) -> void:
	_state = state
	# The identity of the winning bonbon is fixed for the night, even after
	# reloading between stamps. The two clues always identify exactly one.
	var n: int = state.bar_regulars.night.seed % 6
	_foil = n / 3
	_shape = n % 3
	sweets.clear()
	for foil in FOILS:
		for shape in SHAPES:
			sweets.append({"foil": foil, "shape": shape, "label": foil.capitalize() + " " + shape})
	page = "suite"
	picked = -1

func earned(key: String) -> bool:
	return _state.flags.get("midnight_" + key, false)

func _record(key: String, note: String) -> void:
	if earned(key): return
	_state.flags["midnight_" + key] = true
	_state._note(note)
	milestone.emit(_state.present(note))

func stamp(mode: String) -> String:
	if mode == "keys": return "The shape is " + SHAPE_HINTS[_shape] + "."
	return "The foil is " + FOIL_HINTS[_foil] + "."

func progress() -> String:
	if earned("ticket"): return "GOLDEN TICKET    /    ADMIT ONE"
	var count := int(earned("keys")) + int(earned("foley"))
	return "%d / 2   WRAPPER CLUES" % count

func enter(which: String) -> bool:
	if which == "suite":
		page = which
		return true
	if page != "suite": return false
	match which:
		"keys", "foley":
			match_game.start(which)
		"tin":
			if not (earned("keys") and earned("foley")): return false
			picked = _foil * SHAPES.size() + _shape if earned("ticket") else -1
		"velvet":
			if not earned("ticket"): return false
		_: return false
	page = which
	return true

func choose(id: String) -> bool:
	if page not in ["keys", "foley"] or not match_game.choose(id): return false
	if match_game.view().complete:
		var title := "Key Party" if page == "keys" else "Skin Flick Foley"
		_record(page, "Room 69 · " + title + " wrapped. " + stamp(page) + " Take both clues to the chocolate tin at Didi's after-party.")
	return true

func unwrap(index: int) -> bool:
	if page != "tin" or earned("ticket") or index < 0 or index >= sweets.size(): return false
	picked = index
	if sweets[index].shape != SHAPES[_shape] or sweets[index].foil != FOILS[_foil]: return false
	_record("ticket", "A Golden Ticket inside a " + sweets[index].label.to_lower() + "! The Velvet Rope in Room 69 is open. Return through the hotel's party host any time.")
	return true

func join(choice: String) -> bool:
	if page != "velvet" or not earned("ticket") or choice not in ["dance", "orgy"]: return false
	page = choice
	if choice == "orgy":
		_record(choice, "{player} joined the Room 69 orgy by mutual invitation. Nobody counted heads. Somebody counted the shoes twice.")
	else:
		_record(choice, "{player} led Room 69's conga through the revolving door. The fire marshal is still going round.")
	return true

static func guests(game: RefCounted) -> Array:
	# Give a familiar face a curtain call, whether they flirted or simply helped.
	var cast := ["dancer"]
	for id in game.bar_regulars.night.seating:
		if game.bar_regulars.night.progress[id].solved: cast.append(id)
	for id in game.PartyHosts.IDS:
		if game.flags.get("party_played_" + id, false): cast.append(id)
	for id in game.DATE_IDS:
		if game.flags.get("date_solved_" + id, false): cast.append(id)
	for id in ["party_host", "party_shark", "party_cabbie"]:
		if not cast.has(id): cast.append(id)
	var result := []
	for id in cast.slice(0, 4):
		result.append(game.actor_profile(id).merged({"id": id}))
	return result

static func valid(flags: Dictionary) -> bool:
	if flags.get("midnight_ticket", false) and not (flags.get("midnight_foley", false) and flags.get("midnight_keys", false)): return false
	return flags.get("midnight_ticket", false) or not (flags.get("midnight_dance", false) or flags.get("midnight_orgy", false))
