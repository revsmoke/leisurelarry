extends RefCounted
## The player is a matchmaker or a sound editor. Nobody's dating life is
## awarded, and a wrong take never costs money, story progress or an invitation.

const ROUNDS := 3
const _PASS := "No match · leave both keys"

# Each charm or prop has its own button label and punchline. Only the label
# goes to the UI before the player makes a choice.
const _KEY_PAIRS := [
	{
		"title": "Hot tub time share",
		"clue": "Two women invited Bea to skinny-dip. She wants the private pool, open from midnight on. Her beehive has to be home by one.",
		"answer": "heart",
		"takes": {
			"heart": ["Jo · midnight dip", "Jo asks. Bea says yes. Two dresses hit the deck. One industrial shower cap goes on."],
			"star": ["Faye · dawn swim", "By dawn Bea will be tucked up in bed and her hair will be back on its stand. Check the time."],
			"pass": [_PASS, "One swimmer did ask for a midnight date. The beehive can still make curfew."]
		}
	},
	{
		"title": "Private screening",
		"clue": "Oscar offers a striptease for one gentleman, door shut. Both gents fancy the act. Only one got the bit about the audience.",
		"answer": "star",
		"takes": {
			"heart": ["Gus · main stage", "Gus has sold seventeen tickets. Oscar asked for an audience of one. Refunds at the bar."],
			"star": ["Dale · just us two", "Dale asks for the private show. Oscar grins. Three encores later he's nearly out of his tie."],
			"pass": [_PASS, "One gentleman requested a solo show for a solo audience. Check the guest count."]
		}
	},
	{
		"title": "Smooch à trois",
		"clue": "Rita and Fran fancy a three-way kiss with a willing guest. Just a kiss. Who's up for a little geometry on the couch?",
		"answer": "heart",
		"takes": {
			"heart": ["Kit · three-way kiss", "Three yeses. Three shades of lipstick. The first test print of the new hotel logo."],
			"star": ["Lou · kisses in pairs", "Lou wants a duet. That's one lip gloss short of this particular production."],
			"pass": [_PASS, "A third guest ordered the very same smooch. Look for a matching number."]
		}
	},
	{
		"title": "Boogie nights off",
		"clue": "Vince would love a dance with a guy who can lead. No dips, please. He's got a bad back and an excellent view of the buffet from here.",
		"answer": "star",
		"takes": {
			"heart": ["Ed · I only follow", "Two followers. They'd still be waiting for someone to start when the cleaning crew arrived."],
			"star": ["Art · I'll lead, no dips", "Art offers his hand. Vince takes it. They do the Hustle all the way to the deviled eggs."],
			"pass": [_PASS, "One fellow offered to lead and keep both men upright. A rare talent on this carpet."]
		}
	},
	{
		"title": "Satin sheets",
		"clue": "Val brought a Polaroid. They'd like a date to pose together in matching togas. All prints go home with the date. No public display.",
		"answer": "heart",
		"takes": {
			"heart": ["Sal · toga shots to keep", "Sal says yes. Val sets the timer. Somewhere in the linen closet, a maid discovers two naked mattresses."],
			"star": ["Jules · lobby photo wall", "A nice wall. A very public wall. Val wants the photos to go home with the date."],
			"pass": [_PASS, "One guest wants exactly that souvenir. Check who gets to keep the pictures."]
		}
	},
	{
		"title": "The big finish",
		"clue": "Dee Dee and her husband need a third for a dirty duet. They've got the vocals covered. Who wants to play the organ?",
		"answer": "star",
		"takes": {
			"heart": ["Lee · lead vocals", "Lee's got a hell of a range. The keyboard is still waiting for somebody's fingers."],
			"star": ["Pat · electric organ", "Pat accepts. A glorious three-way brings the house down in B flat. Someone tips the organist a pair of pants."],
			"pass": [_PASS, "One guest brought a portable organ. With a strap. Try the musicians again."]
		}
	}
]

