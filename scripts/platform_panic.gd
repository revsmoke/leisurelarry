extends Control
## A short, replayable duet. Scoring, option eligibility and saves have
## already been settled by the normal Didi conversation.
const Actor = preload("res://scripts/actor.gd")
const Art = preload("res://assets/backgrounds/neon-disco.png")
const Pose = preload("res://scripts/wrap_party.gd").DancePose
const TONES := [Color("71ffff"), Color("ff80c2"), Color("ffdb69")]
const LENGTH := 8.0
var dancers: Array[Actor] = []
var beat := 0.0
var still := false

func setup(reduced: bool) -> void:
	size = Vector2(960,441)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	still = reduced
	for i in 2:
		var star := Actor.new()
		star.role = "lux" if i==0 else "dancer"
		star.gender = "nonbinary" if i==0 else "female"
		star.is_larry = false
		star.facing_left = i==1
		star.npc_animation = Pose.new()
		star.scale = Vector2.ONE * 1.8
		star.dance_time_left = 1.0
		add_child(star)
		dancers.append(star)
		star.set_process(false)
	replay()

func replay() -> void:
	beat = LENGTH if still else 0.0
	set_process(not still)
	_pose()

func _process(delta: float) -> void:
	beat = minf(beat + delta*2.0, LENGTH)
	if beat >= LENGTH: set_process(false)
	_pose()

func _pose() -> void:
	# Two steps in, two steps out, a cascading shimmy and a big finish.
	var pulse := sin(beat*PI)
	var approach := sin(minf(beat,4.0)*PI/4)
	var finish := smoothstep(6.75,7.35,beat)
	for i in 2:
		var who := dancers[i]
		var side := 1 if i==0 else -1
		var shimmy := smoothstep(3.8,4.3,beat) * (1.0-finish)
		var wiggle := sin(beat*TAU + i*PI) * shimmy
		who.position = Vector2(480-side*(192-approach*88+wiggle*15-finish*37),392)
		who.dance_elapsed = beat * PI / 9.5
		who.rotation = side * (0.05*pulse - finish*0.105)
		var arms := Vector2(26+10*pulse,-80-35*pulse).lerp(Vector2(95+wiggle*20,-100+wiggle*20),shimmy)
		arms = arms.lerp(Vector2(148,15),finish)
		who.npc_animation.frame = {"left":arms.x,"right":arms.y,"mouth":2 if finish>0 or pulse>0.4 else 1,"brow":true}
		who.queue_redraw()
	queue_redraw()

func _draw() -> void:
	if dancers.is_empty(): return
	var area := Art.get_size()
	var crop := size / maxf(size.x/area.x,size.y/area.y)
	draw_texture_rect_region(Art,Rect2(Vector2.ZERO,size),Rect2((area-crop)*0.5,crop),Color("ad8cc0"))
	draw_rect(Rect2(0,0,960,441),Color("260a362f"))
	for i in 2:
		var feet := dancers[i].position
		var tone: Color = TONES[i]
		var origin := Vector2(135+690*i+sin(beat*PI*0.5)*58,-15)
		draw_colored_polygon([origin,feet+Vector2(132,0),feet-Vector2(132,0)],Color(tone,0.20))
		draw_set_transform(feet,0,Vector2(1,0.18))
		draw_circle(Vector2.ZERO,140,Color(tone,0.34),true,-1,true)
		draw_arc(Vector2.ZERO,140,0,TAU,64,Color.WHITE,4,true)
		draw_set_transform(Vector2.ZERO)
	# A burst at the heels on every downbeat, with a held final tableau.
	for i in 26:
		var side := i%2
		var t := fposmod(minf(beat,7.6)+i*0.13,1.0)
		var p := dancers[side].position+Vector2((1 if side else -1)*(46+t*(90+i*4)), -sin(t*PI/2)*(50+i*6))
		var r := sin(t*PI)*11
		if r < 4.1: continue
		draw_colored_polygon([p+Vector2(-r,0),p+Vector2(-2,-2),p+Vector2(0,-r),p+Vector2(2,-2),p+Vector2(r,0),p+Vector2(2,2),p+Vector2(0,r),p+Vector2(-2,2)],TONES[i%3])
