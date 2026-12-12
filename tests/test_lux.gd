extends SceneTree
## Informed, seeded campaign routes through the game model and offline tables.
## Save fixtures are private to this process. No browser or production save access.
const Game = preload("res://scripts/game_state.gd")
const Table = preload("res://scripts/party_games.gd")
const Club = preload("res://scripts/sunrise.gd")
var save_path := "user://lux-routes-%d.json" % OS.get_process_id()
var game: Game
var checks := 0
var failures := 0
var route := ""

func _init() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + route + " / " + message)

func _check_line(line: String, action: String) -> void:
	var resolved := not line.contains("{player") and not line.contains("{finale")
	check(resolved and not line.contains("Larry") and not line.contains("Lisa"), "Personalized text for " + action)

func _choose(id: String) -> String:
	check(game.dialogue_options().any(func(choice): return choice.id == id), "Offered " + id)
	var reply := game.choose_dialogue(id)
	_check_line(reply, id)
	return reply

func _play(commands: Array) -> void:
	for command: String in commands:
		var reply := game.command(command)
		if command.begins_with("go "):
			check(game.room == command.trim_prefix("go "), "Travel via " + command)
		_check_line(reply, command)

func _talk(id: String) -> void:
	var person := game.actor_profile(id)
	check(str(game.get_hotspot(id).get("label", "")).begins_with(person.name), "Visible label for " + id)
	var reply := game.command("talk " + person.name)
	_check_line(reply, id)
	check(game.get_dialogue_target() == id and reply.contains(person.name), "Talk by name to " + id)

func _encounter(id: String, action: String) -> void:
	var person := game.actor_profile(id)
	var before := game.score
	check(game.consume_encounter().is_empty(), "No automatic encounter with " + id)
	_choose(action % "flirt")
	_choose(action % "decline")
	check(game.consume_encounter().is_empty(), "Free to decline " + id)
	_choose(action % "flirt")
	_choose(action % "accept")
	var event := game.consume_encounter()
	check(event.get("partner") == id and event.name == person.name and event.gender == person.gender, "Matching partner for " + id)
	check(str(event.get("caption", "")).contains(game.finale_name()), "Rooftop goal after " + id)
	check(not game.completed and game.score == before, "Optional detour with " + id)

func _host(id: String) -> void:
	_talk(id)
	var prefix := "party|" + id + "|"
	_choose(prefix + "play")
	check(game.consume_party_game() == id, "Open table for " + id)
	var table := Table.new()
	var mode := Game.PartyHosts.mode_for(id)
	check(table.setup(mode, 17), "Set up " + mode)
	for i in table.view().rounds:
		if i > 0: check(table.act("next"), "Next round of " + mode)
		check(table.act({"poker": "draw", "never": "pass", "pool": "shoot"}[mode]), "Play " + mode)
	var result := table.view()
	check(result.finished, "Complete " + mode)
	if not result.finished: return
	game.record_party_game(id, result.status)
	_talk(id)
	_encounter(id, prefix + "%s")

func _bar() -> void:
	_play(["go bar"])
	for id in Game.BarRegulars.IDS: _talk(id)
	_play(["go street", "take newspaper", "read newspaper", "go alley", "look busker", "go street",
		"go hotel", "look guestbook", "go street", "go shop", "look magazines", "go street", "go bar"])
	for id in Game.BarRegulars.IDS:
		_talk(id)
		var prefix := "bar|" + str(id) + "|"
		_choose(prefix + "clue")
		var variant: int = game.bar_regulars.night.variants[id]
		for pick in Game.BarRegulars.PUZZLES[id][variant].answer:
			_choose(prefix + "pick_" + pick)
		_encounter(id, prefix + "%s")
	check(game.cash == 60, "One accepted appointment and no declined fees")

func _date(id: String) -> void:
	game.interact(Game.DATE_CLUES[id], "look")
	_talk(id)
	_choose("date_solve_" + id)
	_encounter(id, "date_%s_" + id)

func _restore() -> void:
	var original := game
	check(original.save_game(save_path).contains("saved"), "Save Lux")
	game = Game.new()
	check(game.load_game(save_path).contains("restored"), "Restore Lux")
	check(game.profile == original.profile and game.player_name() == "Lux", "Saved identity and preferences")
	check(game.room == original.room and game.flags == original.flags and game.journal == original.journal, "Progress and journal")
	check(game.bar_regulars.snapshot() == original.bar_regulars.snapshot(), "Bar stories")
	for id in Game.DATE_IDS + Game.PartyHosts.IDS + Game.BarRegulars.IDS + ["player", "eve"]:
		check(game.actor_profile(id) == original.actor_profile(id), "Casting after load for " + id)