const _KEY_PASSES := [
	{
		"title": "Do not disturb",
		"clue": "Mona wanted a midnight make-out date. New note on her key reads “Changed my mind. Solo bubble bath tonight.” Both offers came in before the update.",
		"answer": "pass",
		"takes": {
			"heart": ["Len · midnight kisses", "Len's slip matches the old note. Mona's newest word is the one that counts."],
			"star": ["Viv · a bath for two", "Mona picked a bath for one. Even the rubber duck is on standby."],
			"pass": [_PASS, "Mona gets the tub all to herself. She gives the evening five stars and the water pressure a standing ovation."]
		}
	},
	{
		"title": "The velvet rope",
		"clue": "Ray and Sol would love a third at their suite. Both of them insist on no cameras. The two offers come with some very bulky luggage.",
		"answer": "pass",
		"takes": {
			"heart": ["June · Super 8 shoot", "June needs a movie camera. Ray and Sol asked to keep the evening off film."],
			"star": ["Rod · Polaroids required", "Instant pictures still count. The boys want memories strictly between the ears."],
			"pass": [_PASS, "No cameras, no match. Ray and Sol lock the door. The only thing developing in that suite is a terrific evening."]
		}
	},
	{
		"title": "Van with benefits",
		"clue": "Dot's open to a little fooling around, but only in her van. Tonight the shag carpet makes its debut. Check where each guest wants to meet.",
		"answer": "pass",
		"takes": {
			"heart": ["Babs · my suite only", "Babs wants room service. Dot's heart is set on the shaggin' wagon."],
			"star": ["Roy · pool, no vans", "Roy gets carsick even when parked. Nobody offered Dot a van date."],
			"pass": [_PASS, "Dot keeps her keys. A solo test drive reveals the van has a much better vibrator than the motel. It's the transmission."]
		}
	}
]

const _FOLEY := [
	{
		"title": "Open House, Open Blouse",
		"clue": "The realtor's been on the market six months and on the bed six minutes. Dub the metallic twang as the mattress gives way.",
		"answer": "spring",
		"takes": {
			"spring": ["Bend a bedspring", "BOI-OI-OING! The realtor rises into frame. “That's the first offer we've had over asking.”"],
			"bell": ["Tap the desk bell", "DING! A bellhop appears with two towels. Nice entrance. Try a metal coil that can bounce."],
			"fan": ["Start the desk fan", "WHIRRR. There goes the deed. We need a twang from inside the mattress."]
		}
	},
	{
		"title": "Pipe Dreams",
		"clue": "The plumber whispers, “I charge by the hour.” Our leading man grins and pours another pound of spaghetti down the drain. Cue wet suction.",
		"answer": "plunger",
		"takes": {
			"plunger": ["Work the plunger", "SHLURP! The blockage is gone. The plumber stays for dinner. They're having salad."],
			"cork": ["Pop a champagne cork", "POP! Save that for the wrap party. We need a wet noise with some suction."],
			"zipper": ["Pull a zipper", "ZZZIP! You're two scenes early. The sink's still clogged."]
		}
	},
	{
		"title": "The Bath Less Traveled",
		"clue": "Two bombshells sink into the suds. A tiny yellow witness resurfaces between them. Give the bath toy a two-note squeak.",
		"answer": "duck",
		"takes": {
			"duck": ["Squeeze a rubber duck", "SQUEAK SQUEAK! The duck gets a close-up, a trailer and a very aggressive agent."],
			"spring": ["Bend a bedspring", "BOING! Bed's in the next room. Find something yellow that floats."],
			"maracas": ["Shake maracas", "SHAKA SHAKA! The bath salts have started a conga line. We need a squeak."]
		}
	},
	{
		"title": "Fly Me to the Moon",
		"clue": "The astronaut says, “Permission to dock?” His date says, “Granted.” Cue the rasp of tiny metal teeth parting down the front of his suit.",
		"answer": "zipper",
		"takes": {
			"zipper": ["Pull a zipper", "ZZZZIP! Mission Control reports the first successful launch from a vibrating motel bed."],
			"plunger": ["Work the plunger", "SHLURP! That's one small step for plumbing. Try a fastener with teeth."],
			"bell": ["Tap the desk bell", "DING! The steward wheels in a drinks cart. Wrong kind of flight. Listen to the suit."]
		}
	},
	{
		"title": "Brut Force",
		"clue": "A newlywed aims the bubbly away from the chandelier. The director wants one explosive pop followed by the faint hiss of fizz.",
		"answer": "cork",
		"takes": {
			"cork": ["Pop a champagne cork", "POP! The cork hits the dimmer. Cheapest fade to black in motion picture history."],
			"fan": ["Start the desk fan", "WHIRRR. You've got plenty of air and no bubbles. Find the bottle."],
			"duck": ["Squeeze a rubber duck", "SQUEAK! The duck is demanding a sequel. We need a single pop."]
		}
	},
	{
		"title": "Going Down?",
		"clue": "A bellhop and a lounge singer disappear below the reception desk. The next guest wants service. Give us one bright, ringing ding.",
		"answer": "bell",
		"takes": {
			"bell": ["Tap the desk bell", "DING! Two heads pop up. “We were looking for a pen.” The hotel switches to pencils."],
			"spring": ["Bend a bedspring", "BOING! The mattress has its own billing. We need the little thing that summons staff."],
			"zipper": ["Pull a zipper", "ZZZIP! That's the director's cut. Find the chime on the desk."]
		}
	},
	{
		"title": "The Big Shake",
		"clue": "The disco instructor says, “Watch my hips.” Apparently the sound man did. Replace three missing rattles from the percussion section.",
		"answer": "maracas",
		"takes": {
			"maracas": ["Shake maracas", "SHAKA SHAKA SHA! Two gourds and a pair of satin hot pants have just gone platinum."],
			"cork": ["Pop a champagne cork", "POP! One beat. We need three shakes of something musical."],
			"plunger": ["Work the plunger", "SHLURP! The drummer quits in disgust. Try a pair of rattles."]
		}
	},
	{
		"title": "Hot Under the Collar",
		"clue": "The secretary leans across the desk. Her blouse ripples in a breeze. Dub the soft electric whir that sends the boss's toupee into the in-tray.",
		"answer": "fan",
		"takes": {
			"fan": ["Start the desk fan", "WHIRRR! She stamps the toupee RECEIVED and files it under P for Piece."],
			"maracas": ["Shake maracas", "SHAKA SHA! Payroll is dancing. The hairpiece needs something with spinning blades."],
			"duck": ["Squeeze a rubber duck", "SQUEAK! That's an HR meeting all by itself. Find an electric breeze."]
		}
	}
]

