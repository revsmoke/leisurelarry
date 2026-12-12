extends RefCounted
## Lux's stage clothes and make-up. Part coordinates use the same joints as
## the rest of the cast, including the pool game's hinged limbo rig.
const VELVET := "#572879"
const SATIN := "#f5edff"
const SILK := "#ce4dad"
const BRASS := "url(#gold)"

static func _star(a, x: float, y: float, size: float) -> String:
	return '<g transform="translate(%s %s) scale(%s)">' % [x,y,size] + a.path(
		"M0 -8L2.6 -2.8L8 -2L4 2L5 7L0 4.5L-5 7L-4 2L-8 -2L-2.6 -2.8Z",BRASS,1.8) + '</g>'

static func head(a, pose: Dictionary) -> String:
	# A long feathered nape, tipped back over the shoulder.
	var art: String = a.path("M-29 -18Q-38 -7 -29 6L-35 3Q-34 12 -27 17Q-30 25 -43 28Q-35 35 -23 31L-29 37Q-14 37 -9 28L-11 32Q1 28 -1 6L20 11Q32 -1 23 -25L-9 -32Z","url(#locks)",2.9)
	art += a.path("M-27 -4Q-16 20 -36 28Q-17 26 -15 12L-17 23L-7 7Z","#ae2455")
	art += a.line("M-28 26Q-21 22 -21 15","#ff9745",2.6)
	art += a.path("M-19 -6Q-16 -27 4 -27Q25 -28 26 -9Q24 -1 26 6Q27 13 19 22Q13 30 5 26Q-14 20 -18 10Z","url(#face)",2.9)
	art += a.path("M-17 -6Q-12 10 -2 13L-5 15L11 25Q-2 23 -16 11Z",a.amber)
	# A copper quiff with a streak of foil, sculpted into a high wave.
	art += a.path("M-23 3Q-39 -5 -30 -20L-39 -17Q-35 -31 -19 -36L-28 -39Q-16 -45 0 -39Q22 -50 35 -29Q31 -31 25 -29Q32 -22 29 -13Q16 -14 9 -24Q3 -16 -7 -17L-3 -24Q-15 -19 -13 -4L-16 5Z","url(#locks)",2.9)
	art += a.path("M-31 -23Q-15 -38 -4 -31Q-18 -31 -24 -16L-23 -23Z","#ffae41")
	art += a.path("M-17 -31Q8 -48 27 -32Q19 -35 9 -32Q4 -26 -6 -23Q-4 -27 0 -30Z","#ffbe60")
	art += a.line("M-5 -34Q5 -40 15 -36",a.CREAM,2.5)
	art += a.line("M11 -29Q17 -21 24 -20M-23 -15Q-26 -10 -22 -6","#bd2947",2.5)
	art += a.dot(-18,6,6.8,8,a.skin,1.9) + a.line("M-21 7Q-20 3 -16 5",a.amber,1.9)
	art += a.dot(-19,12,2.5,2.5,a.AQUA,1.2) + _star(a,-19,20,0.88)
	art += a.shine(-22,19)
	# Swept wing liner, bright turquoise shadow and a dusting of cheek glitter.
	art += a.path("M-12 -9Q4 -12 11 -4L9 3L-3 2Z",VELVET)
	art += a.path("M-10 -8Q0 -10 7 -6L-4 -2Z",a.AQUA)
	art += a.path("M14 -6Q21 -10 28 -9L24 1L15 3Z",VELVET)
	art += a.line("M16 -6L25 -8",a.AQUA,2)
	art += a.path("M-13 2Q-6 7 2 7L-7 11Z","#ef5862")
	art += a.shine(-6,6)
	for i in 2:
		var x := 4 if i == 0 else 19
		if i == 0 and pose.get("blink",false):
			art += a.line("M-5 -1Q2 6 10 0",a.INK,3)
		else:
			art += a.dot(x,0,7 if i == 0 else 5.4,6.3,a.CREAM,1.5)
			art += a.dot(x+2,0,3.7,5.3,a.INK)
			art += a.dot(x+2,3,2.2,1.3,"#438e9f")
			art += a.dot(x+1,-2,1.5,1.5,"#ffffff")
			art += a.path("M-9 -6L-3 -5Q6 -11 11 -1Q5 -7 -3 0Z" if i==0 else "M14 -3Q17 -8 23 -6L28 -7L24 0Q22 -6 14 -3Z",a.INK)
	art += a.line("M-8 -14Q1 -21 10 -15" if pose.get("brow",false) else "M-10 -11Q-5 -16 9 -11",a.INK,2.7)
	art += a.line("M16 -12Q22 -15 26 -11",a.INK,2.4)
	art += a.path("M15 2Q27 8 16 10L12 9",a.amber,1.6) + a.dot(17,6,2,1.2,a.light(a.skin))
	if pose.get("mouth",1)>1:
		art += a.path("M1 13Q12 18 22 13Q21 23 13 23Q5 22 1 13Z","#752044",1.6)
		art += a.line("M9 20L16 20","#ff728b",2.3)
	else:
		art += a.path("M0 12Q8 15 13 14L22 13Q17 21 10 20Q5 19 0 12Z","#e83268",1.5)
		art += a.path("M3 14Q12 17 20 14Q11 20 3 14Z",a.CREAM)
	return art

