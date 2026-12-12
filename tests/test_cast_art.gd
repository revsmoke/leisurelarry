extends SceneTree
## Exercise real GPU output. Run natively with --audio-driver Dummy and
## -- --cast-sheet to save a transparent reference in exports/.
const Actor = preload("res://scripts/actor.gd")
const Art = preload("res://scripts/cast_art.gd")
var failures := 0
var checks := 0
var cast := []
var stage: SubViewport
const CELL := Vector2i(210,230)
const FEET := Vector2i(105,205)
const WIDTH := 7

func _init() -> void:
	_run.call_deferred()

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + message)

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("Cast rendering needs a native display. Skipped GPU tests.")
		quit()
		return
	for id in Art.LOOKS.keys() + ["party_player"]:
		var dual_cast: bool = id.begins_with("party_") or id.begins_with("bar_") or id.ends_with("_date")
		var fixed_gender := "female" if id in ["dancer","lisa","eve","receptionist"] else "male"
		var genders := ["male","female"] if dual_cast else [fixed_gender]
		if id == "lux": genders = ["nonbinary"]
		if id == "party_player": genders.append("nonbinary")
		for gender in genders:
			var actor := Actor.new()
			actor.role = "romance_guest" if id.ends_with("_date") else id
			actor.set_meta("hotspot_id", id)
			actor.gender = gender
			actor.seated = id.begins_with("bar_")
			if id == "party_host" or id == "bar_hat": actor.skin = Color("a8673d")
			actor.position = Vector2(CELL * Vector2i(cast.size() % WIDTH, cast.size()/WIDTH) + FEET)
			cast.append(actor)
	stage = SubViewport.new()
	stage.size = CELL * Vector2i(WIDTH,ceili(cast.size()/float(WIDTH)))
	stage.transparent_bg = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	for actor in cast: stage.add_child(actor)
	await process_frame
	var idle := await capture("idle")
	var leads := cast.filter(func(actor): return actor.role in ["larry","lisa","lux"])
	check(leads.size() == 3, "Three playable leads on the cast sheet")
	var costumes := {}
	for i in cast.size():
		if cast[i].role == "party_player" or cast[i] in leads:
			check(not costumes.has(idle[i]),"Distinct street and party costume for " + cast[i].art.role)
			costumes[idle[i]] = true
			if cast[i].gender == "nonbinary":
				check(cast[i].art.role == "lux","Lux keeps their identity in both outfits")
	for sample in 3:
		for actor in cast:
			actor.hover_react()
			actor._process(0.68)
			actor.set_process(false)
		var hover := await capture("hover %d" % sample)
		for i in cast.size():
			check(idle[i] != hover[i], "Visible hover for %s" % cast[i].role)
			cast[i]._process(3)
	var previous := idle
	for loss in [1,2,3]:
		for actor in cast:
			if actor.role.begins_with("party_"):
				actor.party_loss = loss
				actor.queue_redraw()
		var dressed := await capture("wardrobe %d" % loss)
		for i in cast.size():
			if cast[i].role.begins_with("party_"):
				check(previous[i] != dressed[i], "Visible costume change for %s at loss %d" % [cast[i].role,loss])
		previous = dressed
	for verb in ["talk","use","take","look"]:
		for actor in cast:
			actor.party_loss = 0
			actor.interact_react(verb)
			actor._process(actor.npc_animation.duration * 0.5)
			actor.set_process(false)
		var acting := await capture(verb)
		for i in cast.size():
			check(idle[i] != acting[i], "Visible %s pose for %s" % [verb,cast[i].role])
	for actor in cast:
		actor._process(5)
		actor.set_process(false)
	var restored := await capture("restored")
	check(restored == idle, "All gestures expire to the original neutral artwork")
	for step in [0.0,0.125,0.25,0.375]:
		for actor in leads:
			actor.tick = step
			actor.walking = true
			actor.set_process(false)
		var striding := await capture("walking")
		for actor in leads:
			var i := cast.find(actor)
			check(striding[i] != idle[i], "%s takes a visible step" % actor.role)
	for actor in leads:
		actor.walking = false
		actor.facing_left = true
	var mirrored := await capture("mirrored")
	for style in ["confident","careful","copy"]:
		for actor in leads:
			actor.set_dance_style(style)
			actor.dance()
			actor._process(0.16)
			actor.set_process(false)
		var dancing := await capture(style)
		for actor in leads:
			var i := cast.find(actor)
			check(dancing[i] != mirrored[i], "%s can dance in the %s style" % [actor.role, style])
	print("Native cast rendering: %d checks, %d failures, %d actors" % [checks,failures,cast.size()])
	quit(0 if failures == 0 else 1)

func capture(title: String) -> Array:
	await process_frame
	await RenderingServer.frame_post_draw
	var picture := stage.get_texture().get_image()
	if title == "idle" and "--cast-sheet" in OS.get_cmdline_user_args():
		DirAccess.make_dir_recursive_absolute("res://exports")
		picture.save_png("res://exports/cast-sheet.png")
	var result := []
	for i in cast.size():
		var actor: Control = cast[i]
		var cell := picture.get_region(Rect2i(Vector2i(actor.position) - FEET, CELL))
		var pixels := cell.get_used_rect()
		pixels.position -= FEET
		var description := "%s %s %s" % [actor.get_meta("hotspot_id"),actor.gender,title]
		check(pixels.size.y >= 144, "A complete silhouette for " + description)
		check(actor.label_obstacle().encloses(Rect2(pixels)), "Label clearance for %s, rendered bounds %s" % [description,pixels])
		result.append(hash(cell.get_data()))
	return result
