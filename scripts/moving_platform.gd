extends AnimatableBody2D
class_name MovingPlatform

## Smooth oscillating one-way lift / moving platform (veins_1 vertical lifts, clock horizontal gears).

var axis: String = "y"
var move_range: float = 96.0
var period_s: float = 3.0
var tile_len: int = 3

var origin: Vector2 = Vector2.ZERO
var t: float = 0.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	sync_to_physics = true
	origin = position

	var tex := preload("res://assets/tilesets/tileset_03_catacombs_clocktower.png")
	var start_x := -(tile_len * 24.0) * 0.5 + 12.0
	for i in range(tile_len):
		var s := Sprite2D.new()
		s.texture = tex
		s.region_enabled = true
		s.region_rect = Rect2(1 * 128, 3 * 128, 128, 128)
		s.scale = Vector2(0.19, 0.19)
		s.position = Vector2(start_x + i * 24.0, 12.0)
		s.modulate = Color(1.0, 0.90, 0.72)
		add_child(s)

	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(tile_len * 24.0, 8.0)
	col.shape = sh
	col.position = Vector2(0, 4.0)
	col.one_way_collision = true
	col.one_way_collision_margin = 6.0
	add_child(col)

func _physics_process(delta: float) -> void:
	t += delta
	var off := sin(t * TAU / maxf(0.5, period_s)) * move_range * 0.5
	if axis == "x":
		position = origin + Vector2(off, 0.0)
	else:
		position = origin + Vector2(0.0, off)