func _evening(preference: String, partner: String, classic: bool) -> void:
	route = preference + " / " + partner
	game = Game.new()
	game.new_game(73 if classic else 19)
	if preference == "bisexual":
		game.configure_profile("lux", preference, partner.to_lower())
	else:
		game.configure_profile("lux", preference)
	var gender := "female" if partner == "Eve" else "male"
	check(game.player_name() == "Lux" and game.player_gender() == "nonbinary", "Lead")
	check(game.actor_profile("player").role == "lux", "Playable role")
	check(game.present("{player_subject}/{player_object}/{player_possessive}") == "they/them/their", "Pronouns")
	check(game.present("{player_Person}") == "Person", "Neutral billing")
	check(game.finale_name() == partner and game.finale_gender() == gender, "Date")
	check(game.actor_profile("eve").role == partner.to_lower(), "Rooftop role")
	check(game.objective().contains(partner) and game.journal[0].contains(partner), "Opening objective")
	check(game.rooms.rooftop.name == partner + "'s Rooftop" and game.items.apple.description.contains(partner), "Map and pockets")
	for group in [Game.DATE_IDS, Game.BarRegulars.IDS, Game.PartyHosts.IDS]:
		var genders := {}
		for id in group:
			check(game.is_eligible_partner(id), "Compatible partner " + id)
			genders[game.actor_profile(id).gender] = true
		if preference == "bisexual":
			check(genders.size() == 2 and genders.has("male") and genders.has("female"), "Mixed cast " + str(group))
		else:
			check(genders.keys() == [gender], "Single preference " + str(group))
	check(not game.is_eligible_partner("bartender"), "Other townsfolk remain outside dating routes")
	_host("party_cabbie")
	_bar()
	_play(["buy whiskey", "give whiskey to regular", "go bathroom", "read graffiti", "take ring",
		"go bar", "bellybutton", "use remote on tv", "go backroom", "take candy"])
	_date("lounge_date")
	_play(["go bar", "go street", "buy flowers", "go casino", "take pass", "play slots"])
	_date("casino_date")
	_restore()
	game.configure_profile("larry", "homosexual")
	check(game.player_name() == "Lux" and game.finale_name() == partner, "No mid-story changes")
	_play(["go street", "go disco"])
	_host("party_shark")
	_play(["talk didi", "dance"])
	if classic:
		_play(["give ring to didi", "give flowers to didi", "give candy to didi", "use phone",
			"go street", "go shop", "buy wine", "go street", "go alley", "give wine to busker", "take mallet",
			"go street", "go disco", "use knife on spare rope", "go street", "go bar", "go backroom",
			"use rope on railing", "go balcony", "use mallet on window", "take voucher", "go backroom",
			"go bar", "go street", "go shop", "use voucher on espresso machine"])
	else:
		_choose("rehearsal_start")
		_choose("rehearsal_correct")
		_choose("show_start")
		_choose("show_next")
		_choose("show_next")
		_choose("show_next")
		_play(["use phone"])
		_choose("manager_setup")
		_choose("manager_intro")
	_play(["go street", "go alley", "take apple core", "use apple core", "go street", "go hotel"])
	_host("party_host")
	if classic: _play(["give coffee to receptionist"])
	else:
		_play(["talk receptionist"])
		_choose("hotel_introduction")
	_play(["go garden"])
	_date("garden_date")
	_play(["take stool", "plant seeds", "go hotel", "go penthouse", "use stool on cabinet", "take pitcher",
		"fill pitcher", "go hotel", "go garden", "water planter", "take apple", "go hotel", "go penthouse", "go rooftop"])
	_talk("eve")
	_choose("eve_story")
	_choose("eve_gardens")
	_play(["give apple to " + partner, "talk " + partner])
	_choose("ending_friends")
	check(not Club.unlocked(game) and not game.completed, "Friends leaves the evening open")
	var result := _choose("ending_flirt")
	check(game.completed and result.contains("Lux") and result.contains(partner), "Earned ending")
	if classic: check(game.score == 100, "Full exploration score")
	var finale := game.consume_encounter()
	check(finale.get("finale", false) and finale.name == partner and finale.caption.contains("Lux"), "Finale")
	_check_line(game.epilogue(), "credits")
	_check_line(game.command("journal"), "notebook")
	_restore()
	check(game.consume_encounter().is_empty() and game.finale_event() == finale, "Replay is available and optional")
	check(Club.unlocked(game), "Unlocked Sunrise Swim Club")
	var club := Club.new()
	club.setup(game)
	check(club.cast.size() == 5 and club.cast[4].name == partner and club.cast[4].gender == gender, "Deck companion")
	check(game.present(club.pitch(4)).contains("Lux"), "Personalized poolside invitation")
	for i in range(1, 4):
		var guest: Dictionary = club.cast[i]
		check(guest.name == game.actor_profile(guest.id).name and guest.gender == game.actor_profile(guest.id).gender, "Returning guest " + guest.id)

func _invalid_saves() -> void:
	route = "profile validation"
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	var original := game.profile.duplicate()
	for profile in [
		{"character": "lux", "orientation": "unknown", "finale": "eve"},
		{"character": "lux", "orientation": "bisexual", "finale": "unknown"},
		{"character": "lux", "orientation": "bisexual"},
		{"character": "lux", "orientation": "women", "finale": "adam"},
		{"character": "lux", "orientation": "men", "finale": "eve"},
		{"character": "lisa", "orientation": "women"},
	]:
		data.profile = profile
		var file := FileAccess.open(save_path, FileAccess.WRITE)
		file.store_string(JSON.stringify(data))
		file.close()
		check(game.load_game(save_path).contains("unchanged") and game.profile == original and game.completed, "Reject " + str(profile))

func _run() -> void:
	var fresh := Game.new()
	fresh.configure_profile("lux", "bisexual")
	check(fresh.finale_name() == "Eve", "Default bisexual date")
	_evening("bisexual", "Eve", true)
	_evening("bisexual", "Adam", false)
	_evening("women", "Eve", false)
	_evening("men", "Adam", true)
	_invalid_saves()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	print("Lux routes: %d checks, %d failures." % [checks, failures])
	quit(1 if failures else 0)
