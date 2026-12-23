extends Area2D
class_name SavePoint

## Altar Save bergaya Castlevania: menyimpan checkpoint & memulihkan HP penuh

signal saved(pos: Vector2)

var sprite: Sprite2D
var label: Label
var glow_t: float = 0.0
var cooldown: float = 0.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	sprite = Sprite2D.new()
	sprite.texture = preload("res://assets/tilesets/tileset_04_overgrown_root_sanctum.png")
	sprite.region_enabled = true
	sprite.region_rect = Rect2(2 * 128 + 4, 3 * 128 + 14, 120, 114)
	sprite.scale = Vector2(0.28, 0.28)
	sprite.position = Vector2(0, -16)
	add_child(sprite)

	var sparkles := CPUParticles2D.new()
	sparkles.position = Vector2(0, -24)
	sparkles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparkles.emission_rect_extents = Vector2(10.0, 4.0)
	sparkles.amount = 8
	sparkles.lifetime = 1.1
	sparkles.gravity = Vector2(0, -24.0)
	sparkles.scale_amount_min = 1.0
	sparkles.scale_amount_max = 2.0
	sparkles.color = Color(0.55, 1.0, 0.78, 0.7)
	add_child(sparkles)

	label = Label.new()
	label.text = "SAVE"
	label.position = Vector2(-14, -52)
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", Color(0.6, 1.0, 0.8))
	add_child(label)

	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(30, 40)
	cs.shape = shape
	cs.position = Vector2(0, -20)
	add_child(cs)
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	glow_t += delta
	if cooldown > 0.0:
		cooldown -= delta
	var p := 0.5 + 0.5 * sin(glow_t * 3.0)
	sprite.modulate = Color(0.82 + 0.14 * p, 0.90 + 0.10 * p, 0.86 + 0.12 * p, 1.0)
	label.modulate.a = 0.55 + 0.45 * p

func _on_body_entered(body: Node2D) -> void:
	if not body is HeroPlayer or cooldown > 0.0:
		return
	cooldown = 2.0
	var p := body as HeroPlayer
	var base_max: int = p.TIER_STATS[p.current_tier]["max_hp"]
	var eff_max := StoryState.get_effective_max_hp(base_max)
	var cap_pct := 0.70 if StoryState.red_hp >= 30 else (0.85 if StoryState.red_hp >= 18 else 1.0)
	var target_hp := mini(eff_max, int(eff_max * cap_pct) + (int(eff_max * 0.10) if StoryState.has_perk("Dorin") else 0))
	p.hp = maxi(p.hp, target_hp)
	p.emit_signal("hp_changed", p.hp, eff_max)
	p.slow_timer = 0.0
	p.checkpoint_position = global_position + Vector2(0, -1)
	var pnd_cap := 45 if StoryState.has_perk("Salma") else 40
	var pnd_gain := 15 if StoryState.has_perk("Salma") else 10
	StoryState.add_pendant_charge(pnd_gain, pnd_cap)
	var world := get_tree().get_first_node_in_group("main_world")
	if world and world.has_method("save_game_progress"):
		world.save_game_progress()
	p.emit_signal("status_toast", "GAME SAVED TO DISK — Sanctuary Rest (+%d%% Charge)" % pnd_gain)
	emit_signal("saved", global_position)
