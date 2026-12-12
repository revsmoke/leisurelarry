extends SceneTree
## Uses the same control factory and map routing as the adventure, with no
## preferences, filesystem saves, music, Web bridge or network calls.
const City = preload("res://scripts/neon_city.gd")
const Blocks = preload("res://scripts/neon_blocks.gd")

class TestApp:
	extends "res://scripts/main.gd"
	var routes: Array[String] = []

	func _ready() -> void:
		font = load("res://assets/fonts/Outfit.ttf")
		display_font = load("res://assets/fonts/SpaceGrotesk.ttf")
		reduced_motion = true
		game.new_game()
		game.configure_profile("lisa", "bisexual")

	func _map_travel(destination: String) -> void:
		routes.append(destination)
		super._map_travel(destination)

	func _present_travel(_origin: String, _result: String, _who: String = "") -> void:
		pass

	func _refresh_companion() -> void:
		pass

var assertions := 0
var failures := 0

func _init() -> void:
	_run.call_deferred()

func check(value: bool, description: String) -> void:
	assertions += 1
	if not value:
		failures += 1
		printerr("FAIL: " + description)

func _button_event(point: Vector2, clicked: bool) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = clicked
	return event

func _run() -> void:
	var app := TestApp.new()
	root.add_child(app)
	var map := City.new()
	app.add_child(map)
	map.setup(app)
	await process_frame
	check(not map.is_processing(), "Reduced motion keeps the diorama still")
	check(map.destinations.size() == app.game.rooms.size(), "Every room has a map button")
	check(map.destinations.rooftop.text.ends_with("Adam's Rooftop"), "Finale location follows the player profile")
	var map_area := Rect2(Vector2.ZERO, map.size)
	for id in app.game.rooms:
		var button: Button = map.destinations[id]
		check(button.disabled == not app.game.is_unlocked(id), "Existing gate controls " + id)
		check(map_area.encloses(button.get_rect()), "Destination within the modal body " + id)
		check(Rect2(Vector2.ZERO, City.SKY).has_point(map._screen_point(id)), "Visible default location " + id)
	for id in City.STOPS:
		check(map._nearest(map._screen_point(id)) == id, "Projected target selectable " + id)
	map.destinations.shop.grab_focus()
	check(map.highlighted == "shop", "Keyboard focus selects same landmark as pointer")
	map.destinations.disco.mouse_entered.emit()
	check(map.highlighted == "disco", "Locked location can be inspected")
	var blocked := map._screen_point("disco")
	root.push_input(_button_event(blocked,true),true)
	root.push_input(_button_event(blocked,false),true)
	check(app.routes.is_empty(), "Locked pins do not request travel")
	var original := map._screen_point("bar")
	var motion := InputEventMouseMotion.new()
	motion.position = original + Vector2(140,45)
	motion.global_position = motion.position
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(_button_event(original,true),true)
	root.push_input(motion,true)
	root.push_input(_button_event(motion.position,false),true)
	check(map._screen_point("bar").distance_to(original) > 20, "Drag rotates projected landmarks")
	check(app.routes.is_empty(), "Orbit does not accidentally travel")
	map._zoom(-100)
	check(map.camera.size > 1.0, "Repeated zoom stays finite")
	map._reset()
	check(map._screen_point("bar").distance_to(original) < 0.25, "Reset restores camera and picking")
	root.push_input(_button_event(original,true),true)
	root.push_input(_button_event(original,false),true)
	check(app.routes == ["bar"] and app.game.room == "bar", "Picking a pin takes exactly one trip")
	map.destinations.hotel.pressed.emit()
	check(app.routes == ["bar","hotel"] and app.game.room == "hotel" and app.game.turns == 3, "Map button retains connected travel costs")
	# Renderers may be absent, but every procedural mesh must still compile.
	var model := Node3D.new()
	map.city.add_child(model)
	var blocks := Blocks.new()
	blocks.build(model)
	var bounds: AABB = model.get_child(-1).get_aabb()
	check(bounds.size.x > 23 and bounds.size.z > 15 and bounds.size.y > 8, "Static mesh contains all districts and hotel")
	var car := blocks.car(Color.YELLOW)
	check(car.mesh.get_surface_count() == 1, "Traffic has renderable geometry")
	var ref: WeakRef = weakref(map.city)
	app.queue_free()
	await process_frame
	await process_frame
	check(ref.get_ref() == null, "Removing the modal releases its 3D world")
	print("Neon city: %d assertions, %d failures." % [assertions, failures])
	quit(1 if failures else 0)
