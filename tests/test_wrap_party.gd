extends SceneTree
## Victory dance and photo lifecycle. Use a native display and -- --wrap-shots
## to also check real GPU frames and save the three poses under exports/.
const Wrap = preload("res://scripts/wrap_party.gd")
const Backdrop = preload("res://assets/backgrounds/neon-wrap.png")
const Model = preload("res://scripts/game_state.gd")
var checks := 0
var failures := 0

func _init() -> void:
	_run.call_deferred()

func check(value: bool, title: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + title)

func _run() -> void:
	var game := Model.new()
	var stage := Wrap.new()
	for character in ["lisa", "larry"]:
		for orientation in ["homosexual", "heterosexual", "bisexual"]:
			game.configure_profile(character, orientation)
			var profile := {"character": character, "gender": game.player_gender(),
				"finale_name": game.finale_name(), "finale_gender": game.finale_gender()}
			var guests: Array = []
			for id in ["dancer", "party_host", "garden_date", "bar_jazz", "party_shark"]:
				guests.append(game.actor_profile(id).merged({"id":id}))
			for reduced in [true, false]:
				for count in [3, 5, 4]:
					var cast := guests.slice(0, count)
					var before := [profile, cast].duplicate(true)
					stage.celebrate(profile, cast, count != 3, reduced, Backdrop)
					if not stage.is_inside_tree(): root.add_child(stage)
					check(stage.get_child_count() == count + 2, "Exactly one company after replay")
					check(stage._company[-2].role == character and stage._company[-1].role == game.finale_name().to_lower(), "Profile pair joins the party")
					check(stage._company[2].get_meta("hotspot_id") == "garden_date", "Cameo keeps their role")
					check(stage.get_children().all(func(a): return not a.is_processing()), "All puppets follow the same clock")
					check(stage.is_processing() == not reduced, "Motion preference respected")
					var start := stage._beat
					stage._process(0.75)
					check((stage._beat == start) == reduced, "Reduced motion holds opening pose")
					var paused_at := stage._beat
					for i in 4:
						stage.pose_for_photo()
						stage._process(2.0)
						check(stage.photo_index == i % 3 and not stage.is_processing(), "Three freeze frames cycle")
						check(stage._beat == paused_at, "Freeze stops the loop")
					stage.resume_dance()
					check(stage.photo_index == -1 and stage.is_processing() == not reduced, "Resume respects motion setting")
					stage.hide()
					check(not stage.is_processing(), "Hidden control stops")
					stage.show()
					stage._process(8000.0)
					check(is_equal_approx(stage._beat, paused_at), "Long frame wraps at 16 beats")
					check(before == [profile, cast], "The party never edits the profile or guest list")
	if "--wrap-shots" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await _capture(stage)
	root.remove_child(stage)
	check(not stage.is_processing(), "Removing the party stops all frame updates")
	stage.free()
	await process_frame
	print("Wrap party: %d checks, %d failures." % [checks, failures])
	quit(0 if failures == 0 else 1)

func _capture(stage: Wrap) -> void:
	root.size = Vector2i(stage.size)
	root.content_scale_size = root.size
	DirAccess.make_dir_recursive_absolute("res://exports/wrap")
	var frames := []
	for i in 3:
		stage.pose_for_photo()
		await process_frame
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		picture.save_png("res://exports/wrap/party-%d.png" % i)
		var digest := hash(picture.get_data())
		check(not frames.has(digest), "Each pose renders different pixels")
		frames.append(digest)
		await process_frame
		await RenderingServer.frame_post_draw
		check(digest == hash(root.get_texture().get_image().get_data()), "Freeze-frame pixels hold")
