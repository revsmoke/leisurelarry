extends RefCounted
## Winners keep their main ending. This is a separate, once-per-evening scorecard.
const GAMES := ["limbo", "laundry", "dive"]
const SECRETS := ["cement", "towels", "shorts", "hotline"]
const TITLES := ["Strip Limbo", "Strip Laundry", "Strip High Dive"]
const GAGS := ["Walk of Shame", "The mixed load", "A very small tip", "Dial-a-Moan"]
const NOTES := {
	"limbo": "Cleared Didi’s three limbo bars. The fruit hat lost a few cherries.",
	"laundry": "Stripped Pinky down to bare plastic. Six pairs and no commitment.",
	"dive": "Landed all three dives. The duck now has its own stunt double.",
	"cement": "Left a perfect ass print on the Walk of Shame.",
	"towels": "Put towels 06 and 09 together. The spin cycle will never be the same.",
	"shorts": "Fished the bellhop’s lucky shorts off the line. The duck kept the change.",
	"hotline": "Reached Dial-a-Moan. The hotel’s complaint line has a very satisfied customer.",
}
const HINTS := [
	"Didi knows how low you can go. Try going all the way to 100.",
	"Two towels spell the number of Didi’s room. Lift them together.",
	"The bellhop hangs his shorts out on dive two. Try a high lob.",
	"Win all three games. Then ask the guest at the pool phone for a good time."
]
# Lines specific to the actual guests recalled for the credits, in any seat.
const GOSSIP := {
	"dancer": "The accountants want me back. They’ve never seen anybody get so much mileage out of a deductible G-string.",
	"party_host": "We tried Strip Bingo. A woman yelled “I’ve got the whole row!” and four gentlemen put up their hands.",
	"party_cabbie": "I woke up with a phone number on my thigh. Called it. My own dispatcher asked where the hell I was.",
	"party_shark": "I taught a honeymoon couple how to put English on their balls. Now they’re calling them bollocks.",
	"bar_kit": "Our jukebox dedication made the charts. Number two with a bullet. Number one with the people in the next booth.",
	"bar_rox": "I’m off the clock. A client asked for the girlfriend experience, so I borrowed the car and came here.",
	"bar_bo": "They want my recipe for a breakfast quickie. I said beat two eggs briskly and leave the kitchen door unlocked.",
	"bar_jazz": "I played a solo in the honeymoon suite. Three encores. The sax never made it out of the case.",
	"bar_red": "I parked the bike in the bridal suite. Something in that room ought to be able to go all night.",
	"lounge_date": "They asked me for a quick costume change. I had the chorus line down to their union cards in eight seconds.",
	"casino_date": "Last night I made a pair of briefs disappear. This morning the hotel wants me to do it again with the bill.",
	"garden_date": "Every couple asked for soft focus. By breakfast the lens was steamed up enough to shoot a whole wedding.",
}
var state: RefCounted
var cast: Array
var code := ""

func setup(game: RefCounted) -> void:
	state = game
	cast = game.Midnight.guests(game)
	cast.append(game.actor_profile("eve").merged({"id":"eve"}))
	# Three distinct locker numbers, repeatable from the existing saved seed.
	var rng := RandomNumberGenerator.new()
	rng.seed = game.bar_regulars.night.seed
	var pool := ["1","2","3","4","5","6","7","8","9"]
	code = ""
	for i in 3: code += str(pool.pop_at(rng.randi_range(0, pool.size()-1)))

static func unlocked(game: RefCounted) -> bool:
	return game.completed and game.flags.get("encounter_eve", false)

static func valid(flags: Dictionary, completed: bool) -> bool:
	for key: String in flags:
		if not key.begins_with("sunrise_"): continue
		var id := key.trim_prefix("sunrise_")
		if id not in GAMES and id not in SECRETS: return false
		if flags[key] and (not completed or not flags.get("encounter_eve", false)): return false
	if flags.get("sunrise_hotline", false):
		for mode in GAMES:
			if not flags.get("sunrise_" + mode, false): return false
	return true

func got(id: String) -> bool:
	return state.flags.get("sunrise_" + id, false)

func wins() -> int:
	return GAMES.filter(got).size()

func secrets() -> int:
	return SECRETS.filter(got).size()

func points() -> int:
	return wins() * 10 + secrets() * 5

func extension() -> String:
	var digits := ""
	for i in 3: digits += code[i] if got(GAMES[i]) else "?"
	return digits

func record(id: String) -> String:
	if not unlocked(state) or got(id) or not NOTES.has(id): return ""
	if id == "hotline" and wins() < 3: return ""
	state.flags["sunrise_" + id] = true
	var result: String = NOTES[id]
	if id in GAMES: result += " Pool phone digit %d is %s." % [GAMES.find(id)+1, code[GAMES.find(id)]]
	state._note("Sunrise Swim Club · " + result)
	return result

func greeting(index: int) -> String:
	if index == 4:
		if state.flags.get("cultivar_named",false):
			return "“Midlife Crisps.” I can’t believe I let you name my apple. I’m keeping you well away from my kumquats."
		return "I’ve had breakfast in bed before. That was the first time anybody grew it from scratch."
	var id: String = cast[index].id
	if id == "dancer" and state.flags.get("midnight_foley", false):
		return "You did a hell of a job on sound last night. Just so we’re clear, I unplugged that bedspring at four."
	var regular: Dictionary = state.bar_regulars.night.progress.get(id,{})
	if regular.get("encounter",false) or state.flags.get("party_encounter_" + id, false) or state.flags.get("encounter_" + id, false):
		return "That nightcap was something else. I put your cuff link in the lost and found. Under “objects in the mirror are larger than they appear.”"
	return GOSSIP[id]

func pitch(index: int) -> String:
	if index == 4: return "“Sunday’s a date, {player}. In the meantime I’ve got a double lounger and a very single towel.”"
	if index == 3:
		if wins() == 3: return "“You got all three digits! Dial them in game order. Ask for a good time. If it’s my mother, hang up.”"
		return "“That phone’s for guests who want a good time. Each game you win gives you a digit. Collect all three.”"
	if got(GAMES[index]): return "“You’ve got my digit. %s. Want another go? The towel service has given up trying to stop us.”" % code[index]
	return [
		"“Strip Limbo. I lose one prop for every bar you clear. If my fruit hat goes, please catch the melons.”",
		"“Strip Laundry. Match the accessories under the towels to undress Pinky. She’s an inflatable. She likes being blown up.”",
		"“Strip High Dive. You land the duck in the ring, I lose an accessory. This is the only pool in town where you can get a little headwind.”"
	][index]
