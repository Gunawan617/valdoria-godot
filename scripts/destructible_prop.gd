extends Area2D
class_name DestructibleProp

## Breakable gothic corridor props (candelabra / urn / lantern) inspired by Soul of Darkness & Castlevania.
## One slash shatters them with sparks and drops magnetic Gold Coins, Crimson Heart, or Antidote Leaf!

var prop_style: int = 0 # 0 = candelabra, 1 = root urn
var broken: bool = false
var sprite: Sprite2D

func _ready() -> void:
	collision_layer = 4
	collision_mask = 0

	sprite = Sprite2D.new()
	if prop_style == 0:
		sprite.texture = preload("res://assets/tilesets/gothic_castle_tileset.png")
		sprite.region_enabled = true
		sprite.region_rect = Rect2(0, 3 * 128, 128, 128)
		sprite.scale = Vector2(0.20, 0.20)
		sprite.position = Vector2(0, -14)
	else:
		sprite.texture = preload("res://assets/tilesets/tileset_03_catacombs_clocktower.png")
		sprite.region_enabled = true
		sprite.region_rect = Rect2(3 * 128, 1 * 128, 128, 128)
		sprite.scale = Vector2(0.18, 0.18)
		sprite.position = Vector2(0, -13)
	add_child(sprite)

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(18, 28)
	col.position = Vector2(0, -14)
	col.shape = shape
	add_child(col)

func take_damage(_amount: int, _knock: int = 0) -> void:
	if broken:
		return
	broken = true

	var burst := CPUParticles2D.new()
	burst.global_position = global_position + Vector2(0, -14)
	burst.one_shot = true
	burst.explosiveness = 0.9
	burst.amount = 10
	burst.lifetime = 0.35
	burst.direction = Vector2(0, -1)
	burst.spread = 80.0
	burst.initial_velocity_min = 35.0
	burst.initial_velocity_max = 85.0
	burst.gravity = Vector2(0, 220.0)
	burst.scale_amount_min = 1.4
	burst.scale_amount_max = 2.6
	burst.color = Color(1.0, 0.78, 0.32, 0.9)
	get_parent().add_child(burst)
	burst.emitting = true
	get_tree().create_timer(0.45).timeout.connect(burst.queue_free)

	var drop := PickupItem.new()
	var r := randf()
	if r < 0.14:
		drop.item_kind = PickupItem.ItemKind.ANTIDOTE_LEAF
	elif r < 0.36:
		drop.item_kind = PickupItem.ItemKind.CRIMSON_HEART
	else:
		drop.item_kind = PickupItem.ItemKind.GOLD_COINS
		drop.gold_value = 12
	drop.global_position = global_position + Vector2(0, -14)
	get_parent().add_child(drop)
	queue_free()