var _rng := RandomNumberGenerator.new()
var _mode := ""
var _deck: Array = []
var _index := 0
var _deal := 0
var _options: Array[Dictionary] = []
var _feedback := ""
var _last_choice := ""
var _solved := false
var _mistakes := 0

func start(game_mode: String, seed_value: int = -1) -> void:
	if game_mode not in ["keys", "foley"]: return
	if seed_value < 0: _rng.randomize()
	else: _rng.seed = seed_value
	_mode = game_mode
	_index = 0
	_deal += 1
	_mistakes = 0
	_deck.clear()
	if _mode == "keys":
		# Every hand includes at least one match and one respectful pass.
		var pairs := _KEY_PAIRS.duplicate()
		var passes := _KEY_PASSES.duplicate()
		_deck.append(_draw(pairs))
		_deck.append(_draw(passes))
		_deck.append(_draw(pairs + passes))
		_shuffle(_deck)
	else:
		var films := _FOLEY.duplicate()
		for i in range(ROUNDS): _deck.append(_draw(films))
	_begin_round()

func _draw(cards: Array) -> Dictionary:
	return cards.pop_at(_rng.randi_range(0, cards.size() - 1))

func _shuffle(values: Array) -> void:
	for i in range(values.size() - 1, 0, -1):
		var other := _rng.randi_range(0, i)
		var tmp = values[i]
		values[i] = values[other]
		values[other] = tmp

func _begin_round() -> void:
	_solved = false
	_feedback = ""
	_last_choice = ""
	_options.clear()
	var takes: Dictionary = _deck[_index].takes
	var icons := takes.keys()
	_shuffle(icons)
	for icon in icons:
		# A stale button from a previous round or rematch cannot play this card.
		var id := "%s_%d_%d_%d" % [_mode, _deal, _index, _options.size()]
		_options.append({"id": id, "icon": icon, "label": takes[icon][0]})

func view() -> Dictionary:
	if _deck.is_empty(): return {}
	var card: Dictionary = _deck[_index]
	return {
		"mode": _mode, "round": _index + 1, "total": ROUNDS,
		"title": card.title, "clue": card.clue, "options": _options.duplicate(true),
		"feedback": _feedback, "last_choice": _last_choice, "mistakes": _mistakes,
		"solved": _solved, "complete": _solved and _index + 1 == ROUNDS
	}

func choose(id: String) -> bool:
	if _solved: return false
	for option in _options:
		if option.id != id: continue
		var card: Dictionary = _deck[_index]
		_last_choice = id
		_feedback = card.takes[option.icon][1]
		_solved = option.icon == card.answer
		if not _solved: _mistakes += 1
		return _solved
	return false

func advance() -> bool:
	if not _solved or _index + 1 >= ROUNDS: return false
	_index += 1
	_begin_round()
	return true
