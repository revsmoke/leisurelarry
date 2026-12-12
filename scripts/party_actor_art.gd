extends RefCounted
## The game owns the loss count. Art selects the remaining pieces only.

static func robe_color(role: String) -> String:
	return {"party_cabbie":"ffb540", "party_host":"b754ad", "party_shark":"33c7bf"}.get(role,"ef5e9d")

static func taxi_cap(a) -> String:
	var art: String = a.path("M-30 -15Q-43 -39 -8 -42Q21 -46 31 -27L26 -15Z","url(#fabric)",2.6)
	art += a.line("M-26 -30Q-15 -40 3 -38","#fff3a6",3.6)
	art += a.path("M-29 -24H29V-15H-29Z",a.CREAM,1.6)
	for i in range(-28,24,12):
		art += a.path("M%d -23h6v7h-6Z" % i,a.INK)
	art += a.path("M-2 -15L29 -17L39 -14Q13 -7 -2 -15Z",a.INK,2.3)
	return art

static func details(a) -> String:
	if a.loss >= 2 or not a.role in ["party_cabbie", "party_host"]: return ""
	var art: String = a.path("M-10 -94L11 -94L9 -85L-9 -87Z",a.PINK,1.6)
	art += a.path("M-3 -89L6 -86L9 -73L3 -67L1 -80L-6 -73Z",a.PINK,1.5)
	if a.role == "party_host" and a.loss == 0:
		art += a.path("M9 -71L14 -80L16 -77L20 -81L20 -71Z","url(#gold)",1.4)
		art += a.line("M8 -70L21 -70")
	return art

static func sash(a) -> String:
	var silk: String = a.light(a.suit)
	var art: String = a.path("M11 -96L20 -89L-14 -57L-18 -64Z",silk,2.1)
	art += a.line("M-10 -49L-16 -17",a.shade(a.suit),4.0)
	art += a.path("M-19 -64L18 -64L19 -55L-21 -55Z","url(#gold)",2.0)
	art += a.path("M6 -59L13 -59L19 -34L11 -35Z","url(#gold)",1.7)
	return art + a.dot(8,-60,7,6,"url(#gold)",1.7) + a.shine(9,-62)

static func prop(a, which: String) -> String:
	match which:
		"cue":
			return a.line("M48 -5L63 -145",a.INK,7.8) + a.line("M48 -5L63 -145","#de935d",4.3) + a.line("M48 -5L52 -58","#85434d",5.1) + a.dot(63,-144,2.7,3.1,a.AQUA,1.0)
		"note":
			return a.path("M37 -81L67 -86L70 -67L40 -63Z",a.CREAM,2.0) + a.line("M43 -76L61 -79M44 -71L56 -73", "#7a4778",2.1)
		"card":
			return a.path("M41 -91L59 -93L63 -66L44 -63Z",a.CREAM,2.1) + a.path("M52 -85L58 -79L53 -72L47 -77Z",a.PINK)
	return ""
