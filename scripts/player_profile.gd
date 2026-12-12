extends RefCounted
## A profile stores the player's choices. Casting and dialogue both read the
## same rules, including the separate rooftop choice for bisexual Lux.
const LEADS := ["larry", "lisa", "lux"]
const CLASSIC := ["heterosexual", "homosexual", "bisexual"]
const LUX := ["women", "men", "bisexual"]
const GENDERS := {"larry": "male", "lisa": "female", "lux": "nonbinary"}
const PRONOUNS := {
	"larry": {"subject": "he", "object": "him", "possessive": "his", "person": "man"},
	"lisa": {"subject": "she", "object": "her", "possessive": "her", "person": "woman"},
	"lux": {"subject": "they", "object": "them", "possessive": "their", "person": "person"}
}

static func make(character: String, orientation: String, finale := "eve") -> Dictionary:
	if character not in LEADS: character = "larry"
	var options := LUX if character == "lux" else CLASSIC
	var profile := {"character": character, "orientation": orientation if orientation in options else "bisexual"}
	if character == "lux":
		var adam := orientation == "men" or (orientation == "bisexual" and finale == "adam")
		profile.finale = "adam" if adam else "eve"
	return profile

static func valid(saved: Variant) -> bool:
	if not saved is Dictionary or saved.get("character") not in LEADS: return false
	if saved.character != "lux": return saved.get("orientation") in CLASSIC and not saved.has("finale")
	if saved.get("orientation") not in LUX or saved.get("finale") not in ["adam", "eve"]: return false
	return saved.finale == make("lux", saved.orientation, saved.finale).finale

static func name_for(profile: Dictionary) -> String:
	return str(profile.get("character", "larry")).capitalize()

static func gender_for(profile: Dictionary) -> String:
	return GENDERS.get(profile.get("character"), "male")

static func finale_gender(profile: Dictionary) -> String:
	var orientation: String = profile.get("orientation", "bisexual")
	if profile.get("character") == "lux":
		if orientation == "men": return "male"
		if orientation == "women": return "female"
		return "male" if profile.get("finale") == "adam" else "female"
	if orientation == "homosexual": return gender_for(profile)
	return "male" if gender_for(profile) == "female" else "female"

static func finale_name(profile: Dictionary) -> String:
	return "Adam" if finale_gender(profile) == "male" else "Eve"

static func cast_gender(profile: Dictionary, mixed_cast_gender: String) -> String:
	if profile.get("orientation", "bisexual") == "bisexual": return mixed_cast_gender
	return finale_gender(profile)
