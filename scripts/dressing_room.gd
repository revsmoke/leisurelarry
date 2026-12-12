extends Control
## A little mirrored dance floor behind each of the three dressing-room doors.
const Actor = preload("res://scripts/actor.gd")
const Profile = preload("res://scripts/player_profile.gd")
const PALETTES := {
	"larry": ["42f1e0", "14406a", "1b1a38"],
	"lisa": ["ff86b5", "812958", "291635"],
	"lux": ["ffd778", "5d3495", "24173c"]
}
var tint: Color
var back: Color
var base: Color
var chosen := false
var model: Actor
var _time := 0.0

func setup(character: String, selected: bool, reduced: bool) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(314, 262)
	tint = Color(PALETTES[character][0])
	back = Color(PALETTES[character][1])
	base = Color(PALETTES[character][2])
	chosen = selected
	model = Actor.new()
	model.role = character
	model.is_larry = character == "larry"
	model.gender = Profile.GENDERS[character]
	model.position = Vector2(157, 245)
	model.scale = Vector2.ONE * 1.28
	model.facing_left = character == "lux"
	model.set_reduced_motion(reduced)
	add_child(model)
	if not reduced and selected: model.dance(1.34)
	set_process(selected and not reduced)
	queue_redraw()

func _process(delta: float) -> void:
	_time = fposmod(_time + delta, TAU)
	queue_redraw()

func _draw() -> void:
	if not model: return
	# The spotlight opens onto a striped sun and a perspective tile floor.
	var centre := Vector2(157, 126)
	draw_rect(Rect2(3, 19, 308, 240), base)
	for step in range(8):
		var amt := step / 7.0
		draw_circle(centre, 119 - 18 * amt, base.lerp(back, amt), true, -1, true)
	var disc := back.lerp(tint, 0.53 if chosen else 0.29)
	draw_circle(centre, 95, disc, true, -1, true)
	for i in 7:
		var y := 113 + i * 14
		var span := sqrt(97.0 * 97.0 - (y - 126) * (y - 126))
		draw_line(Vector2(157-span,y),Vector2(157+span,y),back,2+i,true)
	draw_arc(centre,99,0,TAU,90,Color(tint,0.82),1.8,true)
	draw_rect(Rect2(3, 208, 308, 54), base)
	var line := Color(tint,0.33 if chosen else 0.17)
	for i in range(-3,4):
		draw_line(Vector2(157+23*i,208),Vector2(157+51*i,257),line,1.4,true)
	for h in [208,214,224,239,257]:
		draw_line(Vector2(3,h),Vector2(311,h),line,1.4,true)
	draw_set_transform(Vector2(157,243),0,Vector2(1,0.16))
	draw_circle(Vector2.ZERO,92,Color(tint,0.19),true,-1,true)
	draw_arc(Vector2.ZERO,92,0,TAU,64,tint if chosen else line,3,true)
	draw_set_transform(Vector2.ZERO)
	var glints := [Vector2(39,64),Vector2(64,44),Vector2(265,128),Vector2(271,54),Vector2(48,175)]
	for i in glints.size():
		var r := (9.0 if i%2==0 else 5.5) * (1.0+0.35*sin(_time*3+i*2))
		var star := PackedVector2Array()
		for j in 8:
			star.append(glints[i] + Vector2.from_angle(j*PI/4) * (r if j%2==0 else r*0.29) * Vector2(0.8,1.2))
		draw_colored_polygon(star,Color(tint,1.0 if chosen else 0.65))
