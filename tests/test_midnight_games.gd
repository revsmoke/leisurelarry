extends SceneTree
## Seeded rule checks. The fixtures deliberately know the answers. They
## are independent of the model data and aren't sent to any player.
const Games = preload("res://scripts/midnight_games.gd")
const Sounds = preload("res://scripts/foley_sounds.gd")
const MATCHES := {
	"Hot tub time share": "Jo · midnight dip",
	"Private screening": "Dale · just us two",
	"Smooch à trois": "Kit · three-way kiss",
	"Boogie nights off": "Art · I'll lead, no dips",
	"Satin sheets": "Sal · toga shots to keep",
	"The big finish": "Pat · electric organ",
	"Do not disturb": "No match · leave both keys",
	"The velvet rope": "No match · leave both keys",
	"Van with benefits": "No match · leave both keys"
}
const EFFECTS := {
	"Open House, Open Blouse": "spring",
	"Pipe Dreams": "plunger",
	"The Bath Less Traveled": "duck",
	"Fly Me to the Moon": "zipper",
	"Brut Force": "cork",
	"Going Down?": "bell",
	"The Big Shake": "maracas",
	"Hot Under the Collar": "fan"
}
var checks := 0
var failures := 0

func _init() -> void:
	_run.call_deferred()

func _check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + description)

func _run() -> void:
	var game := Games.new()
	game.start("bogus")
	_check(game.view().is_empty() and not game.choose("") and not game.advance(), "No moves on unopened tables")
	for mode in ["keys", "foley"]: _play(mode)
	_sound_checks()
	print("Midnight games: %d checks, %d failures. 32 seeds per table, 17 scenes, 11 sounds." % [checks, failures])
	quit(1 if failures else 0)

func _play(mode: String) -> void:
	var seen := {}
	var answer_positions := {}
	for seed_value in range(32):
		var game := Games.new()
		var twin := Games.new()
		game.start(mode, seed_value)
		twin.start(mode, seed_value)
		var used := {}
		var stale_id := ""
		var passes := 0
		for n in range(3):
			var state := game.view()
			var title: String = state.title
			# The twin takes the same route without any wrong guesses. Retrying
			# must never change the next deal or introduce an extra requirement.
			var perfect := twin.view()
			_check(perfect.mistakes == 0 and perfect.options == state.options and perfect.title == state.title, "Retries preserve the seeded deal")
			_check(state.round == n + 1 and state.total == 3 and state.mode == mode and not used.has(title), "Three distinct rounds")
			used[title] = true
			seen[title] = true
			_check(not state.solved and not state.complete and state.feedback.is_empty() and state.last_choice.is_empty(), "Fresh cue starts clean")
			_check(state.options.size() == 3 and not state.has("answer") and not state.has("takes"), "Player sees just three choices")
			_check(not state.clue.is_empty() and state.clue.length() <= 190, title + " clue fits the panel")
			game.start("nonsense", seed_value)
			_check(not game.choose(stale_id) and not game.advance() and game.view() == state, "Unknown moves and stale answers cannot change the board")
			var exposed := game.view()
			exposed.options[0].label = "rewrite"
			exposed.options.clear()
			_check(game.view() == state, "UI receives an independent snapshot")
			var answer := ""
			var icons := {}
			var ids := {}
			var replies := {}
			var misses: int = state.mistakes
			for i in range(state.options.size()):
				var option: Dictionary = state.options[i]
				_check(not option.label.is_empty() and option.label.length() <= 32, title + " option label fits")
				_check(not ids.has(option.id) and not icons.has(option.icon), title + " distinct buttons and illustrations")
				ids[option.id] = true
				icons[option.icon] = true
				var match_label: bool = MATCHES.get(title) == option.label if mode == "keys" else EFFECTS.get(title) == option.icon
				if match_label:
					_check(answer.is_empty(), title + " single solution")
					answer = option.id
					answer_positions[i] = true
					if option.icon == "pass": passes += 1
					continue
				_check(not game.choose(option.id), title + " wrong choice returns false")
				misses += 1
				var retry := game.view()
				_check(not retry.solved and not retry.complete and not game.advance() and retry.options == state.options, title + " feedback keeps the same choices")
				_check(retry.last_choice == option.id and retry.mistakes == misses, title + " tracks the last prop")
				_check(not retry.feedback.is_empty() and retry.feedback.length() <= 155, title + " explains a miss")
				replies[retry.feedback] = true
			if mode == "keys":
				_check(icons.has_all(["heart", "star", "pass"]), "No match is always present")
			_check(not answer.is_empty() and game.choose(answer) and twin.choose(answer), title + " accepts the solution first try and after retries")
			var result := game.view()
			_check(result.solved and result.last_choice == answer and result.complete == (n == 2) and twin.view().complete == result.complete, title + " terminal state timing")
			_check(result.mistakes == 2 * (n + 1), "Only wrong guesses count towards the total")
			_check(not result.feedback.is_empty() and result.feedback.length() <= 155, title + " win punchline")
			replies[result.feedback] = true
			_check(replies.size() == 3, title + " three different gags")
			for id in ids:
				_check(not game.choose(id) and game.view() == result, "Resolved rounds are immutable")
			stale_id = answer
			_check(game.advance() == (n < 2) and twin.advance() == (n < 2), "Only a solved non-final round can advance")
		if mode == "keys": _check(passes in [1, 2], "Each deal includes a valid match and a valid pass")
		game.start(mode, seed_value)
		_check(not game.choose(stale_id) and game.view().round == 1 and game.view().mistakes == 0, "Rematch resets the game")
	_check(seen.size() == (MATCHES.size() if mode == "keys" else EFFECTS.size()), "Seed samples cover the authored deck")
	_check(answer_positions.size() == 3, "Answer button positions vary")

func _sound_checks() -> void:
	_check(Sounds.effect("unknown") == null, "Unknown props make no sound")
	var hashes := {}
	for icon in EFFECTS.values() + ["heart", "star", "pass"]:
		var cue := Sounds.effect(icon)
		_check(cue != null and cue == Sounds.effect(icon), icon + " lazily reuses the same sample")
		_check(cue.get_length() > 0.25 and cue.get_length() < 0.9 and cue.loop_mode == AudioStreamWAV.LOOP_DISABLED, "Short non-looping effect")
		var pcm := cue.data
		var peak := 0
		for i in range(0, pcm.size(), 2): peak = maxi(peak, absi(pcm.decode_s16(i)))
		_check(peak > 3500 and peak < 32767 and pcm.decode_s16(0) == 0 and pcm.decode_s16(pcm.size() - 2) == 0, icon + " audible signal with clean endpoints")
		hashes[hash(pcm)] = true
	_check(hashes.size() == 11, "All effects are distinct")
