extends Area2D
class_name SpikeHazard

## Duri lantai: melukai & memantulkan Kael (kecuali saat kebal / cheat 1945)

@export var damage: int = 14

func _physics_process(_delta: float) -> void:
	for b in get_overlapping_bodies():
		if b is HeroPlayer:
			(b as HeroPlayer).take_damage(damage, 0)
