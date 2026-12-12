extends RefCounted
## A paper puppet drawn from original vector shapes. Draw each layer at twice
## native resolution once, then reuse it through a whole gesture or walk.
const Bar = preload("res://scripts/bar_actor_art.gd")
const Party = preload("res://scripts/party_actor_art.gd")
const Lux = preload("res://scripts/lux_art.gd")
const INK := "#211632"
const CREAM := "#fff7df"
const GOLD := "#ffcc50"
const PINK := "#f24478"
const AQUA := "#42f7e5"
const LOOKS := {
	# Hair, jacket, shirt, trousers. The hair defines the character even in a robe.
	"larry": ["231931", "fffaed", "14c6c6", "fff8de"],
	"lisa": ["9b374b", "fffaed", "ef3586", "fff8de"],
	"lux": ["f6602c", "b99bff", "1ed4c9", "bca1ff"],
	"adam": ["693433", "06afa8", "fdf9d6", "3c3d5f"],
	"eve": ["862343", "fa397a", "ff7b98", "ff4479"],
	"dancer": ["fdac44", "21dbcd", "153354", "175085"],
	"cashier": ["493050", "882c59", "fff8da", "2c1f3d"],
	"receptionist": ["c05f38", "4267cc", "ffcf89", "333c85"],
	"busker": ["332543", "813768", "54ddd8", "1d2446"],
	"clerk": ["612d28", "fe7040", "fde3a7", "394990"],
	"bartender": ["e1decb", "344285", "fffbf0", "2c2d56"],
	"patron": ["cd6b30", "37ba8e", "42cbcb", "5b4677"],
	"bouncer": ["2c213c", "473d63", "251f34", "2e2c49"],
	"romance_guest": ["782850", "d63984", "ffdb7b", "7c3277"],
	"lounge_date": ["762978", "e93587", "fbc960", "662763"],
	"casino_date": ["3b244f", "d32b4b", "f5e8bd", "24193e"],
	"garden_date": ["483347", "eeb64e", "64e5bb", "186571"],
	"bar_quiff": ["ffce28", "fff9d5", "fff9d5", "4961d1"],
	"bar_curls": ["ab5032", "b938c2", "ffa4d5", "d63a88"],
	"bar_round": ["c67734", "fff9dd", "fff9dd", "424dc0"],
	"bar_hat": ["251d3e", "17dbd4", "90f2e6", "a2359a"],
	"bar_biker": ["c03a30", "3653b5", "171e46", "4c4158"],
	"party_cabbie": ["392338", "ffb927", "fff6ca", "3d4163"],
	"party_host": ["442337", "a14085", "fff4c4", "3c284a"],
	"party_shark": ["994239", "039d94", "ffefd6", "344056"],
}
static var _parts: Dictionary = {}

var role: String
var female: bool
var party: bool
var seated: bool
var loss: int
var broad: bool
var gown: bool
var robe: bool
var hair: String
var suit: String
var shirt: String
var pants: String
var skin: String
var amber: String
var signature: Array
var _defs: String
var _base: String

