extends StaticBody2D
class_name PuzzleGate

## Locked iron gate opened when `req_count` PuzzleLevers (or a trial TrainingDummy) with matching `puzzle_id` trigger.
## Draws full floor-to-lintel bars (3 tiles tall) so gates never appear floating above the floor.

var puzzle_id: String = ""
var req_count: int = 1
var is_open: bool = false
var status_lbl: Label

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("puzzle_gates")

	# 3 tiles tall iron bars extending cleanly down to the floor tile
	for y_off in [12.0, -12.0, -36.0]:
		var s := Sprite2D.new()
		s.texture = preload("res://assets/tilesets/tileset_01_castle_architecture.png")
		s.region_enabled = true
		s.region_rect = Rect2(4 * 128, 3 * 128, 128, 128)
		s.scale = Vector2(0.19, 0.19)
		s.position = Vector2(0, y_off)
		s.modulate = Color(0.95, 0.85, 0.55)
		add_child(s)

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(22, 72)
	col.position = Vector2(0, -12)
	col.shape = shape
	add_child(col)

	status_lbl = Label.new()
	status_lbl.position = Vector2(-34, -62)
	status_lbl.add_theme_font_size_override("font_size", 7)
	status_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	status_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
	add_child(status_lbl)

	call_deferred("check_unlocked")

func check_unlocked() -> void:
	if is_open:
		return
	var count := 0
	for k in StoryState.triggered_events:
		if String(k).begins_with("lever_" + puzzle_id + ":"):
			count += 1
	if count >= req_count:
		_open_gate()
	elif status_lbl:
		status_lbl.text = "LOCKED (%d/%d)" % [count, req_count]

func _open_gate() -> void:
	is_open = true
	collision_layer = 0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.55)
	tw.tween_callback(queue_free)
