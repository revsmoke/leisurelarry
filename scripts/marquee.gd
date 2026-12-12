extends Control
## Light catches on the painted neon, brass and wet pavement. No movement in
## reduced-motion mode and no full-screen shaders or particles on the web.
const POINTS := {
	"street": [Vector2(204,154), Vector2(624,174), Vector2(560,149), Vector2(1051,108), Vector2(998,306)],
	"bar": [Vector2(324,203), Vector2(565,155), Vector2(867,114)],
}
var room := ""
var elapsed := 0.0
var enabled := false

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_process(false)

func show_room(next: String, reduced: bool) -> void:
	if next != room: elapsed = 0
	room = next
	enabled = not reduced and room in POINTS
	set_process(enabled)
	queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()

func _draw() -> void:
	if not enabled: return
	var index := 0
	for point: Vector2 in POINTS[room]:
		index += 1
		var phase := elapsed * (1.6 + index * 0.07) + index * 9.0
		var pulse := pow(maxf(0, sin(phase)), 10)
		if pulse < 0.001: continue
		var hue := Color(1, 0.88, 0.59, 0.045 * pulse)
		for i in range(1, 6):
			draw_circle(point, 6 * i, hue)
		var beam := Color(1, 0.97, 0.85, 0.9 * pulse)
		for i in 4:
			var direction := Vector2.from_angle(i * PI / 2 + 0.15 * sin(phase))
			var side := direction.orthogonal() * 2
			draw_colored_polygon(PackedVector2Array([point + side, point + direction * (12 + 25 * pulse), point - side]), beam)
	if room != "street": return
	for i in 52:
		var phase := elapsed * 1.9 + i * 1.78
		var p := Vector2((153 * i + 65) % 1140 + sin(phase * 0.5) * 4, 418 + i * 7 % 94)
		var ray := Vector2(8 + 8 * sin(phase * 0.7), 0)
		draw_line(p - ray, p + ray, Color(1, 0.78, 0.72, 0.17 * maxf(0,cos(phase))), 1.2, true)
