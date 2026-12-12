extends Control
class_name MiniMap

## Peta kastil ala Castlevania SotN: kotak biru = ruangan yang sudah dikunjungi,
## kotak oranye berkedip = posisi Kael. full_mode = peta besar (tombol M).

var rooms_layout: Dictionary = {}
var visited: Dictionary = {}
var current_room: String = ""
var full_mode: bool = false
var cell: Vector2 = Vector2(7, 4)
var blink: float = 0.0

func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	blink += delta
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.09, 0.85))
	if rooms_layout.is_empty() or not rooms_layout.has(current_room):
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.78, 0.64, 0.3, 1.0), false, 2.0)
		return

	var c := cell
	var offset := Vector2.ZERO
	if full_mode:
		var min_x := 1.0e9
		var min_y := 1.0e9
		var max_x := -1.0e9
		var max_y := -1.0e9
		for id in rooms_layout:
			var rr: Rect2i = rooms_layout[id]
			min_x = minf(min_x, rr.position.x)
			min_y = minf(min_y, rr.position.y)
			max_x = maxf(max_x, rr.position.x + rr.size.x)
			max_y = maxf(max_y, rr.position.y + rr.size.y)
		var span := Vector2(max_x - min_x, max_y - min_y)
		var s := minf((size.x - 24.0) / maxf(span.x, 1.0), (size.y - 40.0) / maxf(span.y, 1.0) / 0.6)
		c = Vector2(s, s * 0.6)
		offset = (size - span * c) * 0.5 - Vector2(min_x, min_y) * c + Vector2(0, 8)
	else:
		var cur: Rect2i = rooms_layout[current_room]
		var center := (Vector2(cur.position) + Vector2(cur.size) * 0.5) * c
		offset = size * 0.5 - center

	for id in rooms_layout:
		var key: String = id
		if not (visited.has(key) or key == current_room):
			continue
		var r: Rect2i = rooms_layout[key]
		var rect := Rect2(offset + Vector2(r.position) * c, Vector2(r.size) * c - Vector2(1, 1))
		var fill := Color(0.16, 0.3, 0.82, 0.95)
		if key == current_room:
			var p := 0.5 + 0.5 * sin(blink * 6.0)
			fill = Color(0.95, 0.5 + 0.35 * p, 0.18, 1.0)
		draw_rect(rect, fill)
		draw_rect(rect, Color(0.75, 0.85, 1.0, 0.9), false, 1.0)
		if StoryState.marked_rooms.has(key):
			draw_circle(rect.get_center(), 1.6, Color(1.0, 0.85, 0.2))

	draw_rect(Rect2(Vector2.ZERO, size), Color(0.78, 0.64, 0.3, 1.0), false, 2.0)
	if full_mode:
		draw_string(ThemeDB.fallback_font, Vector2(10, 16), "MAP OF VALDORIA CASTLE   [M] Close   (gold dot = secret)", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.96, 0.85, 0.5))
