extends Area2D
class_name EnemyProjectile

## Proyektil Musuh & Boss (Bola Api Ungu, Sabit Tulang, Spora Hijau Beracun)

var direction: Vector2 = Vector2.LEFT
var speed: float = 145.0
var damage: int = 16
var lifetime: float = 3.2
var vfx_col: int = 3 # 3: Purple Fireball, 4: Bone Scythe, 5: Toxic Spore
var spin_speed: float = 0.0

var sprite: Sprite2D

func _ready() -> void:
	sprite = Sprite2D.new()
	sprite.texture = preload("res://assets/sprites/vfx_roots_and_items_spritesheet.png")
	sprite.hframes = 6
	sprite.vframes = 3
	sprite.frame_coords = Vector2i(vfx_col, 1)
	sprite.scale = Vector2(0.14, 0.14)
	add_child(sprite)

	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 9.0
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

func _on_body_entered(body: Node) -> void:
	if body is HeroPlayer:
		(body as HeroPlayer).take_damage(damage, signi(int(direction.x)))
		queue_free()
	elif body is StaticBody2D:
		queue_free()
