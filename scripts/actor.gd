extends Control
## Animated paper puppets, anchored at the feet for room and cinematic staging.
signal label_bounds_changed
const NPCAnimation = preload("res://scripts/npc_animation.gd")
const CastArt = preload("res://scripts/cast_art.gd")
var art := CastArt.new()
var counter_backdrop: Texture2D
var stage_size: Vector2
var npc_animation := NPCAnimation.new()
var gesture_pose: Dictionary = {}
var body_transform := Transform2D.IDENTITY
var suit := Color("f3e6ce")
var hair := Color("403349")
var skin := Color("dca483")
var shirt := Color("ef6a9d")
var walking := false:
	set(value):
		walking = value
		_update_processing()
		queue_redraw()
var is_larry := true
var facing_left := false:
	set(value):
		if value == facing_left: return
		facing_left = value
		queue_redraw()
var role := "larry"
## Optional adult partners use romance_guest plus this presentation-only gender.
var gender := "male"
var seated := false
var party_loss := 0
var tick := 0.0
var dance_time_left := 0.0
var dance_elapsed := 0.0
var dance_style := "confident"
var reduced_motion := false
var reaction: Dictionary = {}

func label_obstacle() -> Rect2:
	# Art extends above the feet anchor and beyond Control.size.
	# Include hair, hats and raised hands so labels never sit on the silhouette.
	if counter_backdrop: return Rect2(-65, -169, 140, 114)
	# Lux's high quiff rises another few pixels at the top of a dance step.
	if role == "lux" or (role == "party_player" and gender == "nonbinary"):
		return Rect2(-84, -186, 168, 198)
	return Rect2(-90, -190, 180, 210) if role.begins_with("bar_") else Rect2(-84, -178, 168, 190)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_notify_local_transform(true)
	_update_processing()

func _notification(what: int) -> void:
	if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED:
		label_bounds_changed.emit()

func _process(delta: float) -> void:
	tick += delta
	npc_animation.advance(delta)
	if dance_time_left > 0.0:
		dance_time_left = maxf(0.0, dance_time_left - delta)
		dance_elapsed += delta
	_update_processing()
	queue_redraw()

func _update_processing() -> void:
	set_process(walking or dance_time_left > 0.0 or npc_animation.active())

func hover_react() -> void:
	if npc_animation.hover(role):
		_update_processing()
		queue_redraw()

func interact_react(action: String) -> void:
	npc_animation.interact(action)
	_update_processing()
	queue_redraw()

func dance(seconds: float = 2.6) -> void:
	walking = false
	dance_elapsed = 0.0
	dance_time_left = maxf(seconds, 0.0)
	_update_processing()
	queue_redraw()

func stop_dance() -> void:
	dance_time_left = 0.0
	_update_processing()
	queue_redraw()

func set_reduced_motion(value: bool) -> void:
	reduced_motion = value
	queue_redraw()

func set_dance_style(value: String) -> void:
	dance_style = value if value in ["confident", "careful", "copy"] else "confident"
	queue_redraw()

func sync_reaction(flags: Dictionary) -> void:
	reaction = flags.duplicate(true)
	queue_redraw()

func _draw() -> void:
	gesture_pose = npc_animation.pose(reduced_motion)
	var dancing := dance_time_left > 0.0
	var moving := walking and not reduced_motion
	var tempo := 6.0 if dance_style == "careful" else 10.5 if dance_style == "copy" else 9.5
	var beat := 0.65 if reduced_motion else dance_elapsed * tempo
	var stride := sin(beat) if dancing else sin(tick * 12.0) if moving else 0.0
	# Keep the contact shadow planted while the shoulders rise on each step.
	draw_set_transform(Vector2(0, -1), 0, Vector2(1.0, 0.20))
	draw_circle(Vector2.ZERO, 45, Color("0f051e5e"), true, -1, true)
	draw_circle(Vector2.ZERO, 33, Color("10041791"), true, -1, true)
	var offset := Vector2(gesture_pose.get("offset", Vector2.ZERO))
	var rotation_radians := 0.0
	if dancing and not reduced_motion:
		offset += Vector2(stride * (3 if dance_style == "careful" else 8), -absf(stride) * 7)
		rotation_radians = stride * 0.065
	body_transform = Transform2D(rotation_radians, offset).scaled_local(Vector2(-1 if facing_left else 1, 1))
	art.draw(self, beat, stride, moving)
	if counter_backdrop:
		# Repaint only the section of the foreground bar hiding Lefty's apron.
		# Match the centred KEEP_ASPECT_COVERED scaling of the parent scene.
		var image := counter_backdrop.get_size()
		var ratio := maxf(stage_size.x / image.x, stage_size.y / image.y)
		var mask := Rect2(position.x - 64, 275, 128, 66)
		var source := Rect2((mask.position - stage_size * 0.5) / ratio + image * 0.5, mask.size / ratio)
		draw_set_transform(Vector2.ZERO)
		draw_texture_rect_region(counter_backdrop, Rect2((mask.position - position) / scale, mask.size / scale), source)
