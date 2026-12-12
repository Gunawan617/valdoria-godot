extends Area2D
class_name BossDestructible

## Destructible arena objects for boss mechanics:
## - ROOT_BARRIER (Warden): thorny root pillar blocking movement until slashed
## - VAT (Vespera): colored alchemy vat granting Vespera a shield & heal until shattered
## - FEED_NODE (Malgoth): pulsing root heart; slash within 4.5s or Malgoth devours it to heal!

signal destroyed(node: BossDestructible)
signal expired(node: BossDestructible)

var kind: String = "VAT"
var hp: int = 36
var lifetime: float = 0.0 # > 0 for timed nodes (FEED_NODE / ROOT_BARRIER)
var tint: Color = Color(1, 1, 1)

var sprite: Sprite2D
var static_blocker: StaticBody2D = null
var t: float = 0.0
var hurt_flash: float = 0.0

func _ready() -> void:
	collision_layer = 4
	collision_mask = 0

	sprite = Sprite2D.new()
	if kind == "VAT":
		sprite.texture = preload("res://assets/sprites/vfx_roots_and_items_spritesheet.png")
		sprite.hframes = 6
		sprite.vframes = 3
		sprite.frame_coords = Vector2i(4, 2)
		sprite.scale = Vector2(0.28, 0.30)
		sprite.position = Vector2(0, -22)
	elif kind == "FEED_NODE":
		sprite.texture = preload("res://assets/sprites/villagers_and_cocoons_spritesheet.png")
		sprite.hframes = 4
		sprite.vframes = 4
		sprite.frame_coords = Vector2i(1, 2)
		sprite.scale = Vector2(0.20, 0.20)
		sprite.position = Vector2(0, -22)
	else: # ROOT_BARRIER
		sprite.texture = preload("res://assets/sprites/vfx_roots_and_items_spritesheet.png")
		sprite.hframes = 6
		sprite.vframes = 3
		sprite.frame_coords = Vector2i(3, 0)
		sprite.scale = Vector2(0.26, 0.32)
		sprite.position = Vector2(0, -32)

	sprite.modulate = tint
	add_child(sprite)

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(26, 48 if kind == "ROOT_BARRIER" else 36)
	col.position = Vector2(0, -24)
	col.shape = shape
	add_child(col)

	if kind == "ROOT_BARRIER":
		static_blocker = StaticBody2D.new()
		static_blocker.collision_layer = 1
		static_blocker.collision_mask = 0
		var bcol := CollisionShape2D.new()
		var bshape := RectangleShape2D.new()
		bshape.size = Vector2(18, 52)
		bcol.position = Vector2(0, -26)
		bcol.shape = bshape
		static_blocker.add_child(bcol)
		add_child(static_blocker)

func _process(delta: float) -> void:
	t += delta
	if hurt_flash > 0.0:
		hurt_flash -= delta
		sprite.modulate = Color(2.2, 0.6, 0.6) if hurt_flash > 0.0 else tint
	elif kind == "FEED_NODE" or kind == "VAT":
		var pulse := 0.92 + 0.16 * sin(t * 7.0)
		sprite.modulate = Color(tint.r * pulse, tint.g * pulse, tint.b * pulse, 1.0)

	if lifetime > 0.0:
		lifetime -= delta
		if lifetime <= 0.0:
			emit_signal("expired", self)
			queue_free()

func take_damage(amount: int, _knock: int = 0) -> void:
	hp -= amount
	hurt_flash = 0.14
	if hp <= 0:
		emit_signal("destroyed", self)
		queue_free()