func configure(actor: Control) -> void:
	var guest: String = str(actor.get_meta("hotspot_id", "")) if actor.role == "romance_guest" else ""
	var state := [actor.role, guest, actor.gender, actor.seated, actor.party_loss, actor.skin]
	if state == signature: return
	signature = state
	party = actor.role.begins_with("party_")
	seated = actor.seated
	loss = clampi(actor.party_loss, 0, 3)
	role = actor.role
	if role == "romance_guest" and LOOKS.has(guest): role = guest
	if role == "party_player":
		role = {"female":"lisa", "nonbinary":"lux"}.get(actor.gender,"larry")
	female = actor.gender == "female" or role in ["lisa", "dancer", "eve", "receptionist"]
	broad = role in ["bar_round", "bar_biker", "bouncer"]
	gown = female and role in ["eve", "dancer", "bar_curls", "romance_guest", "casino_date", "lounge_date", "receptionist"]
	robe = party and loss == 3
	var look: Array = LOOKS.get(role, LOOKS.romance_guest)
	hair = "#" + look[0]
	suit = "#" + look[1]
	shirt = "#" + look[2]
	pants = "#" + look[3]
	if party and role in ["lisa", "larry", "lux"] and loss >= 2: suit = shirt
	if robe: suit = Lux.SILK if role == "lux" else Party.robe_color(role)
	skin = "#" + actor.skin.lerp(Color("ffd6ac"), 0.25).to_html(false)
	amber = tint(skin, "#a4213d", 0.44)
	_base = "%s-%s-%s" % [role, female, skin]
	_defs = '<defs>' + gradient("face", tint(skin, CREAM, 0.32), skin, amber) + gradient("locks", tint(hair, "#ff9752", 0.32), hair, shade(hair)) + gradient("fabric", light(suit), suit, shade(suit)) + gradient("gold", "#fffee5", GOLD, "#bf5634") + gradient("cloth", light(pants), pants, shade(pants)) + '</defs>'

static func tint(c: String, target: String, amount: float) -> String:
	return "#" + Color(c).lerp(Color(target), amount).to_html(false)

static func shade(c: String) -> String:
	return tint(c, "#301347", 0.44)

static func light(c: String) -> String:
	return tint(c, "#fffbdb", 0.4)

static func gradient(id: String, top: String, mid: String, low: String) -> String:
	return '<linearGradient id="%s" x1="80%%" y1="0%%" x2="18%%" y2="100%%"><stop stop-color="%s"/><stop offset=".48" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>' % [id, top, mid, low]

static func path(d: String, fill: String, width: float = 0, stroke: String = INK) -> String:
	var edge := '' if width == 0 else ' stroke="%s" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round"' % [stroke, width]
	return '<path d="%s" fill="%s"%s/>' % [d, fill, edge]

static func line(d: String, c: String = INK, w: float = 2.0) -> String:
	return path(d, "none", w, c)

static func dot(x: float, y: float, rx: float, ry: float, fill: String, border: float = 0) -> String:
	return '<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="%s" stroke="%s" stroke-width="%s"/>' % [x,y,rx,ry,fill,INK,border]

static func shine(x: int, y: int) -> String:
	return '<g transform="translate(%d %d)">' % [x,y] + path("M0 -5 Q0 0 5 0 Q0 0 0 5 Q0 0 -5 0 Q0 0 0 -5", "#ffffff") + '</g>'

func _layer(actor: Control, slot: String, bounds: Rect2, transform: Transform2D, variant: String = "") -> void:
	var key := _base + slot + variant
	if not _parts.has(key):
		var content := ""
		match slot:
			"head": content = _head(actor)
			"coat": content = _coat()
			"leg": content = _leg(variant == "crossed")
			"arm": content = _arm()
			"seat": content = Bar.stool(self)
			"held": content = _prop(variant)
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="%d %d %d %d">' % [bounds.size.x, bounds.size.y, bounds.position.x, bounds.position.y, bounds.size.x, bounds.size.y] + _defs + content + '</svg>'
		var image := Image.new()
		if image.load_svg_from_string(svg, 2.0) != OK:
			push_error("Could not paint actor layer " + key)
			return
		image.fix_alpha_edges()
		image.generate_mipmaps()
		_parts[key] = ImageTexture.create_from_image(image)
	actor.draw_set_transform_matrix(transform)
	actor.draw_texture_rect(_parts[key], bounds, false)

