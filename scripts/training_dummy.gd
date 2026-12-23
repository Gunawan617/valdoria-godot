extends Area2D
class_name TrainingDummy

## Aldric's Training Dummy (camp & warden_vigil).
## When `opens_gate_id` is set (e.g. 'vigil_gate' in warden_vigil), hitting it `hits_required` times
## (or 1 clean Riposte!) immediately unlocks the gate so the player is never softlocked!

signal trial_completed(gate_id: String)

var opens_gate_id: String = ""
var hits_required: int = 3
var hit_count: int = 0
var completed: bool = false

var sprite: Sprite2D
var dmg_label: Label
var hint_label: Label
var shake_t: float = 0.0
var label_t: float = 0.0

func _ready() -> void:
	collision_layer = 4
	collision_mask = 0

	if opens_gate_id != "" and StoryState.has_event("lever_" + opens_gate_id + ":dummy"):
		completed = true

	sprite = Sprite2D.new()
	sprite.texture = preload("res://assets/sprites/villagers_and_cocoons_spritesheet.png")
	sprite.hframes = 4
	sprite.vframes = 4
	sprite.frame_coords = Vector2i(0, 2)
	sprite.scale = Vector2(0.18, 0.22)
	sprite.position = Vector2(0, -24)
	sprite.modulate = Color(0.55, 1.0, 0.65) if completed else Color(0.92, 0.78, 0.55)
	add_child(sprite)

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(24, 44)
	col.position = Vector2(0, -22)
	col.shape = shape
	add_child(col)

	dmg_label = Label.new()
	dmg_label.position = Vector2(-28, -58)
	dmg_label.add_theme_font_size_override("font_size", 9)
	dmg_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45))
	dmg_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
	dmg_label.text = ""
	add_child(dmg_label)

	if opens_gate_id != "" and not completed:
		hint_label = Label.new()
		hint_label.position = Vector2(-46, -72)
		hint_label.add_theme_font_size_override("font_size", 8)
		hint_label.add_theme_color_override("font_color", Color(0.95, 0.90, 0.60))
		hint_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
		hint_label.text = "[J] Strike Dummy (%d/%d)" % [hit_count, hits_required]
		add_child(hint_label)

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
	var is_riposte := (p != null and p.riposte_active)
	var tag := " RIPOSTE!" if is_riposte else ""
	dmg_label.text = "-%d%s" % [amount, tag]

	if opens_gate_id != "" and not completed:
		hit_count += hits_required if is_riposte else 1
		if hint_label:
			hint_label.text = "[J] Strike Dummy (%d/%d)" % [mini(hit_count, hits_required), hits_required]
		if hit_count >= hits_required:
			completed = true
			sprite.modulate = Color(0.55, 1.0, 0.65)
			if hint_label:
				hint_label.visible = false
			StoryState.mark_event("lever_" + opens_gate_id + ":dummy")
			if p:
				p.emit_signal("camera_shake_requested", 4.0)
				p.emit_signal("status_toast", "Trial passed! The iron gate opens!")
			emit_signal("trial_completed", opens_gate_id)
