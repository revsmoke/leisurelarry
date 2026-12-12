extends RefCounted
## Vector details for the bar cast. All coordinates are local to a joint on
## the common puppet, so their conversation portraits can stand up again.

static func stool(a) -> String:
	var art: String = a.dot(0,-3,29,5,"#5e6185",2)
	art += a.path("M-7 -8L-5 -43L6 -43L8 -7Z","#9c90ad",2)
	art += a.line("M2 -7L1 -41",a.CREAM,3.5)
	art += a.dot(0,-18,28,6,"none",4) + a.dot(0,-18,28,6,"none",2).replace(a.INK,a.GOLD)
	art += a.path("M-37 -46L-34 -35Q0 -21 34 -35L37 -46Z","#a92369",2.3)
	art += a.dot(0,-47,37,11,"#ec3887",2.7)
	art += a.line("M-32 -45Q-23 -38 -13 -39","#ff9acc",3.5)
	return art

static func seated_leg(a, crossed: bool) -> String:
	var fabric: String = "url(#face)" if a.gown else "url(#cloth)"
	var d := "M-8 -3Q8 -11 33 5Q39 13 36 43L24 46L19 19Q5 23 -9 11Z"
	if a.role == "bar_curls":
		# A deliberately crossed knee, with the raised shoe just above the rail.
		if crossed:
			d = "M-8 -6Q-23 7 -10 16Q8 21 19 14L30 38L41 32L30 2Q24 -5 7 -3Z"
		else:
			d = "M-5 -5Q-13 7 -8 25L-9 45L4 45L10 13L9 -4Z"
		var crossed_art: String = a.path(d, fabric, 2.3)
		crossed_art += a.line("M4 4L24 7L34 29" if crossed else "M3 12L-1 36", a.light(a.skin if a.gown else a.pants), 2.5)
		return crossed_art
	var art: String = a.path(d,fabric,2.3)
	art += a.line("M8 3L26 8L30 32",a.light(a.skin if a.gown else a.pants),2.5)
	return art

static func curls(a) -> String:
	var art := ""
	var curls := [[-23,-22],[-10,-30],[4,-32],[18,-26],[23,-20],[-28,-10],[-30,1],[-30,14]]
	for c in curls: art += a.dot(c[0],c[1],11,11,a.shade(a.hair),2.3)
	for c in curls:
		art += a.dot(c[0],c[1],10.5,10.5,"url(#locks)")
		art += a.dot(c[0]-2,c[1]-4,4,2.2,a.light(a.hair))
	return art

static func fedora(a) -> String:
	var band := "#4e4798" if a.role == "bar_hat" else "#a23769"
	var art: String = a.path("M-31 -21L-25 -45Q-23 -48 0 -42Q22 -48 24 -45L28 -17Z","#28243d",2.5)
	art += a.line("M-24 -27L-20 -40L-6 -37","#645477",3.2)
	art += a.path("M-30 -27L28 -30L28 -21L-30 -18Z",band,1.5)
	art += a.path("M-43 -22Q-31 -18 11 -22L42 -25Q29 -13 -16 -14Q-41 -13 -43 -22Z","#36233e",2.2)
	return art + a.line("M-34 -18Q-18 -14 11 -18","#ae748f",1.8)

static func details(a) -> String:
	match a.role:
		"bar_biker":
			var patch: String = a.path("M-14 -83L0 -90L14 -83L11 -66L0 -60L-11 -66Z", a.INK, 1.9,a.GOLD)
			patch += a.path("M-1 -86L-7 -73L-2 -73L-4 -65L8 -78L1 -78L6 -86Z","url(#gold)")
			return patch + a.line("M-11 -76L-19 -79M11 -76L19 -79",a.CREAM,3.6)
		"bar_quiff", "bar_hat":
			return a.path("M-20 -95L-4 -92L2 -79L10 -92L20 -94L18 -76L9 -82L1 -77L-8 -85L-17 -77Z",a.light(a.suit),1.6) + a.line("M0 -77L1 -60",a.shade(a.suit),1.7)
		"bar_round":
			return a.path("M-23 -87L-19 -81L21 -81L24 -87Z","#4865c1") + a.dot(10,-73,4,4,a.GOLD,1.5)
	return ""

static func glass(a) -> String:
	var art: String = a.path("M41 -91H64L62 -64H44Z","#e79028",2.3)
	art += a.path("M41 -85Q34 -96 44 -97Q52 -105 56 -97Q67 -99 65 -89L59 -89Q58 -73 55 -84Z",a.CREAM,1.8)
	return art + a.line("M47 -84L49 -70","#ffe49c",2.8)