func draw(actor: Control, beat: float, stride: float, moving: bool) -> void:
	configure(actor)
	var pose: Dictionary = actor.gesture_pose
	var dance: bool = actor.dance_time_left > 0
	var root: Transform2D = actor.body_transform
	var wardrobe := str(loss) if party else "street"
	# The stool stays put as shoulders, arms and legs react independently.
	if seated: _layer(actor, "seat", Rect2(-46, -65, 92, 70), Transform2D.IDENTITY)
	for side: int in [-1, 1]:
		var knee := 0.0
		var hip := Vector2(10 * side, -50)
		if moving:
			# Offset the legs at the hip and swing out of phase. Keep the
			# planted shoe level while the other heel clears the pavement.
			knee = side * (stride * 0.35 - 0.09)
			hip.y += 48.0 * (1.0 - cos(knee)) - maxf(0.0, side * cos(actor.tick * 12)) * 6.0
		elif dance:
			knee = -side * 0.25 + 0.16 * stride
			hip.y += (5 if actor.reduced_motion else 6 * absf(stride))
		var leg := Transform2D(knee, hip).scaled_local(Vector2(side, 1))
		var crossed := seated and role == "bar_curls" and side > 0
		_layer(actor, "leg", Rect2(-20, -16, 84, 72), root * leg, "crossed" if crossed else "sit" if seated else "stand")
	var upper := root
	if moving: upper.origin.y -= absf(stride) * 3.5
	var body := upper.scaled_local(Vector2(1.37 if broad else 0.90 if female else 1.0, 1))
	_layer(actor, "coat", Rect2(-40, -115, 80, 109), body, wardrobe)
	var prop := _held_item(actor)
	for side: int in [-1, 1]:
		var shoulder := Vector2((27 if broad else 20) * side, -87)
		var angle := -side * (0.13 + (stride * 0.43 if moving else 0.0))
		if not pose.is_empty():
			angle = deg_to_rad(pose.left if side < 0 else pose.right)
		elif dance:
			match actor.dance_style:
				"careful": angle = -side * 0.30
				"copy": angle = side * (1.86 + stride * 0.15)
				_: angle = side * (2.53 if (sin(beat * 0.5) > 0) == (side == -1) else 0.45)
		elif seated: angle = side * 0.20
		if prop != "" and prop != "cloth" and side == 1: angle = -1.21
		if role == "dancer" and actor.reaction.get("rehearsal_started", false) and side < 0 and pose.is_empty(): angle = 2.28
		var arm := Transform2D(angle, shoulder).scaled_local(Vector2(side, 1))
		_layer(actor, "arm", Rect2(-14,-11,33,67), upper * arm, wardrobe)
	if prop != "": _layer(actor, "held", Rect2(17,-153,65,156), upper, prop)
	var head_delta: Vector2 = pose.get("head", Vector2.ZERO) * 3.0
	var tilt := -0.058 * stride if moving or dance else -0.05 if pose.get("brow", false) else 0.0
	var head := Transform2D(tilt, Vector2(0,-127) + head_delta)
	var expression := str([pose.get("blink", false), pose.get("brow", false), pose.get("mouth", 1.0) > 1, _cap(), actor.reaction.get("tv_distracted", false) and role == "bouncer"])
	_layer(actor, "head", Rect2(-52,-62,104,108), upper * head, expression)
	actor.draw_set_transform_matrix(Transform2D.IDENTITY)

func _cap() -> bool:
	return role == "party_cabbie" and loss == 0

