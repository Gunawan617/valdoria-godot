extends Node2D
class_name FireMeteor

## Flaming siege meteor / catapult fireball falling from the burning sky in Act 0.
## Shows a brief ground warning glow before impact, streaks down with embers, and bursts on landing.

var target_pos: Vector2 = Vector2.ZERO
var start_pos: Vector2 = Vector2.ZERO
var flight_time: float = 0.85
var elapsed: float = 0.0
var damage: int = 16
var exploded: bool = false

var meteor_node: Node2D
var trail: CPUParticles2D
var core_sprite: Sprite2D
var warn_rect: ColorRect

func _ready() -> void:
	start_pos = target_pos + Vector2(-95.0, -250.0)
	position = Vector2.ZERO

	# Subtle red ground warning marker so player can dodge cleanly
	warn_rect = ColorRect.new()
	warn_rect.size = Vector2(34.0, 5.0)
	warn_rect.position = target_pos + Vector2(-17.0, -4.0)
	warn_rect.color = Color(1.0, 0.25, 0.1, 0.55)
	add_child(warn_rect)

	meteor_node = Node2D.new()
	meteor_node.position = start_pos
	add_child(meteor_node)

	core_sprite = Sprite2D.new()
	core_sprite.texture = preload("res://assets/sprites/vfx_roots_and_items_spritesheet.png")
	core_sprite.hframes = 6
	core_sprite.vframes = 3
	core_sprite.frame_coords = Vector2i(2, 1) # bright fiery starburst
	core_sprite.scale = Vector2(0.18, 0.18)
	core_sprite.modulate = Color(1.0, 0.62, 0.22)
	meteor_node.add_child(core_sprite)

	trail = CPUParticles2D.new()
	trail.amount = 18
	trail.lifetime = 0.35
	trail.gravity = Vector2(-15.0, -40.0)
	trail.scale_amount_min = 1.6
	trail.scale_amount_max = 3.6
	trail.color = Color(1.0, 0.42, 0.12, 0.85)
	meteor_node.add_child(trail)

func _process(delta: float) -> void:
	if exploded:
		return
	elapsed += delta
	var t := clampf(elapsed / flight_time, 0.0, 1.0)
	meteor_node.position = start_pos.lerp(target_pos + Vector2(0, -8), t * t)
	core_sprite.rotation += delta * 14.0
	if warn_rect:
		warn_rect.color.a = 0.25 + 0.55 * absf(sin(elapsed * 18.0))
	if t >= 1.0:
		_impact()

func _impact() -> void:
	exploded = true
	if warn_rect:
		warn_rect.visible = false
	if core_sprite:
		core_sprite.visible = false

	var burst := CPUParticles2D.new()
	burst.position = target_pos + Vector2(0, -8)
	burst.one_shot = true
	burst.explosiveness = 0.9
	burst.amount = 24
	burst.lifetime = 0.45
	burst.direction = Vector2(0, -1)
	burst.spread = 85.0
	burst.initial_velocity_min = 45.0
	burst.initial_velocity_max = 120.0
	burst.gravity = Vector2(0, 260.0)
	burst.scale_amount_min = 2.0
	burst.scale_amount_max = 4.2
	burst.color = Color(1.0, 0.52, 0.16, 0.95)
	add_child(burst)
	burst.emitting = true

	var p := get_tree().get_first_node_in_group("player") as HeroPlayer
	if p and not p.is_dead:
		p.emit_signal("camera_shake_requested", 3.5)
		if p.global_position.distance_to(target_pos) <= 28.0:
			p.take_damage(damage, 1)

	get_tree().create_timer(0.55).timeout.connect(queue_free)
