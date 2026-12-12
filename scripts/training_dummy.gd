extends Area2D
class_name TrainingDummy

## Aldric's Training Dummy in Outer Gate Camp.
## Lets Kael test sword damage, Backdash -> Riposte (2x), and Plunge Strike (air + S)!

var sprite: Sprite2D
var dmg_label: Label
var shake_t: float = 0.0
var label_t: float = 0.0

func _ready() -> void:
	collision_layer = 4
	collision_mask = 0

	sprite = Sprite2D.new()
	sprite.texture = preload("res://assets/sprites/villagers_and_cocoons_spritesheet.png")
	sprite.hframes = 4
	sprite.vframes = 4
	sprite.frame_coords = Vector2i(0, 2)
	sprite.scale = Vector2(0.18, 0.22)
	sprite.position = Vector2(0, -24)
	sprite.modulate = Color(0.92, 0.78, 0.55)
	add_child(sprite)

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(22, 42)
	col.position = Vector2(0, -21)
	col.shape = shape
	add_child(col)

	dmg_label = Label.new()
	dmg_label.position = Vector2(-28, -58)
	dmg_label.add_theme_font_size_override("font_size", 9)
	dmg_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45))
	dmg_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
	dmg_label.text = ""
	add_child(dmg_label)

func _process(delta: float) -> void:
	if shake_t > 0.0:
		shake_t -= delta
		sprite.rotation_degrees = sin(shake_t * 50.0) * 12.0 * (shake_t / 0.25)
	else:
		sprite.rotation_degrees = 0.0
	if label_t > 0.0:
		label_t -= delta
		if label_t <= 0.0:
			dmg_label.text = ""

func take_damage(amount: int, _knock: int = 0) -> void:
	shake_t = 0.25
	label_t = 1.2
	var p := get_tree().get_first_node_in_group("player") as HeroPlayer
	var tag := " RIPOSTE!" if (p and p.riposte_active) else ""
	dmg_label.text = "-%d%s" % [amount, tag]