func _head(actor: Control) -> String:
	var pose: Dictionary = actor.gesture_pose
	if role == "lux": return Lux.head(self,pose)
	var larry := role == "larry"
	var round_face := role in ["bar_round","bar_biker","patron","bouncer","bartender"]
	var front := "url(#face)"
	var art := ""
	if female:
		var curls := "M-27 -8C-37 -16 -27 -36 -2 -34Q29 -32 28 -9Q24 13 36 16Q33 27 22 26Q19 23 12 16L-7 16Q-13 37 -35 32L-30 26Q-40 24 -37 18Q-28 21 -27 -8Z"
		if role in ["party_host","receptionist","clerk"]:
			curls = "M-24 8Q-39 -31 -7 -36Q19 -39 28 -18Q32 14 19 20L-20 21Q-32 19 -24 8Z"
		if role in ["eve","garden_date","bar_biker"]:
			curls = "M-27 -3Q-33 -28 -14 -34Q29 -42 28 -5L32 29L18 20L-15 18Q-13 29 -11 35L-37 37Q-26 20 -27 -3Z"
		art += path(curls,"url(#locks)",3)
		if role not in ["party_host","receptionist","clerk"]:
			art += line("M-29 25Q-22 20 -23 12", hair, 3)
	elif larry:
		art += path("M-4 -26Q-25 -38 -31 -20 Q-44 -17 -36 -5 Q-42 11 -30 15 Q-32 26 -14 27 L6 18Z", "url(#locks)", 3)
		art += line("M-35 -12Q-34 -18 -28 -18 M-32 8Q-34 6 -33 2", "#7068ac", 2.7)
	if role == "bar_curls": art += Bar.curls(self)
	var jaw := "M-21 -2Q-19 -26 1 -27Q22 -28 26 -9 L25 7 Q30 23 17 27 Q2 28 -10 17L-20 12Z"
	if larry: jaw = "M-17 -7Q-19 -29 6 -29Q22 -30 25 -17Q28 -11 25 -4 L25 12 Q33 24 19 27Q6 30 -8 16Q-20 19 -17 -7Z"
	elif female: jaw = "M-21 -3Q-21 -27 3 -27Q23 -28 24 -8Q23 3 26 8Q27 16 19 23 Q13 30 5 26Q-10 21 -17 11Z"
	elif round_face: jaw = "M-26 -3Q-27 -27 1 -27Q26 -27 27 -5Q38 14 25 24 Q16 33 -3 28Q-24 25 -26 -3Z"
	art += path(jaw, front, 3)
	art += path("M-19 -2Q-10 21 13 24Q-3 27 -16 14Z", amber)
	art += line("M10 -23Q20 -20 22 -14", light(skin), 3)
	art += _hair()
	art += dot(-18,6,7,8,skin,1.7) + line("M-20 7Q-20 3 -16 5",amber,2)
	if female or role in ["party_shark","party_host","bar_hat"]:
		art += dot(-19,15,3.6,5.4,"url(#gold)",1.4) + shine(-18,12)
	if role == "bouncer" and actor.reaction.get("tv_distracted",false):
		art += path("M-24 5Q-27 -30 6 -30Q29 -29 29 -6L22 16Q-5 24 -24 5Z","url(#locks)",2.6)
		art += line("M-18 -13Q2 -31 21 -14","#756994",3.0)
		return art
	var eyelid: bool = pose.get("blink",false)
	var brow: bool = pose.get("brow",false)
	var eyes := ""
	for i in 2:
		var x := 4 if i == 0 else 19
		var pupil_x := x + (3 if i == 0 else 2)
		var width := 7 if i == 0 else 5
		eyes += dot(x, -1, width + 1, 7.5, amber)
		if eyelid and i == 0:
			eyes += line("M-3 1Q3 6 11 0",INK,2.6)
		else:
			eyes += dot(x,-1,width,6.7,CREAM,1.45)
			eyes += dot(pupil_x,-0.25,3.3,5.15,INK)
			eyes += dot(pupil_x-0.6,-2.6,1.3,1.3,"#ffffff")
			if female:
				eyes += path("M%d -1q-3 -4 -3 -7q4 2 8 1q6 0 8 6q-5 -6 -13 0" % (x-width),INK)
	if role in ["bouncer","cashier","busker"]:
		eyes += path("M-14 -3L-5 -6L12 -5L24 -7L29 -6Q27 8 19 6L13 0Q8 8 1 7L-6 0Z","#362353",2)
		eyes += line("M-1 2L4 -3M18 2L22 -3",AQUA,2.6)
	if role in ["bar_quiff","receptionist","clerk"]:
		eyes += path("M-14 -4L-5 -8L10 -6L25 -8L28 -4Q26 7 17 6L12 1Q10 7 1 7L-4 5L-7 -3Z", "none",2.6,CREAM if role == "bar_quiff" else INK)
	var raised := "M-6 -9Q-2 -14 9 -10"
	if role in ["patron","bar_round","clerk","larry"]: raised = "M-7 -9Q-6 -17 7 -13"
	if role in ["bar_biker","party_shark","bouncer"]: raised = "M-6 -14L8 -9"
	if brow: raised = "M-6 -13 Q0 -20 9 -15"
	eyes += line(raised, INK, 3.7 if not female else 2.5) + line("M16 -11Q22 -15 25 -10", INK, 2.6)
	art += eyes
	if role == "bar_round" and not female:
		art += path("M-13 11Q-7 20 2 18L23 15L29 12Q32 27 18 30Q-10 36 -13 11Z", hair, 1.8)
	if female: art += dot(-4, 9, 4.6, 2.5, "#dc5963")
	var open: bool = pose.get("mouth",1) > 1
	if open:
		art += path("M2 15Q10 19 23 13Q24 25 13 24Q4 22 2 15Z", "#7d2048",1.8)
		art += line("M11 22L17 21", "#ff6686",2.5)
	elif female:
		art += path("M5 14Q8 15 14 14Q18 15 23 12Q18 23 10 20Z", "#de2858",1.1, "#831840")
		art += line("M6 15Q14 19 22 14", INK,1.4)
		art += dot(0,15,1.1,1.1,INK)
	else:
		art += path("M-1 12Q9 18 23 13Q18 28 -1 12Z", CREAM,1.7)
		art += line("M-3 14Q-3 11 1 11", amber, 1.8)
	if role in ["adam","bar_biker","bartender","party_cabbie","bar_round","party_host","busker"] and not female:
		art += path("M-4 16Q-1 8 13 8Q23 6 30 15Q20 17 13 13Q5 18 -4 16Z", hair,1.7)
		art += line("M3 13L9 11", light(hair),1.1)
	# Larry's unmistakable side profile and the bar regular's blond forelock.
	if larry or (role in ["bar_quiff","patron"] and not female):
		art += path("M16 -1Q28 0 35 3Q45 11 34 14Q22 16 16 10", "#f68e69",2.2)
		art += line("M26 4L33 6", "#ffe2ae", 2.3)
	else:
		art += path("M15 2Q28 7 17 10L12 9", amber,1.5)
		art += dot(18,6,2.3,1.2,light(skin))
	if _cap(): art += Party.taxi_cap(self)
	if role in ["bar_hat","busker","casino_date"]: art += Bar.fedora(self)
	return art

