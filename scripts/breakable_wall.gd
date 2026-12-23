extends StaticBody2D
class_name BreakableSecretWall

## Dinding Rahasia Retak khas Castlevania!
## Pukul 2x -> Hancur & menjatuhkan Daging Panggang (Wall Chicken) + Koin Emas!

@export var hits_to_break: int = 2
@export var reward_kind: PickupItem.ItemKind = PickupItem.ItemKind.WALL_CHICKEN

var sfx_break: AudioStream = preload("res://assets/audio/sfx_wall_break.wav")
var sprite: Sprite2D

func _ready() -> void:
	add_to_group("secret_walls")
	if has_node("Sprite2D"):
		sprite = $Sprite2D

func take_damage(_amount: int, _knockback_dir: int = 0) -> void:
	hits_to_break -= 1
	if sprite:
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color(1.8, 1.4, 1.4, 1.0), 0.08)
		tw.tween_property(sprite, "modulate", Color(1, 1, 1, 1), 0.1)

	if hits_to_break <= 0:
		var p := AudioStreamPlayer.new()
		p.stream = sfx_break
		p.volume_db = -4.0
		get_parent().add_child(p)
		p.play()
		p.finished.connect(p.queue_free)

		var drop := PickupItem.new()
		drop.item_kind = reward_kind
		drop.global_position = global_position + Vector2(0, -10)
		get_parent().add_child(drop)
		queue_free()
