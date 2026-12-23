extends Area2D
class_name EnemyProjectile

## Reflectable Enemy & Boss Projectile (Fireball, Bone Scythe, Spore, Alchemy Vial)
## Slashing it with Kael's Sword or Ice Spear reflects it right back at the sender for 2x damage!

var direction: Vector2 = Vector2.LEFT
var speed: float = 145.0
var damage: int = 16
var lifetime: float = 3.2
var vfx_col: int = 3 # 3: Purple Fireball, 4: Bone Scythe, 5: Toxic Spore
var spin_speed: float = 0.0
var reflected: bool = false

var sprite: Sprite2D

func _ready() -> void:
	collision_layer = 4 # Hit-able by Kael's attack_area (mask 5) to REFLECT!
	collision_mask = 1

	sprite = Sprite2D.new()
	sprite.texture = preload("res://assets/sprites/vfx_roots_and_items_spritesheet.png")
	sprite.hframes = 6
	sprite.vframes = 3
	sprite.frame_coords = Vector2i(vfx_col, 1)
	sprite.scale = Vector2(0.14, 0.14)
	add_child(sprite)

	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 10.0
	col.shape = shape
	add_child(col)

	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	position += direction.normalized() * speed * delta
	if sprite and spin_speed != 0.0:
		sprite.rotation += spin_speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()

func take_damage(_amount: int, knock_dir: int = 0) -> void:
	if reflected:
		return
	reflected = true
	collision_layer = 0
	collision_mask = 5 # Now hits enemies & bosses (layer 4) + walls (layer 1)!
	direction = Vector2(knock_dir if knock_dir != 0 else -signf(direction.x), -direction.y * 0.4)
	speed *= 1.65
	damage = maxi(26, damage * 2)
	lifetime = 2.5
	if sprite:
		sprite.modulate = Color(0.45, 1.45, 1.55)
		sprite.scale = Vector2(0.18, 0.18)
	StoryState.add_pendant_charge(5)
	var p := get_tree().get_first_node_in_group("player") as HeroPlayer
	if p:
		p.emit_signal("status_toast", "REFLECTED! (+5% Pendant Charge)")

func _on_body_entered(body: Node) -> void:
	if reflected:
		if not (body is HeroPlayer) and body.has_method("take_damage"):
			body.take_damage(damage, signi(int(direction.x)))
			queue_free()
		elif body is StaticBody2D:
			queue_free()
		return
	if body is HeroPlayer:
		(body as HeroPlayer).take_damage(damage, signi(int(direction.x)))
		queue_free()
	elif body is StaticBody2D:
		queue_free()