func _hair() -> String:
	var locks := "url(#locks)"
	var art := ""
	if role == "larry":
		art += path("M-19 3Q-32 -22 -17 -28Q-8 -39 9 -25Q4 -27 0 -19L-8 -22Q-15 -17 -11 -2L-15 4Z",locks,2.1)
		art += line("M-22 -18Q-15 -30 -8 -28","#8372ab",3.0)
		art += line("M-10 -26Q-2 -30 2 -24","#cd90bc",1.5)
	elif role == "bar_quiff":
		art += path("M-17 4Q-33 -18 -16 -29Q4 -43 40 -54Q35 -35 10 -23L24 -24Q20 -15 -10 -16L-12 6Z",locks,2.7)
		art += line("M-15 -27Q8 -41 31 -45","#fff6ac",3.5)
	elif role == "bar_curls":
		art += dot(-14,-21,9,10,hair) + dot(-2,-29,11,9,hair)
		art += line("M-18 -21Q-14 -29 -9 -24",light(hair),2.7)
	elif female:
		if role in ["party_host", "receptionist"]:
			art += dot(-13,-33,15,11,locks,2.2) + line("M-16 -28L-3 -35", GOLD, 3.3)
		art += path("M-19 1Q-36 -13 -21 -29Q-11 -42 8 -35Q20 -38 30 -19Q30 -12 32 -9Q20 -10 12 -24Q8 -15 -5 -12L0 -20Q-9 -11 -17 -11L-12 -8L-14 4Z",locks,2.6)
		art += line("M-24 -12Q-22 -27 -6 -30Q4 -34 9 -30", light(hair),3)
		art += line("M-15 -17Q-6 -27 5 -27", "#ffb779",1.8)
		if role == "eve":
			art += path("M-26 -16Q-23 -42 7 -41Q20 -39 20 -29Q11 -34 1 -21L-4 -18L-1 -25Q-11 -16 -26 -16Z",locks,1.8)
			art += shine(-19,-24) + dot(-23,-18,1.9,1.9,GOLD)
		if role == "bar_biker": art += line("M-26 -14L20 -19","#ff4c70",5.2)
		if role == "dancer": art += path("M-21 -13L-16 -19L-19 -38Q-7 -34 -8 -24Q-5 -35 7 -41Q4 -28 -11 -15Z",PINK,1.7)
	elif role == "bouncer":
		art += path("M-25 5L-25 -15L-16 -19L-14 0Z", hair, 1.6)
		art += dot(8,-19,7,3,"#fff8d0")
	elif role in ["bartender","patron"]:
		art += path("M-17 6Q-36 -13 -16 -25Q-10 -16 -13 1Z",locks,2.4)
		art += line("M-20 -7Q-24 -15 -18 -18",light(hair),2.2)
	else:
		art += path("M-18 4Q-34 -10 -22 -23Q-19 -30 -10 -29Q3 -39 16 -34L12 -31Q26 -36 34 -27Q27 -27 24 -21Q17 -14 2 -18L6 -15Q-4 -14 -11 -19L-13 2Z",locks,2.5)
		art += line("M-19 -21Q1 -36 20 -29",light(hair),2.9)
		art += line("M-8 -22Q5 -28 15 -25", "#e09f82",1.5)
		if role == "bar_biker": art += line("M-26 -14L20 -19","#ff4c70",5.2)
	return art

