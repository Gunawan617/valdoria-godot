extends StaticBody2D
class_name PuzzleGate

## Locked iron gate opened when `req_count` PuzzleLevers with matching `puzzle_id` are activated.

var puzzle_id: String = ""
var req_count: int = 1
var is_open: bool = false

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("puzzle_gates")

	# 2 tiles tall iron bars
	for i in range(2):
		var s := Sprite2D.new()
		s.texture = preload("res://assets/tilesets/tileset_01_castle_architecture.png")
		s.region_enabled = true
		s.region_rect = Rect2(4 * 128, 3 * 128, 128, 128)
		s.scale = Vector2(0.19, 0.19)
		s.position = Vector2(0, -12.0 - i * 24.0)
		s.modulate = Color(0.95, 0.85, 0.55)
		add_child(s)

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(22, 48)
	col.position = Vector2(0, -24)
	col.shape = shape
	add_child(col)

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

func _open_gate() -> void:
	is_open = true
	collision_layer = 0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.55)
	tw.tween_callback(queue_free)