static func jacket(a) -> String:
	var art: String = a.path("M-23 -92Q0 -106 23 -92L17 -68L24 -44L5 -42L0 -48L-5 -42L-24 -44L-17 -68Z","url(#fabric)",2.8)
	art += a.path("M-9 -108L9 -108L11 -95L0 -85L-11 -95Z",a.amber,2)
	art += a.path("M-14 -96L0 -89L14 -96L11 -60H-10Z",a.shirt,1.8)
	for y in [-87,-79,-71]:
		art += '<g transform="translate(0 %s)">' % y
		art += a.path("M-6 -3Q0 2 6 -3L9 5L4 4L0 8L-4 4L-9 5Z",a.AQUA,1.4,VELVET) + '</g>'
	if a.loss < 2:
		for side in [-1,1]:
			art += '<g transform="scale(%s 1)">' % side
			art += a.path("M-36 -104L-8 -96L0 -61L-21 -82L-15 -84Z",SATIN,2.2)
			art += a.path("M-30 -100L-12 -95L-7 -83Z",VELVET)
			art += a.line("M-15 -80L-4 -68","#a569d8",1.7)
			art += a.line("M-15 -50L-8 -49",SATIN,2)
			art += '</g>'
	art += a.path("M-19 -63Q0 -59 19 -63L21 -55Q0 -50 -21 -55Z",VELVET,1.8)
	art += _star(a,0,-57,0.96) + a.shine(-3,-59)
	if a.party and a.loss==0:
		art += a.path("M-14 -96L0 -90L14 -96L13 -82L1 -86L-13 -82Z",a.PINK,2)
		art += a.dot(0,-89,4.5,4,BRASS,1.4)
	return art

static func sleeve(a) -> String:
	var art: String = a.path("M-7 26L10 23L13 35L-8 38Z",VELVET,1.8)
	art += a.line("M-5 34L10 32",a.AQUA,2.1)
	art += a.dot(6,28,2.5,2.5,BRASS,1.1)
	return art + a.shine(5,7)

static func flare(a) -> String:
	# Brass platforms plant at y=50, the same contact point as the walk cycle.
	var art: String = a.path("M-7 36L10 34Q26 32 25 44V49H9L1 45V49H-7Z",BRASS,2.5)
	art += a.line("M-6 42L9 45L24 43",VELVET,2.5)
	art += a.line("M18 37L21 38",a.CREAM,2.5)
	art += a.path("M-10 -4Q-12 9 -7 21L-10 40Q2 45 20 37L9 21Q12 10 10 -4Z","url(#cloth)",2.5)
	art += a.path("M6 20L15 39L5 40Z",VELVET)
	art += a.line("M-1 8L-1 21L-4 37",SATIN,2.1)
	art += a.line("M-7 38Q2 41 16 36",a.AQUA,2)
	return art