func _leg(crossed: bool) -> String:
	if role == "lux": return Lux.flare(self)
	var fabric := "url(#cloth)"
	var art := ""
	if seated:
		art = Bar.seated_leg(self,crossed)
	elif gown:
		art += path("M-9 -2 Q-9 14 -4 20 Q-8 25 2 47 L9 47Q6 35 10 24L9 0Z","url(#face)",2.4)
	else:
		art += path("M-10 -4Q-13 9 -8 25L-12 44Q0 48 15 44L10 23Q13 8 10 -4Z",fabric,2.6)
		art += line("M-3 9L-2 24L-6 41",shade(pants),1.7)
		art += path("M4 9L10 39L4 38Z",light(pants))
		art += line("M-8 42L10 43",pants,2.6)
	var shoe := "M-7 44Q1 41 9 43Q23 40 22 49Q10 53 -8 50Z"
	if gown: shoe = "M-4 42L9 45Q22 44 24 49L9 50L1 46L-2 51L-4 51Z"
	var shoe_transform := "translate(26 0)" if seated and role != "bar_curls" else "translate(0 0)"
	if crossed: shoe_transform = "translate(33 -9) rotate(-16 0 45)"
	art += '<g transform="%s">' % shoe_transform + path(shoe, INK,1.9)
	art += line("M5 46Q13 43 17 46","#896799",1.8) + '</g>'
	return art

func _arm() -> String:
	var rolled := role in ["bar_hat", "bar_round", "bar_quiff", "party_shark", "bartender", "clerk"]
	var bare := not robe and (gown or rolled or role == "bar_biker")
	var color := "url(#face)" if bare else "url(#fabric)"
	var art := path("M-8 1 Q-4 -10 4 -7Q11 -3 9 17L11 36Q5 42 -6 38L-9 19Z",color,2.5)
	art += line("M5 1L7 16L6 29",light(skin if bare else suit),2)
	art += path("M-4 35Q1 32 7 35Q15 40 10 47Q6 52 -2 48Q-8 47 -7 42Q-10 39 -4 35Z","url(#face)",2)
	art += line("M-4 44Q-5 40 0 41L3 43",amber,1.4)
	if not bare:
		if role == "lux" and loss < 2: art += Lux.sleeve(self)
		else: art += path("M-7 30L10 28L10 36L-7 38Z",light(suit),2.0) + dot(6,33,2.5,2.5,GOLD,1.0)
	elif rolled or gown:
		var sleeve := CREAM if role in ["party_shark","bartender"] else "url(#fabric)"
		art += path("M-9 -1Q-5 -13 7 -6Q11 -4 12 12L-10 15Z",sleeve,2.4)
		art += line("M-7 11L8 9", light(suit),2)
	if role == "party_shark" and loss == 0:
		art += path("M-7 28L10 26L11 33L-7 35Z",PINK,1.5)
	elif bare and female:
		art += line("M-5 32L9 30",GOLD,3)
	return art

func _coat() -> String:
	if role == "lux" and not robe: return Lux.jacket(self)
	var body := "M-22 -92 Q0 -105 22 -92L18 -74L25 -47Q1 -43 -24 -47L-19 -74Z"
	if role == "bar_round" or role == "patron":
		body = "M-20 -93Q0 -104 20 -93Q38 -66 25 -49Q0 -39 -24 -48Q-35 -68 -20 -93Z"
	if gown: body = "M-22 -91Q0 -105 22 -91Q31 -78 17 -69L29 -42Q0 -29 -26 -41L-15 -68Z"
	if robe: body = "M-22 -91 Q-2 -104 22 -92 L18 -66 L32 -19 Q4 -9 -29 -17L-18 -66Z"
	var art := path(body,"url(#fabric)",3)
	art += path("M-19 -86L-13 -68L-19 -49L-8 -47L-5 -77Z",shade(suit))
	art += path("M19 -88L12 -68L21 -48L15 -50L10 -66Z",light(suit))
	art += line("M-19 -88L-17 -77",AQUA,2.5)
	art += path("M-9 -108L8 -108L12 -95Q11 -89 0 -83L-11 -95Z",amber,2.1)
	var accented := robe or role in ["larry","lisa","adam","party_host","lounge_date","party_cabbie","party_shark","casino_date","garden_date","receptionist","cashier","bouncer","bartender"]
	if accented and not (role in ["larry","lisa"] and loss == 2):
		art += path("M-14 -95L2 -90L14 -95L4 -61L-5 -62Z",CREAM if robe else shirt,1.8)
		for side: int in [-1,1]:
			art += '<g transform="scale(%d 1)">' % side
			art += path("M-29 -101L-8 -95L0 -64L-20 -82L-14 -84Z",light(suit),2.1)
			art += path("M-25 -98L-9 -94L-5 -83Z",CREAM if role in ["larry","lisa"] else light(shirt))
			art += line("M-18 -81L-2 -67",shade(suit),1.6)
			art += '</g>'
		art += dot(4,-58,2.8,2.8,"url(#gold)",1.3)
	if robe: return art + Party.sash(self)
	if gown:
		art += path("M-10 -92L0 -78L13 -92L1 -89Z", skin)
		art += path("M-17 -65L17 -66L19 -59L-19 -58Z","url(#gold)",1.8)
		art += dot(2,-63,5,5,PINK,1.2)
		art += shine(-11,-80) + shine(15,-49)
	elif role in ["larry","lisa","adam","bar_hat","bar_quiff","bar_biker","bar_round","party_cabbie"]:
		art += path("M-21 -59Q1 -54 21 -59L22 -51Q1 -46 -22 -51Z",INK,1.4)
		art += path("M-5 -57L9 -57L9 -49L-5 -49Z", "url(#gold)",1.2)
		art += shine(6,-55)
	if role in ["larry","lisa"]:
		art += path("M-6 -91L8 -91L3 -79Z",skin)
		art += line("M-6 -86L1 -74L8 -86","#ffa73f",2.7)
		art += dot(1,-73,4.5,5,"url(#gold)",1.3) + shine(2,-75)
		if loss < 2: art += path("M9 -73L15 -78L20 -74L10 -70Z",PINK,1)
	if role == "bouncer": art += path("M10 -78L19 -80L18 -69L14 -67L10 -70Z","url(#gold)",1.6)
	if role == "bartender" or role == "clerk":
		art += path("M-21 -69L22 -68L23 -39Q0 -33 -23 -39Z",CREAM,2.4)
		art += line("M-19 -63L19 -62 M-7 -53L9 -53",shade(CREAM),2)
	if role == "garden_date":
		art += line("M-12 -90L0 -66L15 -90",INK,3)
		art += path("M-16 -71H16V-51H-16Z", "#534763",2)
		art += dot(3,-61,9,9,"#8aa0c5",1.6) + dot(3,-61,6,6,INK) + shine(6,-64)
	if role in ["bartender","cashier","casino_date"] or (role == "party_shark" and loss < 2) or (role in ["lisa","larry"] and party and loss == 0):
		art += path("M-13 -93L0 -89L13 -93L13 -79L0 -83L-13 -79Z",PINK,2)
		art += dot(0,-86,4,4,GOLD,1.6)
	if role.begins_with("bar_"): art += Bar.details(self)
	if party: art += Party.details(self)
	return art

func _held_item(actor: Control) -> String:
	if actor.gesture_pose.get("cloth",false): return "cloth"
	if not actor.gesture_pose.is_empty(): return ""
	match role:
		"patron": return "bottle" if actor.reaction.get("whiskey_given", false) else "remote"
		"bartender": return "bottle" if actor.reaction.get("whiskey_given",false) else "glass"
		"eve", "adam": return "apple" if actor.reaction.get("apple_given",false) else ""
		"receptionist": return "cup" if actor.reaction.get("coffee_delivered",false) or actor.reaction.get("award_coffee_given",false) else ""
		"dancer": return "mic" if actor.reaction.get("show_started",false) else ""
		"busker": return "mic"
		"bar_hat","bar_quiff": return "glass"
		"party_shark": return "cue" if not robe else ""
		"party_cabbie","casino_date": return "card" if not robe else ""
		"party_host": return "note" if not robe else ""
	return ""

func _prop(which: String) -> String:
	# Set props in the palm in the idle holding pose.
	var art := ""
	match which:
		"glass": art = Bar.glass(self)
		"remote":
			art = path("M41 -93L56 -97L66 -64L51 -61Z","#546182",2.0)
			art += dot(49,-88,3,3,PINK)
			art += line("M49 -80L55 -81M51 -75L57 -76",CREAM)
		"bottle":
			art = path("M48 -101H56V-91L62 -86V-64H42V-86L48 -91Z","#fb9329",2.0)
			art += path("M44 -83H60V-72H44Z",CREAM)
			art += dot(52,-77,4,4,PINK)
		"cup":
			art = path("M41 -89H62L59 -66H43Z",CREAM,2.1)
			art += dot(51,-89,11,4,"#744239",1.6) + line("M49 -96Q44 -98 51 -103",CREAM,1.6)
		"apple":
			art = path("M51 -88Q32 -95 41 -72Q45 -62 51 -67Q60 -61 65 -75Q69 -93 51 -88Z","#fa3154",2.3)
			art += path("M51 -87Q50 -101 64 -97Z","#a7e545",1.7) + shine(46,-82)
		"mic":
			art = line("M59 -92L51 -61",INK,7) + dot(59,-95,9,12,"#cebfd6",2.5)
			art += line("M51 -95L67 -91",INK)
		"cloth": art = path("M21 -80L49 -73L32 -55L18 -65Z",CREAM,2.1)
		_: art = Party.prop(self,which)
	if which != "cloth": art += dot(58,-69,4.5,6.6,skin,1.6)
	return art
